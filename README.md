# ScheduleDAO

A decentralized autonomous organization (DAO) smart contract for collaborative event planning and session scheduling on the Stacks blockchain. ScheduleDAO enables communities to democratically prioritize sessions, coordinate schedules, and commit to event participation through an escrow-based voting system.

## Overview

ScheduleDAO provides a transparent and fair mechanism for organizing events where multiple sessions or talks are proposed and prioritized through community voting. Participants can deposit STX tokens as commitment escrow, propose sessions, vote across multiple rounds, and collectively determine the final event schedule.

## Features

### Event Management
- Create events with customizable durations and metadata
- Track event lifecycle from proposal to finalization
- Support for multiple simultaneous events
- Automatic status transitions (Proposed, Voting, Approved, Rejected, Finalized)
- Event-scoped participant tracking

### Session Proposals
- Community members can propose sessions within events
- Each session includes title, description, and proposer information
- Sessions accumulate votes and priority scores across voting rounds
- Real-time vote counting and weighted scoring

### Multi-Round Voting System
- Flexible voting rounds with configurable duration (default: 144 blocks, ~24 hours)
- Support for multiple voting rounds per event
- Weighted voting to express preference strength
- Prevention of duplicate votes (one vote per user per session per round)
- Vote aggregation across rounds for final prioritization

### Escrow-Based Commitment
- Participants deposit STX tokens to demonstrate commitment
- Escrow funds are locked during event lifecycle
- Automatic tracking of total event escrow
- Withdrawal mechanism after event finalization
- Participant status linked to escrow deposits

### Security and Access Control
- Owner-controlled governance parameters
- Event creator permissions for round management
- Immutable vote records
- Time-based access restrictions
- Status-based operation guards

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Key Parameters
- **Minimum Quorum**: 3 votes (configurable by contract owner)
- **Default Voting Period**: 144 blocks (~24 hours on Stacks)
- **Event Status Codes**:
  - 0 = Proposed
  - 1 = Voting
  - 2 = Approved
  - 3 = Rejected
  - 4 = Finalized

### Data Structures

#### Events
Stores event metadata and state:
- Creator principal
- Title (max 100 characters)
- Description (max 500 characters)
- Start and end blocks
- Status code
- Total escrow amount
- Creation timestamp

#### Sessions
Stores proposed sessions:
- Event ID reference
- Proposer principal
- Title and description
- Vote count
- Priority score (weighted)
- Status
- Creation timestamp

#### Voting Rounds
Manages voting periods:
- Event ID reference
- Round number
- Start and end blocks
- Active status flag
- Total votes cast

#### Vote Tracking
- Session-level vote aggregation (count and weighted score)
- User-level vote records (weight and timestamp)
- Composite keys prevent duplicate voting

#### Escrow System
- User deposits per event
- Amount and lock status
- Deposit timestamp
- Participant mapping

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for development tooling)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ScheduleDAO
```

2. Navigate to the contract directory:
```bash
cd ScheduleDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet checks:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating an Event

```clarity
;; Create an event with 1000 block duration
(contract-call? .ScheduleDAO create-event
  "Web3 Conference 2026"
  "Annual conference for decentralized technology enthusiasts"
  u1000)
;; Returns: (ok u1) - event ID
```

### Proposing a Session

```clarity
;; Propose a session for event #1
(contract-call? .ScheduleDAO propose-session
  u1
  "Introduction to Clarity Smart Contracts"
  "Learn the basics of writing secure smart contracts on Stacks")
;; Returns: (ok u1) - session ID
```

### Starting a Voting Round

```clarity
;; Event creator starts voting round for event #1
(contract-call? .ScheduleDAO start-voting-round u1)
;; Returns: (ok u1) - round ID
```

### Voting for a Session

```clarity
;; Vote for session #1 in round #1 with weight 5
(contract-call? .ScheduleDAO vote-for-session u1 u1 u5)
;; Returns: (ok true)
```

### Depositing Escrow

```clarity
;; Deposit 1000 microSTX as commitment to event #1
(contract-call? .ScheduleDAO deposit-escrow u1 u1000)
;; Returns: (ok true)
```

### Ending a Voting Round

```clarity
;; Event creator ends round #1
(contract-call? .ScheduleDAO end-voting-round u1)
;; Returns: (ok true)
```

### Finalizing an Event

```clarity
;; Event creator finalizes event #1 after end-block
(contract-call? .ScheduleDAO finalize-event u1)
;; Returns: (ok true)
```

### Withdrawing Escrow

```clarity
;; Participant withdraws escrow after event finalization
(contract-call? .ScheduleDAO withdraw-escrow u1)
;; Returns: (ok true)
```

### Query Functions

```clarity
;; Get event details
(contract-call? .ScheduleDAO get-event u1)

;; Get session details
(contract-call? .ScheduleDAO get-session u1)

;; Get voting round information
(contract-call? .ScheduleDAO get-voting-round u1)

;; Get session votes for a specific round
(contract-call? .ScheduleDAO get-session-votes u1 u1)

;; Check if user has voted
(contract-call? .ScheduleDAO has-voted 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1 u1)

;; Get user's escrow deposit
(contract-call? .ScheduleDAO get-escrow-deposit 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)

;; Check participant status
(contract-call? .ScheduleDAO is-participant u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get contract statistics
(contract-call? .ScheduleDAO get-contract-stats)
```

## Contract Functions Documentation

### Public Functions

#### `create-event`
Creates a new event with specified parameters.
- **Parameters**:
  - `title` (string-ascii 100): Event title
  - `description` (string-ascii 500): Event description
  - `duration` (uint): Event duration in blocks
- **Returns**: Event ID
- **Access**: Any user

#### `propose-session`
Proposes a new session within an event.
- **Parameters**:
  - `event-id` (uint): Target event ID
  - `title` (string-ascii 100): Session title
  - `description` (string-ascii 500): Session description
- **Returns**: Session ID
- **Access**: Any user (event must be active)

#### `start-voting-round`
Initiates a new voting round for an event.
- **Parameters**:
  - `event-id` (uint): Target event ID
- **Returns**: Round ID
- **Access**: Event creator only

#### `vote-for-session`
Casts a weighted vote for a session in a voting round.
- **Parameters**:
  - `session-id` (uint): Target session ID
  - `round-id` (uint): Target round ID
  - `weight` (uint): Vote weight (strength of preference)
- **Returns**: Boolean success
- **Access**: Any user (one vote per session per round)

#### `deposit-escrow`
Deposits STX tokens as commitment to event participation.
- **Parameters**:
  - `event-id` (uint): Target event ID
  - `amount` (uint): Amount in microSTX
- **Returns**: Boolean success
- **Access**: Any user

#### `withdraw-escrow`
Withdraws escrowed STX tokens after event finalization.
- **Parameters**:
  - `event-id` (uint): Target event ID
- **Returns**: Boolean success
- **Access**: User with deposit (event must be finalized)

#### `end-voting-round`
Closes an active voting round.
- **Parameters**:
  - `round-id` (uint): Target round ID
- **Returns**: Boolean success
- **Access**: Event creator only

#### `finalize-event`
Marks an event as finalized after completion.
- **Parameters**:
  - `event-id` (uint): Target event ID
- **Returns**: Boolean success
- **Access**: Event creator only (after end-block)

#### `set-min-quorum`
Updates the minimum quorum requirement.
- **Parameters**:
  - `new-quorum` (uint): New minimum vote threshold
- **Returns**: Boolean success
- **Access**: Contract owner only

#### `set-voting-period`
Updates the default voting period duration.
- **Parameters**:
  - `new-period` (uint): New period in blocks
- **Returns**: Boolean success
- **Access**: Contract owner only

### Read-Only Functions

#### `get-event`
Retrieves event details by ID.
- **Parameters**: `event-id` (uint)
- **Returns**: Event data structure

#### `get-session`
Retrieves session details by ID.
- **Parameters**: `session-id` (uint)
- **Returns**: Session data structure

#### `get-voting-round`
Retrieves voting round details by ID.
- **Parameters**: `round-id` (uint)
- **Returns**: Round data structure

#### `get-session-votes`
Gets vote statistics for a session in a specific round.
- **Parameters**: `session-id` (uint), `round-id` (uint)
- **Returns**: Vote count and weighted score

#### `has-voted`
Checks if a user has voted for a session in a round.
- **Parameters**: `voter` (principal), `round-id` (uint), `session-id` (uint)
- **Returns**: Boolean

#### `get-escrow-deposit`
Retrieves user's escrow deposit for an event.
- **Parameters**: `user` (principal), `event-id` (uint)
- **Returns**: Deposit data (optional)

#### `is-participant`
Checks if a user is a registered participant.
- **Parameters**: `event-id` (uint), `participant` (principal)
- **Returns**: Boolean

#### `get-contract-stats`
Returns overall contract statistics.
- **Returns**: Stats object (events, sessions, rounds, quorum, voting period)

## Deployment Guide

### Development Network (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .ScheduleDAO get-contract-stats)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Perform security audit (recommended)

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify contract on explorer:
   - Visit: https://explorer.hiro.so/
   - Search for contract address

## Security Considerations

### Access Control
- Contract owner has exclusive rights to modify quorum and voting period parameters
- Event creators have exclusive rights to manage voting rounds and finalize events
- Users can only withdraw their own escrow deposits
- Vote immutability ensures transparent counting

### Time-Based Security
- Events have defined start and end blocks
- Voting rounds have configurable duration
- Operations are restricted based on block height
- Escrow withdrawal only after event finalization

### Fund Safety
- Escrow deposits are transferred to contract control
- Funds remain locked until event finalization
- Withdrawal requires event to reach FINALIZED status
- STX transfers use native Stacks operations

### Validation and Error Handling
- Input validation for all public functions
- Comprehensive error codes for debugging
- Prevention of duplicate votes
- Status checks before state transitions
- Existence checks for referenced entities

### Known Limitations
- Maximum round count per event limited by fold implementation (currently 10)
- Session and event titles/descriptions have length restrictions
- No mechanism for emergency escrow withdrawal (consider multi-sig for production)
- Vote weight is unbounded (consider implementing max weight)

### Recommendations for Production
1. Conduct thorough security audit before mainnet deployment
2. Implement comprehensive test suite covering all edge cases
3. Consider adding pause functionality for emergency situations
4. Implement event cancellation mechanism with escrow refund
5. Add time-lock mechanism for parameter changes
6. Consider implementing vote weight caps or reputation system
7. Add events/logs for important state changes
8. Implement slashing mechanism for no-show participants
9. Consider governance token integration for weighted voting rights
10. Add multi-signature requirements for owner functions

## Error Codes

- `u100`: Owner only operation
- `u101`: Entity not found
- `u102`: Unauthorized access
- `u103`: Entity already exists
- `u104`: Invalid status for operation
- `u105`: User has already voted
- `u106`: Insufficient funds
- `u107`: Voting period has closed
- `u108`: Voting is still active
- `u109`: Invalid round for operation

## Development

### Project Structure
```
ScheduleDAO/
├── ScheduleDAO_contract/
│   ├── contracts/
│   │   └── ScheduleDAO.clar       # Main contract
│   ├── settings/
│   │   ├── Devnet.toml            # Devnet configuration
│   │   ├── Testnet.toml           # Testnet configuration
│   │   └── Mainnet.toml           # Mainnet configuration
│   ├── Clarinet.toml              # Project configuration
│   ├── package.json               # Node dependencies
│   └── tsconfig.json              # TypeScript configuration
└── README.md                       # This file
```

### Testing
Create test files in `tests/` directory and run:
```bash
clarinet test
```

### Type Checking
Run Clarity type checker:
```bash
clarinet check
```

### Code Analysis
```bash
clarinet analyze
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with clear description

## License

Please refer to the LICENSE file in the repository for licensing information.

## Support

For issues, questions, or contributions, please open an issue on the project repository.

## Changelog

### Version 1.0.0
- Initial release
- Core event management functionality
- Session proposal and voting system
- Multi-round voting mechanism
- Escrow-based commitment system
- Read-only query functions
- Owner-controlled governance parameters
