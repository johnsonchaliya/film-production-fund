
## Overview

The Film Production Fund smart contract enables transparent, decentralized film financing. Filmmakers create funding campaigns for their projects, investors contribute STX tokens, and profits from film sales are automatically distributed proportionally to all investors.

## Key Features

- **Campaign Creation**: Filmmakers establish funding campaigns with targets and deadlines
- **Investor Participation**: Contributors fund films and receive proportional ownership shares
- **Automatic Profit Distribution**: Sales revenue is split among investors based on their stake
- **Campaign Management**: Track funding progress, deadlines, and completion status
- **Refund Mechanism**: Failed campaigns return funds to investors
- **Transparent Accounting**: All transactions and balances are recorded on-chain

## How It Works

1. **Filmmaker** creates a campaign with funding goal and deadline
2. **Investors** contribute STX during the funding period
3. **Campaign** reaches goal or deadline passes
4. **Successful campaigns** allow filmmakers to withdraw funds for production
5. **Film sales** are recorded and profits distributed automatically
6. **Failed campaigns** enable investors to withdraw their contributions

## Contract Functions

### Public Functions

- `create-campaign` - Start a new film funding campaign
- `invest-in-film` - Contribute funds to an active campaign
- `finalize-campaign` - Complete funding period and activate campaign
- `record-sale` - Log film sales and distribute profits
- `withdraw-funds` - Filmmaker withdraws raised capital
- `claim-refund` - Investors reclaim funds from failed campaigns
- `withdraw-profits` - Investors collect their earnings

### Read-Only Functions

- `get-campaign-details` - Retrieve campaign information
- `get-investor-stake` - Check investor's ownership percentage
- `get-investor-profit-balance` - View available profits
- `get-total-raised` - See total funds raised for a campaign
- `get-campaign-status` - Check if campaign is active/finalized

## Data Structures

**Campaigns**: Stores funding goal, deadline, raised amount, filmmaker address, and status  
**Investments**: Maps investor contributions to specific campaigns  
**Profit Balances**: Tracks claimable earnings for each investor per campaign

## Security Features

- Owner-only campaign creation and management
- Deadline enforcement for contributions
- Funding goal verification before finalization
- Profit distribution based on exact contribution ratios
- Protected withdrawal functions with validation checks

## Development

Built with Clarity smart contract language for Stacks blockchain. Tested using Clarinet development environment.

## Use Cases

- Independent film financing
- Documentary crowdfunding
- Short film production pools
- Film festival project funding
- International co-production financing
