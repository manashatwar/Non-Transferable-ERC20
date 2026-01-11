// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ScoreToken} from "../src/ScoreToken.sol";

/**
 * @title DeployScoreToken
 * @notice Deployment script for ScoreToken
 * @dev Deploys the ScoreToken contract and optionally configures roles
 * 
 * Usage:
 * 1. Simulate deployment:
 *    forge script script/DeployScoreToken.s.sol
 * 
 * 2. Deploy to testnet:
 *    forge script script/DeployScoreToken.s.sol --rpc-url sepolia --broadcast --verify -vvvv
 * 
 * 3. Deploy to mainnet (with interactive confirmation):
 *    forge script script/DeployScoreToken.s.sol --rpc-url mainnet --broadcast --verify --interactives 1
 * 
 * Environment Variables Required:
 * - PRIVATE_KEY or use --interactives 1 for interactive prompt
 * - X402_EXECUTOR_ADDRESS (address that will mint tokens)
 * - RPC_URL (if not using named endpoints in foundry.toml)
 */
contract DeployScoreToken is Script {
    /// @notice The deployed ScoreToken contract
    ScoreToken public scoreToken;

    /**
     * @notice Main deployment function
     * @dev Deploys ScoreToken and grants X402_EXECUTOR_ROLE if address is provided
     */
    function run() public {
        // Get deployer private key from environment
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        // Optional: Get x402 executor address from environment
        // If not set, admin will need to grant role manually later
        address x402Executor;
        try vm.envAddress("X402_EXECUTOR_ADDRESS") returns (address addr) {
            x402Executor = addr;
        } catch {
            console.log("Warning: X402_EXECUTOR_ADDRESS not set. You'll need to grant role manually.");
            x402Executor = address(0);
        }

        console.log("=== ScoreToken Deployment ===");
        console.log("Deployer:", deployer);
        console.log("Chain ID:", block.chainid);
        console.log("");

        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);

        // Deploy ScoreToken
        scoreToken = new ScoreToken();
        console.log("ScoreToken deployed at:", address(scoreToken));

        // Grant X402_EXECUTOR_ROLE if address was provided
        if (x402Executor != address(0)) {
            scoreToken.grantRole(scoreToken.X402_EXECUTOR_ROLE(), x402Executor);
            console.log("X402_EXECUTOR_ROLE granted to:", x402Executor);
        }

        vm.stopBroadcast();

        // Post-deployment verification
        console.log("");
        console.log("=== Deployment Summary ===");
        console.log("Contract Address:", address(scoreToken));
        console.log("Token Name:", scoreToken.name());
        console.log("Token Symbol:", scoreToken.symbol());
        console.log("Decimals:", scoreToken.decimals());
        console.log("Admin:", deployer);
        
        if (x402Executor != address(0)) {
            console.log("X402 Executor:", x402Executor);
            console.log("X402 Executor Has Role:", scoreToken.hasRole(scoreToken.X402_EXECUTOR_ROLE(), x402Executor));
        }

        // Verification checks
        console.log("");
        console.log("=== Verification ===");
        require(scoreToken.hasRole(scoreToken.DEFAULT_ADMIN_ROLE(), deployer), "Deployer should have admin role");
        require(scoreToken.totalSupply() == 0, "Initial supply should be zero");
        console.log("All checks passed!");

        // Next steps
        console.log("");
        console.log("=== Next Steps ===");
        if (x402Executor == address(0)) {
            console.log("1. Grant X402_EXECUTOR_ROLE to your x402 system");
        }
        console.log("2. Verify contract on block explorer if not auto-verified");
        console.log("3. Test minting with x402 executor address");
        console.log("4. Verify transfers are disabled by attempting a transfer");
    }

    /**
     * @notice Alternative deployment function for testing with specific executor
     * @param _x402Executor Address to grant X402_EXECUTOR_ROLE
     */
    function deploy(address _x402Executor) public returns (ScoreToken) {
        vm.startBroadcast();

        scoreToken = new ScoreToken();
        
        if (_x402Executor != address(0)) {
            scoreToken.grantRole(scoreToken.X402_EXECUTOR_ROLE(), _x402Executor);
        }

        vm.stopBroadcast();

        return scoreToken;
    }
}
