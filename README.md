# GambleFi

A hybrid protocol combining gambling mechanics with liquidity provision rewards on the Stacks blockchain.

## Overview

GambleFi is a decentralized gambling protocol that allows users to participate in provably fair coin flip games while enabling liquidity providers to earn rewards from the house edge. Built on Stacks using Clarity smart contracts, GambleFi creates a sustainable ecosystem where gamblers can enjoy transparent games and liquidity providers earn passive income from protocol fees.

## Features

- **Coin Flip Gambling**: Fair 50/50 coin flip games with transparent outcomes
- **Liquidity Pool Management**: Decentralized liquidity provision with proportional share-based system
- **Automated Reward Distribution**: Liquidity providers earn from a 2% house edge on all bets
- **Risk Management**: Maximum bet size limited to 5% of total pool liquidity
- **User Statistics Tracking**: Comprehensive tracking of user gambling activity
- **Protocol Analytics**: Real-time protocol statistics and performance metrics
- **Share-Based System**: Fair distribution of rewards proportional to liquidity contributions

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Protocol Parameters
- **House Edge**: 2% (200 basis points)
- **Max Bet Size**: 5% of total liquidity pool
- **Payout Ratio**: 2x on winning bets (after house edge)
- **Randomness**: Pseudo-random using block height and transaction sender (see security notes)

### Contract Architecture

The GambleFi contract manages:
- Total liquidity pool (STX)
- Liquidity provider positions with share-based accounting
- User gambling statistics
- Protocol fees and reward distribution
- Bet placement and outcome generation

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GambleFi
```

2. Navigate to the contract directory:
```bash
cd GambleFi_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet check to verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### For Liquidity Providers

#### Initialize the Protocol (Owner Only)
```clarity
(contract-call? .GambleFi initialize u1000000000)
;; Initializes contract with 1,000 STX (in microSTX)
```

#### Add Liquidity
```clarity
(contract-call? .GambleFi add-liquidity u500000000)
;; Adds 500 STX to the liquidity pool
;; Returns: {shares: uint, total-shares: uint}
```

#### Check Your Position
```clarity
(contract-call? .GambleFi get-liquidity-position tx-sender)
;; Returns: {amount: uint, shares: uint, rewards-claimed: uint, deposit-block: uint}
```

#### Check Pending Rewards
```clarity
(contract-call? .GambleFi get-pending-rewards tx-sender)
;; Returns: uint (amount of unclaimed rewards)
```

#### Claim Rewards
```clarity
(contract-call? .GambleFi claim-rewards)
;; Transfers accumulated rewards to your wallet
```

#### Remove Liquidity
```clarity
(contract-call? .GambleFi remove-liquidity u250)
;; Removes liquidity by burning 250 shares
;; Returns: {amount: uint, remaining-shares: uint}
```

### For Gamblers

#### Place a Bet
```clarity
(contract-call? .GambleFi place-bet u100000000 u0)
;; Places 100 STX bet on heads (u0)
;; Choice: u0 = heads, u1 = tails
;; Returns: {won: bool, payout: uint, random-value: uint, choice: uint}
```

#### Check Your Stats
```clarity
(contract-call? .GambleFi get-user-stats tx-sender)
;; Returns: {total-wagered: uint, total-won: uint, total-lost: uint, bets-placed: uint}
```

#### Check Maximum Bet
```clarity
(contract-call? .GambleFi calculate-max-bet)
;; Returns: uint (maximum allowed bet amount)
```

### Protocol Analytics

#### Get Protocol Statistics
```clarity
(contract-call? .GambleFi get-protocol-stats)
;; Returns: {
;;   total-liquidity: uint,
;;   total-bets: uint,
;;   total-volume: uint,
;;   protocol-fees: uint,
;;   total-shares: uint
;; }
```

#### Check Total Liquidity
```clarity
(contract-call? .GambleFi get-total-liquidity)
;; Returns: uint (total STX in liquidity pool)
```

#### Check Initialization Status
```clarity
(contract-call? .GambleFi is-contract-initialized)
;; Returns: bool
```

## Contract Functions Documentation

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|
| `get-total-liquidity` | None | `uint` | Returns total STX in the liquidity pool |
| `get-protocol-stats` | None | `{...}` | Returns comprehensive protocol statistics |
| `get-liquidity-position` | `principal` | `{...}` | Returns liquidity provider position details |
| `get-user-stats` | `principal` | `{...}` | Returns user gambling statistics |
| `calculate-max-bet` | None | `uint` | Calculates current maximum bet amount |
| `get-pending-rewards` | `principal` | `uint` | Calculates unclaimed rewards for a provider |
| `is-contract-initialized` | None | `bool` | Checks if contract has been initialized |

### Public Functions

| Function | Parameters | Access | Description |
|----------|-----------|--------|-------------|
| `initialize` | `initial-liquidity: uint` | Owner Only | Initializes contract with initial liquidity |
| `add-liquidity` | `amount: uint` | Anyone | Adds liquidity to the pool, receives shares |
| `remove-liquidity` | `shares-to-remove: uint` | Providers | Removes liquidity by burning shares |
| `claim-rewards` | None | Providers | Claims accumulated rewards from house edge |
| `place-bet` | `amount: uint, choice: uint` | Anyone | Places a coin flip bet (u0=heads, u1=tails) |

### Private Functions

| Function | Purpose |
|----------|---------|
| `generate-random-outcome` | Generates pseudo-random outcome (0 or 1) using block data |
| `buff-to-uint-simple` | Converts buffer to uint for randomness calculation |

## Deployment Guide

### Deploy to Devnet

1. Configure your deployment settings in `GambleFi_contract/settings/Devnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --devnet
```

### Deploy to Testnet

1. Update `GambleFi_contract/settings/Testnet.toml` with your configuration

2. Ensure you have testnet STX in your wallet

3. Deploy:
```bash
clarinet deployments apply --testnet
```

### Deploy to Mainnet

1. Update `GambleFi_contract/settings/Mainnet.toml`

2. Ensure you have sufficient mainnet STX for deployment

3. Deploy:
```bash
clarinet deployments apply --mainnet
```

4. Initialize the contract:
```bash
# Use Stacks CLI or wallet to call initialize function with initial liquidity
```

### Post-Deployment Steps

1. Initialize the contract by calling `initialize` with initial liquidity amount
2. Verify the contract on a Stacks explorer
3. Test all functions with small amounts before promoting
4. Monitor the liquidity pool and protocol statistics

## Security Notes

### Randomness Considerations

The current implementation uses **pseudo-random number generation** based on:
- Block height
- Transaction sender
- SHA-256 hashing

**IMPORTANT**: This approach is NOT cryptographically secure for production gambling applications. The randomness can potentially be predicted or manipulated by miners or through transaction ordering.

**Recommendations for Production**:
- Implement Verifiable Random Function (VRF) integration
- Use Chainlink VRF or similar oracle service
- Consider commit-reveal schemes for additional security
- Implement time-delayed bet resolution

### Smart Contract Security

- **Owner Privileges**: Contract owner can only initialize the contract once with initial liquidity
- **Liquidity Protection**: Maximum bet size prevents pool drainage (5% limit)
- **Reentrancy**: Clarity's design prevents reentrancy attacks
- **Integer Overflow**: Clarity prevents integer overflow/underflow
- **Access Control**: Appropriate assertions for function access

### Best Practices for Users

**For Liquidity Providers**:
- Understand that you are exposed to variance risk from gambling outcomes
- Monitor your position and rewards regularly
- Be aware that large bets can temporarily impact liquidity
- Consider the long-term house edge advantage

**For Gamblers**:
- Never bet more than you can afford to lose
- Understand the 2% house edge on all bets
- Maximum bet size is limited to 5% of pool liquidity
- Outcomes are deterministic based on on-chain data

### Audit Status

This contract has NOT been professionally audited. Use at your own risk.

**Recommended Actions**:
- Conduct thorough testing on testnet
- Perform security audit before mainnet deployment
- Start with limited liquidity and bet sizes
- Monitor contract activity closely

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| `u100` | `err-owner-only` | Function can only be called by contract owner |
| `u101` | `err-insufficient-balance` | Insufficient balance or position |
| `u102` | `err-insufficient-liquidity` | Insufficient liquidity in pool |
| `u103` | `err-invalid-amount` | Invalid amount provided (must be > 0) |
| `u104` | `err-bet-too-high` | Bet exceeds maximum allowed (5% of pool) |
| `u105` | `err-already-initialized` | Contract already initialized |
| `u106` | `err-not-initialized` | Contract not yet initialized |
| `u107` | `err-invalid-choice` | Invalid bet choice (must be u0 or u1) |

## Economics

### Revenue Model

1. **House Edge**: 2% fee on all bets
2. **Fee Distribution**: 100% of house edge goes to liquidity providers
3. **Share-Based Rewards**: Proportional to liquidity contribution

### Example Calculations

**Bet Calculation**:
- User bets: 100 STX
- House edge (2%): 2 STX
- Net bet amount: 98 STX
- Win payout: 196 STX (98 * 2)
- Loss: User loses 100 STX, pool gains 100 STX

**Liquidity Provider Returns**:
- Pool size: 10,000 STX
- Your share: 1,000 STX (10%)
- Total fees collected: 100 STX
- Your rewards: 10 STX (10% of fees)

## Development

### Project Structure

```
GambleFi/
├── GambleFi_contract/
│   ├── contracts/
│   │   └── GambleFi.clar          # Main smart contract
│   ├── settings/
│   │   ├── Devnet.toml            # Devnet configuration
│   │   ├── Testnet.toml           # Testnet configuration
│   │   └── Mainnet.toml           # Mainnet configuration
│   ├── Clarinet.toml              # Clarinet project configuration
│   ├── package.json               # Node dependencies
│   └── tsconfig.json              # TypeScript configuration
└── README.md                      # This file
```

### Testing

Create test files in `GambleFi_contract/tests/`:

```clarity
;; Example test structure
(define-test test-initialize
  (contract-call? .GambleFi initialize u1000000000)
  ;; Assert successful initialization
)
```

Run tests:
```bash
clarinet test
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

[Specify your license here]

## Disclaimer

This software is provided "as is" without warranty of any kind. Gambling involves risk of loss. The protocol uses pseudo-random number generation which may not be suitable for production use without additional security measures. Users should conduct their own security audits and risk assessments before deploying or interacting with this contract on mainnet.

## Contact

[Add contact information or links to community channels]

## Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Hiro Platform](https://www.hiro.so/)
