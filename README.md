# AssetMint

A cross-chain Automated Market Maker (AMM) for minting and tokenizing real-world or digital assets backed by sBTC collateral on the Stacks blockchain. AssetMint provides a decentralized infrastructure for creating, managing, and trading tokenized assets with built-in collateralization mechanisms.

## Overview

AssetMint enables users to create tokenized representations of various assets backed by sBTC (Bitcoin on Stacks). Each asset is overcollateralized to ensure stability and security, with a minimum collateralization ratio of 150%. The protocol facilitates trustless minting, burning, and transferring of asset tokens while maintaining proper collateral backing.

## Features

- **Asset Creation**: Create new tokenized assets with custom names, symbols, and initial supplies
- **Overcollateralization**: Minimum 150% collateral ratio ensures asset stability and security
- **Flexible Minting**: Mint additional tokens for existing assets with proportional collateral deposits
- **Burn Mechanism**: Burn tokens to reclaim underlying sBTC collateral
- **Token Transfers**: Transfer asset tokens between addresses with built-in authorization
- **Allowance System**: ERC20-style approve/transfer-from pattern for delegated transfers
- **Health Monitoring**: Track collateralization health ratios for all assets
- **Protocol Governance**: Administrative controls for fee rates, pause functionality, and treasury management
- **Multi-Asset Support**: Manage multiple tokenized assets within a single contract

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Key Parameters
- **Minimum Collateral Ratio**: 150% (15000 basis points)
- **Basis Points**: 10000 (100%)
- **Default Protocol Fee**: 0.5% (50 basis points)
- **Maximum Protocol Fee**: 10% (1000 basis points)

### Data Structures

#### Assets Map
Stores metadata for each tokenized asset:
- `asset-id`: Unique identifier
- `creator`: Principal who created the asset
- `name`: Asset name (up to 64 ASCII characters)
- `symbol`: Asset symbol (up to 10 ASCII characters)
- `total-supply`: Total circulating supply
- `collateral-locked`: Total sBTC collateral backing the asset
- `collateral-ratio`: Required collateralization percentage
- `is-active`: Asset status flag
- `created-at`: Block height at creation

#### Asset Balances Map
Tracks user balances for each asset:
- `asset-id` + `owner`: Composite key
- `balance`: Token balance

#### Collateral Deposits Map
Records collateral deposited by each user per asset:
- `asset-id` + `depositor`: Composite key
- `amount`: Collateral amount

#### Allowances Map
Manages transfer allowances (similar to ERC20):
- `asset-id` + `owner` + `spender`: Composite key
- `amount`: Approved transfer amount

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-ASSET-NOT-FOUND | Asset ID does not exist |
| u102 | ERR-INSUFFICIENT-COLLATERAL | Collateral amount is too low |
| u103 | ERR-ASSET-ALREADY-EXISTS | Asset ID already in use |
| u104 | ERR-INVALID-AMOUNT | Amount is zero or invalid |
| u105 | ERR-ASSET-PAUSED | Contract or asset is paused |
| u106 | ERR-INSUFFICIENT-BALANCE | User balance is insufficient |
| u107 | ERR-COLLATERAL-RATIO-TOO-LOW | Ratio below minimum 150% |
| u108 | ERR-INVALID-PARAMETERS | Invalid function parameters |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0.0 or higher)
- [Node.js](https://nodejs.org/) (v18 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AssetMint
```

2. Install dependencies:
```bash
cd AssetMint_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Creating a New Asset

Create a tokenized asset backed by sBTC collateral:

```clarity
;; Create an asset representing tokenized real estate
;; Name: "Downtown Property Token"
;; Symbol: "DPT"
;; Initial Supply: 1000 tokens
;; Collateral Ratio: 150% (15000 basis points)
;; Collateral Amount: 1500 sBTC (to back 1000 tokens at 150%)

(contract-call? .AssetMint create-asset
    "Downtown Property Token"
    "DPT"
    u1000
    u15000
    u1500)
;; Returns: (ok u1) - Asset ID 1 created successfully
```

### Minting Additional Tokens

Mint more tokens for an existing asset with additional collateral:

```clarity
;; Mint 500 additional DPT tokens
;; Requires 750 sBTC collateral (500 * 150%)

(contract-call? .AssetMint mint-tokens
    u1      ;; asset-id
    u500    ;; amount to mint
    u750)   ;; collateral amount
;; Returns: (ok true)
```

### Burning Tokens

Burn tokens to reclaim underlying collateral:

```clarity
;; Burn 200 DPT tokens
;; Reclaims 300 sBTC collateral (200 * 150%)

(contract-call? .AssetMint burn-tokens
    u1      ;; asset-id
    u200)   ;; amount to burn
;; Returns: (ok u300) - Amount of collateral returned
```

### Transferring Tokens

Transfer tokens to another user:

```clarity
;; Transfer 100 DPT tokens to recipient

(contract-call? .AssetMint transfer
    u1                              ;; asset-id
    u100                            ;; amount
    tx-sender                       ;; sender
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM) ;; recipient
;; Returns: (ok true)
```

### Approving and Using Allowances

Approve another principal to spend tokens on your behalf:

```clarity
;; Approve spender to transfer up to 50 tokens
(contract-call? .AssetMint approve
    u1                              ;; asset-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM ;; spender
    u50)                            ;; amount
;; Returns: (ok true)

;; Spender can then transfer from owner's balance
(contract-call? .AssetMint transfer-from
    u1                              ;; asset-id
    u30                             ;; amount
    'ST1J4G6RR643BCG8G8SR6M2D9Z9KXT2NJDRK3FBTK ;; owner
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM) ;; recipient
;; Returns: (ok true)
```

### Querying Asset Information

Retrieve asset details and balances:

```clarity
;; Get asset details
(contract-call? .AssetMint get-asset u1)
;; Returns: Asset metadata including supply, collateral, etc.

;; Get user balance
(contract-call? .AssetMint get-balance
    u1
    'ST1J4G6RR643BCG8G8SR6M2D9Z9KXT2NJDRK3FBTK)
;; Returns: { balance: u800 }

;; Get collateral deposit
(contract-call? .AssetMint get-collateral
    u1
    'ST1J4G6RR643BCG8G8SR6M2D9Z9KXT2NJDRK3FBTK)
;; Returns: { amount: u1200 }

;; Check health ratio (collateralization level)
(contract-call? .AssetMint get-health-ratio u1)
;; Returns: (ok u10000) - 100% means exactly at required ratio
```

## Contract Functions Documentation

### Public Functions

#### create-asset
Creates a new tokenized asset with sBTC backing.

**Parameters:**
- `name` (string-ascii 64): Human-readable asset name
- `symbol` (string-ascii 10): Ticker symbol for the asset
- `initial-supply` (uint): Number of tokens to mint initially
- `collateral-ratio` (uint): Required collateral ratio in basis points (min 15000)
- `collateral-amount` (uint): Amount of sBTC collateral to lock

**Returns:** `(ok uint)` - New asset ID

**Requirements:**
- Contract must not be paused
- Initial supply must be greater than 0
- Collateral ratio must be at least 150%
- Collateral amount must meet required ratio

#### mint-tokens
Mints additional tokens for an existing asset.

**Parameters:**
- `asset-id` (uint): ID of the asset to mint
- `amount` (uint): Number of tokens to mint
- `collateral-amount` (uint): Additional collateral to deposit

**Returns:** `(ok bool)`

**Requirements:**
- Asset must exist and be active
- Amount must be greater than 0
- Sufficient collateral must be provided

#### burn-tokens
Burns tokens and returns proportional collateral to the caller.

**Parameters:**
- `asset-id` (uint): ID of the asset
- `amount` (uint): Number of tokens to burn

**Returns:** `(ok uint)` - Amount of collateral returned

**Requirements:**
- User must have sufficient token balance
- User must have sufficient collateral deposited

#### transfer
Transfers tokens from sender to recipient.

**Parameters:**
- `asset-id` (uint): ID of the asset
- `amount` (uint): Number of tokens to transfer
- `sender` (principal): Address sending tokens
- `recipient` (principal): Address receiving tokens

**Returns:** `(ok bool)`

**Requirements:**
- Caller must be sender or contract owner
- Sender must have sufficient balance
- Amount must be greater than 0

#### approve
Approves a spender to transfer tokens on behalf of the caller.

**Parameters:**
- `asset-id` (uint): ID of the asset
- `spender` (principal): Address being approved
- `amount` (uint): Maximum amount approved

**Returns:** `(ok bool)`

#### transfer-from
Transfers tokens using a previously granted allowance.

**Parameters:**
- `asset-id` (uint): ID of the asset
- `amount` (uint): Number of tokens to transfer
- `owner` (principal): Address owning the tokens
- `recipient` (principal): Address receiving tokens

**Returns:** `(ok bool)`

**Requirements:**
- Caller must have sufficient allowance
- Owner must have sufficient balance

### Read-Only Functions

#### get-asset
Retrieves metadata for a specific asset.

**Parameters:**
- `asset-id` (uint): ID of the asset

**Returns:** `(optional { creator, name, symbol, total-supply, collateral-locked, collateral-ratio, is-active, created-at })`

#### get-balance
Gets the token balance for a specific user and asset.

**Parameters:**
- `asset-id` (uint): ID of the asset
- `owner` (principal): Address to query

**Returns:** `{ balance: uint }`

#### get-collateral
Gets the collateral deposit for a specific user and asset.

**Parameters:**
- `asset-id` (uint): ID of the asset
- `depositor` (principal): Address to query

**Returns:** `{ amount: uint }`

#### get-allowance
Gets the approved transfer allowance.

**Parameters:**
- `asset-id` (uint): ID of the asset
- `owner` (principal): Token owner address
- `spender` (principal): Approved spender address

**Returns:** `{ amount: uint }`

#### get-asset-nonce
Returns the current asset counter (next asset ID will be nonce + 1).

**Returns:** `(ok uint)`

#### get-protocol-fee-rate
Returns the current protocol fee rate in basis points.

**Returns:** `(ok uint)`

#### is-paused
Checks if the contract is currently paused.

**Returns:** `(ok bool)`

#### get-health-ratio
Calculates the health ratio for an asset (actual collateral vs required).

**Parameters:**
- `asset-id` (uint): ID of the asset

**Returns:** `(ok uint)` - Health ratio in basis points (10000 = 100%)

### Administrative Functions

#### set-paused
Pauses or unpauses the entire contract.

**Parameters:**
- `paused-state` (bool): New pause state

**Returns:** `(ok bool)`

**Authorization:** Contract owner only

#### set-protocol-fee-rate
Updates the protocol fee rate.

**Parameters:**
- `new-rate` (uint): New fee rate in basis points (max 1000 = 10%)

**Returns:** `(ok bool)`

**Authorization:** Contract owner only

#### set-protocol-treasury
Updates the protocol treasury address.

**Parameters:**
- `new-treasury` (principal): New treasury address

**Returns:** `(ok bool)`

**Authorization:** Contract owner only

#### set-asset-active
Activates or deactivates a specific asset.

**Parameters:**
- `asset-id` (uint): ID of the asset
- `active` (bool): New active state

**Returns:** `(ok bool)`

**Authorization:** Contract owner only

## Development and Testing

### Running Tests

Execute the test suite using Vitest:

```bash
cd AssetMint_contract
npm test
```

Run tests with coverage and cost analysis:

```bash
npm run test:report
```

Run tests in watch mode:

```bash
npm run test:watch
```

### Local Development

Start a local Clarinet console:

```bash
clarinet console
```

Check contract syntax and analysis:

```bash
clarinet check
```

## Deployment

### Deploy to Devnet

1. Configure your deployment settings in `AssetMint_contract/settings/Devnet.toml`

2. Deploy using Clarinet:

```bash
clarinet deploy --devnet
```

### Deploy to Testnet

1. Update `AssetMint_contract/settings/Testnet.toml` with your configuration

2. Ensure you have testnet STX for deployment fees

3. Deploy:

```bash
clarinet deploy --testnet
```

### Deploy to Mainnet

1. Review and update `AssetMint_contract/settings/Mainnet.toml`

2. Thoroughly test on testnet first

3. Ensure sufficient STX for deployment

4. Deploy:

```bash
clarinet deploy --mainnet
```

**Important:** Mainnet deployment is irreversible. Conduct comprehensive security audits before deploying to production.

## Security Considerations

### Collateralization Requirements

- All assets require a minimum 150% collateralization ratio
- Users must maintain sufficient collateral when minting tokens
- Collateral is locked and can only be reclaimed by burning tokens

### Access Controls

- Administrative functions are restricted to the contract owner
- Users can only transfer their own tokens or use approved allowances
- The contract owner can pause operations in emergency situations

### Important Notes

1. **Collateral Transfer**: The current implementation simulates collateral deposits. In production, integrate with actual sBTC token transfers using the sBTC contract's transfer functions.

2. **Price Oracles**: This contract uses a fixed collateral ratio. For assets with variable values, integrate price oracles to maintain healthy collateralization.

3. **Liquidation Mechanism**: Consider implementing automated liquidation for undercollateralized positions if using dynamic collateral ratios.

4. **Audit Requirement**: This contract should undergo professional security audits before mainnet deployment, especially when handling real sBTC collateral.

5. **Emergency Pause**: The contract owner can pause all operations. Implement multi-sig or governance for this control in production.

6. **Reentrancy**: Clarity's design prevents reentrancy attacks by default, but always verify state changes occur before external calls.

7. **Integer Overflow**: Clarity handles integer overflow safely, but verify calculation logic for edge cases with large numbers.

### Best Practices

- Always verify asset exists before operations
- Check user balances and allowances before transfers
- Monitor health ratios to ensure adequate collateralization
- Use multi-signature wallets for contract ownership
- Implement gradual rollout for new features
- Maintain emergency response procedures

## Architecture

### Contract Flow

1. **Asset Creation**: User deposits sBTC collateral and receives tokenized asset
2. **Minting**: Additional collateral allows minting more tokens
3. **Trading**: Tokens can be freely transferred between users
4. **Burning**: Tokens are destroyed, collateral is returned
5. **Governance**: Admin controls for protocol parameters and emergency functions

### Collateral Management

The contract maintains strict accounting of collateral:
- Each asset tracks total collateral locked
- Each user's collateral contribution is recorded
- Collateral can only be reclaimed by burning proportional tokens
- Minimum collateral ratios are enforced on all operations

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is licensed under the ISC License.

## Support

For questions, issues, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check test files for usage examples

## Disclaimer

This smart contract is provided as-is. Users should conduct their own security audits and testing before deploying to mainnet or handling real assets. The authors are not responsible for any losses incurred through the use of this contract.
