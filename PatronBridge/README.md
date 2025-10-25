# PatronBridge

A decentralized quadratic funding protocol on Stacks blockchain that amplifies collective support for creators and community projects.

## Overview

PatronBridge implements quadratic funding to create a fair and democratic system for backing projects. By mathematically amplifying the impact of small contributions from many supporters, the protocol ensures that community consensus drives resource allocation rather than the preferences of a few large donors.

## Core Principles

- **Democratic Allocation**: Broad community support matters more than large individual pledges
- **Quadratic Amplification**: Subsidy distribution based on the square root of patron counts
- **Transparent Operations**: All pledges, subsidies, and distributions recorded on-chain
- **Time-Bounded Campaigns**: Structured funding periods with clear start and end dates
- **Creator Empowerment**: Direct payouts to project founders with no intermediaries

## Key Features

### For Campaign Facilitators

- Launch time-bounded backing campaigns with custom parameters
- Build subsidy reserves to amplify community contributions
- Finalize campaigns and enable founder payouts
- Full transparency into pledge activity and project performance

### For Project Founders

- Register projects within active campaigns
- Receive direct pledges from community patrons
- Earn quadratic subsidy bonuses based on patron diversity
- Claim combined pledges and subsidies after campaign closure

### For Patrons

- Discover and support projects aligned with their values
- Make meaningful contributions of any size
- Amplify impact through quadratic matching mechanics
- One pledge per project ensures fair participation

## How Quadratic Funding Works

The subsidy allocation formula rewards projects with broad community support:

```
Subsidy Share = sqrt(patron_count) × base_amount
Total Payout = Direct Pledges + Subsidy Share
```

### Example Scenario

**Project A**: 100 patrons × 1 STX each = 100 STX direct pledges
- Subsidy: sqrt(100) × 1 STX = 10 STX
- **Total: 110 STX**

**Project B**: 1 patron × 100 STX = 100 STX direct pledges
- Subsidy: sqrt(1) × 1 STX = 1 STX
- **Total: 101 STX**

Despite equal direct contributions, Project A receives more total funding due to broader community consensus.

## Contract Architecture

### Data Structures

**Backing Campaigns**: Top-level funding events with facilitators, subsidy reserves, and timelines

**Projects**: Individual initiatives registered within campaigns seeking patron support

**Patron Ledger**: Records of all pledges linking patrons to specific projects

### State Management

- Campaign lifecycle: Open → Closed
- Project lifecycle: Open → Closed
- One-time pledge limit per patron per project
- Immutable records once transactions complete

## Function Reference

### Read-Only Functions

```clarity
(get-backing-campaign (campaign-id uint))
;; Retrieves campaign details

(get-project (campaign-id uint) (project-id uint))
;; Retrieves project information

(get-patron-ledger (campaign-id uint) (project-id uint) (patron principal))
;; Checks pledge status for a specific patron

(get-campaign-index)
;; Returns total number of campaigns created

(get-project-total (campaign-id uint))
;; Returns number of projects in a campaign

(compute-subsidy-share (campaign-id uint) (project-id uint))
;; Calculates quadratic subsidy for a project
```

### Public Functions

```clarity
(launch-campaign (title) (summary) (duration))
;; Creates new backing campaign

(deposit-subsidy (campaign-id) (amount))
;; Adds STX to campaign subsidy reserve

(register-project (campaign-id) (title) (summary))
;; Submits new project to campaign

(pledge-support (campaign-id) (project-id) (amount))
;; Makes pledge to support a project

(close-campaign (campaign-id))
;; Finalizes campaign after deadline

(claim-proceeds (campaign-id) (project-id))
;; Founder claims pledges + subsidy

(revise-service-fee (new-fee))
;; Admin adjusts platform fee (max 10%)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-admin-restricted | Admin-only operation |
| u101 | err-resource-missing | Campaign or project not found |
| u102 | err-duplicate-entry | Resource already exists |
| u103 | err-amount-invalid | Invalid amount specified |
| u104 | err-campaign-inactive | Campaign not active |
| u105 | err-campaign-concluded | Campaign deadline passed |
| u106 | err-duplicate-backing | Already pledged to project |
| u107 | err-access-denied | Unauthorized operation |

## Security Features

- **Sybil Resistance**: One pledge per patron per project
- **Escrow Protection**: Contract holds funds until campaign closes
- **Access Control**: Only founders can claim their project proceeds
- **Fee Limits**: Platform fee capped at 10%
- **Temporal Constraints**: Campaigns operate within defined time windows
- **Immutable Records**: All transactions permanently recorded

## Use Cases

### Creative Support
- Artist patronage campaigns
- Writer and author funding rounds
- Musician and performer backing
- Content creator support programs

### Community Projects
- Local infrastructure improvements
- Neighborhood initiative funding
- Community event sponsorship
- Public space enhancement

### Open Source Development
- Software project funding
- Documentation and tutorial support
- Tool and library development
- Security audit sponsorship

### Research & Education
- Academic research funding
- Educational content creation
- Learning resource development
- Scholarship programs

### Social Impact
- Nonprofit project support
- Charitable initiative backing
- Environmental project funding
- Community health programs
