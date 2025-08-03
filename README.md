# 🚀 Startup Funding DAO

A decentralized autonomous organization (DAO) for pooling investor funds and collectively voting on which startups to back on the Stacks blockchain.

## 🌟 Features

- 👥 **Membership System**: Join the DAO to participate in funding decisions
- 💰 **Fund Contribution**: Members can contribute STX to the DAO treasury
- 📝 **Proposal Creation**: Create funding proposals for promising startups
- 🗳️ **Weighted Voting**: Vote on proposals with voting power based on contributions
- ⚡ **Automatic Execution**: Approved proposals automatically transfer funds to startups

## 🛠️ How It Works

### 1. Join the DAO
```bash
clarinet console
(contract-call? .startup-funding-dao join-dao)
```

### 2. Contribute Funds
```bash
(contract-call? .startup-funding-dao contribute-funds u1000000)
```

### 3. Create a Proposal
```bash
(contract-call? .startup-funding-dao create-proposal 
  "TechStartup Inc" 
  u500000 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM 
  "Revolutionary AI platform for small businesses" 
  u144)
```

### 4. Vote on Proposals
```bash
(contract-call? .startup-funding-dao vote-on-proposal u1 true)
```

### 5. Execute Approved Proposals
```bash
(contract-call? .startup-funding-dao execute-proposal u1)
```

## 📊 Query Functions

### Get Proposal Details
```bash
(contract-call? .startup-funding-dao get-proposal u1)
```

### Check Member Information
```bash
(contract-call? .startup-funding-dao get-member-info 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### View DAO Statistics
```bash
(contract-call? .startup-funding-dao get-dao-stats)
```

### Check Voting Power
```bash
(contract-call? .startup-funding-dao get-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## 🎯 Voting System

- **Voting Power**: Based on STX contributions to the DAO treasury
- **Minimum Power**: Non-contributors get 1 vote, contributors get votes equal to their contribution
- **Proposal Approval**: Requires more votes FOR than AGAINST after voting period ends
- **Execution**: Any member can execute an approved proposal

## 🔧 Development

### Prerequisites
- Clarinet installed
- Stacks wallet for testing

### Testing
```bash
clarinet test
```

### Deploy
```bash
clarinet deploy
```

## 📋 Contract Functions

### Public Functions
- `join-dao()` - Become a DAO member
- `contribute-funds(amount)` - Add STX to treasury
- `create-proposal(...)` - Submit startup funding proposal
- `vote-on-proposal(id, vote)` - Cast vote on proposal
- `execute-proposal(id)` - Execute approved proposal

### Read-Only Functions
- `get-proposal(id)` - Get proposal details
- `get-member-info(principal)` - Get member status and contribution
- `get-dao-stats()` - Get overall DAO statistics
- `is-proposal-passed(id)` - Check if proposal passed
- `get-voting-power(principal)` - Get member's voting power

## 🚨 Error Codes

- `u100` - Not authorized
- `u101` - Already a member
- `u102` - Not a member
- `u103` - Proposal not found
- `u104` - Voting period ended
- `u105` - Voting still active
- `u106` - Already voted
- `u107` - Insufficient funds
- `u108` - Proposal not passed
- `u109` - Already executed
- `u110` - Invalid amount

## 🤝 Contributing

Feel free to submit issues and enhancement requests!

## 📄 License

MIT License
```

**Git Commit Message:**
```
feat: implement startup funding DAO with voting and treasury management
```

**GitHub Pull Request Title:**
```
🚀 Add Startup Funding DAO Smart Contract MVP
```

**GitHub Pull Request Description:**
```
## 🎯 Summary
Implements a complete Startup Funding DAO smart contract that allows members to pool funds and vote on startup funding proposals.

## ✨ Features Added
- Member registration and management system
- STX contribution mechanism with treasury tracking
- Proposal creation for startup funding requests
- Weighted voting system based on member contributions
- Automatic execution of approved proposals
- Comprehensive read-only functions for querying contract state

## 🔧 Technical Details
- 150+ lines of clean Clarity code
- Weighted voting power based on financial contributions
- Time-based voting periods with automatic proposal execution
- Complete error handling with descriptive error codes
- Gas-efficient map-based storage for scalability

## 📚 Documentation
- Complete README with usage examples
- Function documentation and error code reference
- Development setup instructions

This MVP provides all core functionality needed for a decentralized startup funding platform on Stacks.
