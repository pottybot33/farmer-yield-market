
A decentralized prediction market platform built on Stacks blockchain that allows farmers and investors to create and participate in transparent speculation on seasonal agricultural yields.

## Overview

This smart contract system provides a trustless marketplace where:

- **Farmers** can create prediction markets for their expected crop yields
- **Investors** can speculate on yield outcomes by purchasing prediction shares
- **Oracles** (designated resolvers) report actual yield results
- **Participants** claim rewards based on correct predictions

## Core Features

### Market Creation
Farmers or market makers can establish prediction markets specifying:
- Crop type and growing season
- Prediction deadline (when betting closes)
- Resolution deadline (when actual yields are reported)
- Binary or multi-outcome yield predictions
- Initial liquidity pools

### Prediction Mechanisms
- Purchase shares representing different yield outcomes (low, medium, high)
- Share prices automatically adjust based on market participation
- Transparent odds calculated from total pool distributions
- Locked positions until market resolution

### Settlement Process
- Designated resolvers report actual yield data
- Winning predictions receive proportional payouts
- Automated distribution of rewards
- Failed or invalid markets allow full refunds

### Economic Model
- Platform fees on winning payouts (configurable)
- Liquidity provider incentives
- Anti-manipulation safeguards
- Time-locked commitments

## Market Lifecycle

1. **Creation**: Market established with parameters
2. **Active**: Participants purchase prediction shares
3. **Closed**: Deadline reached, no new positions
4. **Resolved**: Actual yield reported by oracle
5. **Settled**: Winners claim proportional rewards

## Data Structures

### Market Record
- Unique market ID
- Creator principal
- Crop details and metadata
- Outcome options and pools
- Deadlines and status flags
- Resolution data

### Position Record
- Participant principal
- Market ID and outcome choice
- Share amount purchased
- Entry price and timestamp
- Claim status

## Security Features

- Time-lock mechanisms prevent premature actions
- Owner-only resolution rights
- Validated state transitions
- Overflow protection on calculations
- Emergency pause functionality

## Use Cases

- **Risk Management**: Farmers hedge against poor yields
- **Investment Opportunity**: Speculators profit from agricultural knowledge
- **Price Discovery**: Market-driven yield expectations
- **Data Collection**: Historical yield prediction accuracy

## Technical Stack

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token Standard**: STX for settlements
- **Development**: Clarinet CLI

## Getting Started

1. Deploy contract to Stacks blockchain
2. Initialize platform parameters
3. Create first prediction market
4. Invite participants to speculate
5. Designate trusted yield resolvers
6. Monitor markets and claim rewards

## Contract Functions

### Public Functions
- `create-market`: Establish new yield prediction market
- `purchase-shares`: Buy prediction outcome shares
- `resolve-market`: Report actual yield (oracle only)
- `claim-rewards`: Collect winnings after resolution
- `cancel-market`: Emergency cancellation (creator only)

### Read-Only Functions
- `get-market-details`: Fetch market information
- `get-user-position`: Check participant holdings
- `calculate-payout`: Preview potential winnings
- `get-market-odds`: Current probability distribution
- `get-platform-stats`: Overall system metrics

## Governance

Platform fee adjustments and trusted oracle management controlled by contract owner with potential for future DAO governance.

## Future Enhancements

- Multi-crop portfolio markets
- Weather data integration
- Reputation scoring for oracles
- Cross-season yield derivatives
- Mobile-friendly interface

---

**Disclaimer**: Prediction markets involve financial risk. Participants should conduct thorough research and only invest amounts they can afford to lose.
