# Feature-Creep-Firewall

> Blocks 'one small tweak' from becoming a quarter.

## Overview

Feature-Creep-Firewall is a blockchain-based smart contract system designed to protect software development projects from the insidious expansion of scope creep. Built on the Stacks blockchain using Clarity smart contracts, this system provides on-chain mechanisms to flag hidden requirements, validate realistic timelines, and maintain project boundaries.

## The Problem

Software projects frequently suffer from:
- **Hidden Requirements**: "Simple" suggestions that mask complex implementation work
- **Optimistic Estimates**: "Easy" tasks that balloon into multi-week efforts
- **Scope Expansion**: "One small tweak" that derails entire sprints
- **Timeline Delusion**: Disconnect between stakeholder expectations and development reality

## The Solution

Feature-Creep-Firewall provides two core smart contracts that work together to maintain project sanity:

### 1. Scope-Creep-Sentinel
Flags requirements disguised as suggestions by:
- Tracking feature requests and their complexity scores
- Identifying patterns of scope expansion
- Providing historical data on requirement changes
- Creating immutable records of project boundaries

### 2. Deadline-Reality-Checker
Translates 'easy' into hours and tears by:
- Recording time estimates vs actual delivery times
- Building calibration models for realistic forecasting
- Tracking complexity multipliers across different task types
- Providing data-driven pushback against optimistic timelines

## Architecture

```
┌─────────────────────────────────────┐
│   Feature-Creep-Firewall System     │
├─────────────────────────────────────┤
│                                     │
│  ┌─────────────────────────────┐   │
│  │  scope-creep-sentinel       │   │
│  │  - Feature tracking         │   │
│  │  - Complexity scoring       │   │
│  │  - Boundary enforcement     │   │
│  └─────────────────────────────┘   │
│                                     │
│  ┌─────────────────────────────┐   │
│  │  deadline-reality-checker   │   │
│  │  - Time estimation          │   │
│  │  - Actual vs estimate       │   │
│  │  - Historical calibration   │   │
│  └─────────────────────────────┘   │
│                                     │
└─────────────────────────────────────┘
```

## Use Cases

### For Development Teams
- **Evidence-Based Planning**: Use historical data to provide realistic estimates
- **Scope Protection**: Document and track all changes to project requirements
- **Accountability**: Create immutable records of commitments and changes

### For Project Managers
- **Risk Management**: Early detection of scope creep patterns
- **Stakeholder Communication**: Data-backed explanations for timeline adjustments
- **Resource Planning**: Better forecasting based on calibrated estimates

### For Stakeholders
- **Transparency**: Clear visibility into project complexity and progress
- **Trust**: Verifiable records of estimates, changes, and delivery
- **Alignment**: Shared understanding of what's "easy" vs. complex

## Key Features

- **Immutable Records**: All estimates and requirements stored on-chain
- **Pattern Detection**: Automatic identification of scope creep indicators
- **Historical Analysis**: Learn from past projects to improve future estimates
- **Zero Trust**: No single party can manipulate historical data
- **Decentralized**: No central authority controlling the records

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/hassanmusa52126-spec/Feature-Creep-Firewall.git

# Navigate to project directory
cd Feature-Creep-Firewall

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Running Tests

```bash
npm test
```

### Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contract Interfaces

### scope-creep-sentinel

**Public Functions:**
- `register-feature`: Record a new feature request
- `update-complexity`: Adjust complexity score
- `flag-creep`: Mark a requirement as scope creep
- `get-feature-history`: Retrieve feature change history

### deadline-reality-checker

**Public Functions:**
- `record-estimate`: Log initial time estimate
- `record-actual`: Log actual completion time
- `calculate-multiplier`: Compute reality adjustment factor
- `get-calibration-data`: Retrieve historical accuracy data

## Contributing

We welcome contributions! This project itself is protected by Feature-Creep-Firewall principles:

1. All feature requests must include complexity estimates
2. Changes are tracked and reviewed for scope creep
3. Timeline estimates are calibrated against historical data

## License

MIT License - See LICENSE file for details

## Support

For questions, issues, or suggestions:
- Open an issue on GitHub
- Contact: hassanmusa52126@gmail.com

## Acknowledgments

Built for developers, by developers who have survived too many "quick changes" that weren't quick at all.

---

**Remember**: The only thing harder than estimating software is explaining why the estimate was wrong. Feature-Creep-Firewall helps with both.
