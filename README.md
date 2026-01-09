A blockchain-based investment platform enabling community-driven funding for environmentally sustainable startups. Investors stake STX tokens to back eco-friendly ventures and receive proportional revenue distributions directly on-chain.

## Overview

This platform connects environmentally conscious investors with green startups seeking capital. Through transparent blockchain mechanics, stakeholders can fund sustainable businesses, track campaign progress, and automatically receive revenue shares based on their investment proportions.

## Core Functionality

### Campaign Management
- Startup founders launch funding campaigns with specific capital targets and duration
- Each campaign includes detailed environmental impact metrics and business projections
- Campaigns operate within defined time windows with clear funding goals

### Investment Mechanics
- Investors stake STX tokens into active campaigns
- Minimum and maximum investment thresholds ensure fair participation
- Staking positions are tracked individually with timestamped records
- Investors can withdraw from unsuccessful campaigns after deadline passes

### Revenue Distribution
- Successful startups deposit revenue shares into the contract
- Revenue automatically distributes proportionally to all campaign investors
- Real-time tracking of accumulated earnings per investor
- Instant withdrawal mechanism for claimed revenue portions

### Governance Controls
- Campaign creators maintain oversight of their funding rounds
- Administrative functions for pausing campaigns during emergencies
- Status tracking across multiple states (active, funded, failed, completed)
- Transparent reporting of total funds raised and investor counts

## Technical Architecture

Built entirely in Clarity smart contract language on the Stacks blockchain. The system maintains:
- Campaign registry with comprehensive metadata
- Investor position tracking with precise stake amounts
- Revenue pool accounting per campaign
- Immutable audit trail of all transactions

## Security Features

- Owner-only functions for sensitive campaign operations
- Time-locked withdrawals preventing premature fund access
- Validation checks on all state transitions
- Protected revenue distribution calculations

## Use Cases

1. **Solar Energy Startups**: Fund installation companies bringing renewable power to underserved communities
2. **Sustainable Agriculture**: Back organic farming operations using regenerative practices
3. **Circular Economy Ventures**: Support businesses eliminating waste through innovative recycling
4. **Green Transportation**: Invest in electric vehicle infrastructure or eco-friendly logistics
5. **Carbon Offset Projects**: Finance reforestation and carbon capture initiatives

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for testing transactions

### Setup
```bash
clarinet check
clarinet test
```

### Deployment
Deploy to Stacks testnet or mainnet following standard Clarinet deployment procedures.

## Contract Interface

### Public Functions
- `launch-campaign`: Start new funding campaign
- `invest-in-campaign`: Stake tokens into active campaign
- `finalize-campaign`: Close campaign when target reached or deadline passed
- `distribute-revenue`: Deposit revenue share for distribution
- `claim-earnings`: Withdraw accumulated revenue share
- `refund-investment`: Recover stake from failed campaign

### Read-Only Functions
- `get-campaign-details`: Retrieve campaign information
- `get-investor-stake`: Check investment amount
- `get-pending-earnings`: View claimable revenue
- `get-campaign-statistics`: Access funding metrics

## Environmental Impact Tracking

Each campaign records projected sustainability metrics:
- Estimated carbon reduction (tons CO2)
- Clean energy generation capacity (kWh)
- Waste diverted from landfills (tons)
- Communities served
- Biodiversity preservation areas (hectares)

## Revenue Model

Startups commit to sharing percentage of revenue with platform investors:
- Typical range: 5-20% of gross revenue
- Duration: 12-60 months post-funding
- Frequency: Monthly or quarterly distributions
- Automated on-chain settlement

## Investor Protection

- Funds locked until campaign deadline or success threshold
- Automatic refunds for unsuccessful campaigns
- Transparent tracking of all capital flows
- No central authority can access investor funds

## Future Enhancements

- Multi-token support for diverse payment options
- Milestone-based fund release for reduced risk
- Secondary market for investment positions
- Reputation scoring for startup founders
- Integration with carbon credit registries

## License

MIT License - Open source for maximum ecosystem benefit

## Contributing

Community contributions welcome. Focus areas:
- Additional validation logic
- Gas optimization
- Enhanced reporting functions
- Integration tools

## Support

For questions or issues, consult Clarinet documentation or reach out to the development community.
