// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {Deployers} from "@uniswap/v4-core/test/utils/Deployers.sol";
import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId} from "v4-core/types/PoolId.sol";
import {StateLibrary} from "v4-core/libraries/StateLibrary.sol";
import {LPFeeLibrary} from "v4-core/libraries/LPFeeLibrary.sol";

/// Smoke test for the toolchain: a fresh PoolManager, a pool without a hook,
/// one swap. If this passes, solc, remappings and the v4 test utils line up.
contract SetupTest is Test, Deployers {
    using StateLibrary for *;

    function setUp() public {
        deployFreshManagerAndRouters();
        deployMintAndApprove2Currencies();
    }

    function test_poolInitializesAndSwaps() public {
        (PoolKey memory k, PoolId id) = initPoolAndAddLiquidity(
            currency0, currency1, IHooks(address(0)), 3000, SQRT_PRICE_1_1
        );
        (uint160 priceBefore,,,) = manager.getSlot0(id);
        assertEq(priceBefore, SQRT_PRICE_1_1);

        swap(k, true, -1e15, ZERO_BYTES);

        (uint160 priceAfter,,,) = manager.getSlot0(id);
        assertLt(priceAfter, priceBefore, "zeroForOne swap should push the price down");
    }

    function test_dynamicFeeFlagIsAvailable() public pure {
        // Guarded pools will be created with this fee flag so the hook can set the fee per swap.
        assertTrue(LPFeeLibrary.isDynamicFee(LPFeeLibrary.DYNAMIC_FEE_FLAG));
    }
}
