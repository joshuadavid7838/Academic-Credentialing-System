# 🎓 Academic Credentialing System

A blockchain-based smart contract for issuing tamper-proof academic credentials as NFTs on the Stacks blockchain.

## 📋 Overview

This smart contract enables universities, bootcamps, and other educational institutions to issue verifiable digital credentials that are stored permanently on the blockchain. Each credential is represented as a unique NFT, ensuring authenticity and preventing fraud.

## ✨ Features

- 🏛️ **Institution Management**: Only approved institutions can issue credentials
- 🎯 **NFT-based Credentials**: Each credential is a unique, transferable NFT
- 🔍 **Verification System**: Anyone can verify credential authenticity
- ⏰ **Expiration Support**: Credentials can have optional expiry dates
- 🚫 **Revocation Mechanism**: Institutions can revoke credentials if needed
- 📊 **Grade Tracking**: Optional grade information storage
- 🔗 **Metadata Support**: Link to additional credential information

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet new academic-credentials
cd academic-credentials
```

Copy the contract code into `contracts/Academic-Credentialing-System.clar`

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## 📖 Usage

### For Contract Owner

#### Approve an Institution
```clarity
(contract-call? .Academic-Credentialing-System approve-institution 'SP1EXAMPLE... "Harvard University")
```

#### Revoke Institution Access
```clarity
(contract-call? .Academic-Credentialing-System revoke-institution 'SP1EXAMPLE...)
```

### For Approved Institutions

#### Issue a Credential
```clarity
(contract-call? .Academic-Credentialing-System issue-credential
  'SP2STUDENT...  ;; recipient
  "Bachelor"      ;; credential-type
  "Computer Science"  ;; program-name
  (some u1000000)     ;; expiry-date (optional)
  (some "A+")         ;; grade (optional)
  (some "https://...")  ;; metadata-uri (optional)
)
```

#### Revoke a Credential
```clarity
(contract-call? .Academic-Credentialing-System revoke-credential u1 "Academic misconduct")
```

### For Anyone

#### Verify a Credential
```clarity
(contract-call? .Academic-Credentialing-System verify-credential u1)
```

#### Check Institution Status
```clarity
(contract-call? .Academic-Credentialing-System is-institution-approved 'SP1INSTITUTION...)
```

## 🔧 Contract Functions

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-credential` | Get credential details by ID |
| `is-credential-valid` | Check if credential is valid and not expired |
| `get-institution-info` | Get institution information |
| `get-recipient-credential-count` | Get number of credentials for a recipient |
| `verify-credential` | Comprehensive credential verification |

### Public Functions

| Function | Description |
|----------|-------------|
| `approve-institution` | Approve institution to issue credentials (owner only) |
| `issue-credential` | Issue new credential (approved institutions only) |
| `revoke-credential` | Revoke existing credential (issuing institution only) |
| `transfer-credential` | Transfer credential ownership |

## 🛡️ Security Features

- ✅ Owner-only institution approval
- ✅ Institution authorization checks
- ✅ Credential revocation protection
- ✅ Input validation
- ✅ Tamper-proof blockchain storage

## 📊 Data Structure

Each credential contains:
- Recipient and issuing institution
- Credential type and program name
- Issue and expiry dates
- Optional grade and metadata
- Revocation status and reason

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📄 License

This project is open source and available under the MIT License.

## 🆘 Support

For questions and support, please open an issue in the repository.
```

**Git Commit Message:**
```
feat: implement academic credentialing system with NFT-based certificates
```

**GitHub Pull Request Title:**
```
🎓 Add Academic Credentialing System Smart Contract
```

**GitHub Pull Request Description:**
```
## Summary
Added a comprehensive academic credentialing system that allows educational institutions to issue tamper-proof digital certificates as NFTs on the Stacks blockchain.

## Features Added
- Institution approval and management system
- NFT-based credential issuance
- Credential verification and validation
- Expiration date support
- Revocation mechanism
- Grade and metadata tracking
- Transfer functionality

## Technical Details
- 150+ lines of Clarity code
- Complete error handling
- Read-only verification functions
- Secure access controls
- Comprehensive data structures
