# Drug Supply Chain Smart Contract

A blockchain-based pharmaceutical supply chain tracking system that ensures transparency, traceability, and authenticity of drug movement from Manufacturer → Distributor → Pharmacy → Hospital → Patient.

This system prevents counterfeit drugs and ensures secure tracking of product lifecycle.

## Architecture

Participants:
- Manufacturer
- Distributor
- Pharmacy
- Hospital
- Patient
- Admin

Drug status is tracked using enums representing lifecycle stages.

## Features

### Drug Registration
- Only Manufacturer can create drug batches
- Each drug has unique ID

### Status Tracking
- Lifecycle tracking via enum
- Ensures valid status transitions

### Role Management
- Role-based access control
- Only authorized entity can update specific stage

### Recall Mechanism
- Drugs can be marked as recalled
- Prevents further movement

### Event Logging
- Every state transition emits event
- Enables off-chain monitoring

## Security

- Modifier-based access restriction
- State validation before transition
- No arbitrary status jumps
- Enum-based gas-efficient state management

## Testing

Test cases include:
- Proper lifecycle transitions
- Invalid transition reverts
- Unauthorized access checks
- Recall functionality

## Tech Stack

- Solidity
- Hardhat
- Ethers.js
- Chai

## 📦 How to Run

npm install
npx hardhat compile
npx hardhat test
