# Atomic ERC1155 Distributor

A flexible and secure Clarity smart contract for atomic multi-token distribution with advanced access controls, designed for complex token management scenarios.

## Overview

The Atomic ERC1155 Distributor provides a robust mechanism for managing and distributing token collections with granular control, supporting:

- Batch token transfers
- Advanced distribution rules
- Role-based access control
- Transfer restrictions
- Atomic transaction guarantees

Ideal for complex token economies, reward systems, and multi-token distribution scenarios.

## Architecture

The system implements a flexible token distribution mechanism with comprehensive tracking:

```mermaid
graph TD
    A[Token Distributor] --> B[Balance Tracking]
    A --> C[Distribution Rules]
    A --> D[Role Management]
    A --> E[Transfer Restrictions]
    
    B --> F[Per-Account Balances]
    C --> G[Supply Limits]
    D --> H[Minter Roles]
    E --> I[Transfer Approvals]
    
    F --> J[Token Transfers]
    G --> K[Mint/Burn Controls]
    H --> L[Atomic Batch Operations]
    I --> L
```

Core components:
- Dynamic token balance tracking
- Configurable distribution rules
- Role-based access controls
- Transfer restriction mechanisms
- Atomic batch transfer support

## Contract Documentation

### erc1155-distributor.clar

The main contract managing multi-token distribution and tracking.

#### Key Features:

1. **Token Management**
   - Multi-token balance tracking
   - Flexible minting and burning
   - Total supply controls

2. **Distribution Controls**
   - Token transfer restrictions
   - Role-based access management
   - Atomic batch transfer support

3. **Security Mechanisms**
   - Pausable contract
   - Administrator controls
   - Detailed error handling

## Getting Started

### Prerequisites
- Clarinet
- Stacks wallet

### Installation

1. Clone the repository
2. Install dependencies:
```bash
clarinet install
```

3. Test the contract:
```bash
clarinet test
```

### Basic Usage

1. Check token balance:
```clarity
(contract-call? .erc1155-distributor get-balance tx-sender token-id)
```

2. Transfer tokens:
```clarity
(contract-call? .erc1155-distributor transfer 
  recipient-principal 
  token-id 
  amount)
```

3. Batch transfer tokens:
```clarity
(contract-call? .erc1155-distributor batch-transfer
  recipients-list
  token-ids-list
  amounts-list)
```

## Function Reference

### Token Balance Management

```clarity
(get-balance (account principal) (token-id uint))
(total-supply (token-id uint))
```

### Token Transfers

```clarity
(transfer (recipient principal) (token-id uint) (amount uint))
(batch-transfer 
  (recipients (list 200 principal))
  (token-ids (list 200 uint))
  (amounts (list 200 uint)))
```

### Administrative Functions

```clarity
(set-distributor-role (account principal) (is-minter bool) (is-burner bool))
(pause-contract)
(unpause-contract)
```

## Development

### Testing

Run the test suite:
```bash
clarinet test
```

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```bash
clarinet deploy
```

## Security Considerations

1. **Access Control**
   - Granular role-based permissions
   - Administrator-controlled contract state
   - Detailed transfer restrictions

2. **Transaction Safety**
   - Atomic batch transfer guarantees
   - Comprehensive error handling
   - Transfer validation mechanisms

3. **Flexibility**
   - Configurable token distribution rules
   - Pausable contract functionality
   - Support for complex token economies