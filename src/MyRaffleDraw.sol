// Layout of Contract
// Version
// Imports
// Errors
// Interface, liraries, contracts
// Type declarations
// State variables
// Evants
// Modifiers
// Functions

// Layout of Contracts
// Constructor
// Receive functions (if exists)
// Fallback function (if exists)
// External
// Public
// Internal
// Private
// View and Pure function

// SPDX-License-Identifier; MIT
pragma solidity 0.8.19;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol"; 


/**
 * @title MyRaffleDraw contract
 * @author AkinOnChain
 * @notice This contract is for creating my own Raffle draw
 * @dev Implements Chainlink VRFv2.5
 */
contract MyRaffleDraw is VRFConsumerBaseV2Plus {
    /* Errors */
    error MyRaffleDraw__NotEnoughEth();
    error MyRaffleDraw__TransferFailed();
    error MyRaffleDraw__MyRaffleDrawNotOpen();
    error MyRaffleDraw__UpKeepNeeded(uint256 balance, uint256 playersLength, uint256 rafflestate);

    /* Type Declaration */
    enum MyRaffleDrawState {
        OPEN,
        CALCULATING
    }

    /* State Variables */
    uint16 private constant REQUEST_CONFIRMATIONS = 3;
    uint32 private constant NUM_WORDS = 1;
    uint256 private immutable i_entranceFee;
    uint256 private immutable i_interval;
    bytes32 private immutable i_keyHash;
    uint256 private immutable i_subscriptionId;
    uint32 private immutable i_callbackGasLimit;
    address payable[] private s_players;
    uint256 private s_lastTimeStamp;
    address private s_recentWinner;
    MyRaffleDrawState private s_myraffledrawState; // start as open

    bool s_calculatingWinner = false;

    /* Events */
    event MyRaffleDrawEntered(address indexed player);
    event WinnerPicked(address indexed Winner);
    event RequestMyRaffleWinner(uint256 indexed requestId);

    constructor(
        uint256 entranceFee,
        uint256 interval,
        address vrfCoordinator,
        bytes32 gasLane,
        uint256 subscriptionId,
        uint32 callbackGasLimit
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        i_entranceFee = entranceFee;
        i_interval = interval;
        s_lastTimeStamp = block.timestamp;
        i_keyHash = gasLane;
        i_subscriptionId = subscriptionId;
        i_callbackGasLimit = callbackGasLimit;

        s_myraffledrawState = MyRaffleDrawState.OPEN;
    }

    function enterMyRaffleDraw() external payable {
        // require(msg.value >= i_entranceFee, "Not enough ETH to enter MyRaffleDraw");
        if (msg.value < i_entranceFee) {
            revert MyRaffleDraw__NotEnoughEth();
        }
        if (s_myraffledrawState != MyRaffleDrawState.OPEN) {
            revert MyRaffleDraw__MyRaffleDrawNotOpen();
        }
        s_players.push(payable(msg.sender));
        emit MyRaffleDrawEntered(msg.sender);
    }

    /**
     * @dev this is the function that chainlink nodes will call to see
     **
     * if the lottery is ready to have a winner picked
     * 1. the time interval has passed raffle runs
     * 2. the lottery is open
     * 3. the contract has ETH
     * 4. implicitly, subscription has LINK
     * @param - ignored
     * @return upKeepNeeded - true if its time to restart the lottery
     * @return - ignored
     */
    function checkUpkeep(
        bytes memory /* checkData */
    )
        public
        view
        returns (
            bool upKeepNeeded,
            bytes memory /* performData */
        )
    {
        bool timeHasPassed = ((block.timestamp - s_lastTimeStamp) >= i_interval);
        bool isOpen = s_myraffledrawState == MyRaffleDrawState.OPEN;
        bool hasBalance = address(this).balance > 0;
        bool hasPlayers = s_players.length > 0;
        upKeepNeeded = timeHasPassed && isOpen && hasBalance && hasPlayers;
        return (upKeepNeeded, "");
    }

    function performUpkeep(
        bytes calldata /* performData */
    )
        external
    {
        (bool upKeepNeeded,) = checkUpkeep("");
        if (!upKeepNeeded) {
            revert MyRaffleDraw__UpKeepNeeded(address(this).balance, s_players.length, uint256(s_myraffledrawState));
        }
        s_myraffledrawState = MyRaffleDrawState.CALCULATING;
        VRFV2PlusClient.RandomWordsRequest memory request = VRFV2PlusClient.RandomWordsRequest({
            keyHash: i_keyHash,
            subId: i_subscriptionId,
            requestConfirmations: REQUEST_CONFIRMATIONS,
            callbackGasLimit: i_callbackGasLimit,
            numWords: NUM_WORDS,
            extraArgs: VRFV2PlusClient._argsToBytes(VRFV2PlusClient.ExtraArgsV1({nativePayment: false}))
        });
        uint256 requestId = s_vrfCoordinator.requestRandomWords(request);
        emit RequestMyRaffleWinner(requestId);
    }

    function fulfillRandomWords(
        uint256,
        /* requestId */
        uint256[] calldata randomWords
    )
        internal
        override
    {
        // s_player = 10
        // rnb = 12
        uint256 indexOfWinner = randomWords[0] % s_players.length;
        address payable recentWinner = s_players[indexOfWinner];
        s_recentWinner = recentWinner;

        s_myraffledrawState = MyRaffleDrawState.OPEN;
        s_players = new address payable[](0);
        s_lastTimeStamp = block.timestamp;

        emit WinnerPicked(s_recentWinner);
        (bool success,) = recentWinner.call{value: address(this).balance}("");
        if (!success) {
            revert MyRaffleDraw__TransferFailed();
        }
    }

    /**
     * Getter Functions
     */
    function getEntranceFee() external view returns (uint256) {
        return i_entranceFee;
    }

    function getRaffleState() external view returns (MyRaffleDrawState) {
        return s_myraffledrawState;
    }

    function getPlayer(uint256 index) external view returns (address) {
        return s_players[index];
    }

    function getRecentWinner() external view returns (address) {
        return s_recentWinner;
    }

    function getLastTimeStamp() external view returns (uint256) {
        return s_lastTimeStamp;
    }
}
