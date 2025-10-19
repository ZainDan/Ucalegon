# Ucalegon - Regulatory Compliance Tracker

A novel decentralized compliance infrastructure for the Stacks blockchain that enables DeFi protocols to maintain regulatory compliance through a network of staked attestors who verify and attest to protocol compliance across multiple regulatory frameworks.

## Overview

Ucalegon introduces a decentralized compliance monitoring and reporting system that bridges the gap between traditional regulatory requirements and decentralized finance. The system allows DeFi protocols to demonstrate compliance with various regulatory frameworks including KYC, AML, Sanctions Screening, Accredited Investor Verification, Tax Reporting, and Licensing requirements.

### Key Features

- **Multi-Framework Support**: Six comprehensive regulatory frameworks (KYC, AML, Accredited Investor, Sanctions, Tax Reporting, Licensing)
- **Decentralized Attestation Network**: Independent attestors stake STX tokens to provide compliance verification
- **Economic Security**: Staking requirements (1000 STX minimum) with slashing mechanisms for false attestations
- **Reputation System**: Attestor performance tracking with reputation scoring
- **Automated Compliance Scoring**: Aggregate compliance scores from multiple attestors with configurable thresholds
- **Risk-Based Monitoring**: Dynamic protocol risk scoring based on compliance across frameworks
- **Dispute Resolution**: Built-in mechanism for challenging attestations with economic penalties
- **Time-Locked Validity**: Attestations expire after defined periods, requiring renewal
- **Composability**: Other smart contracts can query compliance status for conditional logic

## Architecture

### Core Components

#### 1. Protocol Registry
Protocols register themselves to begin compliance tracking:
- Unique protocol identification
- Owner-controlled configuration
- Risk score calculation
- Active/inactive status management

#### 2. Attestor Network
Independent third-party auditors who verify compliance:
- Minimum stake requirement (1000 STX)
- Framework specialization
- Reputation tracking
- Cooldown periods between attestations

#### 3. Attestation System
Compliance verification records:
- Evidence-based attestations (hash-based)
- Validity periods (~1 year)
- Framework-specific scoring (0-100)
- Revocation capabilities

#### 4. Compliance Engine
Automated compliance state management:
- Aggregate score calculation
- Threshold-based status determination
- Multi-attestor requirements
- Expiration tracking

#### 5. Dispute Mechanism
Challenge system for maintaining integrity:
- Open dispute filing
- Admin-resolved disputes
- Slashing for upheld disputes (20% of stake)
- Reputation penalties and rewards

## Regulatory Frameworks

### FRAMEWORK-KYC (u1)
Know Your Customer verification for user identity validation.

### FRAMEWORK-AML (u2)
Anti-Money Laundering compliance for transaction monitoring and reporting.

### FRAMEWORK-ACCREDITED (u3)
Accredited Investor verification for securities compliance.

### FRAMEWORK-SANCTIONS (u4)
Sanctions screening against international watchlists.

### FRAMEWORK-TAX (u5)
Tax reporting and compliance documentation.

### FRAMEWORK-LICENSING (u6)
Regulatory licensing and authorization verification.

## Contract Interface

### Protocol Management

#### `register-protocol`
```clarity
(register-protocol (name (string-ascii 64)))
```
Register a new DeFi protocol for compliance tracking.

**Parameters:**
- `name`: Protocol name (max 64 characters)

**Returns:** Protocol ID (uint)

#### `configure-compliance`
```clarity
(configure-compliance 
    (protocol-id uint)
    (framework uint)
    (min-attestors uint)
    (threshold uint))
```
Configure compliance requirements for a specific framework.

**Parameters:**
- `protocol-id`: Protocol identifier
- `framework`: Framework type (1-6)
- `min-attestors`: Minimum number of attestations required
- `threshold`: Minimum compliance score (0-100)

**Returns:** Success boolean

### Attestor Management

#### `register-attestor`
```clarity
(register-attestor 
    (name (string-ascii 64))
    (stake uint))
```
Register as a compliance attestor with stake.

**Parameters:**
- `name`: Attestor name
- `stake`: Stake amount (minimum 1000 STX in microSTX)

**Returns:** Attestor ID (uint)

#### `add-framework`
```clarity
(add-framework (framework uint))
```
Add framework specialization for attestor.

**Parameters:**
- `framework`: Framework type (1-6)

**Returns:** Success boolean

### Attestation Operations

#### `submit-attestation`
```clarity
(submit-attestation
    (protocol-id uint)
    (framework uint)
    (score uint)
    (evidence (buff 32)))
```
Submit a compliance attestation for a protocol.

**Parameters:**
- `protocol-id`: Protocol identifier
- `framework`: Framework type
- `score`: Compliance score (0-100)
- `evidence`: Evidence hash (32 bytes)

**Returns:** Attestation ID (uint)

**Requirements:**
- Attestor must be registered and active
- Must have framework authorization
- Cooldown period must be satisfied (144 blocks)
- Protocol must have framework configured

### Compliance Management

#### `update-compliance`
```clarity
(update-compliance 
    (protocol-id uint)
    (framework uint))
```
Recalculate and update compliance status for a framework.

**Parameters:**
- `protocol-id`: Protocol identifier
- `framework`: Framework type

**Returns:** Updated status code

**Status Codes:**
- `STATUS-PENDING (u0)`: Awaiting attestations
- `STATUS-COMPLIANT (u1)`: Meets threshold requirements
- `STATUS-NON-COMPLIANT (u2)`: Below threshold
- `STATUS-SUSPENDED (u3)`: Administratively suspended

#### `flag-violation`
```clarity
(flag-violation 
    (protocol-id uint)
    (framework uint))
```
Flag a compliance violation (admin only).

**Parameters:**
- `protocol-id`: Protocol identifier
- `framework`: Framework type

**Returns:** Success boolean

### Dispute Resolution

#### `file-dispute`
```clarity
(file-dispute 
    (attestation-id uint)
    (reason (string-ascii 256)))
```
Challenge an attestation's validity.

**Parameters:**
- `attestation-id`: Attestation identifier
- `reason`: Dispute rationale (max 256 characters)

**Returns:** Dispute ID (uint)

#### `resolve-dispute`
```clarity
(resolve-dispute 
    (dispute-id uint)
    (upheld bool))
```
Resolve a dispute (admin only).

**Parameters:**
- `dispute-id`: Dispute identifier
- `upheld`: Whether dispute is valid

**Returns:** Dispute outcome (bool)

**Effects:**
- If upheld: Attestation revoked, attestor slashed (20%), reputation penalized (-20)
- If rejected: Attestor reputation boosted (+5), successful attestation count increased

### Governance

#### `add-admin`
```clarity
(add-admin (admin principal))
```
Add an administrator (owner only).

#### `pause`
```clarity
(pause)
```
Pause contract operations (owner only).

#### `unpause`
```clarity
(unpause)
```
Resume contract operations (owner only).

## Read-Only Functions

### Protocol Queries

#### `get-protocol`
```clarity
(get-protocol (protocol-id uint))
```
Retrieve protocol details.

**Returns:** Protocol data or none

#### `get-protocol-summary`
```clarity
(get-protocol-summary (protocol-id uint))
```
Get comprehensive protocol overview.

**Returns:** 
```clarity
{
    protocol-id: uint,
    name: string-ascii,
    owner: principal,
    risk-score: uint,
    active: bool
}
```

### Compliance Queries

#### `get-compliance-state`
```clarity
(get-compliance-state 
    (protocol-id uint)
    (framework uint))
```
Retrieve compliance state for a framework.

**Returns:**
```clarity
{
    status: uint,
    score: uint,
    updated-at: uint,
    expires-at: uint,
    violations: uint
}
```

#### `is-compliant`
```clarity
(is-compliant 
    (protocol-id uint)
    (framework uint))
```
Check if protocol is currently compliant.

**Returns:** Boolean indicating compliance status

### Attestor Queries

#### `get-attestor`
```clarity
(get-attestor (attestor-id uint))
```
Retrieve attestor details.

**Returns:** Attestor data or none

### System Queries

#### `get-metrics`
```clarity
(get-metrics)
```
Retrieve system-wide metrics.

**Returns:**
```clarity
{
    protocols: uint,
    attestors: uint,
    attestations: uint,
    disputes: uint,
    paused: bool
}
```

## Economic Model

### Staking Mechanism

**Attestor Staking:**
- Minimum stake: 1,000 STX (1,000,000,000 microSTX)
- Stake locks capital as collateral
- Required to submit attestations
- Subject to slashing for fraudulent behavior

### Slashing Conditions

**Automatic Slashing (20% of stake):**
- Dispute upheld against attestor's attestation
- False or misleading compliance verification
- Reputation penalty applied (-20 points)

### Reputation System

**Reputation Score (0-100):**
- Starting reputation: 100
- Penalty for upheld disputes: -20
- Reward for rejected disputes: +5
- Successful attestations tracked separately
- Low reputation (<50) may restrict reactivation

### Cooldown Periods

**Attestation Cooldown:**
- 144 blocks (~1 day) between attestations
- Prevents spam and encourages quality
- Applies per attestor, not per framework

**Validity Periods:**
- Attestations valid for 52,560 blocks (~1 year)
- Compliance states require renewal
- Expired attestations excluded from scoring

## Risk Scoring Algorithm

Protocol risk scores are calculated using weighted framework compliance:

```
Risk Score = 100 - Weighted Compliance Score

Weighted Compliance = (KYC × 0.30) + (AML × 0.40) + (Sanctions × 0.30)
```

**Interpretation:**
- 0-20: Low risk (high compliance)
- 21-40: Moderate-low risk
- 41-60: Moderate risk
- 61-80: Moderate-high risk
- 81-100: High risk (low compliance)

## Use Cases

### 1. DeFi Lending Platforms
Verify borrower compliance before loan approval:
```clarity
(let ((compliant (unwrap! (contract-call? .ucalegon is-compliant protocol-id FRAMEWORK-KYC) false)))
    (if compliant
        (approve-loan borrower amount)
        (reject-loan borrower)))
```

### 2. Decentralized Exchanges
Enforce accredited investor requirements:
```clarity
(contract-call? .ucalegon is-compliant trader-protocol FRAMEWORK-ACCREDITED)
```

### 3. Security Token Platforms
Maintain continuous compliance monitoring:
```clarity
(contract-call? .ucalegon get-compliance-state issuer-id FRAMEWORK-LICENSING)
```

### 4. Cross-Border Payment Protocols
Sanctions screening for international transfers:
```clarity
(contract-call? .ucalegon is-compliant sender-protocol FRAMEWORK-SANCTIONS)
```

### 5. Institutional DeFi Access
Risk assessment for institutional participation:
```clarity
(contract-call? .ucalegon get-protocol-summary institution-id)
```

## Integration Guide

### For Protocols

**Step 1: Register Protocol**
```clarity
(contract-call? .ucalegon register-protocol "My DeFi Protocol")
```

**Step 2: Configure Frameworks**
```clarity
(contract-call? .ucalegon configure-compliance 
    protocol-id 
    FRAMEWORK-KYC 
    u3      ;; require 3 attestors
    u75)    ;; 75% threshold
```

**Step 3: Monitor Compliance**
```clarity
(contract-call? .ucalegon is-compliant protocol-id FRAMEWORK-KYC)
```

### For Attestors

**Step 1: Register with Stake**
```clarity
(contract-call? .ucalegon register-attestor 
    "Compliance Corp" 
    u1000000000)  ;; 1000 STX
```

**Step 2: Add Framework Specialization**
```clarity
(contract-call? .ucalegon add-framework FRAMEWORK-KYC)
(contract-call? .ucalegon add-framework FRAMEWORK-AML)
```

**Step 3: Submit Attestations**
```clarity
(contract-call? .ucalegon submit-attestation
    protocol-id
    FRAMEWORK-KYC
    u85                    ;; 85% compliance score
    evidence-hash)         ;; 32-byte hash
```

### For DApp Developers

Query compliance status before critical operations:

```clarity
(define-public (execute-regulated-action (user principal))
    (let ((user-protocol-id (unwrap! (get-user-protocol user) ERR-NO-PROTOCOL)))
        (asserts! (unwrap! (contract-call? .ucalegon is-compliant 
            user-protocol-id 
            FRAMEWORK-KYC) false) ERR-NOT-COMPLIANT)
        
        ;; Execute action
        (ok true)))
```

## Security Considerations

### Economic Security
- Minimum stake requirements ensure skin-in-the-game
- Slashing mechanism deters malicious behavior
- Reputation system creates long-term incentives

### Time-Based Security
- Cooldown periods prevent attestation spam
- Validity periods require ongoing verification
- Dispute windows allow community oversight

### Access Control
- Multi-tier authorization (Owner → Admin → Attestor → Protocol)
- Emergency pause functionality
- Owner-controlled admin management

### Data Integrity
- Evidence-based attestations (cryptographic hashes)
- Immutable attestation records
- Transparent compliance scoring

## Testing Recommendations

### Unit Tests
- Protocol registration and configuration
- Attestor registration with various stake amounts
- Attestation submission with cooldown validation
- Compliance score calculation
- Dispute resolution outcomes
- Admin function access control

### Integration Tests
- Multi-attestor compliance scenarios
- Cross-framework compliance tracking
- Time-based expiration handling
- Slashing and reputation updates
- Pause/unpause state transitions

### Edge Cases
- Minimum stake boundary conditions
- Zero attestations scenario
- Simultaneous attestation submissions
- Expired attestation filtering
- Maximum list length handling (100 attestations)

## Deployment

### Mainnet Deployment
```bash
clarinet deploy --mainnet
```

### Testnet Deployment
```bash
clarinet deploy --testnet
```

### Contract Initialization
The contract automatically initializes the deployer as the first admin upon deployment.

## Event Emissions

All significant state changes emit events for off-chain tracking:

- `protocol-registered`: New protocol registration
- `compliance-configured`: Framework configuration
- `attestor-registered`: New attestor registration
- `framework-added`: Attestor adds framework
- `attestation-submitted`: New attestation
- `compliance-updated`: Status change
- `violation-flagged`: Compliance violation
- `dispute-filed`: New dispute
- `dispute-resolved`: Dispute resolution
- `admin-added`: New admin
- `paused`/`unpaused`: Contract state change

## Governance

### Owner Responsibilities
- Add/remove administrators
- Pause contract in emergencies
- System parameter oversight

### Administrator Responsibilities
- Resolve disputes fairly
- Flag violations when detected
- Emergency intervention for protocol suspensions

### Community Oversight
- File disputes for questionable attestations
- Monitor attestor performance
- Report systematic issues

## Future Enhancements

Potential upgrades for consideration:

- **Dynamic Threshold Adjustment**: AI-driven compliance thresholds
- **Multi-Signature Admin**: Distributed admin control
- **Automated Renewal**: Optional auto-renewal for attestations
- **Weighted Attestor Scores**: Reputation-weighted compliance calculations
- **Cross-Chain Bridges**: Compliance portability to other chains
- **Attestation Bonding Curves**: Dynamic staking requirements
- **Privacy-Preserving Attestations**: Zero-knowledge compliance proofs
- **Oracle Integration**: Real-time regulatory data feeds
- **Insurance Pools**: Slashing funds redistributed to affected protocols
- **Delegation**: Attestor delegation and sub-attestors
