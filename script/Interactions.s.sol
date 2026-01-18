// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script, console} from "forge-std/Script.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {MockV3Aggregator} from "@chainlink/contracts/src/v0.8/tests/MockV3Aggregator.sol";
import {Raffle} from "../src/Raffle.sol";
import {HelperConfig} from "../script/HelperConfig.s.sol";
import {DeployRaffle} from "../script/DeployRaffel.s.sol";

contract Interactions is Script {

    function createSubscriptionUsingConfig() public {
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        createSubscription(vrfCoordinator);
        //create subscription
        
    }

    function createSubscription(address vrfCoordinator) public {
        console.log("Creating subscription...");
        vm.startBroadcast();

        uint256 subId = VRFCoordinatorV2_5Mock(vrfCoordinator).createSubscription();
        vm.stopBroadcast();
    }
    function run() public {
        DeployRaffle deployRaffle = new DeployRaffle();
        (Raffle raffle, HelperConfig helperConfig) = deployRaffle.deploycontract();
        helperConfig.NetworkConfig memory config = helperConfig.getConfig();
        uint256 entranceFee = config.entranceFee;
        uint256 interval = config.interval;
        address vrfCoordinator = config.vrfCoordinator;
        bytes32 keyHash = config.keyHash;
        uint64 subscriptionId = config.subscriptionId;
        bool enableNativePayment = config.enableNativePayment;
        gaslane = config.gaslane;
        callbackGasLimit = config.callbackGasLimit;

        vm.deal(player, startingplayerbalance);
    }
}