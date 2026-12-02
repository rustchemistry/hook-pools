// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test, console2} from "forge-std/Test.sol";
import {OracleRegistry, IAggregatorV3} from "../src/oracle/OracleRegistry.sol";
import {MockAggregator} from "./mocks/MockAggregator.sol";

contract OracleRegistryTest is Test {
    OracleRegistry reg;
    MockAggregator ethFeed;
    MockAggregator usdcFeed;
    address constant WETH = address(0xE7);
    address constant USDC = address(0x05DC);

    function setUp() public {
        vm.warp(1_800_000_000);
        reg = new OracleRegistry(address(this));
        ethFeed = new MockAggregator(8);
        usdcFeed = new MockAggregator(8);
        ethFeed.set(2_000e8, block.timestamp);
        usdcFeed.set(1e8, block.timestamp);
        reg.setFeed(WETH, ethFeed, 3_900);
        reg.setFeed(USDC, usdcFeed, 90_000);
    }

    function test_normalizesTo18Decimals() public view {
        assertEq(reg.priceUsd(WETH), 2_000e18);
    }

    function test_rate() public view {
        assertEq(reg.rate(WETH, USDC), 2_000e18);
    }

    function test_staleExactlyAtMaxAgeIsStillOk() public {
        vm.warp(block.timestamp + 3_900);
        assertEq(reg.priceUsd(WETH), 2_000e18);
    }

    function test_staleOneSecondLater() public {
        vm.warp(block.timestamp + 3_901);
        (OracleRegistry.Status s, uint256 p,) = reg.tryPriceUsd(WETH);
        assertEq(uint8(s), uint8(OracleRegistry.Status.Stale));
        assertEq(p, 0);
        vm.expectRevert(abi.encodeWithSelector(OracleRegistry.PriceUnusable.selector, WETH, OracleRegistry.Status.Stale));
        reg.priceUsd(WETH);
    }

    function test_rateFailsIfEitherLegIsStale() public {
        usdcFeed.set(1e8, block.timestamp - 90_001);
        vm.expectRevert();
        reg.rate(WETH, USDC);
    }

    function test_rejectsNonPositiveAnswer() public {
        ethFeed.set(0, block.timestamp);
        (OracleRegistry.Status s,,) = reg.tryPriceUsd(WETH);
        assertEq(uint8(s), uint8(OracleRegistry.Status.BadAnswer));
        ethFeed.set(-1, block.timestamp);
        (s,,) = reg.tryPriceUsd(WETH);
        assertEq(uint8(s), uint8(OracleRegistry.Status.BadAnswer));
    }

    function test_rejectsTimestampFromTheFuture() public {
        ethFeed.set(2_000e8, block.timestamp + 1);
        (OracleRegistry.Status s,,) = reg.tryPriceUsd(WETH);
        assertEq(uint8(s), uint8(OracleRegistry.Status.FromFuture));
    }

    function test_positiveAnswerRoundingToZeroIsRejected() public {
        MockAggregator f = new MockAggregator(24);
        f.set(1, block.timestamp); // 1e-24 USD -> 0 at 18 decimals
        reg.setFeed(address(0xF01), f, 60);
        (OracleRegistry.Status s, uint256 p,) = reg.tryPriceUsd(address(0xF01));
        assertEq(uint8(s), uint8(OracleRegistry.Status.BadAnswer));
        assertEq(p, 0);
    }

    function test_unknownToken() public view {
        (OracleRegistry.Status s,,) = reg.tryPriceUsd(address(0xdead));
        assertEq(uint8(s), uint8(OracleRegistry.Status.NotSet));
    }

    function test_onlyOwnerSetsFeeds() public {
        vm.prank(address(0xBAD));
        vm.expectRevert("UNAUTHORIZED");
        reg.setFeed(WETH, ethFeed, 1);
    }

    function test_maxAgeCannotBeZero() public {
        vm.expectRevert(OracleRegistry.InvalidMaxAge.selector);
        reg.setFeed(WETH, ethFeed, 0);
    }

    function testFuzz_decimalsNormalization(uint8 dec, uint64 raw) public {
        dec = uint8(bound(dec, 0, 24));
        vm.assume(raw > 0);
        MockAggregator f = new MockAggregator(dec);
        f.set(int256(uint256(raw)), block.timestamp);
        reg.setFeed(address(0xF00), f, 60);
        uint256 expected = dec <= 18 ? uint256(raw) * 10 ** (18 - dec) : uint256(raw) / 10 ** (dec - 18);
        (OracleRegistry.Status s, uint256 p,) = reg.tryPriceUsd(address(0xF00));
        if (expected == 0) {
            // positive answer that rounds to zero must never be reported as a usable price
            assertEq(uint8(s), uint8(OracleRegistry.Status.BadAnswer));
            assertEq(p, 0);
        } else {
            assertEq(uint8(s), uint8(OracleRegistry.Status.Ok));
            assertEq(p, expected);
        }
    }
}

/// Reads the real Chainlink ETH/USD feed on a mainnet fork. Runs only with ETH_RPC_URL set.
contract OracleRegistryForkTest is Test {
    address constant CHAINLINK_ETH_USD = 0x5f4eC3Df9cbd43714FE2740f5E3616155c5b8419;

    function test_fork_realEthUsdFeed() public {
        string memory rpc = vm.envOr("ETH_RPC_URL", string(""));
        if (bytes(rpc).length == 0) {
            vm.skip(true);
        }
        vm.createSelectFork(rpc);
        OracleRegistry reg = new OracleRegistry(address(this));
        reg.setFeed(address(0xE7), IAggregatorV3(CHAINLINK_ETH_USD), 3_900);
        (OracleRegistry.Status s, uint256 p, uint256 updatedAt) = reg.tryPriceUsd(address(0xE7));
        console2.log("ETH/USD (1e18):", p);
        console2.log("age (s):", block.timestamp - updatedAt);
        assertEq(uint8(s), uint8(OracleRegistry.Status.Ok));
        assertGt(p, 0);
    }
}
