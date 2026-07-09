// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {PersonalVault} from "../src/PersonalVault.sol";

contract PersonalVaultTest is Test {
    PersonalVault public vault;

    address public owner = address(0xA11CE);
    address public stranger = address(0xB0B);

    uint256 public startTime;
    uint256 public unlockTime;

    function setUp() public {
        startTime = block.timestamp;
        unlockTime = startTime + 5 minutes;

        vm.deal(owner, 10 ether);
        vm.prank(owner);
        vault = new PersonalVault(unlockTime);
    }

    // 1. Deploy contract with unlockTime = 5 minutes from now
    function test_DeploysWithCorrectOwnerAndUnlockTime() public view {
        assertEq(vault.owner(), owner);
        assertEq(vault.unlockTime(), unlockTime);
    }

    function test_ConstructorRevertsIfUnlockTimeNotInFuture() public {
        vm.expectRevert(PersonalVault.InvalidUnlockTime.selector);
        new PersonalVault(block.timestamp);
    }

    // 2. Deposit 1 ETH -> should succeed, emit Deposit event
    function test_DepositEmitsEventAndUpdatesBalance() public {
        vm.expectEmit(true, false, false, true);
        emit PersonalVault.Deposit(owner, 1 ether);

        vm.prank(owner);
        vault.deposit{value: 1 ether}();

        assertEq(vault.vaultBalance(), 1 ether);
    }

    function test_PlainEthTransferAlsoCountsAsDeposit() public {
        vm.prank(owner);
        (bool ok, ) = address(vault).call{value: 1 ether}("");
        assertTrue(ok);
        assertEq(vault.vaultBalance(), 1 ether);
    }

    function test_DepositRevertsForNonOwner() public {
        vm.deal(stranger, 1 ether);
        vm.prank(stranger);
        vm.expectRevert(PersonalVault.NotOwner.selector);
        vault.deposit{value: 1 ether}();
    }

    function test_PlainEthTransferRevertsForNonOwner() public {
        vm.deal(stranger, 1 ether);
        vm.prank(stranger);
        (bool ok, ) = address(vault).call{value: 1 ether}("");
        assertFalse(ok);
    }

    // 3. Try withdraw immediately -> should revert with FundsLocked()
    function test_WithdrawRevertsBeforeUnlock() public {
        vm.prank(owner);
        vault.deposit{value: 1 ether}();

        vm.prank(owner);
        vm.expectRevert(PersonalVault.FundsLocked.selector);
        vault.withdraw();
    }

    function test_WithdrawRevertsForNonOwner() public {
        vm.prank(owner);
        vault.deposit{value: 1 ether}();

        vm.warp(unlockTime + 1);

        vm.prank(stranger);
        vm.expectRevert(PersonalVault.NotOwner.selector);
        vault.withdraw();
    }

    // 4. Extend lock to 10 minutes -> should succeed
    function test_ExtendLockSucceeds() public {
        uint256 newTime = unlockTime + 5 minutes;

        vm.expectEmit(false, false, false, true);
        emit PersonalVault.LockExtended(newTime);

        vm.prank(owner);
        vault.extendLock(newTime);

        assertEq(vault.unlockTime(), newTime);
    }

    // 5. Try extend lock to an earlier time -> should fail (cannot reduce)
    function test_ExtendLockRevertsIfReducingTime() public {
        uint256 earlierTime = unlockTime - 1 minutes;

        vm.prank(owner);
        vm.expectRevert(PersonalVault.InvalidUnlockTime.selector);
        vault.extendLock(earlierTime);
    }

    function test_ExtendLockRevertsForNonOwner() public {
        vm.prank(stranger);
        vm.expectRevert(PersonalVault.NotOwner.selector);
        vault.extendLock(unlockTime + 1 minutes);
    }

    // 6 & 7. Fast forward past unlock, withdraw as owner -> succeeds, gets all ETH
    function test_WithdrawSucceedsAfterUnlock() public {
        vm.prank(owner);
        vault.deposit{value: 1 ether}();

        vm.warp(unlockTime + 1);

        uint256 ownerBalanceBefore = owner.balance;

        vm.expectEmit(false, false, false, true);
        emit PersonalVault.Withdrawal(1 ether, unlockTime + 1);

        vm.prank(owner);
        vault.withdraw();

        assertEq(owner.balance, ownerBalanceBefore + 1 ether);
        assertEq(vault.vaultBalance(), 0);
    }

    // 8. Try withdraw again -> should fail (no balance)
    function test_WithdrawRevertsIfNoBalance() public {
        vm.warp(unlockTime + 1);

        vm.prank(owner);
        vm.expectRevert(PersonalVault.NoBalance.selector);
        vault.withdraw();
    }

    function test_ViewHelpers() public {
        assertFalse(vault.isUnlocked());
        assertGt(vault.timeRemaining(), 0);

        vm.warp(unlockTime);
        assertTrue(vault.isUnlocked());
        assertEq(vault.timeRemaining(), 0);
    }
}
