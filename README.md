# Callipygian Liquid Democracy DAO

A novel liquid democracy governance system for the Stacks blockchain featuring transitive delegation, domain expertise, reputation tracking, and a delegate marketplace.

## Overview

Callipygian introduces a sophisticated liquid democracy model where token holders can either vote directly on proposals or delegate their voting power to trusted experts. Unlike traditional delegation systems, Callipygian supports:

- **Transitive Delegation**: Delegates can further delegate votes, creating chains of representation
- **Domain-Specific Expertise**: Delegate different areas of governance to different experts
- **Reputation & Performance Tracking**: Delegates build verifiable track records
- **Delegation Marketplace**: Professional delegates offer services with transparent metrics
- **Multi-Signature Treasury**: Enterprise-grade security for DAO funds
- **Advanced Analytics**: Data-driven insights into governance health

## Architecture

The system consists of 8 interconnected smart contracts:

### Core Contracts

#### 1. **callipygian-core**
The main governance engine handling proposals, voting, and delegation.

**Key Features:**
- Create and vote on proposals with configurable quorum and thresholds
- Delegate voting power to other members with cycle detection
- Support for 5 expertise domains: General, Technical, Financial, Governance, Ecosystem
- Automatic delegation chain resolution (max depth: 5 levels)
- Proposal execution with optional on-chain actions

**Main Functions:**
```clarity
;; Delegation
(delegate-vote (delegate principal) (domain uint))
(revoke-delegation (domain uint))

;; Proposals
(create-proposal (title ...) (description ...) (domain uint) ...)
(cast-vote (proposal-id uint) (vote bool))
(execute-proposal (proposal-id uint))

;; Queries
(get-final-delegate (delegator principal) (domain uint))
(get-proposal-status (proposal-id uint))
```

#### 2. **callipygian-token**
SIP-010 compliant governance token with integrated voting power tracking.

**Key Features:**
- Fungible token standard compliance
- Automatic voting power synchronization
- Snapshot functionality for historical voting power
- 100 million initial supply with 6 decimals

**Main Functions:**
```clarity
(transfer (amount uint) (sender principal) (recipient principal) ...)
(get-balance (account principal))
(snapshot-voting-power)
```

#### 3. **callipygian-reputation**
Tracks delegate performance, expertise levels, and peer endorsements.

**Key Features:**
- 5-tier expertise system (None → Expert)
- Performance-based reputation scoring (0-10,000 scale)
- Peer endorsement system with weighted influence
- Vote alignment tracking for accuracy metrics

**Main Functions:**
```clarity
(register-delegate (bio ...) (expertise-domains ...))
(endorse-delegate (endorsed principal) (domain uint) (weight uint))
(get-delegate-score (delegate principal) (domain uint))
(get-expertise-level (member principal) (domain uint))
```

#### 4. **callipygian-executor**
Secure execution engine for passed proposals.

**Key Features:**
- Multi-action execution queues
- Token transfers from treasury
- Governance parameter updates
- External contract calls (whitelisted only)
- Withdrawal rate limits with time windows

**Main Functions:**
```clarity
(queue-proposal-execution (proposal-id uint) (actions ...))
(execute-queued-proposal (proposal-id uint))
(execute-token-transfer (proposal-id uint) (recipient principal) (amount uint))
(set-withdrawal-limit (window-blocks uint) (max-amount uint))
```

### Treasury & Finance

#### 5. **callipygian-treasury**
Multi-signature treasury with advanced fund management.

**Key Features:**
- 3-of-5 multi-signature security
- Budget allocations by category
- Authorized spender system with limits
- Spending and revenue tracking
- Transaction expiry (7 days default)

**Main Functions:**
```clarity
(initiate-transaction (recipient principal) (amount uint) ...)
(sign-transaction (transaction-id uint))
(execute-transaction (transaction-id uint))
(set-budget-allocation (category ...) (allocated uint) ...)
(request-funds (amount uint) (category ...) ...)
```

### Marketplace & Discovery

#### 6. **callipygian-marketplace**
Delegate discovery platform with reputation-based listings.

**Key Features:**
- Stake-required delegate listings (minimum 1 token)
- Configurable service fees (max 10%)
- Performance scoring and rankings
- Delegator ratings and reviews
- Marketplace statistics tracking

**Main Functions:**
```clarity
(create-delegate-listing (fee-bps uint) (min-delegation uint) ...)
(delegate-through-marketplace (delegate principal) (domains ...) ...)
(rate-delegate (delegate principal) (rating uint) ...)
(get-delegate-profile-full (delegate principal))
```

### Analytics & Insights

#### 7. **callipygian-analytics**
Advanced governance metrics and health monitoring.

**Key Features:**
- Governance health scores
- Participation trend analysis
- Domain-specific metrics
- Member activity tracking
- Predictive analytics

**Main Functions:**
```clarity
(get-governance-health-score (period uint))
(get-participation-trend (periods uint))
(get-member-engagement (member principal) (period uint))
(get-dao-analytics-summary)
```

#### 8. **callipygian-test-utils**
Development and testing utilities.

**Key Features:**
- Batch token minting
- Test scenario setup
- System diagnostics
- Integration testing helpers
- Gas estimation

**Main Functions:**
```clarity
(setup-basic-dao-scenario)
(get-system-state)
(get-user-status (user principal))
(verify-delegation-chain (delegator principal) (domain uint))
```

## Use Cases

### 1. Direct Democracy
Token holders vote directly on all proposals without delegation.

```clarity
;; Create a proposal
(contract-call? .callipygian-core create-proposal
    "Increase Marketing Budget"
    u"Proposal to allocate 100k tokens for Q2 marketing initiatives"
    u4  ;; Ecosystem domain
    u1008  ;; 1 week duration
    u2000  ;; 20% quorum
    u5100  ;; 51% threshold
    none)

;; Vote directly
(contract-call? .callipygian-core cast-vote u1 true)
```

### 2. Expert Delegation
Delegate technical decisions to blockchain developers, financial decisions to economists.

```clarity
;; Delegate technical proposals to an expert
(contract-call? .callipygian-core delegate-vote 'SP2DEVELOPER... u1)

;; Delegate financial proposals to another expert
(contract-call? .callipygian-core delegate-vote 'SP2ECONOMIST... u2)

;; Keep general governance for yourself (don't delegate domain 0)
```

### 3. Transitive Delegation
Alice delegates to Bob, Bob delegates to Carol. When a proposal is created, Carol votes with combined power.

```clarity
;; Alice delegates to Bob
(as-contract (contract-call? .callipygian-core delegate-vote 'SP2BOB... u0))

;; Bob delegates to Carol (transitive)
(as-contract (contract-call? .callipygian-core delegate-vote 'SP2CAROL... u0))

;; Carol's vote now includes Alice's and Bob's voting power
```

### 4. Professional Delegate
Become a paid delegate through the marketplace.

```clarity
;; Register as delegate
(contract-call? .callipygian-reputation register-delegate
    u"Blockchain governance expert with 5 years experience"
    (list u1 u2 u3))  ;; Technical, Financial, Governance expertise

;; Create marketplace listing
(contract-call? .callipygian-marketplace create-delegate-listing
    u50  ;; 0.5% fee
    u1000000  ;; Minimum 1 token delegation
    u100  ;; Max 100 delegators
    u5000000  ;; 5 token stake
    (list u1 u2 u3)
    u"Professional governance services with proven track record")
```

### 5. Treasury Management
Multi-sig treasury with budget controls.

```clarity
;; Set quarterly budget
(contract-call? .callipygian-treasury set-budget-allocation
    "development"
    u50000000000  ;; 50k tokens
    u12096)  ;; ~3 months

;; Emergency signers initiate large withdrawal
(contract-call? .callipygian-treasury initiate-transaction
    'SP2RECIPIENT...
    u10000000000
    .callipygian-token
    u"Q2 Development funding")

;; Other signers approve (need 3 of 5)
(contract-call? .callipygian-treasury sign-transaction u1)
```

## Governance Parameters

### Proposal Configuration
- **Min Duration**: 144 blocks (~1 day)
- **Max Duration**: 20,160 blocks (~2 weeks)
- **Default Quorum**: 20% (2000 basis points)
- **Default Threshold**: 51% (5100 basis points)

### Delegation Limits
- **Max Chain Depth**: 5 levels
- **Supported Domains**: 5 (General, Technical, Financial, Governance, Ecosystem)

### Treasury Security
- **Required Signatures**: 3 of 5
- **Transaction Expiry**: 1,008 blocks (~7 days)
- **Default 7-day Limit**: 10,000 tokens
- **Default 1-day Limit**: 1,000 tokens

### Marketplace Rules
- **Min Delegate Stake**: 1,000,000 (1 token)
- **Max Service Fee**: 10% (1000 basis points)
- **Stake Lock Period**: 4,032 blocks (~4 weeks)

### Reputation Scoring
- **Initial Reputation**: 5,000 (50% on 0-10,000 scale)
- **Max Reputation**: 10,000
- **Performance Window**: 1,008 blocks (~1 week)

## Expertise Levels

Delegates progress through 5 expertise tiers based on performance:

| Level | Name | Requirements |
|-------|------|--------------|
| 0 | None | < 5 votes cast |
| 1 | Novice | ≥ 5 votes |
| 2 | Intermediate | ≥ 20 votes, ≥ 60% alignment, ≥ 5 proposals |
| 3 | Advanced | ≥ 50 votes, ≥ 65% alignment, ≥ 10 proposals |
| 4 | Expert | ≥ 100 votes, ≥ 70% alignment, ≥ 20 proposals |

## Security Features

### Cycle Prevention
The system prevents circular delegation through automatic cycle detection:
```clarity
;; This will fail with ERR_DELEGATION_CYCLE
Alice delegates to Bob
Bob delegates to Carol
Carol attempts to delegate to Alice  ;; BLOCKED
```

### Self-Delegation Protection
```clarity
;; This will fail with ERR_SELF_DELEGATION
(contract-call? .callipygian-core delegate-vote tx-sender u0)
```

### Depth Limiting
Prevents excessive delegation chains that could lead to gas exhaustion:
```clarity
;; Maximum 5 levels: Alice → Bob → Carol → Dave → Eve → Frank
;; Frank cannot further delegate
```

### Multi-Signature Treasury
All large withdrawals require multiple approvals from emergency signers, protecting against single points of failure.

### Rate Limiting
Treasury withdrawals are rate-limited within time windows to prevent fund drainage attacks.

### Whitelist-Only External Calls
Only pre-approved contracts can be called through proposal execution, preventing malicious contract interactions.

## Economic Model

### Token Distribution
- **Total Supply**: 100,000,000 CALLI tokens
- **Decimals**: 6
- **Initial Allocation**: Contract owner (redistributed via governance)

### Delegate Incentives
- Delegates stake tokens as collateral
- Earn fees from delegators (0-10% configurable)
- Build reputation for higher marketplace visibility
- Risk slashing for poor performance (future enhancement)

### Treasury Revenue
- Marketplace fees (0.5% default)
- Protocol fees from integrations
- Grant applications and funding rounds

## Analytics & Metrics

### Governance Health Score
Composite score (0-10,000) based on:
- **Participation Score**: Voter turnout relative to proposals
- **Success Score**: Percentage of proposals passing
- **Engagement Score**: Number of unique voters
- **Delegation Score**: Active delegation participation

### Member Activity Score
Calculated as:
```
Activity Score = (Proposals Created × 100) + (Votes Cast × 10) + (Delegations Received × 50)
```

### Engagement Levels
- **High**: Activity score > 1,000
- **Medium**: Activity score > 100
- **Low**: Activity score ≤ 100

## Integration Guide

### For dApp Developers

**Query user's voting status:**
```clarity
(contract-call? .callipygian-core get-voting-power 'SP2USER...)
(contract-call? .callipygian-core get-final-delegate 'SP2USER... u0)
```

**Display delegate marketplace:**
```clarity
(contract-call? .callipygian-marketplace get-delegate-listing 'SP2DELEGATE...)
(contract-call? .callipygian-marketplace get-delegate-performance 'SP2DELEGATE... period)
```

**Show governance analytics:**
```clarity
(contract-call? .callipygian-analytics get-dao-analytics-summary)
(contract-call? .callipygian-analytics get-governance-health-score period)
```

### For Wallet Integrations

**Support delegation:**
```clarity
;; Show current delegations
(contract-call? .callipygian-core get-delegation user-address domain)

;; Enable one-click delegation
(contract-call? .callipygian-core delegate-vote chosen-delegate domain)
```

**Display voting power:**
```clarity
;; Direct voting power
(contract-call? .callipygian-token get-balance user-address)

;; Effective voting power (after delegation)
(contract-call? .callipygian-core get-voting-power user-address)
```

## Deployment

### Contract Deployment Order
1. `callipygian-token` (base token)
2. `callipygian-core` (governance engine)
3. `callipygian-reputation` (delegate tracking)
4. `callipygian-treasury` (fund management)
5. `callipygian-executor` (proposal execution)
6. `callipygian-marketplace` (delegate discovery)
7. `callipygian-analytics` (metrics)
8. `callipygian-test-utils` (optional, for testing)

### Post-Deployment Configuration
1. Set DAO contract reference in token
2. Configure multi-sig signers in treasury
3. Set withdrawal limits
4. Initialize budget allocations
5. Whitelist executor contract in treasury
6. Distribute initial token allocation

## Testing

The system includes comprehensive test utilities:

```clarity
;; Setup test environment
(contract-call? .callipygian-test-utils setup-basic-dao-scenario)

;; Create test proposal
(contract-call? .callipygian-test-utils create-test-proposal 
    "Test Proposal" 
    u0)

;; Check system health
(contract-call? .callipygian-test-utils get-system-state)
```

## Gas Optimization

The contracts implement several gas-saving techniques:

- **Delegation Caching**: Resolved delegation chains are cached per proposal
- **Efficient Data Structures**: Minimal map lookups in critical paths
- **Batch Operations**: Support for bulk token minting and transfers
- **Lazy Evaluation**: Computation only when needed
- **Compact Storage**: Optimized data types and tuple structures

## Future Enhancements

Planned features for future versions:

- **Quadratic Voting**: Optional quadratic cost for additional votes
- **Conviction Voting**: Time-weighted voting power
- **Rage Quit**: Exit mechanism for dissenting minority
- **Delegate Slashing**: Automatic penalties for poor performance
- **Cross-Chain Delegation**: Bridge to other blockchains
- **AI Governance Advisor**: ML-based proposal recommendations
- **Privacy Delegation**: Zero-knowledge proof delegation
- **Streaming Rewards**: Real-time fee distribution to delegates