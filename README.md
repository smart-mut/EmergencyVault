# EmergencyVault

A secure multi-signature wallet smart contract built on Stacks blockchain for managing family emergency funds. EmergencyVault requires multiple family member consensus to withdraw funds, ensuring that important financial decisions are made collectively.

## Overview

EmergencyVault is designed to provide a safe and transparent way for families to pool emergency funds with built-in safeguards. The contract implements a multi-signature mechanism where withdrawals can only be executed after receiving approval from a configurable threshold of authorized family members.

## Features

- **Multi-Signature Security**: Requires multiple authorized signers to approve withdrawals, preventing unilateral access to funds
- **Flexible Threshold Configuration**: Adjustable signature threshold to match family requirements
- **Dynamic Signer Management**: Add or remove authorized family members as needed
- **Proposal-Based Withdrawals**: All withdrawal requests create trackable proposals with full audit trail
- **Confirmation Revocation**: Signers can revoke their confirmation before proposal execution
- **Balance Tracking**: Real-time visibility of vault balance
- **STX Deposits**: Simple and secure deposit mechanism for funding the vault
- **Transparent Audit Trail**: All proposals track proposer, confirmations, execution status, and creation time

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2
- **Contract Version**: 1.0.0
- **Epoch**: 2.5
- **Token**: STX (native Stacks token)

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller is not authorized to perform this action |
| u101 | ERR_ALREADY_SIGNER | Address is already a signer |
| u102 | ERR_NOT_SIGNER | Address is not a signer |
| u103 | ERR_INVALID_THRESHOLD | Invalid signature threshold value |
| u104 | ERR_PROPOSAL_NOT_FOUND | Proposal ID does not exist |
| u105 | ERR_ALREADY_CONFIRMED | Signer has already confirmed this proposal |
| u106 | ERR_ALREADY_EXECUTED | Proposal has already been executed |
| u107 | ERR_NOT_ENOUGH_CONFIRMATIONS | Insufficient confirmations to execute proposal |
| u108 | ERR_INSUFFICIENT_BALANCE | Vault balance is too low for withdrawal |
| u109 | ERR_TRANSFER_FAILED | STX transfer operation failed |
| u110 | ERR_INVALID_AMOUNT | Amount must be greater than zero |
| u111 | ERR_INVALID_RECIPIENT | Recipient address is invalid |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EmergencyVault
```

2. Navigate to the contract directory:
```bash
cd EmergencyVault_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Depositing Funds

Any user can deposit STX into the vault:

```clarity
(contract-call? .EmergencyVault deposit u1000000)
```

This deposits 1 STX (1,000,000 micro-STX) into the vault.

### Adding a Family Member as Signer

Existing signers can add new authorized signers:

```clarity
(contract-call? .EmergencyVault add-signer 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Updating Signature Threshold

Change the number of required confirmations:

```clarity
(contract-call? .EmergencyVault update-threshold u3)
```

This requires 3 confirmations for any withdrawal to be executed.

### Proposing a Withdrawal

Any signer can propose a withdrawal:

```clarity
(contract-call? .EmergencyVault propose-withdrawal
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u500000)
```

This creates a proposal to send 0.5 STX to the specified recipient. The proposer's confirmation is automatically counted.

### Confirming a Proposal

Other signers confirm the proposal:

```clarity
(contract-call? .EmergencyVault confirm-proposal u0)
```

### Executing a Proposal

Once the threshold is met, any signer can execute:

```clarity
(contract-call? .EmergencyVault execute-proposal u0)
```

### Revoking Confirmation

Before execution, a signer can revoke their confirmation:

```clarity
(contract-call? .EmergencyVault revoke-confirmation u0)
```

### Checking Vault Balance

```clarity
(contract-call? .EmergencyVault get-vault-balance)
```

### Checking if Address is Signer

```clarity
(contract-call? .EmergencyVault check-is-signer 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Viewing Proposal Details

```clarity
(contract-call? .EmergencyVault get-proposal u0)
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-signature-threshold`
Returns the current signature threshold required for proposal execution.

**Returns**: `(response uint uint)`

#### `get-total-signers`
Returns the total number of authorized signers.

**Returns**: `(response uint uint)`

#### `check-is-signer`
Checks if a given principal is an authorized signer.

**Parameters**:
- `address` (principal): The address to check

**Returns**: `(response bool uint)`

#### `get-vault-balance`
Returns the current STX balance held in the vault.

**Returns**: `(response uint uint)`

#### `get-proposal`
Retrieves details of a specific proposal.

**Parameters**:
- `proposal-id` (uint): The ID of the proposal

**Returns**: `(response (optional proposal-data) uint)`

Proposal data includes:
- `proposer`: The principal who created the proposal
- `recipient`: The intended recipient of funds
- `amount`: The amount of STX to transfer
- `confirmations`: Current number of confirmations
- `executed`: Whether the proposal has been executed
- `created-at`: Block height when proposal was created

#### `has-signer-confirmed`
Checks if a specific signer has confirmed a proposal.

**Parameters**:
- `proposal-id` (uint): The proposal ID
- `signer` (principal): The signer's address

**Returns**: `(response bool uint)`

### Public Functions

#### `deposit`
Deposits STX into the vault. Can be called by anyone.

**Parameters**:
- `amount` (uint): Amount of STX to deposit (in micro-STX)

**Returns**: `(response bool uint)`

**Requirements**:
- Amount must be greater than zero
- Caller must have sufficient STX balance

#### `add-signer`
Adds a new authorized signer to the vault.

**Parameters**:
- `new-signer` (principal): Address of the new signer

**Returns**: `(response bool uint)`

**Requirements**:
- Caller must be an existing signer
- New signer must not already be a signer

#### `remove-signer`
Removes an authorized signer from the vault.

**Parameters**:
- `signer-to-remove` (principal): Address of the signer to remove

**Returns**: `(response bool uint)`

**Requirements**:
- Caller must be an existing signer
- Target must be an existing signer
- Total signers must remain greater than the threshold after removal

#### `update-threshold`
Updates the signature threshold required for proposal execution.

**Parameters**:
- `new-threshold` (uint): The new threshold value

**Returns**: `(response bool uint)`

**Requirements**:
- Caller must be a signer
- Threshold must be greater than 0 and less than or equal to total signers

#### `propose-withdrawal`
Creates a new withdrawal proposal.

**Parameters**:
- `recipient` (principal): The address to receive the funds
- `amount` (uint): Amount of STX to withdraw (in micro-STX)

**Returns**: `(response uint uint)` - Returns the proposal ID on success

**Requirements**:
- Caller must be a signer
- Amount must be greater than zero
- Recipient cannot be the vault contract itself
- Vault must have sufficient balance
- Proposer's confirmation is automatically recorded

#### `confirm-proposal`
Confirms an existing withdrawal proposal.

**Parameters**:
- `proposal-id` (uint): The ID of the proposal to confirm

**Returns**: `(response bool uint)`

**Requirements**:
- Caller must be a signer
- Proposal must exist
- Proposal must not be executed
- Caller must not have already confirmed

#### `execute-proposal`
Executes a withdrawal proposal that has met the confirmation threshold.

**Parameters**:
- `proposal-id` (uint): The ID of the proposal to execute

**Returns**: `(response bool uint)`

**Requirements**:
- Caller must be a signer
- Proposal must exist
- Proposal must not be executed
- Confirmations must meet or exceed threshold
- Vault must have sufficient balance at execution time

#### `revoke-confirmation`
Revokes a previously given confirmation.

**Parameters**:
- `proposal-id` (uint): The ID of the proposal

**Returns**: `(response bool uint)`

**Requirements**:
- Caller must be a signer
- Proposal must exist
- Proposal must not be executed
- Caller must have previously confirmed

## Deployment Guide

### Local Development (Devnet)

1. Start the local development environment:
```bash
clarinet integrate
```

2. Deploy the contract in the Clarinet console:
```clarity
::deploy_contract EmergencyVault
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

Or manually using Stacks CLI:
```bash
stacks deploy EmergencyVault_contract/contracts/EmergencyVault.clar \
  --network testnet \
  --private-key <your-private-key>
```

### Mainnet Deployment

1. Thoroughly test on testnet before mainnet deployment

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

Or manually using Stacks CLI:
```bash
stacks deploy EmergencyVault_contract/contracts/EmergencyVault.clar \
  --network mainnet \
  --private-key <your-private-key>
```

### Post-Deployment Steps

1. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

2. Add initial family members as signers:
```clarity
(contract-call? .EmergencyVault add-signer '<family-member-address>)
```

3. Set appropriate signature threshold:
```clarity
(contract-call? .EmergencyVault update-threshold u2)
```

4. Fund the vault with initial deposit:
```clarity
(contract-call? .EmergencyVault deposit u10000000)
```

## Security Notes

### Best Practices

1. **Threshold Configuration**: Set the signature threshold to at least 2 to ensure multi-party consensus. For larger families, consider requiring majority approval (e.g., 3 of 5 signers).

2. **Signer Management**:
   - Only add trusted family members as signers
   - Regularly review the list of authorized signers
   - Remove signers who should no longer have access
   - Ensure total signers always exceeds the threshold

3. **Proposal Review**:
   - Always verify proposal details before confirming
   - Check recipient addresses carefully to avoid sending funds to wrong addresses
   - Confirm the withdrawal amount is correct

4. **Private Key Security**:
   - Each signer must securely store their private keys
   - Never share private keys
   - Use hardware wallets for mainnet deployments

5. **Testing**:
   - Thoroughly test all functions on devnet and testnet before mainnet deployment
   - Test edge cases like threshold changes and signer removal
   - Verify proposal execution with various confirmation scenarios

### Security Features

- **Authorization Checks**: All sensitive functions verify caller is an authorized signer
- **Reentrancy Protection**: Contract uses Clarity's built-in protections against reentrancy
- **Balance Validation**: Proposals validate sufficient balance before creation and at execution
- **Immutable Execution**: Executed proposals cannot be re-executed or modified
- **Threshold Enforcement**: Withdrawals strictly require threshold confirmations

### Known Limitations

1. **No Time Locks**: Proposals do not have expiration times. Consider implementing time-based logic for your use case.

2. **Signer Removal**: Removing signers does not invalidate their confirmations on existing proposals. Plan accordingly when removing signers.

3. **Threshold Changes**: Changing threshold does not affect existing proposals. Existing proposals use the threshold in effect at execution time.

4. **No Emergency Recovery**: There is no built-in emergency recovery mechanism. Ensure at least threshold number of signers always have access.

### Audit Status

This contract has not undergone a professional security audit. For production use with significant funds, a professional audit is strongly recommended.

## License

This project is provided as-is for educational and family financial management purposes.

## Support

For issues, questions, or contributions, please refer to the project repository.

## Version History

- **1.0.0** - Initial release with core multi-signature functionality
  - Multi-signer support with configurable threshold
  - Proposal-based withdrawal system
  - Signer management (add/remove)
  - Confirmation revocation
  - STX deposit and withdrawal capabilities
