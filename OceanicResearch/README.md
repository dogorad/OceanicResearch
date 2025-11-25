# OceanicResearch 🌊

A decentralized deep sea research expedition platform built on the Stacks blockchain, enabling collaborative ocean exploration through dive-based discoveries and scientist peer review consensus.

## Overview

OceanicResearch is a smart contract system that facilitates the proposal, peer review, and execution of deep sea research expeditions through decentralized governance. Principal investigators propose research hypotheses, scientists provide peer review and funding, and expeditions proceed dive-by-dive with verifiable data collection and discovery documentation.

## Key Features

- **Decentralized Research Proposals**: Scientists can propose ocean expeditions with detailed hypotheses and methodologies
- **Peer Review Funding**: Scientists contribute STX tokens while reviewing expedition proposals
- **Dive-Based Exploration**: Expeditions are executed through sequential dives with individual budgets
- **Lead Oceanographer Oversight**: A designated authority authorizes fund disbursement upon dive completion
- **On-Chain Scientific Collaboration**: All research proposals, reviews, and discoveries are transparently recorded

## Core Concepts

### Research Expeditions

An expedition represents a complete deep sea research project with the following properties:

- **Hypothesis Title**: Research question or objective (min 15 characters)
- **Methodology Description**: Detailed research approach (min 40 characters)
- **Total Funding**: Maximum 1,200,000,000 microSTX
- **Dive Count**: 1-8 individual dives per expedition
- **Status Lifecycle**: PEER_REVIEW → ACTIVE → CONCLUDED (or REJECTED)

### Expedition Dives

Each expedition consists of individual dives that are:

- Planned with specific budgets and dive plans
- Executed sequentially from dive 0 to n-1
- Documented with discovery data submissions
- Funded only after lead oceanographer authorization

### Peer Review Process

1. **Review Window**: 1,440 blocks (~15 days) for scientists to submit reviews
2. **Minimum Funding**: 500 microSTX per review contribution
3. **Voting Power**: 1:1 ratio with funding amount
4. **Consensus Requirement**: 75% support rate from participating scientists
5. **Fund Locking**: Contributions are locked in the contract during review

## Contract Functions

### Public Functions

#### `propose-expedition`
```clarity
(propose-expedition 
  (hypothesis-title (string-ascii 100))
  (methodology-description (string-ascii 500))
  (total-funding uint)
  (dive-count uint))
```
Create a new research expedition proposal. Returns the expedition ID.

**Requirements:**
- Hypothesis title ≥ 15 characters
- Methodology description ≥ 40 characters
- Total funding between 1 and 1,200,000,000 microSTX
- Dive count between 1 and 8

#### `plan-dive`
```clarity
(plan-dive
  (expedition-id uint)
  (dive-id uint)
  (dive-budget uint)
  (dive-plan (string-ascii 200)))
```
Define specifications for a specific expedition dive. Only the principal investigator can plan dives.

**Requirements:**
- Valid expedition ID
- Dive ID within expedition's dive count
- Dive plan ≥ 40 characters
- Called by principal investigator

#### `submit-peer-review`
```clarity
(submit-peer-review
  (expedition-id uint)
  (support bool)
  (funding-amount uint))
```
Review an expedition proposal with STX funding contribution. Tokens are locked in the contract.

**Requirements:**
- Funding amount ≥ 500 microSTX
- Review window still open
- Scientist hasn't already reviewed this expedition
- Valid expedition ID

#### `upload-discovery-data`
```clarity
(upload-discovery-data
  (expedition-id uint)
  (dive-id uint)
  (data (string-ascii 200)))
```
Submit scientific data and discoveries from a completed dive. Only principal investigators can upload data for their expeditions.

**Requirements:**
- Valid expedition and dive IDs
- Dive matches current expedition phase
- Called by principal investigator

#### `authorize-dive-disbursement`
```clarity
(authorize-dive-disbursement
  (expedition-id uint)
  (dive-id uint))
```
Release funding to principal investigator upon dive completion. Only the Lead Oceanographer can authorize disbursements.

**Requirements:**
- Valid expedition and dive IDs
- Called by Lead Oceanographer
- Transfers dive budget from contract to principal investigator
- Advances to next dive or marks expedition as CONCLUDED

### Read-Only Functions

#### `get-expedition`
Returns complete expedition information including peer review tallies and current status.

#### `get-dive`
Returns dive details including budget, plan, status, and discovery data.

#### `get-scientist-contribution`
Returns a scientist's review and funding contribution for a specific expedition.

#### `get-expedition-verdict`
Calculates the current verdict for an expedition proposal:
- **REVIEW_ACTIVE**: Peer review still in progress
- **FUNDED**: Passed consensus with ≥75% support
- **REJECTED**: Failed to meet support threshold

#### `get-expedition-counter`
Returns the total number of expeditions proposed.

#### `get-scientist-profile`
Returns scientist's profile information including total allocated funding.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 800 | ERR_OCEANOGRAPHER_ONLY | Action requires Lead Oceanographer or Principal Investigator privileges |
| 801 | ERR_INVALID_EXPEDITION | Expedition ID doesn't exist |
| 802 | ERR_DUPLICATE_FUNDING | Scientist already reviewed this expedition |
| 803 | ERR_INSUFFICIENT_FUNDING | Funding below minimum requirement |
| 804 | ERR_RESEARCH_EXPIRED | Review window has closed |
| 805 | ERR_DIVE_INVALID | Dive ID invalid or out of sequence |
| 806 | ERR_EXPEDITION_NOT_FUNDED | Expedition not funded by peer review |
| 807 | ERR_INVALID_FUNDS | Funding exceeds maximum or is zero |
| 808 | ERR_INVALID_DIVE_COUNT | Dive count outside 1-8 range |
| 809 | ERR_INVALID_HYPOTHESIS | Hypothesis title too short |
| 810 | ERR_INVALID_METHODOLOGY | Methodology description too short |

## Workflow Example

### 1. Propose a Research Expedition
```clarity
(contract-call? .oceanic-research propose-expedition
  "Hydrothermal Vent Extremophile Biodiversity Survey"
  "Comprehensive sampling of microbial communities at newly discovered hydrothermal vents in the Mariana Trench using ROV-mounted collection systems and real-time DNA sequencing."
  u75000000
  u4)
;; Returns: (ok u1)
```

### 2. Plan Individual Dives
```clarity
(contract-call? .oceanic-research plan-dive
  u1  ;; expedition-id
  u0  ;; dive-id
  u20000000
  "Initial reconnaissance dive to map vent locations, measure temperature gradients, and collect baseline water chemistry samples using CTD rosette array")
```

### 3. Scientists Submit Peer Reviews
```clarity
(contract-call? .oceanic-research submit-peer-review
  u1       ;; expedition-id
  true     ;; support
  u2000)   ;; funding amount in microSTX
```

### 4. Check Verdict After Review Period
```clarity
(contract-call? .oceanic-research get-expedition-verdict u1)
;; Returns: (ok "FUNDED") or (ok "REJECTED")
```

### 5. Upload Discovery Data
```clarity
(contract-call? .oceanic-research upload-discovery-data
  u1  ;; expedition-id
  u0  ;; dive-id
  "Discovered 23 novel extremophile species. Samples: VT-001 to VT-023. Video documentation: https://data.ocean/dive-001. Temperature range: 80-105°C")
```

### 6. Lead Oceanographer Authorizes Disbursement
```clarity
(contract-call? .oceanic-research authorize-dive-disbursement
  u1  ;; expedition-id
  u0) ;; dive-id
;; Transfers 20,000,000 microSTX to principal investigator
```

## Constants & Configuration

| Constant | Value | Description |
|----------|-------|-------------|
| MIN_RESEARCHER_FUNDING | 500 | Minimum microSTX for peer review |
| RESEARCH_WINDOW | 1440 blocks | ~15 days review period |
| SCIENTIST_CONSENSUS | 750/1000 | 75% support required |
| MAX_EXPEDITION_FUNDS | 1,200,000,000 | Maximum microSTX per expedition |
| MIN_HYPOTHESIS_LENGTH | 15 | Minimum hypothesis length |
| MIN_METHODOLOGY_LENGTH | 40 | Minimum methodology/plan length |

## Status Transitions

### Expedition Status Flow
```
PEER_REVIEW → ACTIVE → CONCLUDED
           ↘ REJECTED
```

### Dive Status Flow
```
PRE_DIVE → POST_DIVE → PUBLISHED
```

## Security Considerations

- **Funding Lock**: Scientist contributions are locked in the contract (note: current implementation doesn't include withdrawal mechanism)
- **Lead Oceanographer Authority**: Lead Oceanographer has exclusive disbursement authorization rights
- **Sequential Dives**: Dives must be completed in order (0, 1, 2, etc.)
- **One Review Per Scientist**: Each scientist can only review once per expedition
- **Deadline Enforcement**: Reviews rejected after review window closes
- **Principal Investigator Control**: Only PIs can plan dives and upload discovery data for their expeditions

## Use Cases

### Deep Sea Exploration
- Hydrothermal vent surveys
- Abyssal plain biodiversity studies
- Seamount ecosystem mapping
- Deep ocean trench investigations

### Marine Biology Research
- Species discovery and documentation
- Behavior observation studies
- Ecosystem interaction analysis
- Migration pattern tracking

### Oceanographic Studies
- Current and circulation mapping
- Temperature and salinity profiling
- Chemical composition analysis
- Geological formation surveys

### Technology Development
- ROV and AUV testing
- Sensor platform validation
- Sampling equipment trials
- Communication system deployment

## Comparison with Traditional Research Funding

| Aspect | Traditional | OceanicResearch |
|--------|------------|-----------------|
| Funding Timeline | 6-18 months | ~15 days |
| Peer Review | Closed process | Transparent on-chain |
| Fund Disbursement | Milestone-based | Dive-by-dive |
| Governance | Centralized committees | Decentralized consensus |
| Data Transparency | Published post-research | On-chain documentation |

## Future Enhancements

- Contribution withdrawal mechanism after review concludes
- Reputation system for principal investigators based on completed expeditions
- Multi-signature lead oceanographer authority
- Emergency abort functionality for expeditions
- Dive duration and depth tracking
- Data validation requirements before disbursement
- Scientist reward distribution from successful discoveries
- Integration with decentralized data storage (IPFS, Arweave)
- Publication incentives for open science
- Equipment and vessel registry

## Integration Examples

### With Data Storage Platforms
```clarity
;; Store full datasets off-chain, reference on-chain
(upload-discovery-data
  expedition-id
  dive-id
  "IPFS:QmABC123... - Full dataset 2.3GB - 47 species documented")
```

### With Scientific Journals
```clarity
;; Link published papers to expeditions
(upload-discovery-data
  expedition-id
  dive-id
  "Published: Nature Marine Biology Vol.42 DOI:10.1038/nmb.2024.123")
```

## Development

Built with Clarity smart contract language for the Stacks blockchain.

**Testing:** Use Clarinet for local testing and deployment simulation.

**Deployment:** Deploy to Stacks mainnet or testnet using Clarinet or Stacks CLI.

**Network Requirements:**
- Stacks blockchain node access
- STX tokens for transaction fees
- Wallet integration for scientist interactions

## Community Guidelines

### For Principal Investigators
- Provide detailed, scientifically sound hypotheses
- Create comprehensive methodology descriptions
- Plan realistic dive budgets and objectives
- Document discoveries thoroughly and promptly
- Share data openly with the research community

### For Peer Reviewers
- Evaluate proposals based on scientific merit
- Provide constructive feedback where possible
- Support innovative research approaches
- Consider feasibility and safety
- Contribute funding proportional to confidence level

### For Lead Oceanographer
- Review discovery data before authorizing disbursement
- Ensure compliance with research ethics
- Verify dive completion adequately
- Maintain impartiality in all expeditions
- Support scientific integrity
