// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {PersonalVault} from "../src/PersonalVault.sol";

/// @notice Deploys PersonalVault with an unlock time UNLOCK_MINUTES from now,
///         optionally funded with an initial deposit.
///
/// Usage (Sepolia):
///   forge script script/DeployPersonalVault.s.sol:DeployPersonalVault \
///     --rpc-url $SEPOLIA_RPC_URL \
///     --private-key $PRIVATE_KEY \
///     --broadcast \
///     --verify \
///     --etherscan-api-key $ETHERSCAN_API_KEY
contract DeployPersonalVault is Script {
    function run() external returns (PersonalVault vault) {
        uint256 unlockMinutes = vm.envOr("UNLOCK_MINUTES", uint256(5));
        uint256 initialDeposit = vm.envOr("INITIAL_DEPOSIT_WEI", uint256(0));
        uint256 unlockTime = block.timestamp + (unlockMinutes * 1 minutes);

        vm.startBroadcast();
        vault = new PersonalVault{value: initialDeposit}(unlockTime);
        vm.stopBroadcast();

        console.log("PersonalVault deployed at:", address(vault));
        console.log("Owner:", vault.owner());
        console.log("Unlock time:", vault.unlockTime());
    }
}
