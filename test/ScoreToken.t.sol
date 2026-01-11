// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {ScoreToken} from "../src/ScoreToken.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title ScoreTokenTest
 * @notice Comprehensive test suite for ScoreToken
 * @dev Tests all core functionality, access controls, and invariants
 */
contract ScoreTokenTest is Test {
    ScoreToken public token;
    
    // Test actors
    address public admin;
    address public x402Executor;
    address public contributor1;
    address public contributor2;
    address public unauthorized;

    // Events to test
    event ScoreMinted(address indexed contributor, uint256 amount, address indexed issuer);
    event ScoreBurned(address indexed account, uint256 amount);

    function setUp() public {
        // Create test addresses
        admin = makeAddr("admin");
        x402Executor = makeAddr("x402Executor");
        contributor1 = makeAddr("contributor1");
        contributor2 = makeAddr("contributor2");
        unauthorized = makeAddr("unauthorized");

        // Deploy contract as admin
        vm.startPrank(admin);
        token = new ScoreToken();

        // Grant X402_EXECUTOR_ROLE to x402Executor
        token.grantRole(token.X402_EXECUTOR_ROLE(), x402Executor);
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                            DEPLOYMENT TESTS
    //////////////////////////////////////////////////////////////*/

    function test_InitialState() public view {
        assertEq(token.name(), "ScoreToken");
        assertEq(token.symbol(), "SCR");
        assertEq(token.decimals(), 18);
        assertEq(token.totalSupply(), 0);
    }

    function test_AdminRoleGrantedToDeployer() public view {
        assertTrue(token.hasRole(token.DEFAULT_ADMIN_ROLE(), admin));
    }

    function test_X402ExecutorRoleGranted() public view {
        assertTrue(token.hasRole(token.X402_EXECUTOR_ROLE(), x402Executor));
    }

    /*//////////////////////////////////////////////////////////////
                            MINTING TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Mint_Success() public {
        uint256 amount = 100 ether; // 100 score points
        
        vm.prank(x402Executor);
        token.mint(contributor1, amount);

        assertEq(token.balanceOf(contributor1), amount);
        assertEq(token.totalSupply(), amount);
    }

    function test_Mint_EmitsEvent() public {
        uint256 amount = 50 ether;
        
        vm.expectEmit(true, true, false, true);
        emit ScoreMinted(contributor1, amount, x402Executor);
        
        vm.prank(x402Executor);
        token.mint(contributor1, amount);
    }

    function test_Mint_MultipleMints() public {
        vm.startPrank(x402Executor);
        
        token.mint(contributor1, 100 ether);
        token.mint(contributor2, 200 ether);
        token.mint(contributor1, 50 ether); // Additional mint to same address
        
        vm.stopPrank();

        assertEq(token.balanceOf(contributor1), 150 ether);
        assertEq(token.balanceOf(contributor2), 200 ether);
        assertEq(token.totalSupply(), 350 ether);
    }

    function test_RevertWhen_MintByUnauthorized() public {
        vm.prank(unauthorized);
        vm.expectRevert();
        token.mint(contributor1, 100 ether);
    }

    function test_RevertWhen_MintByAdmin() public {
        // Admin role cannot mint, only X402_EXECUTOR_ROLE can
        vm.prank(admin);
        vm.expectRevert();
        token.mint(contributor1, 100 ether);
    }

    function testFuzz_Mint_RandomAmounts(uint96 amount) public {
        // Bound to reasonable values to avoid overflow
        vm.assume(amount > 0);
        
        vm.prank(x402Executor);
        token.mint(contributor1, amount);

        assertEq(token.balanceOf(contributor1), amount);
    }

    /*//////////////////////////////////////////////////////////////
                            BURN TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Burn_Success() public {
        // Setup: mint tokens first
        vm.prank(x402Executor);
        token.mint(contributor1, 100 ether);

        // Burn tokens
        vm.prank(admin);
        token.burn(contributor1, 50 ether);

        assertEq(token.balanceOf(contributor1), 50 ether);
        assertEq(token.totalSupply(), 50 ether);
    }

    function test_Burn_EmitsEvent() public {
        vm.prank(x402Executor);
        token.mint(contributor1, 100 ether);

        vm.expectEmit(true, false, false, true);
        emit ScoreBurned(contributor1, 50 ether);
        
        vm.prank(admin);
        token.burn(contributor1, 50 ether);
    }

    function test_RevertWhen_BurnByUnauthorized() public {
        vm.prank(x402Executor);
        token.mint(contributor1, 100 ether);

        vm.prank(unauthorized);
        vm.expectRevert();
        token.burn(contributor1, 50 ether);
    }

    function test_RevertWhen_BurnByX402Executor() public {
        vm.prank(x402Executor);
        token.mint(contributor1, 100 ether);

        // X402 executor cannot burn, only admin can
        vm.prank(x402Executor);
        vm.expectRevert();
        token.burn(contributor1, 50 ether);
    }

    function test_RevertWhen_BurnInsufficientBalance() public {
        vm.prank(x402Executor);
        token.mint(contributor1, 100 ether);

        vm.prank(admin);
        vm.expectRevert();
        token.burn(contributor1, 200 ether);
    }

    /*//////////////////////////////////////////////////////////////
                        TRANSFER DISABLED TESTS
    //////////////////////////////////////////////////////////////*/

    function test_RevertWhen_Transfer() public {
        // Setup: mint tokens to contributor1
        vm.prank(x402Executor);
        token.mint(contributor1, 100 ether);

        // Attempt transfer - should always revert
        vm.prank(contributor1);
        vm.expectRevert(ScoreToken.TransfersDisabled.selector);
        token.transfer(contributor2, 50 ether);

        // Verify balances unchanged
        assertEq(token.balanceOf(contributor1), 100 ether);
        assertEq(token.balanceOf(contributor2), 0);
    }

    function test_RevertWhen_TransferFrom() public {
        // Setup: mint tokens
        vm.prank(x402Executor);
        token.mint(contributor1, 100 ether);

        // Approve (this is allowed, but transferFrom still fails)
        vm.prank(contributor1);
        token.approve(contributor2, 50 ether);

        // Attempt transferFrom - should always revert
        vm.prank(contributor2);
        vm.expectRevert(ScoreToken.TransfersDisabled.selector);
        token.transferFrom(contributor1, contributor2, 50 ether);

        // Verify balances unchanged
        assertEq(token.balanceOf(contributor1), 100 ether);
        assertEq(token.balanceOf(contributor2), 0);
    }

    function test_RevertWhen_TransferZeroAmount() public {
        // Even zero-value transfers should revert
        vm.prank(x402Executor);
        token.mint(contributor1, 100 ether);

        vm.prank(contributor1);
        vm.expectRevert(ScoreToken.TransfersDisabled.selector);
        token.transfer(contributor2, 0);
    }

    function testFuzz_RevertWhen_Transfer_AnyAmount(uint96 amount) public {
        vm.assume(amount > 0 && amount <= type(uint96).max);
        
        // Mint tokens
        vm.prank(x402Executor);
        token.mint(contributor1, type(uint96).max);

        // Any transfer should revert
        vm.prank(contributor1);
        vm.expectRevert(ScoreToken.TransfersDisabled.selector);
        token.transfer(contributor2, amount);
    }

    /*//////////////////////////////////////////////////////////////
                        CORE INVARIANT TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Invariant_NoTransfersBetweenNonZeroAddresses() public {
        // Mint to contributor1
        vm.prank(x402Executor);
        token.mint(contributor1, 100 ether);

        uint256 balanceBefore1 = token.balanceOf(contributor1);
        uint256 balanceBefore2 = token.balanceOf(contributor2);

        // Attempt all possible transfer methods
        vm.startPrank(contributor1);
        
        // Direct transfer
        vm.expectRevert(ScoreToken.TransfersDisabled.selector);
        token.transfer(contributor2, 10 ether);

        // Approve and transferFrom
        token.approve(contributor2, 10 ether);
        vm.stopPrank();

        vm.prank(contributor2);
        vm.expectRevert(ScoreToken.TransfersDisabled.selector);
        token.transferFrom(contributor1, contributor2, 10 ether);

        // Verify balances completely unchanged
        assertEq(token.balanceOf(contributor1), balanceBefore1);
        assertEq(token.balanceOf(contributor2), balanceBefore2);
    }

    /*//////////////////////////////////////////////////////////////
                        ACCESS CONTROL TESTS
    //////////////////////////////////////////////////////////////*/

    // Note: Role management is handled by OpenZeppelin's AccessControl
    // Admin role is verified in test_AdminRoleGrantedToDeployer()
    // X402 executor role is verified in test_X402ExecutorRoleGranted()

    /*//////////////////////////////////////////////////////////////
                        EDGE CASE TESTS
    //////////////////////////////////////////////////////////////*/

    function test_ApproveStillWorks() public {
        // Approve should work even though transferFrom will fail
        vm.prank(x402Executor);
        token.mint(contributor1, 100 ether);

        vm.prank(contributor1);
        bool success = token.approve(contributor2, 50 ether);

        assertTrue(success);
        assertEq(token.allowance(contributor1, contributor2), 50 ether);
    }

    function test_ApproveUselessSinceTransferFromFails() public {
        vm.prank(x402Executor);
        token.mint(contributor1, 100 ether);

        // Approve works
        vm.prank(contributor1);
        token.approve(contributor2, 50 ether);

        // But transferFrom still fails
        vm.prank(contributor2);
        vm.expectRevert(ScoreToken.TransfersDisabled.selector);
        token.transferFrom(contributor1, contributor2, 50 ether);
    }

    function test_MintToZeroAddressReverts() public {
        vm.prank(x402Executor);
        vm.expectRevert();
        token.mint(address(0), 100 ether);
    }

    function test_BurnFromZeroAddressReverts() public {
        vm.prank(admin);
        vm.expectRevert();
        token.burn(address(0), 100 ether);
    }

    /*//////////////////////////////////////////////////////////////
                    INTEGRATION SCENARIO TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Scenario_FullContributionFlow() public {
        // Issue #1: 100 points total
        uint256 primaryScore = 100 ether;
        uint256 secondaryScore1 = 50 ether;
        uint256 secondaryScore2 = 30 ether;

        vm.startPrank(x402Executor);
        
        // Award primary score to merged PR contributor
        token.mint(contributor1, primaryScore);
        
        // Award secondary scores to other contributors
        token.mint(contributor2, secondaryScore1);
        token.mint(makeAddr("contributor3"), secondaryScore2);
        
        vm.stopPrank();

        // Verify final state
        assertEq(token.balanceOf(contributor1), primaryScore);
        assertEq(token.balanceOf(contributor2), secondaryScore1);
        assertEq(token.totalSupply(), primaryScore + secondaryScore1 + secondaryScore2);
        
        // Verify tokens are stuck (non-transferable)
        vm.prank(contributor1);
        vm.expectRevert(ScoreToken.TransfersDisabled.selector);
        token.transfer(contributor2, 1 ether);
    }

    function test_Scenario_RevocationAfterFraud() public {
        // Mint score
        vm.prank(x402Executor);
        token.mint(contributor1, 100 ether);

        // Discover fraud, revoke score
        vm.prank(admin);
        token.burn(contributor1, 100 ether);

        assertEq(token.balanceOf(contributor1), 0);
        assertEq(token.totalSupply(), 0);
    }

    /*//////////////////////////////////////////////////////////////
                        VIEW FUNCTION TESTS
    //////////////////////////////////////////////////////////////*/

    function test_SupportsInterface() public view {
        // Should support AccessControl interface (IAccessControl interface ID: 0x7965db0b)
        assertTrue(token.supportsInterface(0x7965db0b));
    }

    function test_RoleConstants() public view {
        bytes32 adminRole = token.DEFAULT_ADMIN_ROLE();
        bytes32 executorRole = token.X402_EXECUTOR_ROLE();
        
        assertEq(adminRole, 0x00);
        assertEq(executorRole, keccak256("X402_EXECUTOR_ROLE"));
    }
}
