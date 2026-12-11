// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {BridgeToken} from "../src/BridgeToken.sol";
import {Bridge} from "../src/Bridge.sol";

contract DeployBridge is Script {
    function run() external {
        address relayer = vm.envOr("RELAYER", msg.sender);
        uint256 initialSupply = vm.envOr("INITIAL_SUPPLY", uint256(0));

        vm.startBroadcast();

        BridgeToken token = new BridgeToken(initialSupply * 1 ether);
        Bridge bridge = new Bridge(address(token), relayer);
        token.setBridge(address(bridge));

        vm.stopBroadcast();

        console.log("BridgeToken:", address(token));
        console.log("Bridge:", address(bridge));
        console.log("Relayer:", relayer);
    }
}
