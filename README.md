# Gym Membership Justifier

A blockchain-based smart contract system that calculates cost-per-visit metrics to help you track your gym membership value and make data-driven decisions about your fitness commitments.

## Overview

The Gym Membership Justifier is a Clarity smart contract project built on the Stacks blockchain that provides a transparent and immutable way to track gym membership costs, visits, and calculate real value over time. This system helps users understand their gym usage patterns and justify (or question) their membership expenses.

## Features

### Core Functionality

- **Membership Tracking**: Record and manage gym membership details including costs, start dates, and membership types
- **Visit Logging**: Track each gym visit with timestamps for accurate usage analysis
- **Cost Analysis**: Automatic calculation of cost-per-visit metrics
- **Resolution Tracking**: Monitor fitness goal decay patterns with exponential falloff predictions
- **Scenario Simulation**: Pre-generate realistic scenarios to understand usage patterns

## Smart Contracts

### 1. new-year-resolution-decay-tracker

This contract implements an exponential falloff algorithm that predicts gym usage patterns over time, particularly focusing on the common phenomenon of declining gym attendance after New Year's resolutions.

**Key Features:**
- Track individual user resolution start dates
- Record visit frequency over time
- Calculate decay rates based on actual attendance
- Predict future attendance patterns
- Generate motivation scores based on consistency

**Main Functions:**
- Initialize user resolution tracking
- Log gym visits with timestamps
- Calculate decay coefficients
- Predict abandonment dates
- Generate progress reports

### 2. locker-room-awkwardness-simulator

This contract generates realistic scenarios and usage predictions to help users understand barriers to gym attendance and make informed decisions about their membership.

**Key Features:**
- Simulate various gym attendance scenarios
- Calculate likelihood of continued usage
- Track awkwardness factors and social barriers
- Generate personalized recommendations
- Provide justification metrics for staying home vs. going to gym

**Main Functions:**
- Initialize user profiles
- Generate scenario simulations
- Calculate social barrier scores
- Provide attendance recommendations
- Track decision patterns

## Architecture

The system consists of two independent smart contracts that work with separate data structures:

```
Gym-Membership-Justifier/
├── contracts/
│   ├── new-year-resolution-decay-tracker.clar
│   └── locker-room-awkwardness-simulator.clar
├── tests/
├── settings/
└── Clarinet.toml
```

## Data Types

The contracts use the following Clarity data types:

- `uint`: For numeric values (costs, visit counts, timestamps)
- `principal`: For user identification
- `bool`: For status flags
- `string-ascii`: For descriptive text
- `maps`: For storing user-specific data
- `optional`: For nullable values

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for testing)
- Git

### Setup

1. Clone the repository:
```bash
git clone https://github.com/mullerabba59-svg/Gym-Membership-Justifier.git
cd Gym-Membership-Justifier
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage

### Deploying Contracts

Deploy to Stacks testnet or mainnet using Clarinet:

```bash
clarinet deploy --testnet
```

### Interacting with Contracts

Example interactions using Clarinet console:

```clarity
;; Initialize resolution tracking
(contract-call? .new-year-resolution-decay-tracker initialize-resolution)

;; Log a gym visit
(contract-call? .new-year-resolution-decay-tracker log-visit)

;; Get decay prediction
(contract-call? .new-year-resolution-decay-tracker get-decay-prediction tx-sender)
```

## Development

### Running Tests

```bash
npm test
```

### Checking Contract Syntax

```bash
clarinet check
```

### Local Development

Use Clarinet's integrated development environment:

```bash
clarinet integrate
```

## Project Structure

- **contracts/**: Contains all Clarity smart contract files
- **tests/**: Unit and integration tests
- **settings/**: Configuration files for different networks (Mainnet, Testnet, Devnet)
- **Clarinet.toml**: Project configuration file

## Smart Contract Design Principles

1. **No Cross-Contract Calls**: Each contract operates independently
2. **No Trait Usage**: Simplified implementation without trait dependencies
3. **Clean Data Structures**: Efficient use of maps and data-vars
4. **Error Handling**: Comprehensive error responses for all edge cases
5. **Gas Optimization**: Efficient function implementations

## Use Cases

- **Personal Fitness Tracking**: Monitor your own gym usage patterns
- **Membership Evaluation**: Decide whether to renew or cancel memberships
- **Goal Setting**: Set realistic fitness goals based on historical data
- **Financial Planning**: Understand the true cost of fitness commitments
- **Behavioral Analysis**: Identify patterns that lead to gym abandonment

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## Security Considerations

- All monetary values are stored as unsigned integers to prevent overflow
- Principal-based authentication ensures data privacy
- Read-only functions allow safe data querying
- Input validation on all public functions

## Future Enhancements

- Integration with wearable fitness devices
- Social features for group motivation
- Reward mechanisms for consistent attendance
- Mobile app interface
- Multi-gym membership support

## License

MIT License - feel free to use this project for your own gym tracking needs!

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Acknowledgments

Built with Clarity and Clarinet on the Stacks blockchain.

---

**Remember**: The first step is showing up. Let this tool help you stay accountable to your fitness goals! 💪
