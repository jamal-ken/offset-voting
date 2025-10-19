# Offset Voting

A decentralized carbon credit voting system for environmental project funding decisions on the Stacks blockchain.

## Description

Offset Voting is a smart contract that enables carbon credit holders to participate in decentralized governance for environmental project funding. The contract implements a voting mechanism where voting power is proportional to the amount of carbon credits held by each participant. This ensures that stakeholders with more skin in the game have proportional influence over funding decisions.

## Features

- **Carbon Credit Registration**: Users can register their carbon credit holdings to participate in governance
- **Proposal Creation**: Carbon credit holders with sufficient credits can create funding proposals
- **Weighted Voting**: Voting power is proportional to carbon credits held
- **Time-Bounded Proposals**: Each proposal has a defined voting period
- **Transparent Results**: All proposal details and voting results are publicly accessible
- **Proposal Conclusion**: Automated determination of proposal outcomes based on simple majority
- **Vote Tracking**: Prevention of double voting with comprehensive vote tracking
- **Read-Only Queries**: Multiple read-only functions for querying contract state

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3.0
- **Contract Version**: 1.0.0
- **Minimum Credits to Propose**: 100 carbon credits
- **Proposal Duration**: 1440 blocks (~10 days, assuming ~10 minute blocks)
- **Voting Mechanism**: Simple majority (votes-for > votes-against)

### Data Structures

**Carbon Credits Map**
```clarity
(define-map carbon-credits principal uint)
```
Tracks carbon credit balances for each principal.

**Proposals Map**
```clarity
(define-map proposals uint {...})
```
Stores proposal details including:
- proposer (principal)
- title (string-ascii 100)
- description (string-ascii 500)
- funding-amount (uint)
- start-block (uint)
- end-block (uint)
- votes-for (uint)
- votes-against (uint)
- concluded (bool)
- approved (bool)

**Votes Map**
```clarity
(define-map votes {proposal-id, voter} {...})
```
Tracks individual votes with voting power for each proposal.

### Error Codes

- `u100` - ERR-NOT-AUTHORIZED: Unauthorized action
- `u101` - ERR-PROPOSAL-NOT-FOUND: Proposal does not exist
- `u102` - ERR-PROPOSAL-EXPIRED: Proposal voting period has ended
- `u103` - ERR-PROPOSAL-CONCLUDED: Proposal already concluded
- `u104` - ERR-ALREADY-VOTED: User has already voted on this proposal
- `u105` - ERR-INSUFFICIENT-CREDITS: Insufficient carbon credits
- `u106` - ERR-INVALID-AMOUNT: Invalid amount provided
- `u107` - ERR-PROPOSAL-ACTIVE: Proposal is still active

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed on your system
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd offset-voting
```

2. Navigate to the contract directory:
```bash
cd offset-voting_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register Carbon Credits

Before participating in governance, users must register their carbon credits:

```clarity
(contract-call? .offset-voting register-carbon-credits u500)
```

This registers 500 carbon credits for the calling principal.

### Create a Proposal

Users with at least 100 carbon credits can create proposals:

```clarity
(contract-call? .offset-voting create-proposal
  "Solar Panel Installation"
  "Install solar panels in rural communities to offset 1000 tons of CO2 annually"
  u50000)
```

Parameters:
- Title: Up to 100 ASCII characters
- Description: Up to 500 ASCII characters
- Funding Amount: Requested funding in micro-units

### Vote on a Proposal

Vote on an active proposal using your carbon credits as voting power:

```clarity
;; Vote in favor
(contract-call? .offset-voting vote u1 true)

;; Vote against
(contract-call? .offset-voting vote u1 false)
```

Parameters:
- Proposal ID: The unique identifier of the proposal
- Vote: `true` for supporting the proposal, `false` for opposing

### Conclude a Proposal

After the voting period ends, anyone can conclude the proposal:

```clarity
(contract-call? .offset-voting conclude-proposal u1)
```

This finalizes the proposal and determines if it was approved based on vote counts.

### Query Functions

**Get Carbon Credits Balance**
```clarity
(contract-call? .offset-voting get-carbon-credits 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Get Proposal Details**
```clarity
(contract-call? .offset-voting get-proposal u1)
```

**Get Vote Details**
```clarity
(contract-call? .offset-voting get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Get Proposal Count**
```clarity
(contract-call? .offset-voting get-proposal-count)
```

**Check if Proposal is Active**
```clarity
(contract-call? .offset-voting check-proposal-active u1)
```

**Get Proposal Results**
```clarity
(contract-call? .offset-voting get-proposal-results u1)
```

## Contract Functions Documentation

### Public Functions

#### register-carbon-credits
```clarity
(define-public (register-carbon-credits (amount uint)))
```
Registers carbon credit balance for the calling principal.
- **Parameters**: `amount` - number of carbon credits to register
- **Returns**: `(ok true)` on success
- **Errors**: `ERR-INVALID-AMOUNT` if amount is zero

#### create-proposal
```clarity
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (funding-amount uint)))
```
Creates a new funding proposal.
- **Parameters**:
  - `title` - proposal title (max 100 characters)
  - `description` - proposal description (max 500 characters)
  - `funding-amount` - requested funding amount
- **Returns**: `(ok proposal-id)` on success
- **Errors**:
  - `ERR-INSUFFICIENT-CREDITS` if caller has less than 100 credits
  - `ERR-INVALID-AMOUNT` if funding amount is zero

#### vote
```clarity
(define-public (vote (proposal-id uint) (vote-for bool)))
```
Casts a vote on an active proposal.
- **Parameters**:
  - `proposal-id` - ID of the proposal
  - `vote-for` - true to support, false to oppose
- **Returns**: `(ok true)` on success
- **Errors**:
  - `ERR-PROPOSAL-NOT-FOUND` if proposal doesn't exist
  - `ERR-PROPOSAL-EXPIRED` if voting period has ended
  - `ERR-ALREADY-VOTED` if user already voted
  - `ERR-INSUFFICIENT-CREDITS` if user has no credits

#### conclude-proposal
```clarity
(define-public (conclude-proposal (proposal-id uint)))
```
Finalizes a proposal after voting period ends.
- **Parameters**: `proposal-id` - ID of the proposal
- **Returns**: `(ok approved)` where approved is true if votes-for > votes-against
- **Errors**:
  - `ERR-PROPOSAL-NOT-FOUND` if proposal doesn't exist
  - `ERR-PROPOSAL-ACTIVE` if voting period hasn't ended
  - `ERR-PROPOSAL-CONCLUDED` if already concluded

### Read-Only Functions

#### get-carbon-credits
```clarity
(define-read-only (get-carbon-credits (user principal)))
```
Returns the carbon credit balance for a user.

#### get-proposal
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Returns full proposal details including all fields.

#### get-vote
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Returns vote details for a specific voter on a proposal.

#### get-proposal-count
```clarity
(define-read-only (get-proposal-count))
```
Returns the total number of proposals created.

#### check-proposal-active
```clarity
(define-read-only (check-proposal-active (proposal-id uint)))
```
Returns whether a proposal is currently in its voting period.

#### get-proposal-results
```clarity
(define-read-only (get-proposal-results (proposal-id uint)))
```
Returns voting results for a proposal including vote counts and approval status.

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract in the console:
```clarity
(contract-call? .offset-voting register-carbon-credits u1000)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet contracts check --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production settings

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Current Implementation Considerations

1. **Credit Registration**: The current `register-carbon-credits` function is a simplified implementation for demonstration purposes. In a production environment, this should integrate with an actual carbon credit token contract (SIP-010 fungible token) to verify real ownership.

2. **No Vote Withdrawal**: Once a vote is cast, it cannot be changed or withdrawn. Users should carefully consider their vote before submission.

3. **Simple Majority**: Proposals pass with a simple majority (votes-for > votes-against). Consider implementing quorum requirements for production use.

4. **No Admin Controls**: The contract has minimal administrative functions. Consider adding governance mechanisms for emergency situations or contract upgrades.

5. **Proposal Spam**: The 100 credit minimum for proposal creation provides basic spam protection, but consider additional mechanisms like proposal deposits for production.

6. **Funding Distribution**: The contract tracks proposal approval but does not implement actual fund distribution. Implement a secure treasury mechanism for production use.

### Recommendations for Production

- Integrate with established carbon credit token standards
- Implement comprehensive test coverage
- Conduct professional security audits
- Add event logging for off-chain monitoring
- Implement quorum requirements
- Add proposal deposit mechanisms
- Create fund distribution mechanisms
- Implement emergency pause functionality
- Add upgrade paths for contract improvements
- Consider time-weighted voting or delegation features

### Testing

Before deploying to production:
- Test all functions with various inputs
- Verify error conditions trigger correctly
- Test edge cases (e.g., tie votes, zero credits, expired proposals)
- Simulate real-world proposal lifecycles
- Test with multiple concurrent proposals
- Verify gas costs for all operations

## License

Specify your license here (e.g., MIT, Apache 2.0, GPL-3.0)

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes with appropriate tests
4. Submit a pull request with a clear description

## Contact

For questions, issues, or suggestions, please open an issue on the repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language.
