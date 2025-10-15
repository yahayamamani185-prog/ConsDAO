# ConsDAO - Decentralized Constitution DAO

A blockchain-based governance system that enables citizens to propose, vote on, and implement constitutional amendments in a decentralized and transparent manner.

## Overview

The Decentralized Constitution DAO (ConsDAO) is a smart contract system built on the Stacks blockchain using Clarity. It provides a democratic framework where registered citizens can propose constitutional amendments, participate in voting processes, and collectively govern the evolution of their constitutional framework.

## Key Features

### 🗳️ Democratic Governance
- **Proposal System**: Citizens can submit constitutional amendment proposals
- **Voting Mechanism**: Transparent and verifiable voting on all proposals  
- **Quorum Requirements**: Ensures sufficient participation for legitimate decisions
- **Time-bound Voting**: Structured voting periods for fair participation

### 👥 Citizen Management
- **Citizen Registry**: Secure registration system for eligible voters
- **Voting Power**: Equal voting rights for all registered citizens
- **Reputation System**: Track citizen participation and engagement
- **Access Control**: Ensure only registered citizens can participate

### 📜 Constitutional Framework
- **Amendment Tracking**: Complete history of all constitutional changes
- **Version Control**: Track different versions of constitutional articles
- **Implementation Logic**: Automated execution of approved amendments
- **Transparency**: Full audit trail of all governance actions

## Architecture

The system consists of two main smart contracts:

### 1. Citizen Registry Contract (`citizen-registry.clar`)
- Manages citizen registration and verification
- Tracks voting eligibility and participation
- Handles citizen reputation and standing
- Provides access control for governance functions

### 2. Governance Contract (`governance.clar`) 
- Manages constitutional amendment proposals
- Handles voting processes and tallying
- Enforces quorum and majority requirements
- Executes approved amendments
- Maintains constitutional version history

## Contract Functions

### Citizen Registry Functions
- `register-citizen`: Register a new citizen for voting
- `verify-citizen`: Verify citizen eligibility  
- `get-citizen-info`: Retrieve citizen details and voting history
- `update-reputation`: Update citizen reputation based on participation
- `is-eligible-voter`: Check if citizen can vote on proposals

### Governance Functions  
- `submit-proposal`: Submit a new constitutional amendment proposal
- `cast-vote`: Vote on an active proposal (YES/NO/ABSTAIN)
- `execute-proposal`: Execute an approved proposal
- `get-proposal-details`: Retrieve proposal information and status
- `get-voting-results`: Get current vote tallies for a proposal
- `get-constitution-version`: Retrieve current constitutional state

## Governance Process

1. **Proposal Submission**: 
   - Registered citizen submits amendment proposal
   - Proposal includes description, rationale, and implementation details
   - Minimum stake required to prevent spam

2. **Voting Period**:
   - Fixed duration voting window (e.g., 2 weeks)
   - Citizens cast votes (YES/NO/ABSTAIN)
   - Real-time vote tallying and transparency

3. **Quorum & Approval**:
   - Minimum participation threshold (quorum) required
   - Simple or supermajority requirement for passage
   - Anti-spam and legitimacy protections

4. **Implementation**:
   - Approved amendments automatically executed
   - Constitutional state updated with new provisions  
   - Historical record maintained for audit trail

## Technical Specifications

### Data Structures
- **Citizen**: `{address: principal, registered-at: uint, reputation: uint, votes-cast: uint}`
- **Proposal**: `{id: uint, proposer: principal, title: string, description: string, votes-for: uint, votes-against: uint, status: string, created-at: uint, voting-ends-at: uint}`
- **Vote**: `{voter: principal, proposal-id: uint, vote-type: string, cast-at: uint}`

### Constants
- `VOTING-PERIOD`: Duration of voting window (blocks)
- `QUORUM-THRESHOLD`: Minimum participation percentage  
- `MAJORITY-THRESHOLD`: Required percentage for approval
- `PROPOSAL-DEPOSIT`: Minimum STX required to submit proposal

### Error Codes
- `ERR-NOT-AUTHORIZED`: Unauthorized access attempt
- `ERR-NOT-FOUND`: Requested resource doesn't exist
- `ERR-ALREADY-EXISTS`: Duplicate resource creation
- `ERR-INVALID-PROPOSAL`: Malformed or invalid proposal
- `ERR-VOTING-CLOSED`: Attempt to vote after deadline
- `ERR-INSUFFICIENT-FUNDS`: Not enough STX for operation

## Installation & Setup

1. **Prerequisites**:
   - Clarinet installed and configured
   - Stacks wallet for testing
   - Node.js for testing framework

2. **Clone & Install**:
   ```bash
   git clone <repository-url>
   cd ConsDAO
   npm install
   ```

3. **Development**:
   ```bash
   # Check contract syntax
   clarinet check
   
   # Run tests
   clarinet test
   
   # Deploy locally  
   clarinet integrate
   ```

## Testing

The project includes comprehensive tests covering:
- Citizen registration and verification
- Proposal submission and validation
- Voting mechanics and tallying
- Quorum and majority calculations
- Access control and permissions
- Edge cases and error handling

Run tests with: `clarinet test`

## Security Considerations

- **Access Control**: Strict permission checks for all sensitive operations
- **Input Validation**: Comprehensive validation of all user inputs  
- **Reentrancy Protection**: Guards against recursive call attacks
- **Integer Overflow**: Safe arithmetic operations throughout
- **DoS Prevention**: Rate limiting and deposit requirements

## Future Enhancements

- **Delegation**: Allow citizens to delegate voting power
- **Multi-sig Proposals**: Require multiple proposers for major amendments
- **Weighted Voting**: Different voting power based on stake or reputation
- **Amendment Categories**: Different approval thresholds by amendment type
- **Integration**: Connect with other governance and legal frameworks

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality  
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License. See LICENSE file for details.

## Support

For questions, issues, or contributions:
- Create an issue in the repository
- Join our Discord community
- Review documentation at [project-docs-url]

---

**ConsDAO - Empowering Democratic Governance Through Blockchain Technology**