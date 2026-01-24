// Layout of Contract:
// version
// imports
// errors
// interfaces, libraries, contracts
// Type declarations
// State variables
// Events
// Modifiers
// Functions

// Layout of Functions:
// constructor
// receive function (if exists)
// fallback function (if exists)
// external
// public
// internal
// private
// view & pure functions

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {
    VRFConsumerBaseV2Plus
} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {
    VRFV2PlusClient
} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

/**
 * @title
 * @author
 * @notice
 * @dev
 *
 */
contract Raffle is VRFConsumerBaseV2Plus {
    //errors
    error SendMoreToEnterRaffle();
    error Raffle__TransferFailed();
    error Raffle__NotOpen();
    error Raffle__UpkeepNotNeeded(
        uint256 balance,
        uint256 interval,
        uint256 lastTimeStamp,
        uint256 blockTimeStamp,
        uint256 playersLength
    );

    /*type declarations*/
    enum RaffleState {
        OPEN, //0
        CALCULATING, //1
        CLOSED //2
    }

    /*state variables*/
    uint256 private immutable i_entranceFee;
    uint256 private immutable i_interval;
    address payable[] private sPlayers;
    uint256 private sLastTimeStamp;

    uint16 private immutable i_requestConfirmations;
    uint32 private immutable i_callbackGasLimit;
    bytes32 private immutable i_keyHash;
    uint256 private immutable i_subscriptionId;
    bool private immutable i_enableNativePayment;
    bytes32 private immutable i_gaslane;
    address private sRecentWinner;

    bool private sCalculatingWinner = false;
    RaffleState private sRaffleState;

    //events
    event RaffleEntered(address indexed player);
    event WinnerPicked(address indexed player);
    event RequestedRaffleWinner(uint256 indexed requestId);

    constructor(
        uint256 entranceFee,
        uint256 interval,
        address vrfCoordinator,
        bytes32 keyHash,
        uint256 subscriptionId,
        bool enableNativePayment,
        bytes32 gaslane,
        uint16 requestConfirmations,
        uint32 callbackGasLimit
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        i_entranceFee = entranceFee;
        i_interval = interval;
        sLastTimeStamp = block.timestamp;
        i_keyHash = keyHash;
        i_subscriptionId = subscriptionId;
        i_enableNativePayment = enableNativePayment;
        i_gaslane = gaslane;
        i_requestConfirmations = requestConfirmations;
        i_callbackGasLimit = callbackGasLimit;

        sRaffleState = RaffleState.OPEN;
    }
    function enterRaffle() external payable {
        //require(msg.value >= i_entranceFee, "Not enough ETH to enter raffle");
        //require(msg.value >= i_entranceFee, SendMoreToEnterRaffle());

        if (msg.value < i_entranceFee) {
            revert SendMoreToEnterRaffle();
        }
        if (sRaffleState != RaffleState.OPEN) {
            revert Raffle__NotOpen();
        }

        sPlayers.push(payable(msg.sender));
        //1 make the migration easier
        // 2 makes front end indexing easier
        emit RaffleEntered(msg.sender);
    }

    function checkUpkeep(
        bytes memory
    ) public view returns (bool upkeepNeeded, bytes memory) {
        bool timehaspasses = (block.timestamp - sLastTimeStamp) >= i_interval;
        bool isOpen = sRaffleState == RaffleState.OPEN;
        bool hasplayers = sPlayers.length > 0;
        bool hasbalance = address(this).balance > 0;

        upkeepNeeded = timehaspasses && isOpen && hasplayers && hasbalance;
        return (upkeepNeeded, "");
    }

    //get a random number
    //use random number to pick a player
    //automatically called
    function performUpkeep() external {
        // check to see if enough time has passed

        (bool upkeepNeeded, ) = checkUpkeep("");
        if (!upkeepNeeded) {
            revert Raffle__UpkeepNotNeeded(
                address(this).balance,
                i_interval,
                sLastTimeStamp,
                block.timestamp,
                sPlayers.length
            );
        }

        sRaffleState = RaffleState.CALCULATING;

        VRFV2PlusClient.RandomWordsRequest memory request = VRFV2PlusClient
            .RandomWordsRequest({
                keyHash: i_keyHash,
                subId: i_subscriptionId,
                requestConfirmations: i_requestConfirmations,
                callbackGasLimit: i_callbackGasLimit,
                numWords: 1,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({
                        nativePayment: i_enableNativePayment
                    })
                )
            });
        uint256 requestId = s_vrfCoordinator.requestRandomWords(request);
        emit RequestedRaffleWinner(requestId);
    }

    //CEI  CHECKS, INTERACTIONS PATTEN
    function fulfillRandomWords(
        uint256 /* requestId */,
        uint256[] calldata randomWords
    ) internal override {
        //check if the request id is valid

        uint256 indexofwinner = randomWords[0] % sPlayers.length;
        address payable recentWinner = sPlayers[indexofwinner];
        sRecentWinner = recentWinner;
        sRaffleState = RaffleState.OPEN;
        sPlayers = new address payable[](0);
        sLastTimeStamp = block.timestamp;
        emit WinnerPicked(recentWinner);

        //Interaction External contract interactions
        (bool success, ) = recentWinner.call{value: address(this).balance}("");
        if (!success) {
            revert();
        }
    }

    /**
     * Getter function
     */

    //getter function
    function getEntranceFee() external view returns (uint256) {
        return i_entranceFee;
    }

    function getRaffleState() external view returns (RaffleState) {
        return sRaffleState;
    }

    function getPlayer(uint256 indexofplayer) external view returns (address) {
        return sPlayers[indexofplayer];
    }

    function getLastTimestamp() external view returns (uint256) {
        return sLastTimeStamp;
    }

    function getRecentWinner() external view returns (address) {
        return sRecentWinner;
    }
}
