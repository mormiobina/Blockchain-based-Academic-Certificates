# 🎓 Blockchain-based Academic Certificates

A secure and tamper-proof smart contract system for issuing, verifying, and managing academic certificates on the Stacks blockchain.

## 📋 Overview

This smart contract provides a decentralized solution for educational institutions to issue and manage academic certificates. Built with security and transparency in mind, it ensures that certificates are verifiable, tamper-proof, and permanently stored on the blockchain.

## ✨ Key Features

- 🏛️ **Authorized Issuers**: Only authorized institutions can issue certificates
- 🔐 **Secure Storage**: All certificate data is stored immutably on the blockchain
- ✅ **Instant Verification**: Anyone can verify certificate authenticity
- 🚫 **Revocation Support**: Certificates can be revoked when necessary
- 📊 **Comprehensive Tracking**: Track all certificates by student or issuer
- 🔗 **IPFS Integration**: Optional document hash storage for additional verification
- 📈 **Statistics**: Get contract usage statistics

## 🛠️ Contract Functions

### Read-Only Functions

#### `get-certificate (certificate-id uint)`
Retrieve complete certificate information by ID.

#### `get-issuer-info (issuer principal)`
Get information about an authorized issuer.

#### `get-student-certificates (student principal)`
Get all certificate IDs belonging to a student.

#### `get-issuer-certificates (issuer principal)`
Get all certificate IDs issued by an institution.

#### `is-certificate-valid (certificate-id uint)`
Check if a certificate is valid (not revoked and not expired).

#### `is-authorized-issuer (issuer principal)`
Verify if a principal is authorized to issue certificates.

#### `get-contract-stats`
Get contract statistics (total certificates, issuers, next certificate ID).

#### `verify-certificate-integrity (certificate-id uint) (expected-hash string-ascii)`
Verify certificate integrity using IPFS hash.

### Public Functions

#### `authorize-issuer (issuer principal) (institution string-ascii)`
**Owner Only**: Authorize a new institution to issue certificates.

#### `deauthorize-issuer (issuer principal)`
**Owner Only**: Revoke authorization for an institution.

#### `issue-certificate (...)`
**Authorized Issuers Only**: Issue a new academic certificate.

Parameters:
- `student`: Student's principal address
- `institution`: Institution name
- `program`: Academic program name
- `degree`: Degree type
- `graduation-date`: Graduation date (uint)
- `expiry-date`: Optional expiration date
- `grade`: Final grade
- `credits`: Credit hours
- `ipfs-hash`: Optional IPFS hash for document verification

#### `revoke-certificate (certificate-id uint) (reason string-ascii)`
**Issuer or Owner Only**: Revoke a certificate with a reason.

#### `transfer-ownership (new-owner principal)`
**Owner Only**: Transfer contract ownership (placeholder implementation).

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet/getting-started) installed
- Node.js and npm (for testing)

### Installation

1. Clone this repository:
```bash
git clone <repository-url>
cd Blockchain-based-Academic-Certificates
```

2. Install dependencies:
```bash
npm install
```

3. Check contract validity:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## 📖 Usage Examples

### 1. Authorize an Institution

```clarity
(contract-call? .blockchain-based-academic-certificates authorize-issuer 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  "University of Stacks")
```

### 2. Issue a Certificate

```clarity
(contract-call? .blockchain-based-academic-certificates issue-certificate
  'SP1HJGM.12345... ; student address
  "University of Stacks"
  "Computer Science"
  "Bachelor of Science"
  u20240522 ; graduation date
  none ; no expiry
  "A"
  u120 ; credits
  (some "QmYwAPJzv5CZsnA...") ; IPFS hash
)
```

### 3. Verify a Certificate

```clarity
(contract-call? .blockchain-based-academic-certificates get-certificate u1)
(contract-call? .blockchain-based-academic-certificates is-certificate-valid u1)
```

### 4. Revoke a Certificate

```clarity
(contract-call? .blockchain-based-academic-certificates revoke-certificate 
  u1 
  "Degree requirements not met")
```

## 🔒 Security Features

- **Access Control**: Only contract owner can authorize issuers
- **Input Validation**: Comprehensive checks on all inputs
- **State Management**: Proper state transitions and data integrity
- **Error Handling**: Clear error codes for different failure scenarios

## 📊 Error Codes

- `u100`: Owner only operation
- `u101`: Resource not found
- `u102`: Resource already exists
- `u103`: Invalid certificate
- `u104`: Certificate already revoked
- `u105`: Unauthorized issuer
- `u106`: Invalid student
- `u107`: Expired certificate

## 🧪 Testing

Run the test suite:

```bash
npm test
```

The tests cover:
- Certificate issuance
- Verification workflows
- Access control
- Error conditions
- Edge cases



## 📄 License

This project is licensed under the MIT License 


---

*Made with ❤️ for the future of digital academic credentials*

# Blockchain-based Academic Certificates

