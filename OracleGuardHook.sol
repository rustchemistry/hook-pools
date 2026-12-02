// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {LPFeeLibrary} from "v4-core/libraries/LPFeeLibrary.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {BalanceDelta} from "v4-core/types/BalanceDelta.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "v4-core/types/BeforeSwapDelta.sol";
import {ModifyLiquidityParams, SwapParams} from "v4-core/types/PoolOperation.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {Currency} from "v4-core/types/Currency.sol";
import {StateLibrary} from "v4-core/libraries/StateLibrary.sol";
import {FullMath} from "v4-core/libraries/FullMath.sol";
import {FixedPointMathLib} from "solmate/src/utils/FixedPointMathLib.sol";
import {OracleRegistry} from "../oracle/OracleRegistry.sol";
import {SessionRegistry} from "../sessions/SessionRegistry.sol";

interface IERC20Decimals {
    function decimals() external view returns (uint8);
}

/// @title OracleGuardHook
/// @notice Uniswap v4 hook that guards swaps against oracle deviation.
/// @dev The rule (v1):
///      - before a swap, both oracle prices must be usable, otherwise the pool is paused;
///      - after a swap, if the pool price ends outside the allowed band around the oracle,
///        it must end closer to the oracle than it started. Otherwise the swap reverts.
///      That one rule lets arbitrage pull a drifted pool back, blocks pushing it further away,
///      and blocks overshooting to the other side of the band. A rule of "block every swap
///      outside the band" would freeze a drifted pool forever, since nothing could move it back.
///      Dynamic fee (v1.1): the swap that moves the pool toward the oracle is the one that profits
///      from the gap, at the LPs' expense (that's what arbitrage is). It pays
///          fee = baseFee + feeSlope * |deviation|, capped at maxFee.
///      Swaps in the other direction pay baseFee: they already trade at a worse price than the oracle.
///      feeSlope is below 1, so the fee always stays smaller than the gap once the gap is above
///      baseFee / (1 - feeSlope). Arbitrage stays profitable and the pool can always be pulled back.
///      Market sessions (v1.2): while the market behind either token is closed (SessionRegistry),
///      the base fee is multiplied by closedFeeMultiplier. The deviation part is not, so the
///      fee still stays below the gap and a drifted pool can still be pulled back.
///      Size cap (v1.3): while the market is closed, one transaction may move the pool price by at
///      most closedMaxMoveBps, counted from the price before its first swap on the pool. Measured
///      in price impact rather than token amounts, so it scales with liquidity and needs no
///      per-token config.
///      Implements IHooks directly so every callback is visible in this file.
contract OracleGuardHook is IHooks {
    using LPFeeLibrary for uint24;
    using PoolIdLibrary for PoolKey;
    using StateLibrary for IPoolManager;

    error NotPoolManager();
    error MustUseDynamicFee();
    error HookNotImplemented();
    error OracleUnavailable(address token, OracleRegistry.Status status);
    error DeviationTooHigh(int256 beforeBps, int256 afterBps);
    error BadFeeConfig();
    error TradeTooLargeWhileClosed(uint256 moveBps);
    error StartPriceFarFromOracle(int256 deviationBps);

    struct PoolConfig {
        uint8 decimals0;
        uint8 decimals1;
        bool initialized;
    }

    IPoolManager public immutable poolManager;
    OracleRegistry public immutable registry;
    SessionRegistry public immutable sessions;
    /// @notice Allowed distance between pool price and oracle price, in basis points.
    uint256 public immutable maxDeviationBps;
    /// @notice Fee every swap pays, in hundredths of a bip (1_000_000 = 100%).
    uint24 public immutable baseFee;
    /// @notice Extra fee per bp of deviation for swaps toward the oracle, in bps (5_000 = 0.5x). Must be < 10_000.
    uint24 public immutable feeSlopeBps;
    /// @notice Upper bound for any swap fee, in hundredths of a bip.
    uint24 public immutable maxFee;
    /// @notice Fee multiplier while the market behind either token is closed, in bps (20_000 = 2x).
    uint24 public immutable closedFeeMultiplierBps;
    /// @notice While the market is closed, how far one transaction may move the pool price, in bps.
    uint256 public immutable closedMaxMoveBps;

    mapping(PoolId => PoolConfig) public pools;

    /// @dev transient slots (per pool) for the pre-swap deviation and the oracle price
    bytes32 private constant SWAP_SLOT = keccak256("hookpools.oracleguard.swap");

    modifier onlyPoolManager() {
        if (msg.sender != address(poolManager)) revert NotPoolManager();
        _;
    }

    constructor(
        IPoolManager _poolManager,
        OracleRegistry _registry,
        SessionRegistry _sessions,
        uint256 _maxDeviationBps,
        uint24 _baseFee,
        uint24 _feeSlopeBps,
        uint24 _maxFee,
        uint24 _closedFeeMultiplierBps,
        uint256 _closedMaxMoveBps
    ) {
        if (_feeSlopeBps >= 10_000 || _baseFee > _maxFee || _maxFee > LPFeeLibrary.MAX_LP_FEE) revert BadFeeConfig();
        if (_closedFeeMultiplierBps < 10_000 || _closedMaxMoveBps == 0) revert BadFeeConfig();
        closedMaxMoveBps = _closedMaxMoveBps;
        poolManager = _poolManager;
        registry = _registry;
        sessions = _sessions;
        closedFeeMultiplierBps = _closedFeeMultiplierBps;
        maxDeviationBps = _maxDeviationBps;
        baseFee = _baseFee;
        feeSlopeBps = _feeSlopeBps;
        maxFee = _maxFee;
        // Reverts unless this contract was deployed at an address whose low bits match the permissions.
        Hooks.validateHookPermissions(IHooks(address(this)), getHookPermissions());
    }

    /// @notice Three callbacks: validate new pools, check the oracle before a swap, check the result after.
    function getHookPermissions() public pure returns (Hooks.Permissions memory) {
        return Hooks.Permissions({
            beforeInitialize: true,
            afterInitialize: false,
            beforeAddLiquidity: false,
            afterAddLiquidity: false,
            beforeRemoveLiquidity: false,
            afterRemoveLiquidity: false,
            beforeSwap: true,
            afterSwap: true,
            beforeDonate: false,
            afterDonate: false,
            beforeSwapReturnDelta: false,
            afterSwapReturnDelta: false,
            afterAddLiquidityReturnDelta: false,
            afterRemoveLiquidityReturnDelta: false
        });
    }

    /// @dev Guarded pools must use the dynamic fee flag, otherwise the hook can't set fees per swap.
    ///      The start price must be inside the band: a pool created far from the oracle would be
    ///      born "broken", and the only swaps the guard allows would be arbitrage against the
    ///      first LPs. Token decimals are cached here, so the swap path never calls the tokens.
    function beforeInitialize(address, PoolKey calldata key, uint160 sqrtPriceX96)
        external
        onlyPoolManager
        returns (bytes4)
    {
        if (!key.fee.isDynamicFee()) revert MustUseDynamicFee();
        uint8 d0 = _decimals(key.currency0);
        uint8 d1 = _decimals(key.currency1);
        pools[key.toId()] = PoolConfig({decimals0: d0, decimals1: d1, initialized: true});
        int256 dev = deviationFromSqrt(sqrtPriceX96, _oracleSqrt(key, d0, d1));
        if (_abs(dev) > maxDeviationBps) revert StartPriceFarFromOracle(dev);
        return IHooks.beforeInitialize.selector;
    }

    /// @notice The sqrtPriceX96 to create a pool at, so it starts at the oracle price.
    ///         Works before the pool exists (reads token decimals directly).
    function oracleSqrtPriceX96(PoolKey calldata key) external view returns (uint160) {
        return _oracleSqrt(key, _decimals(key.currency0), _decimals(key.currency1));
    }

    /// @dev Refuses to swap on unusable oracle prices, remembers the pre-swap deviation, sets the fee.
    function beforeSwap(address, PoolKey calldata key, SwapParams calldata params, bytes calldata)
        external
        onlyPoolManager
        returns (bytes4, BeforeSwapDelta, uint24)
    {
        PoolId id = key.toId();
        PoolConfig memory c = pools[id];
        uint160 oracle = _oracleSqrt(key, c.decimals0, c.decimals1);
        uint160 price = _poolSqrt(id);
        int256 dev = deviationFromSqrt(price, oracle);
        bool open = marketOpen(key);
        // Closed market: remember the price before the first swap of this transaction on this pool.
        // Transient storage lives for the whole transaction, so splitting a trade into many
        // small swaps still counts as one move.
        if (!open && _tload(_slot(id, 2)) == 0) _tstore(_slot(id, 2), price);
        // The oracle can't change inside this transaction, so afterSwap reuses it instead of reading again.
        _tstore(_slot(id, 0), uint256(dev));
        _tstore(_slot(id, 1), oracle);
        uint24 fee = swapFee(dev, params.zeroForOne, open);
        return (IHooks.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, fee | LPFeeLibrary.OVERRIDE_FEE_FLAG);
    }

    /// @notice Fee for a swap, given the pool's deviation from the oracle before it.
    /// @dev zeroForOne sells currency0 and lowers its price, so it moves toward the oracle when the pool
    ///      prices currency0 too high (dev > 0). oneForZero does the opposite.
    function swapFee(int256 dev, bool zeroForOne, bool open) public view returns (uint24) {
        bool towardOracle = zeroForOne ? dev > 0 : dev < 0;
        // Closed market: only the base part is multiplied. Multiplying the whole fee would push it
        // up to the size of the gap itself, and then nobody arbitrages the pool back.
        uint256 fee = open ? baseFee : uint256(baseFee) * closedFeeMultiplierBps / 10_000;
        // |dev| bps -> hundredths of a bip is x100; times slope/10_000 -> |dev| * slope / 100
        if (towardOracle) fee += _abs(dev) * feeSlopeBps / 100;
        return fee > maxFee ? maxFee : uint24(fee);
    }

    /// @notice False while the market behind either token is closed (tokens without a schedule are 24/7).
    function marketOpen(PoolKey calldata key) public view returns (bool) {
        return sessions.isOpen(Currency.unwrap(key.currency0), block.timestamp)
            && sessions.isOpen(Currency.unwrap(key.currency1), block.timestamp);
    }

    /// @dev Outside the band, a swap must leave the pool closer to the oracle than it found it.
    function afterSwap(address, PoolKey calldata key, SwapParams calldata, BalanceDelta, bytes calldata)
        external
        view
        onlyPoolManager
        returns (bytes4, int128)
    {
        PoolId id = key.toId();
        int256 beforeDev = int256(_tload(_slot(id, 0)));
        uint160 price = _poolSqrt(id);
        int256 afterDev = deviationFromSqrt(price, uint160(_tload(_slot(id, 1))));
        uint256 a = _abs(afterDev);
        if (a > maxDeviationBps && a >= _abs(beforeDev)) revert DeviationTooHigh(beforeDev, afterDev);
        // Only set while the market is closed (and the market can't open mid-transaction).
        uint256 txStart = _tload(_slot(id, 2));
        if (txStart != 0) {
            uint256 move = _abs(deviationFromSqrt(price, uint160(txStart)));
            if (move > closedMaxMoveBps) revert TradeTooLargeWhileClosed(move);
        }
        return (IHooks.afterSwap.selector, 0);
    }

    /// @notice Signed distance of the pool price from the oracle price, in basis points.
    ///         Positive: the pool prices currency0 higher than the oracle does.
    function deviationBps(PoolKey calldata key) public view returns (int256) {
        PoolId id = key.toId();
        PoolConfig memory c = pools[id];
        return deviationFromSqrt(_poolSqrt(id), _oracleSqrt(key, c.decimals0, c.decimals1));
    }

    /// @notice (price - reference) / reference in bps, computed from two sqrtPriceX96 values.
    /// @dev Works directly on sqrt prices, so it keeps full precision across Uniswap's whole price
    ///      range (a 1e18 fixed-point price loses it for very cheap or very expensive pairs).
    ///      p/r - 1 = (sp - sr)(sp + sr) / sr^2. Computed at 1e4 x bps, then divided down.
    ///      Saturates at +-1e14 bps, far past any band, so extreme prices can't overflow.
    function deviationFromSqrt(uint160 sqrtPrice, uint160 sqrtRef) public pure returns (int256) {
        uint256 sp = sqrtPrice;
        uint256 sr = sqrtRef;
        uint256 diff = sp > sr ? sp - sr : sr - sp;
        uint256 r = FullMath.mulDiv(diff, 1e8, sr); // relative sqrt gap, 1e8 = 100%
        uint256 dev = r > 1e18 ? 1e14 : FullMath.mulDiv(r, sp + sr, sr) / 1e4;
        if (dev > 1e14) dev = 1e14;
        return sp >= sr ? int256(dev) : -int256(dev);
    }

    function _poolSqrt(PoolId id) private view returns (uint160 sqrtPriceX96) {
        (sqrtPriceX96,,,) = poolManager.getSlot0(id);
    }

    /// @dev Oracle price of currency0 in currency1 in raw token units, as sqrtPriceX96.
    ///      price = (p0 * 10^d1) / (p1 * 10^d0). sqrtPriceX96 = sqrt(price * 2^192); for prices below
    ///      2^64 that product fits in 256 bits directly, above it we root price * 2^96 and shift.
    function _oracleSqrt(PoolKey calldata key, uint8 d0, uint8 d1) private view returns (uint160) {
        uint256 num = _usd(key.currency0) * 10 ** d1;
        uint256 den = _usd(key.currency1) * 10 ** d0;
        uint256 root = num < den << 64
            ? FixedPointMathLib.sqrt(FullMath.mulDiv(num, 1 << 192, den))
            : FixedPointMathLib.sqrt(FullMath.mulDiv(num, 1 << 96, den)) << 48;
        return uint160(root);
    }

    function _usd(Currency c) private view returns (uint256 price) {
        address token = Currency.unwrap(c);
        OracleRegistry.Status s;
        (s, price,) = registry.tryPriceUsd(token);
        if (s != OracleRegistry.Status.Ok) revert OracleUnavailable(token, s);
    }

    function _decimals(Currency c) private view returns (uint8) {
        return c.isAddressZero() ? 18 : IERC20Decimals(Currency.unwrap(c)).decimals();
    }

    function _abs(int256 x) private pure returns (uint256) {
        return x >= 0 ? uint256(x) : uint256(-x);
    }

    function _slot(PoolId id, uint256 i) private pure returns (bytes32) {
        return keccak256(abi.encode(SWAP_SLOT, id, i));
    }

    function _tstore(bytes32 slot, uint256 v) private {
        assembly ("memory-safe") {
            tstore(slot, v)
        }
    }

    function _tload(bytes32 slot) private view returns (uint256 v) {
        assembly ("memory-safe") {
            v := tload(slot)
        }
    }

    // --- callbacks this hook has no permission for: the PoolManager never calls them ---

    function afterInitialize(address, PoolKey calldata, uint160, int24) external pure returns (bytes4) {
        revert HookNotImplemented();
    }

    function beforeAddLiquidity(address, PoolKey calldata, ModifyLiquidityParams calldata, bytes calldata)
        external
        pure
        returns (bytes4)
    {
        revert HookNotImplemented();
    }

    function afterAddLiquidity(
        address,
        PoolKey calldata,
        ModifyLiquidityParams calldata,
        BalanceDelta,
        BalanceDelta,
        bytes calldata
    ) external pure returns (bytes4, BalanceDelta) {
        revert HookNotImplemented();
    }

    function beforeRemoveLiquidity(address, PoolKey calldata, ModifyLiquidityParams calldata, bytes calldata)
        external
        pure
        returns (bytes4)
    {
        revert HookNotImplemented();
    }

    function afterRemoveLiquidity(
        address,
        PoolKey calldata,
        ModifyLiquidityParams calldata,
        BalanceDelta,
        BalanceDelta,
        bytes calldata
    ) external pure returns (bytes4, BalanceDelta) {
        revert HookNotImplemented();
    }

    function beforeDonate(address, PoolKey calldata, uint256, uint256, bytes calldata)
        external
        pure
        returns (bytes4)
    {
        revert HookNotImplemented();
    }

    function afterDonate(address, PoolKey calldata, uint256, uint256, bytes calldata)
        external
        pure
        returns (bytes4)
    {
        revert HookNotImplemented();
    }
}
