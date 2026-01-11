// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title ScoreToken
 * @author GitHub Contribution Score System
 * @notice Non-transferable ERC-20 token representing contribution scores
 * @dev This token is SOULBOUND - tokens cannot be transferred between accounts
 * 
 * Key Properties:
 * - ERC-20 compliant (shows in MetaMask and block explorers)
 * - transfer() and transferFrom() ALWAYS revert
 * - Only minting (from address(0)) and burning (to address(0)) are allowed
 * - Only the X402_EXECUTOR_ROLE can mint tokens
 * - Each token represents 1 contribution score point
 * 
 * Use Case:
 * - GitHub contribution scoring system
 * - Verifiable proof of contribution without transferability
 * - Prevents selling, trading, or moving reputation scores
 */
contract ScoreToken is ERC20, AccessControl {
    /// @notice Role identifier for the x402 executor that can mint tokens
    bytes32 public constant X402_EXECUTOR_ROLE = keccak256("X402_EXECUTOR_ROLE");

    /// @notice Error thrown when attempting to transfer tokens between non-zero addresses
    error TransfersDisabled();

    /// @notice Emitted when tokens are minted to a contributor
    /// @param contributor Address receiving the score tokens
    /// @param amount Amount of score tokens minted
    /// @param issuer Address of the x402 executor who initiated the mint
    event ScoreMinted(address indexed contributor, uint256 amount, address indexed issuer);

    /// @notice Emitted when tokens are burned from an account
    /// @param account Address from which tokens were burned
    /// @param amount Amount of tokens burned
    event ScoreBurned(address indexed account, uint256 amount);

    /**
     * @notice Initializes the ScoreToken contract
     * @dev Grants DEFAULT_ADMIN_ROLE to the deployer
     * @dev Sets DEFAULT_ADMIN_ROLE as the admin of X402_EXECUTOR_ROLE
     * @dev Deployer must separately grant X402_EXECUTOR_ROLE to the x402 system
     */
    constructor() ERC20("ScoreToken", "SCR") {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setRoleAdmin(X402_EXECUTOR_ROLE, DEFAULT_ADMIN_ROLE);
    }

    /**
     * @notice Mints score tokens to a contributor
     * @dev Only callable by addresses with X402_EXECUTOR_ROLE
     * @param to Address of the contributor receiving score tokens
     * @param amount Amount of score tokens to mint (in wei, 18 decimals)
     * 
     * Requirements:
     * - Caller must have X402_EXECUTOR_ROLE
     * - `to` cannot be the zero address
     * 
     * Emits a {ScoreMinted} event
     */
    function mint(address to, uint256 amount) external onlyRole(X402_EXECUTOR_ROLE) {
        _mint(to, amount);
        emit ScoreMinted(to, amount, msg.sender);
    }

    /**
     * @notice Burns score tokens from a specific account
     * @dev Only callable by addresses with DEFAULT_ADMIN_ROLE
     * @dev Useful for revoking scores if contribution was fraudulent or reverted
     * @param from Address from which to burn tokens
     * @param amount Amount of tokens to burn
     * 
     * Requirements:
     * - Caller must have DEFAULT_ADMIN_ROLE
     * - `from` must have sufficient balance
     * 
     * Emits a {ScoreBurned} event
     */
    function burn(address from, uint256 amount) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _burn(from, amount);
        emit ScoreBurned(from, amount);
    }

    /**
     * @notice Transfer function - PERMANENTLY DISABLED
     * @dev Always reverts to enforce non-transferability
     * @dev This makes the token "soulbound" - locked to the recipient's address
     * 
     * Rationale:
     * - Score tokens represent contribution reputation, not tradeable assets
     * - Prevents score manipulation through transfers or trading
     * - Ensures scores remain verifiable proof of individual contribution
     */
    function transfer(address, uint256) public pure override returns (bool) {
        revert TransfersDisabled();
    }

    /**
     * @notice TransferFrom function - PERMANENTLY DISABLED
     * @dev Always reverts to enforce non-transferability
     * @dev This prevents approved third parties from moving tokens
     * 
     * Rationale:
     * - Even with approval, score tokens cannot be moved
     * - Protects against accidental or malicious delegation
     * - Reinforces soulbound nature of reputation scores
     */
    function transferFrom(address, address, uint256) public pure override returns (bool) {
        revert TransfersDisabled();
    }

    /**
     * @notice Internal hook that enforces non-transferability at the core level
     * @dev Called before any token transfer (including mint and burn)
     * @dev Only allows:
     *      - Minting: from == address(0)
     *      - Burning: to == address(0)
     * @dev All other transfers between non-zero addresses are blocked
     * 
     * This is a defense-in-depth measure:
     * - Even if transfer() or transferFrom() were somehow bypassed
     * - This hook ensures no tokens can move between accounts
     * - Provides maximum security for the soulbound property
     */
    function _update(address from, address to, uint256 value) internal virtual override {
        // Allow minting (from == address(0))
        // Allow burning (to == address(0))
        // Block all other transfers
        if (from != address(0) && to != address(0)) {
            revert TransfersDisabled();
        }
        
        super._update(from, to, value);
    }

    /**
     * @notice Returns the number of decimals for the token
     * @dev Overrides ERC20 default to make it explicit
     * @return uint8 Number of decimals (18)
     * 
     * Note: 1 token = 1 score point with 18 decimals precision
     * Example: 1000000000000000000 = 1 SCR = 1 score point
     */
    function decimals() public pure override returns (uint8) {
        return 18;
    }

    /**
     * @notice Checks if the contract supports a given interface
     * @dev Required for AccessControl and ERC20 interface detection
     * @param interfaceId Interface identifier to check
     * @return bool True if the interface is supported
     */
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(AccessControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}
