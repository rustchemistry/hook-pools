// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {BalanceDelta} from "v4-core/types/BalanceDelta.sol";
import {Currency} from "v4-core/types/Currency.sol";
import {SwapParams} from "v4-core/types/PoolOperation.sol";
import {BaseHook} from "../base/BaseHook.sol";
import {IFeeCutHook} from "../interfaces/IFeeCutHook.sol";

/// @title FeeCutHook
/// @notice Takes a small cut of the unspecified side of each swap and sends it to a treasury.
/// @dev Exact input: the trader receives less. Exact output: the trader pays more.
contract FeeCutHook is BaseHook, IFeeCutHook {
    using PoolIdLibrary for PoolKey;

    error BadConfig();

    uint256 public constant MAX_FEE_BPS = 100; // 1%

    address public immutable treasury;
    uint256 public immutable feeBps;

    constructor(IPoolManager m, address _treasury, uint256 _feeBps) BaseHook(m) {
        if (_treasury == address(0) || _feeBps > MAX_FEE_BPS) revert BadConfig();
        treasury = _treasury;
        feeBps = _feeBps;
    }

    function getHookPermissions() public pure override returns (Hooks.Permissions memory p) {
        p.afterSwap = true;
        p.afterSwapReturnDelta = true;
    }

    function _afterSwap(address, PoolKey calldata key, SwapParams calldata params, BalanceDelta delta, bytes calldata)
        internal
        override
        returns (bytes4, int128)
    {
        bool specifiedIs0 = (params.amountSpecified < 0) == params.zeroForOne;
        Currency currency = specifiedIs0 ? key.currency1 : key.currency0;
        int256 amount = specifiedIs0 ? delta.amount1() : delta.amount0();
        if (amount < 0) amount = -amount;

        uint256 fee = (uint256(amount) * feeBps) / 10_000;
        if (fee != 0) {
            poolManager.take(currency, treasury, fee);
            emit FeeTaken(key.toId(), Currency.unwrap(currency), fee);
        }
        return (this.afterSwap.selector, int128(int256(fee)));
    }
}
