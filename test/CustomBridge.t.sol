// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {BridgeToken} from "../src/BridgeToken.sol";
import {Bridge} from "../src/Bridge.sol";

contract CustomBridgeTest is Test {
    BridgeToken l1Token;
    Bridge l1Bridge;

    BridgeToken l2Token;
    Bridge l2Bridge;

    address alice = makeAddr("alice");
    address relayer = makeAddr("relayer");

    function setUp() public {
        l1Token = new BridgeToken(10_000 ether);
        l1Bridge = new Bridge(address(l1Token), relayer);
        l1Token.setBridge(address(l1Bridge));
        l1Token.transfer(alice, 1_000 ether);

        l2Token = new BridgeToken(0);
        l2Bridge = new Bridge(address(l2Token), relayer);
        l2Token.setBridge(address(l2Bridge));
    }

    function testBurnTokensOnL1() public {
        uint256 supplyBefore = l1Token.totalSupply();

        vm.startPrank(alice);
        l1Token.approve(address(l1Bridge), 250 ether);
        l1Bridge.burnTokens(250 ether);
        vm.stopPrank();

        assertEq(l1Token.balanceOf(alice), 750 ether);
        assertEq(l1Token.totalSupply(), supplyBefore - 250 ether);
        assertEq(l1Token.balanceOf(address(l1Bridge)), 0);
    }

    function testBurnL1MintL2() public {
        vm.startPrank(alice);
        l1Token.approve(address(l1Bridge), 100 ether);
        uint256 transferId = l1Bridge.burnTokens(100 ether);
        vm.stopPrank();

        assertEq(transferId, 1);
        assertEq(l2Token.balanceOf(alice), 0);

        vm.prank(relayer);
        l2Bridge.mintTokens(alice, 100 ether, transferId);

        assertEq(l2Token.balanceOf(alice), 100 ether);
        assertEq(l2Token.totalSupply(), 100 ether);
        assertTrue(l2Bridge.processedTransfers(transferId));
    }

    function testSameTransferIdTwiceReverts() public {
        vm.startPrank(alice);
        l1Token.approve(address(l1Bridge), 50 ether);
        uint256 transferId = l1Bridge.burnTokens(50 ether);
        vm.stopPrank();

        vm.prank(relayer);
        l2Bridge.mintTokens(alice, 50 ether, transferId);

        vm.prank(relayer);
        vm.expectRevert("transfer already processed");
        l2Bridge.mintTokens(alice, 50 ether, transferId);

        assertEq(l2Token.balanceOf(alice), 50 ether);
    }

    function testNonRelayerCannotMint() public {
        vm.prank(alice);
        vm.expectRevert("only relayer");
        l2Bridge.mintTokens(alice, 100 ether, 1);
    }

    function testTransferIdsIncrease() public {
        vm.startPrank(alice);
        l1Token.approve(address(l1Bridge), 30 ether);
        uint256 first = l1Bridge.burnTokens(10 ether);
        uint256 second = l1Bridge.burnTokens(20 ether);
        vm.stopPrank();

        assertEq(first, 1);
        assertEq(second, 2);
    }
}
