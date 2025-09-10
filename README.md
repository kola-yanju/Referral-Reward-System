# Referral Reward System Smart Contract

A comprehensive Clarity smart contract for managing referral programs and distributing rewards on the Stacks blockchain. This contract enables users to register with referral codes, earn rewards from referrals, and claim their accumulated rewards.

## Features

- **User Registration**: Register users with optional referrer codes
- **Automatic Reward Calculation**: Configurable percentage-based rewards
- **Secure Reward Distribution**: STX token rewards with proper validation
- **Admin Controls**: Owner-only functions for system management
- **Comprehensive Tracking**: User statistics and claim history
- **Security Features**: Input validation and authorization checks

## Contract Overview

### Key Components

- **Referral System**: Users get unique codes and can refer others
- **Reward Mechanism**: Configurable percentage rewards (default 10%)
- **Balance Management**: Contract funding and withdrawal controls
- **User Management**: Registration, activation/deactivation
- **Claim System**: Secure reward claiming with history tracking

## Functions

### Public Functions

#### User Functions
- `register-user(referrer)` - Register with optional referrer
- `process-transaction(amount)` - Process transaction and calculate rewards
- `claim-rewards()` - Claim pending STX rewards

#### Admin Functions (Owner Only)
- `fund-contract(amount)` - Add STX to contract balance
- `set-reward-percentage(percentage)` - Update reward rate (max 50%)
- `set-min-reward-amount(amount)` - Set minimum transaction amount
- `deactivate-user(user)` - Deactivate a user account
- `emergency-withdraw(amount)` - Emergency fund withdrawal

### Read-Only Functions

- `get-user-info(user)` - Get user registration details
- `get-referral-code(user)` - Get user's referral code
- `get-user-by-code(code)` - Find user by referral code
- `get-pending-rewards(user)` - Check pending reward balance
- `get-contract-stats()` - Get system statistics
- `get-user-claims(user)` - Get user's claim history
- `is-valid-referral-code(code)` - Validate referral code
- `get-user-referral-count(user)` - Get user's total referrals

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 100 | ERR_UNAUTHORIZED | Caller not authorized |
| 101 | ERR_ALREADY_REGISTERED | User already registered |
| 102 | ERR_INVALID_REFERRER | Invalid referrer principal |
| 103 | ERR_SELF_REFERRAL | Cannot refer yourself |
| 104 | ERR_INSUFFICIENT_BALANCE | Insufficient contract balance |
| 105 | ERR_USER_NOT_FOUND | User not found in system |
| 106 | ERR_INVALID_AMOUNT | Invalid amount parameter |
| 107 | ERR_REWARD_ALREADY_CLAIMED | Reward already claimed |
| 108 | ERR_INVALID_INPUT | Invalid input parameter |

## Usage Examples

### Deploy and Setup

1. Deploy the contract to Stacks blockchain
2. Fund the contract: `(contract-call? .referral-system fund-contract u10000000)` (10 STX)
3. Set reward percentage: `(contract-call? .referral-system set-reward-percentage u15)` (15%)

### User Registration

```clarity
;; Register without referrer
(contract-call? .referral-system register-user none)

;; Register with referrer
(contract-call? .referral-system register-user (some 'SP1ABC...))
