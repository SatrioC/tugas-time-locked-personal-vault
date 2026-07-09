// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title PersonalVault
/// @notice A time-locked personal savings vault. Owner can deposit ETH that
///         cannot be withdrawn until a predetermined unlock time has passed.
///         The lock can be extended but never shortened.
contract PersonalVault {
    /// @notice The address that owns this vault and is allowed to withdraw/extend.
    address public owner;

    /// @notice Timestamp (seconds since epoch) after which withdrawals are allowed.
    uint256 public unlockTime;

    // ---------------------------------------------------------------------
    // Events
    // ---------------------------------------------------------------------
    event Deposit(address indexed sender, uint256 amount);
    event Withdrawal(uint256 amount, uint256 timestamp);
    event LockExtended(uint256 newUnlockTime);

    // ---------------------------------------------------------------------
    // Custom errors
    // ---------------------------------------------------------------------
    error FundsLocked();
    error NotOwner();
    error InvalidUnlockTime();
    error NoBalance();
    error TransferFailed();

    // ---------------------------------------------------------------------
    // Modifiers
    // ---------------------------------------------------------------------
    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    // ---------------------------------------------------------------------
    // Constructor
    // ---------------------------------------------------------------------
    /// @param _unlockTime Timestamp after which funds may be withdrawn. Must be
    ///                     strictly in the future at deployment time.
    constructor(uint256 _unlockTime) payable {
        if (_unlockTime <= block.timestamp) revert InvalidUnlockTime();

        owner = msg.sender;
        unlockTime = _unlockTime;

        // Support funding the vault at deploy time.
        if (msg.value > 0) {
            emit Deposit(msg.sender, msg.value);
        }
    }

    // ---------------------------------------------------------------------
    // Core functions
    // ---------------------------------------------------------------------

    /// @notice Deposit ETH into the vault. Owner-only, per the brief.
    function deposit() external payable onlyOwner {
        // No amount restriction — accept any amount of ETH, including 0
        // (a 0-value deposit is a no-op but is still allowed and emits no
        // event, since there's nothing to record).
        if (msg.value > 0) {
            emit Deposit(msg.sender, msg.value);
        }
    }

    /// @notice Allow the vault to receive plain ETH transfers as deposits too.
    ///         Owner-only, matching deposit().
    receive() external payable onlyOwner {
        if (msg.value > 0) {
            emit Deposit(msg.sender, msg.value);
        }
    }

    /// @notice Withdraw the entire contract balance. Only callable by the
    ///         owner, and only after unlockTime has passed.
    function withdraw() external onlyOwner {
        // Checks
        if (block.timestamp < unlockTime) revert FundsLocked();

        uint256 amount = address(this).balance;
        if (amount == 0) revert NoBalance();

        // Effects (emit before external call — no state left to update,
        // but we follow Checks-Effects-Interactions by doing the event
        // emission and reading balance before the external call).
        emit Withdrawal(amount, block.timestamp);

        // Interactions
        (bool success, ) = payable(owner).call{value: amount}("");
        if (!success) revert TransferFailed();
    }

    /// @notice Extend the lock period. The new unlock time must be strictly
    ///         later than the current unlock time — it can never be reduced.
    /// @param newTime The new unlock timestamp.
    function extendLock(uint256 newTime) external onlyOwner {
        if (newTime <= unlockTime) revert InvalidUnlockTime();
        unlockTime = newTime;
        emit LockExtended(newTime);
    }

    // ---------------------------------------------------------------------
    // View helpers
    // ---------------------------------------------------------------------

    /// @notice Returns true if the vault is currently unlocked.
    function isUnlocked() external view returns (bool) {
        return block.timestamp >= unlockTime;
    }

    /// @notice Returns the seconds remaining until unlock (0 if already unlocked).
    function timeRemaining() external view returns (uint256) {
        if (block.timestamp >= unlockTime) return 0;
        return unlockTime - block.timestamp;
    }

    /// @notice Returns the current vault balance.
    function vaultBalance() external view returns (uint256) {
        return address(this).balance;
    }
}
