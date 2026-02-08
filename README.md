A decentralized autonomous organization built on Stacks blockchain that ensures transparency and accountability in NGO project funding through milestone-based fund releases controlled by donor voting.

## Overview

This smart contract system empowers donors to maintain oversight of their contributions by requiring collective approval before funds are released at each project milestone. The DAO operates on a democratic voting mechanism where donors vote to release tranches of funding as NGOs demonstrate completion of predefined project milestones.

## Core Features

### Milestone-Based Funding
- Projects are divided into discrete milestones with allocated budgets
- Funds remain locked until milestone completion is verified
- Sequential milestone progression ensures accountability

### Donor Governance
- Donors receive voting rights proportional to their contributions
- Democratic voting determines milestone approval
- Transparent on-chain voting records

### Project Management
- NGOs can register projects with detailed milestone breakdowns
- Project proposals include funding goals and timeline
- Status tracking throughout project lifecycle

### Treasury Management
- Secure fund custody until milestone approval
- Automated fund distribution upon successful votes
- Refund mechanisms for failed or cancelled projects

## Technical Architecture

### Data Structures

**Projects**: Store complete project information including NGO details, funding goals, current status, and milestone count.

**Milestones**: Track individual milestone data with descriptions, allocated amounts, completion status, and voting results.

**Donations**: Record donor contributions with voting power calculations and refund eligibility.

**Votes**: Maintain voting records for each milestone approval decision.

### Key Functions

#### Project Creation
- `create-project`: NGOs register new projects with basic information
- `add-milestone`: Define project milestones with funding allocations

#### Funding Operations
- `donate-to-project`: Donors contribute funds and gain voting rights
- `release-milestone-funds`: Distribute approved funds to NGO
- `request-refund`: Donors can reclaim funds from cancelled projects

#### Governance
- `vote-on-milestone`: Donors cast approval votes weighted by contribution
- `complete-milestone`: NGOs submit milestones for donor review
- `finalize-milestone`: Execute fund release after successful vote

#### Queries
- `get-project-details`: Retrieve complete project information
- `get-milestone-info`: Access milestone status and voting data
- `get-donor-voting-power`: Check individual donor influence
- `get-project-balance`: View available project treasury

## Usage Workflow

### For NGOs

1. **Register Project**: Create project with title, description, and funding goal
2. **Define Milestones**: Add milestones with specific deliverables and budget allocation
3. **Activate Project**: Open project for donor contributions
4. **Submit Completions**: Mark milestones as complete when deliverables are met
5. **Claim Funds**: Withdraw approved milestone funds after successful votes

### For Donors

1. **Browse Projects**: Review available projects and their milestone plans
2. **Contribute Funds**: Donate to projects that align with your values
3. **Monitor Progress**: Track milestone completion and project status
4. **Vote on Releases**: Approve or reject milestone completions
5. **Request Refunds**: Reclaim contributions if projects are cancelled

## Security Features

- Principal-based access control for NGO operations
- Minimum voting thresholds to prevent premature fund releases
- Time-locks on voting periods for adequate review
- Immutable milestone records for audit trails
- Fund segregation preventing misappropriation

## Contract Parameters

- Minimum project duration: 30 days
- Maximum milestones per project: 20
- Voting period per milestone: 7 days
- Approval threshold: 60% of voting power
- Minimum donation amount: 1 STX

## Development Setup

```bash
# Check contract syntax
clarinet check

# Run test suite
clarinet test

# Deploy to devnet
clarinet integrate
```

## Smart Contract Details

- **Language**: Clarity
- **Blockchain**: Stacks
- **Contract File**: `ngo-accountability-dao.clar`
- **Version**: 1.0.0

## Project Structure

```
ngo-accountability-dao/
├── contracts/
│   └── ngo-accountability-dao.clar
├── tests/
│   └── ngo-accountability-dao.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Future Enhancements

- Multi-signature approval for large fund releases
- Reputation system for NGOs based on successful projects
- Integration with oracles for milestone verification
- Partial refunds for partially completed projects
- Donor delegation mechanisms

## License

MIT License

## Contributing

Contributions welcome. Please ensure all contracts pass `clarinet check` before submitting.
