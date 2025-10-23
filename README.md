# Credential Cascade 🔐

A secure smart contract for managing and transferring encrypted credentials on the Stacks blockchain using Clarity.

## Overview

Credential Cascade enables users to securely store encrypted authentication data on-chain and transfer access to critical accounts and services to trusted recipients. All credential data is stored in encrypted form, ensuring maximum security while leveraging blockchain's immutability and transparency.

## Features

### 🔒 Secure Credential Storage
- Store encrypted passwords and authentication data on-chain
- Support for multiple services per user
- Active/inactive status management
- Immutable audit trail

### 🔄 Safe Transfer Mechanism
- Two-step transfer process (initiate → accept)
- Cancel pending transfers before acceptance
- Prevent unauthorized access
- Track transfer history with timestamps

### 📊 Comprehensive Tracking
- Query credentials by ID or user
- Monitor pending transfers
- View creation and transfer timestamps
- Maintain user credential lists

## Smart Contract Functions

### Public Functions

#### `create-credential`
Creates a new encrypted credential entry.

```clarity
(create-credential 
  (service-name (string-ascii 100))
  (encrypted-data (string-ascii 500))
)
```

**Parameters:**
- `service-name`: Name of the service (e.g., "Gmail", "AWS", "GitHub")
- `encrypted-data`: Encrypted credential data (encrypt off-chain before storing)

**Returns:** `(ok uint)` - The new credential ID

---

#### `update-credential`
Updates the encrypted data of an existing credential.

```clarity
(update-credential 
  (credential-id uint)
  (encrypted-data (string-ascii 500))
)
```

**Requirements:**
- Caller must be the credential owner
- Credential must be active

---

#### `initiate-transfer`
Initiates a credential transfer to a recipient.

```clarity
(initiate-transfer 
  (credential-id uint)
  (recipient principal)
)
```

**Requirements:**
- Caller must be the credential owner
- Recipient cannot be the sender
- Credential must be active

---

#### `accept-transfer`
Accepts a pending credential transfer.

```clarity
(accept-transfer (credential-id uint))
```

**Requirements:**
- Caller must be the designated recipient
- Transfer must be pending

**Effect:** Transfers ownership to the recipient

---

#### `cancel-transfer`
Cancels a pending credential transfer.

```clarity
(cancel-transfer (credential-id uint))
```

**Requirements:**
- Caller must be the original owner who initiated the transfer

---

#### `deactivate-credential`
Deactivates a credential (makes it temporarily inaccessible).

```clarity
(deactivate-credential (credential-id uint))
```

**Requirements:**
- Caller must be the credential owner
- Credential must be currently active

---

#### `reactivate-credential`
Reactivates a previously deactivated credential.

```clarity
(reactivate-credential (credential-id uint))
```

**Requirements:**
- Caller must be the credential owner
- Credential must be currently inactive

---

### Read-Only Functions

#### `get-credential`
Retrieves credential details by ID.

```clarity
(get-credential (credential-id uint))
```

**Returns:** Credential data including owner, service name, encrypted data, and status

---

#### `get-user-credentials`
Gets all credential IDs for a specific user.

```clarity
(get-user-credentials (user principal))
```

**Returns:** List of credential IDs owned by the user

---

#### `get-pending-transfer`
Checks if a credential has a pending transfer.

```clarity
(get-pending-transfer (credential-id uint))
```

**Returns:** Transfer details (from, to, timestamp) if pending

---

#### `is-credential-owner`
Checks if a user owns a specific credential.

```clarity
(is-credential-owner (credential-id uint) (user principal))
```

**Returns:** `true` if the user owns the credential, `false` otherwise

---

#### `get-credential-nonce`
Gets the current credential counter (total credentials created).

```clarity
(get-credential-nonce)
```

## Data Structures

### Credentials Map
```clarity
{
  owner: principal,
  service-name: (string-ascii 100),
  encrypted-data: (string-ascii 500),
  recipient: (optional principal),
  is-active: bool,
  created-at: uint,
  transferred-at: (optional uint)
}
```

### User Credentials Map
```clarity
{
  credential-ids: (list 100 uint)
}
```

### Pending Transfers Map
```clarity
{
  from: principal,
  to: principal,
  timestamp: uint
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action restricted to contract owner |
| u101 | `err-not-found` | Credential not found |
| u102 | `err-unauthorized` | Caller not authorized for this action |
| u103 | `err-already-exists` | Resource already exists |
| u104 | `err-invalid-recipient` | Invalid recipient address |
| u105 | `err-not-active` | Credential is not active |

## Usage Example

### 1. Create a Credential

```clarity
;; Encrypt your password off-chain first
;; Then store the encrypted data
(contract-call? .credential-cascade create-credential 
  "Gmail Account" 
  "encrypted:AES256:3a7b2c...")
```

### 2. Transfer to Trusted Person

```clarity
;; Initiate transfer
(contract-call? .credential-cascade initiate-transfer 
  u1 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Recipient accepts
(contract-call? .credential-cascade accept-transfer u1)
```

### 3. Query Your Credentials

```clarity
;; Get all your credential IDs
(contract-call? .credential-cascade get-user-credentials tx-sender)

;; Get specific credential details
(contract-call? .credential-cascade get-credential u1)
```

## Security Considerations

### ⚠️ Important Security Notes

1. **Encrypt Off-Chain**: Always encrypt sensitive data before storing it on-chain. The blockchain is public and immutable.

2. **Key Management**: Store encryption keys securely off-chain. Consider using:
   - Hardware wallets
   - Secure key management systems
   - Multi-signature schemes

3. **Data Limits**: 
   - Service names: max 100 characters
   - Encrypted data: max 500 characters
   - Plan encryption accordingly

4. **Transfer Carefully**: Credential transfers are irreversible once accepted. Verify recipient addresses thoroughly.

5. **Active Status**: Deactivate credentials when not in use for additional security.

## Best Practices

### Encryption Workflow

```javascript
// Off-chain encryption (example using Node.js)
const crypto = require('crypto');

function encryptCredential(password, encryptionKey) {
  const cipher = crypto.createCipher('aes-256-cbc', encryptionKey);
  let encrypted = cipher.update(password, 'utf8', 'hex');
  encrypted += cipher.final('hex');
  return encrypted;
}

// Then store in contract
const encryptedData = encryptCredential('myPassword123', 'secretKey');
```

### Emergency Access Pattern

```clarity
;; For emergency access scenarios:
;; 1. Create credential
;; 2. Immediately initiate transfer to trusted person
;; 3. Don't have them accept until emergency
;; 4. They can accept-transfer when needed
```

## Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd credential-cascade

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

### Testing

```bash
# Run all tests
npm test

# Run specific test file
npm test tests/credential-cascade.test.ts
```

## Deployment

### Testnet Deployment

```bash
clarinet deploy --testnet
```

### Mainnet Deployment

```bash
clarinet deploy --mainnet
```

## Use Cases

- **Password Inheritance**: Transfer account access to family members in emergencies
- **Business Continuity**: Share critical system credentials with team members
- **Secure Handoffs**: Transfer credentials when changing roles or leaving organizations
- **Backup Access**: Create encrypted backups of important authentication data
- **Multi-Admin Systems**: Distribute administrative access across trusted parties

## Limitations

- Maximum 100 credentials per user
- Service name limited to 100 ASCII characters
- Encrypted data limited to 500 ASCII characters
- No built-in encryption (must encrypt off-chain)

## Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure `clarinet check` passes
5. Submit a pull request

## License

MIT License - See LICENSE file for details

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact: [your-contact-info]

## Disclaimer

This smart contract handles sensitive credential data. Users are responsible for:
- Properly encrypting data before storage
- Securing encryption keys
- Verifying recipient addresses
- Understanding blockchain permanence

