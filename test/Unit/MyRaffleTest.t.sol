// SPDX-License-Identifier; MIT
pragma solidity 0.8.19;

import {Test, console} from "forge-std/Test.sol";
import {DeployMyRaffleDraw} from "../../script/DeployMyRaffleDraw.s.sol";
import {MyRaffleDraw} from "../../src/MyRaffleDraw.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {Vm} from "forge-std/Vm.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {CodeConstants} from "script/HelperConfig.s.sol";

contract MyRaffleTest is Test, CodeConstants {
    event WinnerPicked(address indexed Winner);
    event MyRaffleDrawEntered(address indexed player);
    uint256 entranceFee;
    uint256 interval;
    address vrfCoordinator;
    bytes32 gasLane;
    uint256 subscriptionId;
    uint32 callbackGasLimit;
    MyRaffleDraw raffle;
    HelperConfig helperConfig;

    address public PLAYER = makeAddr("player");
    uint256 public constant STARTING_USER_BALANCE = 10 ether;

    modifier skipFork() {
        if (block.chainid != 31337) {
            return;
        }
        _;
    }

    function setUp() public {
        DeployMyRaffleDraw deployer = new DeployMyRaffleDraw();
        (raffle, helperConfig) = deployer.deployContract();
        HelperConfig.NetworkConfig memory networkConfig = helperConfig.getConfig();
        entranceFee = networkConfig.entranceFee;
        interval = networkConfig.interval;
        vrfCoordinator = networkConfig.vrfCoordinator;
        gasLane = networkConfig.gasLane;
        subscriptionId = networkConfig.subscriptionId;
        callbackGasLimit = networkConfig.callbackGasLimit;

        vm.deal(PLAYER, STARTING_USER_BALANCE);
    }

    function testRaffleInitializesInOpenState() public view {
        assert(raffle.getRaffleState() == MyRaffleDraw.MyRaffleDrawState.OPEN);
    }

    /*////////////////////////////////
                    ENTER RAFFLE
    //////////////////////////////////*/
    function testRaffleRevertsWhenYouDontPayEnough() public {
        // Arrange
        vm.prank(PLAYER);
        // Act
        vm.expectRevert(MyRaffleDraw.MyRaffleDraw__NotEnoughEth.selector);
        // Assert
        raffle.enterMyRaffleDraw();
    }

    function testRaffleRecordsPlayerWhenTheyEnter() public {
        vm.prank(PLAYER);
        raffle.enterMyRaffleDraw{value: entranceFee}();
        address playerRecorded = raffle.getPlayer(0);
        assert(playerRecorded == PLAYER);
    }

    function testEmitsEventOnEntrance() public {
        // Assert
        vm.prank(PLAYER);
        // Act
        vm.expectEmit(true, false, false, false, address(raffle));
        emit MyRaffleDrawEntered(PLAYER);
        // Assert
        raffle.enterMyRaffleDraw{value: entranceFee}();
    }

    function testDontAllowPlayersToEnterRaffleWhileCalculating() public {
        // Arrange
        vm.prank(PLAYER);
        raffle.enterMyRaffleDraw{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        raffle.performUpkeep("");

        // Act
        vm.expectRevert(MyRaffleDraw.MyRaffleDraw__MyRaffleDrawNotOpen.selector);
        // Assert
        vm.prank(PLAYER);
        raffle.enterMyRaffleDraw{value: entranceFee}();
    }

    function testCheckUpKeepReturnsFalseIfItHasNoBalance() public {
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        (bool upkeepNeeded,) = raffle.checkUpkeep("");
        assert(!upkeepNeeded);
    }

    function testCheckUpKeepReturnsFalseIfRaffleNotOpen() public {
        vm.prank(PLAYER);
        raffle.enterMyRaffleDraw{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        raffle.performUpkeep("");

        (bool upkeepNeeded,) = raffle.checkUpkeep("");
        assert(!upkeepNeeded);
    }

    function testPerformUpkeepCanOnlyRunIfCheckUpkeepIsTrue() public {
        vm.prank(PLAYER);
        raffle.enterMyRaffleDraw{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        raffle.performUpkeep("");
    }

    function testPerformUpkeepRevertsIfCheckUpkeepIsFalse() public {
        // Arrange
        vm.prank(PLAYER);
        raffle.enterMyRaffleDraw{value: entranceFee}();
        vm.warp(block.timestamp + interval - 1);
        vm.roll(block.number + 1);
        // Act / Assert
        vm.expectRevert(
            abi.encodeWithSelector(MyRaffleDraw.MyRaffleDraw__UpKeepNeeded.selector, address(raffle).balance, 1, uint256(0))
        );
        raffle.performUpkeep("");
    }

    modifier raffleEntered() {
        vm.prank(PLAYER);
        raffle.enterMyRaffleDraw{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        _;
    }

    function testPerformUpKeepUpdatesRaffleStateAndEmitsRequestId() public raffleEntered {
        // Arrange

        // Act / Assert
        vm.recordLogs();
        raffle.performUpkeep("");
        Vm.Log[] memory entries = vm.getRecordedLogs();
        bytes32 requestId = entries[1].topics[1];
        MyRaffleDraw.MyRaffleDrawState raffleState = raffle.getRaffleState();
        assert(uint256(requestId) > 0);
        assert(raffleState == MyRaffleDraw.MyRaffleDrawState.CALCULATING);
    }

    function testFulfillrandomwordsCanOnlyBeCalledAfterPerformUpKeep(uint256 randomRequestId) public skipFork raffleEntered {
        vm.expectRevert(VRFCoordinatorV2_5Mock.InvalidRequest.selector);
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(randomRequestId, address(raffle));

        vm.expectRevert(VRFCoordinatorV2_5Mock.InvalidRequest.selector);
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(1, address(raffle));

        vm.expectRevert(VRFCoordinatorV2_5Mock.InvalidRequest.selector);
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(2, address(raffle));

        vm.expectRevert(VRFCoordinatorV2_5Mock.InvalidRequest.selector);
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(3, address(raffle));
    }

    function testFulfillrandomWordsPicksAWinnerResetsAndSendsMoney() public skipFork raffleEntered {
        uint256 additionalEntrants = 3; // 4 total
        uint256 startingIndex = 1;
        address expectedWinner = address(1);

        for (uint256 i = startingIndex; i < startingIndex + additionalEntrants; i++) {
            address newPlayer = address(uint160(i));
            hoax(newPlayer, 1 ether);
            raffle.enterMyRaffleDraw{value: entranceFee}();
        }
        uint256 startingTimeStamp = raffle.getLastTimeStamp();
        uint256 winnerStartingBalance = expectedWinner.balance;

        vm.recordLogs();
        raffle.performUpkeep("");
        Vm.Log[] memory entries = vm.getRecordedLogs();
        bytes32 requestId = entries[1].topics[1];
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(uint256(requestId), address(raffle));

        address recentWinner = raffle.getRecentWinner();
        uint256 winnerBalance = recentWinner.balance;
        MyRaffleDraw.MyRaffleDrawState raffleState = raffle.getRaffleState();
        uint256 endingTimeStamp = raffle.getLastTimeStamp();
        uint256 prize = entranceFee * (additionalEntrants + 1);

        assert(recentWinner == expectedWinner);
        assert(uint256(raffleState) == 0);
        assert(winnerBalance == winnerStartingBalance + prize);
        assert(endingTimeStamp > startingTimeStamp);
    }

    function testGetEntranceFeeReturnsConfiguredFee() public view {
        assertEq(raffle.getEntranceFee(), entranceFee);
    }

    function testFulfillRandomWordsRevertsIfTransferFails() public {
        address rejector = address(new RejectEther());
        vm.deal(rejector, STARTING_USER_BALANCE);
        vm.prank(rejector);
        raffle.enterMyRaffleDraw{value: entranceFee}();

        uint256[] memory randomWords = new uint256[](1);

        vm.prank(vrfCoordinator);
        vm.expectRevert(MyRaffleDraw.MyRaffleDraw__TransferFailed.selector);
        raffle.rawFulfillRandomWords(1, randomWords);
    }
}

contract RejectEther {}
