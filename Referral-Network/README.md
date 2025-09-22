# Referral Bonus Distribution Contract

A comprehensive Clarity smart contract for managing multi-level referral relationships and automated bonus distribution on the Stacks blockchain.

## Overview

This smart contract implements a sophisticated referral system that allows users to register with unique referral codes, build referral chains up to 5 levels deep, and automatically distribute bonuses based on configurable percentages for each level. The system includes robust security measures, admin controls, and prevents common issues like circular referrals and self-referrals.

## Features

### Core Functionality
- **User Registration**: Users can register with unique referral codes and optional referrer codes
- **Multi-Level Referrals**: Support for up to 5 referral levels with configurable bonus percentages
- **Automatic Bonus Distribution**: Bonuses are automatically distributed through the entire referral chain when activities occur
- **Circular Referral Prevention**: Built-in protection against circular referral chains
- **Activity Tracking**: Comprehensive tracking of user activities, earnings, and referral relationships

### Administrative Features
- **Multi-Admin Support**: Contract owner can add/remove additional administrators
- **Contract Pause/Resume**: Ability to pause contract operations for maintenance or emergencies
- **Configurable Bonus Rates**: Admins can adjust bonus percentages for each referral level
- **Activity Thresholds**: Configurable minimum activity thresholds for bonus eligibility
- **User Management**: Admins can activate/deactivate user accounts

### Security Features
- **Self-Referral Prevention**: Users cannot refer themselves
- **Circular Reference Detection**: Prevents users from creating circular referral chains
- **Input Validation**: Comprehensive validation of all inputs including principals, amounts, and codes
- **Access Control**: Role-based permissions for administrative functions

## Contract Structure

### Constants
- `MAX_REFERRAL_LEVELS`: Maximum supported referral levels (5)
- `MAX_REFERRAL_CODE_LENGTH`: Maximum length for referral codes (20 characters)
- `MIN_REFERRAL_CODE_LENGTH`: Minimum length for referral codes (3 characters)
- Various error codes for different failure scenarios

### Data Maps
- `users`: Core user data including referral codes, referrers, and statistics
- `referral-codes`: Mapping from referral codes to users
- `referral-bonuses`: Bonus percentages for each referral level
- `user-referrals`: Detailed referral relationship records
- `admins`: Administrator access control

### Data Variables
- `contract-paused`: Contract operational status
- `total-users`: Total registered users count
- `total-bonuses-distributed`: Cumulative bonus amount distributed
- `minimum-activity-threshold`: Minimum activity required for bonus eligibility

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR_UNAUTHORIZED | User lacks required permissions |
| 101 | ERR_ALREADY_REGISTERED | User is already registered |
| 102 | ERR_USER_NOT_FOUND | Referenced user does not exist |
| 103 | ERR_INVALID_REFERRAL_CODE | Referral code format is invalid |
| 104 | ERR_SELF_REFERRAL | User attempted to refer themselves |
| 105 | ERR_CIRCULAR_REFERRAL | Circular referral chain detected |
| 106 | ERR_INSUFFICIENT_BALANCE | Insufficient balance for operation |
| 107 | ERR_INVALID_AMOUNT | Invalid amount specified |
| 108 | ERR_REFERRAL_CODE_EXISTS | Referral code already exists |
| 109 | ERR_INVALID_PERCENTAGE | Invalid percentage value |
| 110 | ERR_CONTRACT_PAUSED | Contract is currently paused |
| 111 | ERR_INVALID_LEVEL | Invalid referral level specified |
| 112 | ERR_INVALID_PRINCIPAL | Invalid principal address |
| 113 | ERR_INVALID_THRESHOLD | Invalid threshold amount |

## Public Functions

### User Management

#### `register-user`
```clarity
(register-user (referral-code (string-ascii 20)) (referrer-code (optional (string-ascii 20))))
```
Registers a new user with a unique referral code and optional referrer.

**Parameters:**
- `referral-code`: Unique code for the user (3-20 characters)
- `referrer-code`: Optional referral code of the person who referred this user

**Returns:** `(response bool uint)`

#### `update-user-status`
```clarity
(update-user-status (user principal) (is-active bool))
```
Updates the active status of a user account (admin only).

### Bonus Distribution

#### `distribute-referral-bonuses`
```clarity
(distribute-referral-bonuses (user principal) (activity-amount uint))
```
Distributes referral bonuses through the referral chain based on an activity amount.

**Parameters:**
- `user`: Principal of the user who performed the activity
- `activity-amount`: Amount of activity (in microSTX or relevant units)

### Administrative Functions

#### `set-referral-bonus`
```clarity
(set-referral-bonus (level uint) (percentage uint))
```
Sets the bonus percentage for a specific referral level (admin only).

**Parameters:**
- `level`: Referral level (1-5)
- `percentage`: Bonus percentage in basis points (100 = 1%)

#### `add-admin`
```clarity
(add-admin (new-admin principal))
```
Adds a new administrator (contract owner only).

#### `remove-admin`
```clarity
(remove-admin (admin principal))
```
Removes an administrator (contract owner only).

#### `set-contract-paused`
```clarity
(set-contract-paused (paused bool))
```
Pauses or unpauses the contract (admin only).

#### `set-minimum-activity-threshold`
```clarity
(set-minimum-activity-threshold (threshold uint))
```
Sets the minimum activity threshold for bonus eligibility (admin only).

## Read-Only Functions

### User Information
- `get-user-info`: Retrieve complete user information
- `get-user-by-referral-code`: Find user by their referral code
- `get-referral-relationship`: Get details of a specific referral relationship
- `get-referrer-chain`: Get the complete referrer chain for a user

### Contract Information
- `get-contract-stats`: Get overall contract statistics
- `get-referral-bonus`: Get bonus percentage for a specific level
- `check-admin`: Check if a user has admin privileges
- `is-paused`: Check if contract is currently paused

## Default Configuration

The contract initializes with the following default bonus structure:
- **Level 1**: 10% (1000 basis points)
- **Level 2**: 5% (500 basis points)
- **Level 3**: 3% (300 basis points)
- **Level 4**: 2% (200 basis points)
- **Level 5**: 1% (100 basis points)

## Integration Guidelines

### Frontend Integration
- Use read-only functions to display user statistics and referral information
- Implement proper error handling for all error codes
- Provide clear user feedback for registration and referral processes

### Backend Integration
- Monitor contract events for real-time updates
- Implement proper activity tracking to trigger bonus distributions
- Maintain off-chain records for analytics and reporting

## Events and Logging

The contract emits detailed events for all major operations:
- `user-registered`: New user registration
- `bonus-paid`: Individual bonus payment
- `user-status-updated`: User account status changes
- `bonus-percentage-updated`: Bonus rate modifications
- `admin-added`/`admin-removed`: Administrator changes
- `contract-pause-toggled`: Contract pause status changes
- `activity-threshold-updated`: Threshold modifications

## Support and Maintenance

For contract updates and maintenance:
- Use the admin functions to modify configuration without redeployment
- Monitor contract statistics regularly
- Implement proper backup and recovery procedures
- Consider upgrade paths for future enhancements