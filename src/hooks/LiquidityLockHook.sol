// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {BalanceDelta, BalanceDeltaLibrary} from "v4-core/types/BalanceDelta.sol";
import {ModifyLiquidityParams} from "v4-core/types/PoolOperation.sol";
import {BaseHook} from "../base/BaseHook.sol";
import {ILiquidityLockHook} from "../interfaces/ILiquidityLockHook.sol";

/// @title LiquidityLockHook
/// @notice Liquidity can't be removed for `lockPeriod` seconds after it was added. Stops
///         just-in-time liquidity. Collecting fees (a zero-size removal) is always allowed.
/// @dev Positions are keyed by the contract that calls the PoolManager plus range and salt. Behind a
///      shared router, users must use distinct salts, or one add restarts another's lock.
contract LiquidityLockHook is BaseHook, ILiquidityLockHook {
    using PoolIdLibrary for PoolKey;

    uint256 public immutable lockPeriod;

    mapping(PoolId => mapping(bytes32 => uint256)) private locks;

    constructor(IPoolManager m, uint256 _lockPeriod) BaseHook(m) {
        lockPeriod = _lockPeriod;
    }

    function getHookPermissions() public pure override returns (Hooks.Permissions memory p) {
        p.afterAddLiquidity = true;
        p.beforeRemoveLiquidity = true;
    }

    function unlockAt(PoolId id, address owner, int24 lower, int24 upper, bytes32 salt) public view returns (uint256) {
        return locks[id][_position(owner, lower, upper, salt)];
    }

    function _position(address owner, int24 lower, int24 upper, bytes32 salt) private pure returns (bytes32) {
        return keccak256(abi.encode(owner, lower, upper, salt));
    }

    function _afterAddLiquidity(
        address sender,
        PoolKey calldata key,
        ModifyLiquidityParams calldata p,
        BalanceDelta,
        BalanceDelta,
        bytes calldata
    ) internal override returns (bytes4, BalanceDelta) {
        // A zero-size add is a fee collection and must not restart the lock.
        if (p.liquidityDelta > 0) {
            bytes32 pos = _position(sender, p.tickLower, p.tickUpper, p.salt);
            uint256 until = block.timestamp + lockPeriod;
            locks[key.toId()][pos] = until;
            emit Locked(key.toId(), pos, until);
        }
        return (this.afterAddLiquidity.selector, BalanceDeltaLibrary.ZERO_DELTA);
    }

    function _beforeRemoveLiquidity(
        address sender,
        PoolKey calldata key,
        ModifyLiquidityParams calldata p,
        bytes calldata
    ) internal view override returns (bytes4) {
        if (p.liquidityDelta < 0) {
            uint256 until = unlockAt(key.toId(), sender, p.tickLower, p.tickUpper, p.salt);
            if (block.timestamp < until) revert PositionLocked(until);
        }
        return this.beforeRemoveLiquidity.selector;
    }
}
