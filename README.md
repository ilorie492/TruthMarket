# TruthMarket

**A Decentralized Truth Discovery Platform on Stacks Blockchain**

TruthMarket is an innovative smart contract platform that harnesses collective intelligence to discover and crystallize truth through economic incentives. By allowing participants to channel conviction into propositions about future events or claims, TruthMarket creates a self-governing oracle system where truth emerges through market dynamics.

## Core Concepts

### Truth Propositions
- **Hypothesis Statements**: Clear, verifiable claims about future events or current states
- **Narrative Context**: Rich contextual information providing background and nuance
- **Crystallization Blocks**: Predetermined timepoints when truth can be verified
- **Outcome Paths**: Multiple possible resolutions for each proposition

### Conviction Mechanics
- **Truth Seekers**: Participants who channel conviction into propositions
- **Conviction Pools**: Aggregated stakes for each possible outcome
- **Minimum Conviction Threshold**: 100,000 microSTX per conviction
- **Oracle Commission**: 2% platform fee for maintaining truth infrastructure

### Truth Crystallization
- **Truth Arbiter**: Designated oracle responsible for verifying outcomes
- **Automatic Resolution**: Time-based crystallization when arbiters are unavailable
- **Dominant Outcome Discovery**: Algorithmic resolution based on conviction distribution
- **Reward Distribution**: Proportional rewards for accurate truth seekers

## Key Features

### Forge Truth Propositions
Create new propositions with detailed hypotheses and multiple outcome possibilities.

```clarity
(forge-truth-proposition 
  "Bitcoin will reach $100,000 by December 31, 2025"
  "Analysis of market conditions, institutional adoption, and regulatory environment"
  u2164800  ;; Block height for Dec 31, 2025
  (list "Yes - $100K+" "No - Below $100K" "Invalidated"))
```

### Channel Conviction
Stake STX tokens on specific outcomes to express conviction in truth.

```clarity
(channel-conviction 
  u1        ;; Proposition ID
  u0        ;; Outcome index (Yes - $100K+)
  u500000)  ;; Conviction amount in microSTX
```

### Extract Conviction
Withdraw partial stakes before truth crystallization for risk management.

```clarity
(extract-partial-conviction 
  u1        ;; Proposition ID
  u0        ;; Outcome index
  u100000)  ;; Extraction amount
```

### Harvest Truth Rewards
Claim proportional rewards after truth crystallization.

```clarity
(harvest-truth-rewards u1)  ;; Proposition ID
```

## Architecture

### Data Structures

**Proposition Ledger**
- Stores core proposition metadata and conviction pools
- Tracks crystallization status and verified outcomes
- Maintains nullification states for invalid propositions

**Conviction Registry**
- Maps truth seekers to their conviction allocations
- Enables granular tracking of individual stakes
- Facilitates precise reward calculations

**Outcome Possibilities**
- Defines potential resolution paths for each proposition
- Supports up to 20 distinct outcomes per proposition
- Enables complex multi-outcome scenarios

### Security Features

- **Authorization Controls**: Truth arbiter permissions for critical operations
- **Conviction Validation**: Minimum thresholds and balance verification
- **State Protection**: Prevention of double-crystallization and invalid operations
- **Automated Safeguards**: Time-based resolution fallbacks

## Usage Examples

### Creating a Weather Proposition
```clarity
(forge-truth-proposition
  "Temperature in Lagos will exceed 35°C on August 20, 2025"
  "Based on historical weather patterns and current climate projections"
  u2160000
  (list "Above 35°C" "35°C or below" "Data unavailable"))
```

### Sports Event Proposition
```clarity
(forge-truth-proposition
  "Nigeria will qualify for 2026 World Cup"
  "Assessment of team performance, qualification pathway, and regional competition"
  u2200000
  (list "Qualified" "Not qualified" "Tournament cancelled"))
```

### Technology Adoption
```clarity
(forge-truth-proposition
  "Stacks will process over 1M transactions in Q4 2025"
  "Analysis of network growth, DeFi adoption, and ecosystem development"
  u2180000
  (list "Over 1M transactions" "Under 1M transactions" "Network issues"))
```

## Development

### Prerequisites
- Clarinet CLI for local development
- Stacks wallet for testnet deployment
- Understanding of Clarity smart contract language

### Local Testing
```bash
clarinet console
>> (contract-call? .truthmarket forge-truth-proposition ...)
```

### Deployment
```bash
clarinet deploy --testnet


## Contributing

TruthMarket welcomes contributions from developers, economists, and truth seekers who believe in decentralized knowledge discovery. Please review our contribution guidelines and join our community of builders.
