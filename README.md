# CreativeChoice

CreativeChoice is a collaborative system for performance bookings and artistic collaboration decisions built on the Stacks blockchain. This smart contract enables artists and venues to create bookings, vote on collaborations, and manage artistic decisions collectively through a decentralized governance system.

## Features

- **User Profile Management**: Artists and venues can create profiles with reputation tracking
- **Performance Booking System**: Artists can create booking requests that venues can accept or reject
- **Collaborative Projects**: Create and join artistic collaborations with multiple participants
- **Decentralized Voting**: Proposal-based decision making with time-bound voting periods
- **Reputation System**: Track user reputation within the platform
- **Multi-role Support**: Users can be artists, venues, or both

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Testing Framework**: Vitest with Clarinet SDK
- **Contract Address**: Will be deployed on Stacks mainnet

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development tool
- [Node.js](https://nodejs.org/) v16 or higher
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CreativeChoice
```

2. Navigate to the contract directory:
```bash
cd CreativeChoice_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Creating a User Profile

```clarity
;; Create an artist profile
(contract-call? .CreativeChoice create-profile "Alice Artist" "artist")

;; Create a venue profile
(contract-call? .CreativeChoice create-profile "Blue Moon Venue" "venue")

;; Create a profile for both artist and venue
(contract-call? .CreativeChoice create-profile "Creative Space" "both")
```

### Booking Management

```clarity
;; Artist creates a booking request
(contract-call? .CreativeChoice create-booking
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; venue principal
  u1000                                           ;; performance date (block height)
  u5000000)                                       ;; compensation in microSTX

;; Venue accepts the booking
(contract-call? .CreativeChoice update-booking-status u1 "accepted")

;; Venue rejects the booking
(contract-call? .CreativeChoice update-booking-status u1 "rejected")
```

### Collaboration Workflow

```clarity
;; Create a new collaboration
(contract-call? .CreativeChoice create-collaboration
  "Summer Music Festival"
  "A collaborative music festival featuring multiple artists")

;; Join an existing collaboration
(contract-call? .CreativeChoice join-collaboration u1)

;; Create a proposal for decision making
(contract-call? .CreativeChoice create-proposal
  u1                                    ;; collaboration-id
  "Choose Main Stage Headliner"        ;; title
  "Vote on which artist should headline the main stage"  ;; description
  u144)                                 ;; voting duration (blocks)

;; Vote on a proposal
(contract-call? .CreativeChoice vote-on-proposal u1 true)  ;; vote for
(contract-call? .CreativeChoice vote-on-proposal u1 false) ;; vote against

;; Finalize proposal after voting period
(contract-call? .CreativeChoice finalize-proposal u1)
```

## Contract Functions Documentation

### Public Functions

#### User Management
- `create-profile(name, user-type)` - Create a user profile (artist, venue, or both)

#### Booking Functions
- `create-booking(venue, performance-date, compensation)` - Create a performance booking request
- `update-booking-status(booking-id, new-status)` - Accept or reject a booking (venue only)

#### Collaboration Functions
- `create-collaboration(title, description)` - Create a new collaboration project
- `join-collaboration(collaboration-id)` - Join an existing collaboration
- `create-proposal(collaboration-id, title, description, voting-duration)` - Create a decision proposal
- `vote-on-proposal(proposal-id, vote-for)` - Vote on a proposal (participants only)
- `finalize-proposal(proposal-id)` - Finalize voting results after voting period ends

### Read-Only Functions

- `get-booking(booking-id)` - Retrieve booking details
- `get-collaboration(collaboration-id)` - Retrieve collaboration details
- `get-proposal(proposal-id)` - Retrieve proposal details
- `get-user-profile(user)` - Retrieve user profile information
- `get-user-vote(proposal-id, user)` - Check if and how a user voted on a proposal
- `get-next-booking-id()` - Get the next booking ID
- `get-next-collaboration-id()` - Get the next collaboration ID
- `get-next-proposal-id()` - Get the next proposal ID

### Error Codes

- `u100` - Owner only operation
- `u101` - Resource not found
- `u102` - Unauthorized access
- `u103` - Resource already exists
- `u104` - Invalid input provided
- `u105` - User already voted
- `u106` - Voting period closed

## Data Structures

### Booking
```clarity
{
  artist: principal,
  venue: principal,
  performance-date: uint,
  compensation: uint,
  status: string-ascii,  ;; "pending", "accepted", "rejected"
  created-at: uint
}
```

### Collaboration
```clarity
{
  creator: principal,
  title: string-ascii,
  description: string-ascii,
  participants: (list 10 principal),
  status: string-ascii,  ;; "open", "closed"
  created-at: uint
}
```

### Proposal
```clarity
{
  creator: principal,
  collaboration-id: uint,
  title: string-ascii,
  description: string-ascii,
  votes-for: uint,
  votes-against: uint,
  voting-end: uint,
  status: string-ascii,  ;; "active", "passed", "rejected"
  created-at: uint
}
```

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`
2. Ensure thorough testing on testnet
3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Development

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for development
npm run test:watch
```

### Testing Structure

Tests are located in `tests/CreativeChoice.test.ts` and use the Vitest framework with Clarinet SDK for comprehensive contract testing.

## Security Considerations

### Access Control
- Only venue owners can accept/reject bookings
- Only collaboration participants can vote on proposals
- Profile creation is open but authenticated by transaction sender

### Validation
- All inputs are validated for proper format and constraints
- Block height validation for future dates and voting periods
- Duplicate vote prevention through mapping checks

### Best Practices
- Use of proper error handling with descriptive error codes
- Immutable data structures prevent unauthorized modifications
- Time-based voting ensures fair decision-making processes

### Recommendations
- Test thoroughly on testnet before mainnet deployment
- Consider implementing additional reputation mechanisms
- Monitor gas costs for complex operations
- Implement proper frontend validation to prevent unnecessary failed transactions

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the ISC License.

## Support

For questions, issues, or contributions, please open an issue in the repository or contact the development team.