# Personal Project Scope Creep Visualizer

## Overview

The Personal Project Scope Creep Visualizer is a smart contract system built on the Stacks blockchain using Clarity. This project tracks and visualizes the phenomenon of scope creep in software development projects - documenting how "simple" projects evolve into complex, over-engineered systems before a single line of production code is written.

## Problem Statement

Every developer has experienced the journey from "I'll build a simple todo app" to "distributed real-time collaborative platform with blockchain integration, machine learning, and edge computing capabilities." This system provides transparency and accountability for tracking this natural progression through on-chain data.

## System Architecture

The project consists of two core smart contracts:

### 1. MVP Feature List Inflation Rate Contract
Tracks how the "minimum" viable product grows exponentially before development begins. This contract monitors:
- Initial feature count
- Current feature count
- Inflation percentage over time
- Timeline from conception to first commit

### 2. Technology Stack Overengineering Index Contract
Measures the complexity of the chosen technology stack by counting buzzwords and assessing necessity. Tracks:
- Technology choices (GraphQL, Redis, Kafka, ML frameworks, edge computing, etc.)
- Justification scores for each technology
- Overall overengineering index
- Recommendation system for stack simplification

## Features

- **Immutable Project Tracking**: Store project evolution on-chain for permanent record
- **Feature Inflation Metrics**: Calculate real-time inflation rates of MVP feature lists
- **Technology Complexity Scoring**: Quantify overengineering through stack analysis
- **Transparency**: Public visibility into scope creep patterns
- **Historical Analysis**: Track multiple projects to identify patterns

## Smart Contract Capabilities

Both contracts provide:
- Project registration and initialization
- Incremental feature/technology tracking
- Statistical calculations for scope creep metrics
- Query functions for analysis and reporting
- Owner-controlled administrative functions

## Use Cases

1. **Personal Accountability**: Track your own projects to identify scope creep tendencies
2. **Team Transparency**: Share project evolution with stakeholders
3. **Historical Analysis**: Build a database of scope creep patterns across projects
4. **Educational Tool**: Demonstrate the importance of scope management
5. **Startup Due Diligence**: Evaluate project planning maturity

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest with Clarinet SDK

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Personal-Project-Scope-Creep-Visualizer

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Contract Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet/mainnet
clarinet deploy --testnet
```

## Contract Interaction

### Register a New Project

Track a new project by registering it with initial feature count:

```clarity
(contract-call? .mvp-feature-list-inflation-rate register-project "My Todo App" u5)
```

### Add Features

Document scope creep by adding features:

```clarity
(contract-call? .mvp-feature-list-inflation-rate add-features "My Todo App" u10)
```

### Add Technology

Track technology stack growth:

```clarity
(contract-call? .technology-stack-overengineering-index add-technology "My Todo App" "GraphQL" u3)
```

### Query Metrics

Check current inflation rate:

```clarity
(contract-call? .mvp-feature-list-inflation-rate get-inflation-rate "My Todo App")
```

## Project Structure

```
Personal-Project-Scope-Creep-Visualizer/
├── contracts/
│   ├── mvp-feature-list-inflation-rate.clar
│   └── technology-stack-overengineering-index.clar
├── tests/
│   ├── mvp-feature-list-inflation-rate.test.ts
│   └── technology-stack-overengineering-index.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Development Workflow

1. Create new contracts: `clarinet contract new <contract-name>`
2. Write Clarity code in `contracts/` directory
3. Validate syntax: `clarinet check`
4. Write tests in `tests/` directory
5. Run tests: `npm test`
6. Deploy: `clarinet deploy`

## Best Practices

- Keep contracts simple and focused on core functionality
- Avoid cross-contract calls for this implementation
- Use meaningful variable names and add comments
- Test thoroughly before deployment
- Document all public functions

## Metrics Calculated

### Feature Inflation Rate
```
Inflation Rate = ((Current Features - Initial Features) / Initial Features) × 100
```

### Overengineering Index
```
Overengineering Index = Σ(Technology Complexity Scores) / Technology Count
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run `clarinet check` to validate
5. Submit a pull request

## License

MIT License - See LICENSE file for details

## Acknowledgments

Inspired by every developer who has experienced the journey from "simple CRUD app" to "microservices architecture with event sourcing, CQRS, and blockchain integration."

## Contact

For questions or suggestions, please open an issue on GitHub.

---

**Remember**: The best project is often the one that ships, not the one with the most impressive architecture diagram.
