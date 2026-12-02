// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PoolKey} from "v4-core/types/PoolKey.sol";
import {Currency} from "v4-core/types/Currency.sol";
import {TickMath} from "v4-core/libraries/TickMath.sol";
import {LiquidityAmounts} from "v4-periphery/libraries/LiquidityAmounts.sol";
import {Actions} from "v4-periphery/libraries/Actions.sol";

interface IPermit2Approve {
    function approve(address token, address spender, uint160 amount, uint48 expiration) external;
}

interface IPositionManagerMin {
    function modifyLiquidities(bytes calldata unlockData, uint256 deadline) external payable;
    function nextTokenId() external view returns (uint256);
}

interface IERC20Approve {
    function approve(address spender, uint256 amount) external returns (bool);
}

/// @notice Shared by the create-pool script and the mainnet fork test, so the test runs the same code.
library PoolSetup {
    address internal constant PERMIT2 = 0x000000000022D473030F116dDEE9F6B43aC78BA3;

    /// PositionManager pulls tokens through Permit2: token -> Permit2 approval, then Permit2 -> PositionManager.
    function approveForPositionManager(Currency token, address positionManager) internal {
        IERC20Approve(Currency.unwrap(token)).approve(PERMIT2, type(uint256).max);
        IPermit2Approve(PERMIT2).approve(Currency.unwrap(token), positionManager, type(uint160).max, type(uint48).max);
    }

    /// @notice Mints a position from `rangeTicks` below to `rangeTicks` above the current price,
    ///         using at most amount0 / amount1.
    function mintAround(
        IPositionManagerMin posm,
        PoolKey memory key,
        uint160 sqrtPriceX96,
        int24 rangeTicks,
        uint256 amount0,
        uint256 amount1,
        address owner
    ) internal returns (uint256 tokenId, uint128 liquidity, int24 lower, int24 upper) {
        int24 tick = TickMath.getTickAtSqrtPrice(sqrtPriceX96);
        int24 s = key.tickSpacing;
        lower = _floor(tick - rangeTicks, s);
        upper = _floor(tick + rangeTicks, s) + s;
        liquidity = LiquidityAmounts.getLiquidityForAmounts(
            sqrtPriceX96, TickMath.getSqrtPriceAtTick(lower), TickMath.getSqrtPriceAtTick(upper), amount0, amount1
        );
        // The PositionManager rounds the amounts it takes up; leave a hair of room under the maximums.
        liquidity -= liquidity / 1e6;

        bytes memory actions = abi.encodePacked(uint8(Actions.MINT_POSITION), uint8(Actions.SETTLE_PAIR));
        bytes[] memory params = new bytes[](2);
        params[0] = abi.encode(key, lower, upper, uint256(liquidity), uint128(amount0), uint128(amount1), owner, bytes(""));
        params[1] = abi.encode(key.currency0, key.currency1);
        tokenId = posm.nextTokenId();
        posm.modifyLiquidities(abi.encode(actions, params), block.timestamp + 300);
    }

    function _floor(int24 tick, int24 spacing) private pure returns (int24) {
        int24 q = tick / spacing;
        if (tick < 0 && tick % spacing != 0) q--;
        return q * spacing;
    }
}
