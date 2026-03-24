
## Overview

RailNet is a comprehensive smart contract system built on the Stacks blockchain using Clarity. It enables transparent, secure, and efficient management of railway freight operations across multiple states and jurisdictions.

## Features

- **Cargo Management**: Register, track, and manage railway cargo shipments
- **Multi-State Operations**: Support for cross-state freight movement with jurisdiction tracking
- **Carrier Management**: Register and manage railway carriers with reputation tracking
- **Route Management**: Define and manage railway routes between stations
- **Status Tracking**: Real-time status updates for cargo throughout the journey
- **Weight & Value Tracking**: Monitor cargo weight, volume, and declared value
- **Payment Handling**: Secure payment processing for freight services
- **Access Control**: Role-based permissions for operators, carriers, and administrators

## Core Functionality

### Cargo Operations
- Register new cargo shipments
- Update cargo status (pending, in-transit, delivered, cancelled)
- Track cargo location and current state
- Transfer cargo between carriers

### Carrier Management
- Register railway carriers
- Track carrier performance and reputation
- Manage carrier capacity and availability
- Monitor active shipments per carrier

### Route Management
- Define railway routes between stations
- Track distance and estimated transit time
- Manage route pricing and availability
- Support for multi-state routes

### Payment & Settlements
- Process freight payments
- Hold deposits and release upon delivery
- Track payment status per shipment
- Automated settlement processing

## Technical Details

### Data Structures
- Cargo records with comprehensive metadata
- Carrier profiles and performance metrics
- Route definitions with pricing
- Payment tracking and escrow management

### Security Features
- Contract owner controls for administrative functions
- Carrier verification system
- Payment escrow for secure transactions
- State validation for all operations

## Usage

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Setup
```bash
cd railnet
clarinet check
```

### Testing
```bash
clarinet test
```

## Contract Architecture

The RailNet platform is implemented as a single, cohesive smart contract that handles:
- Cargo lifecycle management
- Carrier operations and tracking
- Route definitions and management
- Payment processing and settlements
- Administrative controls and governance

## Development

Built with:
- Clarity smart contract language
- Clarinet development environment
- Stacks blockchain

## License

MIT License
