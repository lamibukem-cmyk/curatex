CurateX is a decentralized autonomous organization designed for the art community to collectively curate and verify art exhibitions on the blockchain. Members participate in democratic governance by voting on proposed exhibitions, ensuring only high-quality, community-approved exhibitions receive official verification.

## Overview

CurateX empowers art communities to:
- Propose new art exhibitions with detailed metadata
- Vote democratically on proposed exhibitions
- Verify exhibitions through consensus
- Maintain transparent curation records on-chain
- Build reputation through participation

## Core Features

### Exhibition Proposals
Members can submit exhibition proposals including title, artist information, venue details, and duration. Each proposal enters a voting period where DAO members decide its merit.

### Democratic Voting System
Token-weighted voting ensures fair participation. Members cast votes (approve/reject) on active proposals, with configurable quorum and approval thresholds ensuring meaningful consensus.

### Exhibition Verification
Exhibitions meeting approval criteria receive verified status, creating an immutable record of community-curated art events. Verified exhibitions build the permanent heritage of curated blockchain art.

### Member Participation Tracking
The system tracks each member's voting activity, enabling reputation building and ensuring active community engagement.

## Technical Implementation

Built with Clarity smart contracts on the Stacks blockchain, CurateX provides:
- Secure on-chain storage of exhibition data
- Transparent voting mechanisms
- Immutable verification records
- Efficient state management using Clarity maps and data structures

## Governance Parameters

- **Voting Duration**: Configurable voting period per proposal
- **Quorum Requirement**: Minimum participation threshold
- **Approval Threshold**: Percentage needed for verification
- **Proposal Submission**: Open to DAO members

## Use Cases

1. **Gallery Networks**: Multiple galleries coordinate exhibition schedules
2. **Art Collectives**: Community-driven curation decisions
3. **Virtual Exhibitions**: Metaverse and digital art galleries seeking legitimacy
4. **Art Festival Coordination**: Multi-venue exhibition planning

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js environment
- Stacks wallet for interactions

### Installation

```bash
clarinet check
clarinet test
```

### Deployment

Configure your deployment settings in `settings/` directory for Devnet, Testnet, or Mainnet environments.

## Project Structure

```
curatex/
├── contracts/          # Smart contract files
├── tests/             # Contract test suites
├── settings/          # Network configurations
├── docs/              # Project documentation
└── README.md          # This file
```

## Contributing

CurateX thrives on community participation. Review the documentation in the `/docs` directory for contribution guidelines.

## License

This project is provided for educational and development purposes.
