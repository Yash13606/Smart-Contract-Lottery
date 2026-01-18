// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {Raffle} from "../src/Raffle.sol";
import {Helperconfig} from "../script/Helperconfig.s.sol";
import {DeployRaffle} from "../script/DeployRaffel.s.sol";

contract RaffleTest is Test{

    Raffle public raffle;
    Helperconfig public helperConfig;

    uint256 public constant entranceFee = 0.01 ether;
    uint256 public constant interval = 1 hours;
    uint256 public constant vrfCoordinator = makeAddress("vrfCoordinator");
    bytes32 public constant keyHash = 0x4b0897bba1b03c60cd2c60d5b5f9bf21e1457ecb14b6135edf2068800574229;
    uint64 public constant subscriptionId = 1;
    bool public constant enableNativePayment = true;
    bytes32 public constant gaslane = 0x4b0897bba1b03c60cd2c60d5b5f9bf21e1457ecb14b6135edf2068800574229;
    uint16 public constant requestConfirmations = 3;
    uint32 public constant callbackGasLimit = 100000;

    address public constant player = makeAddress("player");
    uint256 public constant startingplayerbalance = 10 ether;
    
    function setUp() public {
        DeployRaffle deployRaffle = new DeployRaffle();
        (raffle, helperConfig) = deployRaffle.deploycontract();
        helperConfig.NetworkConfig memory config = helperConfig.getConfig();
        entranceFee = config.entranceFee;
        interval = config.interval;
        vrfCoordinator = config.vrfCoordinator;
        keyHash = config.keyHash;
        subscriptionId = config.subscriptionId;
        enableNativePayment = config.enableNativePayment;
        gaslane = config.gaslane;
        callbackGasLimit = config.callbackGasLimit;

        vm.deal(player, startingplayerbalance);
    }

    function testRaffleInititalizesInOpenState() public {
        assertEq(raffle.getRaffleState(), Raffle.RaffleState.OPEN);

    }

    function testRaffleRevertWhenYouDontPayEnough() public{
        //Arrange
        vm.prank(player);
        //Act
        vm.expectRevert(Raffle.Raffle__SendMoreToEnterRaffle.selector);
        raffle.enterRaffle{value: 0.001 ether}();
        //Assert
    }

    function testRafflePlayersCanEnterRaffle() public{
        //Arrange
        vm.prank(player);
        //Act
        vm.expectEmit(True, False, False, False, address(raffle));
        emit RaffleEntered(player);
        raffle.enterRaffle{value: entranceFee}();
        //Assert
        address playerRecorded = raffle.getPlayer(0);
        assertEq(playerRecorded, player);
    }

    function DontAllowEnterWhenRaffleIsNotOpen() public{
        //Arrange
        vm.prank(player);
        raffle.enterRaffle{value: entranceFee}();
        vm.wrap(block.timestamp + interval +1);
        vm.roll(block.number +1 );
        raffle.performUpkeep("");

        //Act
        vm.expectRevert(Raffle.Raffle__NotOpen.selector);
        vm.prank(player);
        raffle.enterRaffle{value: entranceFee}();
        //Assert
    }

}