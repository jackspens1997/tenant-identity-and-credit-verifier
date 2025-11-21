# Tenant Identity and Credit Verifier

A blockchain-based system for verifying tenant identity, rental history, and payment reputation on the Stacks blockchain. This decentralized solution provides transparent and immutable records for rental applications.

## Overview

The Tenant Identity and Credit Verifier creates a trusted, decentralized registry for tenant rental history and creditworthiness. Landlords and property managers can verify tenant credentials while tenants build portable reputation scores that follow them across rentals.

## Features

- **Decentralized Identity**: Tenant profiles stored on-chain with cryptographic verification
- **Rental History Tracking**: Complete record of past rentals, payment history, and tenancy outcomes
- **Reputation Scoring**: Algorithmic calculation of tenant reliability and credit scores
- **Privacy Controls**: Tenants control who can access their profile data
- **Immutable Records**: Tamper-proof history that builds trust in the rental ecosystem
- **Portable Reputation**: Scores follow tenants across different properties and landlords

## Smart Contracts

### 1. Tenant Profile Registry
Manages tenant identity and rental history:
- Register new tenant profiles with verified identity information
- Store rental history including lease terms and outcomes
- Track payment records and landlord feedback
- Control access permissions for profile data
- Update and verify profile information

### 2. Reputation Score Engine
Calculates and manages decentralized credit scores:
- Compute tenant reliability scores based on rental history
- Factor in payment timeliness and completion rates
- Weight recent activity more heavily than older records
- Provide transparent scoring methodology
- Update scores as new data is added

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd tenant-identity-and-credit-verifier
```

2. Install dependencies:
```bash
npm install
```

### Development

#### Running Tests

Execute the test suite:
```bash
clarinet test
```

#### Checking Contracts

Validate contract syntax:
```bash
clarinet check
```

#### Local Console

Start an interactive Clarinet console:
```bash
clarinet console
```

## Project Structure

```
tenant-identity-and-credit-verifier/
├── contracts/
│   ├── tenant-profile-registry.clar    # Tenant identity and history
│   └── reputation-score-engine.clar    # Credit scoring logic
├── tests/
│   ├── tenant-profile-registry.test.ts # Registry tests
│   └── reputation-score-engine.test.ts # Scoring tests
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml                       # Project configuration
└── package.json                        # Node dependencies
```

## Usage

### Creating a Tenant Profile

Register a new tenant profile:
- Provide identity verification details
- Set initial rental history (if any)
- Configure privacy settings

### Adding Rental History

Landlords can add verified rental records:
- Lease start and end dates
- Payment history and timeliness
- Property condition reports
- Overall tenancy rating

### Checking Reputation Score

Query a tenant's reputation score:
- View overall credit score
- See score components and factors
- Review scoring history over time
- Access score calculation methodology

### Granting Access

Tenants control who sees their data:
- Grant temporary access to prospective landlords
- Revoke access after application process
- Track who has viewed profile
- Set expiration on access grants

## Architecture

The system uses two independent smart contracts:
1. **Tenant Profile Registry**: Stores and manages tenant identity and rental history
2. **Reputation Score Engine**: Computes and tracks reputation scores

Both contracts operate independently without cross-contract calls, ensuring simplicity and security.

## Scoring Methodology

The reputation score considers:
- **Payment History** (40%): On-time rent payments
- **Lease Completion** (25%): Successfully completed leases
- **Property Care** (20%): Condition reports from landlords
- **Rental Duration** (15%): Stability in rental history

Scores range from 0-1000, with recent activity weighted more heavily.

## Privacy & Security

- Tenant-controlled access permissions
- Cryptographic verification of all records
- Read-only public score visibility
- Detailed history requires explicit permission
- Immutable audit trail of all access

## Use Cases

- **Tenant Applications**: Streamline rental applications with verified history
- **Landlord Screening**: Quick verification of tenant credentials
- **Property Management**: Centralized tenant reputation system
- **Credit Building**: Allow tenants to build portable rental credit
- **Dispute Resolution**: Immutable record for resolving conflicts

## Contributing

Contributions are welcome! Please follow these steps:
1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Roadmap

- [ ] Integration with identity verification services
- [ ] Multi-signature landlord verification
- [ ] Dispute resolution mechanism
- [ ] Credit bureau API integration
- [ ] Mobile application for tenant access
- [ ] Machine learning score optimization
