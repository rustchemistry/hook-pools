// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Script, console2} from "forge-std/Script.sol";
import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {HookMiner} from "v4-periphery-test/shared/HookMiner.sol";
import {OracleGuardHook} from "../src/hooks/OracleGuardHook.sol";
import {OracleRegistry} from "../src/oracle/OracleRegistry.sol";
import {SessionRegistry} from "../src/sessions/SessionRegistry.sol";

/// forge script script/DeployOracleGuard.s.sol --rpc-url $RPC_URL --broadcast
/// Needs POOL_MANAGER, ORACLE_REGISTRY, SESSION_REGISTRY, MAX_DEVIATION_BPS, CLOSED_FEE_MULTIPLIER_BPS, CLOSED_MAX_MOVE_BPS, BASE_FEE, FEE_SLOPE_BPS and MAX_FEE in the environment.
/// Fees are in hundredths of a bip (500 = 0.05%), slope in bps (5000 = 0.5x). Not deployed anywhere yet.
contract DeployOracleGuard is Script {
    function run() external {
        IPoolManager manager = IPoolManager(vm.envAddress("POOL_MANAGER"));
        OracleRegistry registry = OracleRegistry(vm.envAddress("ORACLE_REGISTRY"));
        SessionRegistry sessions = SessionRegistry(vm.envAddress("SESSION_REGISTRY"));
        uint256 maxDev = vm.envUint("MAX_DEVIATION_BPS");
        uint24 baseFee = uint24(vm.envUint("BASE_FEE"));
        uint24 slope = uint24(vm.envUint("FEE_SLOPE_BPS"));
        uint24 maxFee = uint24(vm.envUint("MAX_FEE"));
        uint24 closedMult = uint24(vm.envUint("CLOSED_FEE_MULTIPLIER_BPS"));
        uint256 closedMove = vm.envUint("CLOSED_MAX_MOVE_BPS");
        uint160 flags = uint160(Hooks.BEFORE_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG | Hooks.AFTER_SWAP_FLAG);

        // In scripts, `new X{salt: s}` goes through the deterministic CREATE2 deployer.
        (address expected, bytes32 salt) =
            HookMiner.find(
            CREATE2_FACTORY, flags, type(OracleGuardHook).creationCode, abi.encode(manager, registry, sessions, maxDev, baseFee, slope, maxFee, closedMult, closedMove)
        );

        vm.broadcast();
        OracleGuardHook hook = new OracleGuardHook{salt: salt}(manager, registry, sessions, maxDev, baseFee, slope, maxFee, closedMult, closedMove);
        require(address(hook) == expected, "hook address mismatch");
        console2.log("OracleGuardHook", address(hook));
    }
}
