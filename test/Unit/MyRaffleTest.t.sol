// SPDX-License-Identifier; MIT
pragma solidity 0.8.19;

import {Test, console} from "forge-std/Test.sol";
import {DeployMyRaffleDraw} from "../../script/DeployMyRaffleDraw.s.sol";
import {MyRaffleDraw} from "../../src/MyRaffleDraw.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";

contract MyRaffleTest is Test {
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
}