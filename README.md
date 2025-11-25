# Contribution Badge Issuance System

A decentralized recognition system for community achievements built on the Stacks blockchain using Clarity smart contracts.

## Overview

This smart contract provides a comprehensive badge system for recognizing and rewarding community contributions. It allows designated verifiers to define badges, award them to community members based on earned points, and manage the lifecycle of achievements.

## Features

- **Badge Definition**: Create custom badges with specific point requirements, tier levels, and expiration periods
- **Achievement Tracking**: Award badges to community members and track their earned points
- **Verifier System**: Delegate badge verification to trusted community members
- **Revocation Support**: Remove badges when necessary
- **Activity Logging**: Complete audit trail of all system actions
- **Holder Tracking**: Maintain lists of badge holders for each badge type

## Contract Architecture

### Data Structures

#### Badge Definitions
Each badge contains:
- `badge-title`: Name of the badge (up to 50 characters)
- `points-required`: Minimum points needed to earn the badge
- `tier-level`: Hierarchy level of the badge
- `holders`: List of principals who have earned the badge (max 200)
- `verifier`: Principal authorized to award this badge
- `expires-after`: Number of blocks after which the badge can no longer be awarded
- `defined-at`: Block height when the badge was created

#### Earned Badges
Each achievement record includes:
- `badge-id`: Reference to the badge definition
- `holder`: Principal who earned the badge
- `earned-points`: Points accumulated by the holder
- `status`: Current status ("active" or "revoked")
- `issued-at`: Block height when the badge was awarded

#### Activity Log
Tracks all system actions with:
- `action`: Type of action performed
- `badge-id`: Related badge (if applicable)
- `achievement-id`: Related achievement (if applicable)
- `actor`: Principal involved in the action
- `points`: Points involved (if applicable)

## Functions

### Public Functions

#### `activate-system`
Activates the badge system. Can only be called by the contract issuer once.

```clarity
(activate-system)
```

#### `define-badge`
Creates a new badge definition.

```clarity
(define-badge 
  (badge-title (string-ascii 50))
  (points-required uint)
  (tier-level uint)
  (verifier principal)
  (expires-after uint))
```

**Parameters:**
- `badge-title`: Name of the badge (must be non-empty)
- `points-required`: Minimum points to earn (must be > 0)
- `tier-level`: Badge tier (must be > 0)
- `verifier`: Principal who can award this badge (cannot be sender)
- `expires-after`: Validity period in blocks (must be > 0)

**Returns:** Badge ID

#### `award-badge`
Awards a badge to a community member.

```clarity
(award-badge 
  (badge-id uint)
  (holder principal)
  (earned-points uint))
```

**Requirements:**
- Caller must be the badge's verifier
- Earned points must meet or exceed the badge requirement
- Badge must not have expired
- System must be active

**Returns:** Achievement ID

#### `revoke-badge`
Revokes a previously awarded badge.

```clarity
(revoke-badge (achievement-id uint))
```

**Requirements:**
- Caller must be the badge's verifier
- Achievement must exist

#### `transfer-verifier`
Transfers verification rights to a new principal.

```clarity
(transfer-verifier 
  (badge-id uint)
  (new-verifier principal))
```

**Requirements:**
- Caller must be the current verifier
- New verifier cannot be the caller

### Read-Only Functions

#### `get-badge`
Retrieves badge definition details.

```clarity
(get-badge (badge-id uint))
```

#### `get-achievement`
Retrieves achievement details.

```clarity
(get-achievement (achievement-id uint))
```

#### `check-holder`
Checks if a principal holds a specific badge.

```clarity
(check-holder 
  (badge-id uint)
  (holder principal))
```

**Returns:** `true` if the holder has earned the badge, `false` otherwise

#### `get-log`
Retrieves a specific activity log entry.

```clarity
(get-log (log-id uint))
```

#### `total-logs`
Returns the total number of log entries.

```clarity
(total-logs)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 500 | `err-issuer-required` | Action requires contract issuer |
| 501 | `err-system-inactive` | System must be activated first |
| 502 | `err-system-active` | System is already active |
| 503 | `err-badge-not-found` | Badge does not exist |
| 504 | `err-holder-exists` | Holder already has this badge |
| 505 | `err-invalid-holder` | Invalid holder principal |
| 506 | `err-empty-title` | Badge title cannot be empty |
| 507 | `err-invalid-points` | Invalid points value |
| 508 | `err-tier-error` | Invalid tier or expiration |
| 509 | `err-invalid-badge-id` | Invalid badge ID |
| 510 | `err-revoke-error` | Error revoking badge |
| 511 | `err-verifier-required` | Action requires verifier authorization |
| 512 | `err-self-issue` | Cannot set self as verifier |

## Usage Example

```clarity
;; 1. Activate the system (issuer only)
(contract-call? .contribution-badges activate-system)

;; 2. Define a new badge
(contract-call? .contribution-badges define-badge
  "Code Contributor"
  u100
  u1
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u1000)

;; 3. Award the badge (verifier only)
(contract-call? .contribution-badges award-badge
  u1
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC
  u150)

;; 4. Check if a user holds a badge
(contract-call? .contribution-badges check-holder
  u1
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)
```

## Security Considerations

1. **Verifier Trust**: Only trusted community members should be designated as verifiers
2. **Badge Expiration**: Consider the expiration period carefully when creating badges
3. **Holder Limit**: Maximum of 200 holders per badge due to list constraints
4. **Immutability**: Badge definitions cannot be modified after creation (except verifier transfer)
5. **No Self-Verification**: Users cannot be their own verifiers to prevent abuse

## Development

### Testing
Ensure thorough testing of:
- Badge creation and validation
- Award authorization checks
- Expiration logic
- Revocation permissions
- Holder list management

### Deployment
1. Deploy the contract to Stacks blockchain
2. Call `activate-system` with the issuer account
3. Define initial badge types
4. Assign verifiers for each badge category