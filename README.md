# ScoreToken - Non-Transferable ERC-20 Contribution Score System

[![Foundry](https://img.shields.io/badge/Built%20with-Foundry-FFDB1C.svg)](https://getfoundry.sh/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Solidity](https://img.shields.io/badge/Solidity-0.8.20-blue)](https://soliditylang.org/)

**Non-transferable ERC-20 token representing contribution scores for GitHub repositories.**

---

## 🎯 Overview

ScoreToken is a **soulbound ERC-20 token** designed for GitHub contribution scoring systems. Unlike traditional ERC-20 tokens, ScoreTokens:

- ✅ **Cannot be transferred** between accounts
- ✅ **Can only be minted** by authorized x402 executors
- ✅ **Appear in MetaMask** and block explorers
- ✅ **Represent verifiable contribution** without being tradeable
- ✅ **Remain permanently bound** to the recipient's address

---

## 🔑 Key Features

### Non-Transferability (Soulbound)

- `transfer()` and `transferFrom()` **always revert**
- Internal `_update()` hook enforces **no movement between non-zero addresses**
- Only **minting** (from `address(0)`) and **burning** (to `address(0)`) are allowed
- Defense-in-depth approach ensures tokens stay locked to recipients

### Access Control

- **DEFAULT_ADMIN_ROLE**: Can grant/revoke roles and burn tokens
- **X402_EXECUTOR_ROLE**: Can mint new score tokens
- Based on OpenZeppelin's battle-tested AccessControl

### ERC-20 Compliant

- Shows in wallets (MetaMask, Trust Wallet, etc.)
- Indexed by block explorers
- Standard events and view functions
- 18 decimals (1 token = 1 score point)

---

## 📐 Architecture

### Why ERC-20 instead of ERC-721?

| Aspect          | ERC-721 SBT             | ScoreToken (ERC-20)     |
| --------------- | ----------------------- | ----------------------- |
| **Standard**    | EIP-5192                | Custom non-transferable |
| **Represents**  | Individual certificates | Fungible score points   |
| **Aggregation** | Complex                 | Simple (total balance)  |
| **Use Case**    | Unique credentials      | Reputation scores       |
| **Gas Cost**    | Higher per issuance     | Lower for batch minting |

**Scores are fungible points, not unique certificates** — so ERC-20 is the correct abstraction.

---

## 🛠️ Technical Implementation

### Core Invariants

```solidity
// INVARIANT 1: No transfers between non-zero addresses
function _update(address from, address to, uint256 value) internal override {
    if (from != address(0) && to != address(0)) {
        revert TransfersDisabled();
    }
    super._update(from, to, value);
}

// INVARIANT 2: Only X402 executor can mint
function mint(address to, uint256 amount) external onlyRole(X402_EXECUTOR_ROLE) {
    _mint(to, amount);
}

// INVARIANT 3: Transfer functions always revert
function transfer(address, uint256) public pure override returns (bool) {
    revert TransfersDisabled();
}
```

### Security Model

1. **Access Control**: Role-based permissions via OpenZeppelin
2. **Defense in Depth**: Multiple layers prevent transfers
3. **Minimal Attack Surface**: No upgradeability, no complex logic
4. **Auditable**: Clear, well-documented code with comprehensive tests

---

## 🚀 Getting Started

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- Git

### Installation

```bash
# Navigate to project directory
cd "/mnt/c/Users/manis/OneDrive/Desktop/non transferable erc 20 token"

# Install OpenZeppelin contracts
forge install OpenZeppelin/openzeppelin-contracts@v5.0.1 --no-commit

# Build contracts
forge build

# Run tests
forge test
```

---

## 🧪 Testing

### Run All Tests

```bash
forge test
```

### Run with Verbosity

```bash
forge test -vvv
```

### Run Specific Test

```bash
forge test --match-test test_Mint_Success
```

### Generate Coverage Report

```bash
forge coverage
```

### Generate Gas Snapshot

```bash
forge snapshot
```

---

## 📦 Deployment

### Local Testing with Anvil

```bash
# Terminal 1: Start local node
anvil

# Terminal 2: Deploy
forge script script/DeployScoreToken.s.sol --rpc-url localhost --broadcast
```

### Testnet Deployment (Sepolia)

```bash
# Set environment variables
export PRIVATE_KEY=0x...
export X402_EXECUTOR_ADDRESS=0x...

# Deploy and verify
forge script script/DeployScoreToken.s.sol \
  --rpc-url sepolia \
  --broadcast \
  --verify \
  -vvvv
```

### Mainnet Deployment

```bash
# Interactive mode for safety
forge script script/DeployScoreToken.s.sol \
  --rpc-url mainnet \
  --broadcast \
  --verify \
  --interactives 1
```

---

## 📝 Usage

### Minting Scores

```bash
# As x402 executor
cast send <TOKEN_ADDRESS> \
  "mint(address,uint256)" \
  <CONTRIBUTOR_ADDRESS> \
  100000000000000000000 \  # 100 tokens (100 * 10^18)
  --private-key $X402_PRIVATE_KEY
```

### Burning Scores (Admin)

```bash
# As admin
cast send <TOKEN_ADDRESS> \
  "burn(address,uint256)" \
  <CONTRIBUTOR_ADDRESS> \
  50000000000000000000 \  # 50 tokens
  --private-key $ADMIN_PRIVATE_KEY
```

### Granting Roles

```bash
# Grant X402_EXECUTOR_ROLE
cast send <TOKEN_ADDRESS> \
  "grantRole(bytes32,address)" \
  $(cast keccak "X402_EXECUTOR_ROLE") \
  <NEW_EXECUTOR_ADDRESS> \
  --private-key $ADMIN_PRIVATE_KEY
```

### Checking Balances

```bash
# Check score balance
cast call <TOKEN_ADDRESS> \
  "balanceOf(address)(uint256)" \
  <CONTRIBUTOR_ADDRESS>
```

---

## 🔐 Security Considerations

### Tested Scenarios

- ✅ Transfer attempts always revert
- ✅ TransferFrom attempts always revert
- ✅ Unauthorized minting reverts
- ✅ Role-based access control enforced
- ✅ Approve works but is useless (transferFrom still fails)
- ✅ Burns require admin role
- ✅ Multiple enforcement layers prevent bypasses

### Audit Status

⚠️ **Not audited** - Use at your own risk. Consider professional audit for production use.

### Known Limitations

- Scores cannot be revoked without admin burn
- No upgradeability - deploy new contract for changes
- Approve/allowance functions exist but are useless (by design)

---

## 📊 Gas Costs

| Operation         | Gas Cost (Approx) |
| ----------------- | ----------------- |
| Deployment        | ~1,200,000        |
| Mint              | ~50,000           |
| Burn              | ~30,000           |
| Transfer (revert) | ~3,000            |

_Gas costs are estimates and may vary_

---

## ❓ FAQ

### Why not use EIP-5192 (ERC-721 SBT)?

EIP-5192 is for non-fungible tokens (NFTs). Contribution scores are **fungible points**, not unique certificates. ERC-20 better represents aggregated reputation.

### Can approved spenders transfer tokens?

No. Even with `approve()`, `transferFrom()` always reverts. The approval mechanism exists for ERC-20 compliance but serves no purpose.

### Can the admin transfer tokens?

No. **Nobody** can transfer tokens, not even the admin. Only minting and burning are allowed.

### How do I revoke scores?

Only the admin (DEFAULT_ADMIN_ROLE) can burn tokens from any address using the `burn()` function.

### Is this upgradeable?

No. The contract is not upgradeable for security and simplicity. Deploy a new version if changes are needed.

---

## Foundry

**Foundry is a blazing fast, portable and modular toolkit for Ethereum application development written in Rust.**

Foundry consists of:

- **Forge**: Ethereum testing framework (like Truffle, Hardhat and DappTools).
- **Cast**: Swiss army knife for interacting with EVM smart contracts, sending transactions and getting chain data.
- **Anvil**: Local Ethereum node, akin to Ganache, Hardhat Network.
- **Chisel**: Fast, utilitarian, and verbose solidity REPL.

## Documentation

https://book.getfoundry.sh/

## Usage

### Build

```shell
$ forge build
```

### Test

```shell
$ forge test
```

### Format

```shell
$ forge fmt
```

### Gas Snapshots

```shell
$ forge snapshot
```

### Anvil

```shell
$ anvil
```

### Deploy

```shell
$ forge script script/Counter.s.sol:CounterScript --rpc-url <your_rpc_url> --private-key <your_private_key>
```

### Cast

```shell
$ cast <subcommand>
```

### Help

```shell
$ forge --help
$ anvil --help
$ cast --help
```
# Non-Transferable-ERC20
# Non-Transferable-ERC20
# Non-Transferable-ERC20
# Non-Transferable-ERC20
