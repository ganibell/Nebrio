# Nebrio Smart Contract

A comprehensive smart contract for planning, managing, and executing space missions on the Stacks blockchain. This contract enables decentralized space mission coordination with role-based access control and mission lifecycle management.

## 🚀 Features

- **Mission Planning**: Create detailed space missions with destinations, briefs, and launch windows
- **Launch Window Management**: Enforce time-based execution constraints
- **Role-Based Access**: Commander, mission planners, and pilots with specific permissions
- **Mission Lifecycle**: Plan → Revise → Execute → Complete workflow
- **Fuel Economics**: Built-in STX transfer system for mission rewards
- **Station Control**: Emergency lock/unlock functionality
- **Activity Tracking**: Comprehensive logging for all participants

## 📋 Contract Overview

### Core Components

- **Mission Planning**: Users can plan missions with specific parameters
- **Execution Control**: Time-locked mission execution based on block height
- **Access Management**: Multi-role permission system
- **Resource Management**: STX-based fuel cost system
- **Emergency Controls**: Station-wide lock/unlock mechanism

## 🎯 Roles & Permissions

### Commander
- **Who**: Contract deployer (`tx-sender` at deployment)
- **Permissions**: 
  - Lock/unlock the entire station
  - Override access in emergency situations

### Mission Planner
- **Who**: Any user who creates a mission
- **Permissions**:
  - Plan new missions
  - Revise their own missions (before execution)
  - Abort their own missions (before execution)

### Pilot
- **Who**: Any user who executes a mission
- **Permissions**:
  - Execute ready missions
  - Receive fuel cost rewards upon successful execution

## 📊 Data Structures

### Mission Data
```clarity
{
  mission-planner: principal,    // Who planned the mission
  destination: string-ascii-100, // Mission destination
  mission-brief: string-ascii-500, // Mission description
  launch-block: uint,           // Block height when mission can launch
  fuel-cost: uint,             // STX reward for pilot
  executed: bool,              // Mission completion status
  pilot: optional-principal,   // Who executed the mission
  planned-at: uint             // Block height when planned
}
```

## 🔧 Public Functions

### Mission Management

#### `plan-mission`
```clarity
(plan-mission destination mission-brief launch-block fuel-cost)
```
Creates a new space mission with specified parameters.

**Parameters:**
- `destination`: Mission destination (max 100 characters)
- `mission-brief`: Mission description (max 500 characters) 
- `launch-block`: Block height when mission becomes executable
- `fuel-cost`: STX amount transferred to pilot upon execution

**Returns:** Mission ID on success

**Requirements:**
- Station must not be locked
- Launch block must be in the future
- Fuel cost must be greater than 0

#### `execute-mission`
```clarity
(execute-mission mission-id)
```
Execute a planned mission when launch window is open.

**Parameters:**
- `mission-id`: Unique identifier of the mission to execute

**Returns:** `true` on successful execution

**Requirements:**
- Station must not be locked
- Mission must exist and not be executed
- Current block height must be >= launch block
- Planner must have sufficient STX balance for fuel cost

**Effects:**
- Marks mission as executed
- Records pilot information
- Transfers fuel cost from planner to pilot

#### `revise-mission`
```clarity
(revise-mission mission-id new-destination new-brief)
```
Update mission details before execution.

**Parameters:**
- `mission-id`: Mission to revise
- `new-destination`: Updated destination
- `new-brief`: Updated mission brief

**Requirements:**
- Must be called by mission planner
- Mission must not be executed
- Station must not be locked

#### `abort-mission`
```clarity
(abort-mission mission-id)
```
Cancel a planned mission before execution.

**Parameters:**
- `mission-id`: Mission to abort

**Requirements:**
- Must be called by mission planner  
- Mission must not be executed
- Station must not be locked

**Effects:**
- Completely removes mission from flight manifest

### Station Control (Commander Only)

#### `lock-station`
```clarity
(lock-station)
```
Emergency lock - prevents all mission operations.

#### `unlock-station`
```clarity
(unlock-station)
```
Release emergency lock - restores normal operations.

## 📖 Read-Only Functions

### Mission Information

#### `get-mission-details`
```clarity
(get-mission-details mission-id)
```
Retrieve complete mission information.

#### `get-mission-log`
```clarity
(get-mission-log)
```
Get the current mission counter (total missions planned).

#### `is-mission-ready`
```clarity
(is-mission-ready mission-id)
```
Check if a mission is ready for execution (launch window open and not executed).

### User Information

#### `get-astronaut-logs`
```clarity
(get-astronaut-logs crew-member)
```
Get the number of missions a user has been involved in.

#### `is-user-planner`
```clarity
(is-user-planner mission-id crew-member)
```
Check if a specific user planned a mission.

### Station Status

#### `is-station-locked`
```clarity
(is-station-locked)
```
Check current station lock status.

#### `get-commander`
```clarity
(get-commander)
```
Get the station commander's principal.

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u400 | `err-commander-only` | Operation requires commander privileges |
| u401 | `err-mission-not-found` | Mission ID does not exist |
| u402 | `err-access-restricted` | User lacks required permissions |
| u403 | `err-mission-exists` | Mission already exists |
| u404 | `err-mission-executed` | Mission already executed |
| u405 | `err-invalid-launch-window` | Launch block must be in future |
| u406 | `err-mission-not-launched` | Launch window not yet open |
| u407 | Custom error | Fuel cost must be greater than 0 |
| u666 | Custom error | Station is locked |

## 🎮 Usage Examples

### Planning a Mission
```clarity
;; Plan a mission to Mars
(contract-call? .spacemission-command plan-mission 
  "Mars" 
  "Exploratory mission to establish research base on Mars surface" 
  u150000  ;; Launch in ~150,000 blocks
  u1000000 ;; 1 STX fuel reward
)
```

### Executing a Mission
```clarity
;; Execute mission #1 when ready
(contract-call? .spacemission-command execute-mission u1)
```

### Checking Mission Status
```clarity
;; Check if mission is ready
(contract-call? .spacemission-command is-mission-ready u1)

;; Get mission details
(contract-call? .spacemission-command get-mission-details u1)
```

## 🔒 Security Features

- **Time-based execution**: Missions can only be executed after launch window opens
- **Role-based access**: Operations restricted by user roles
- **Emergency controls**: Commander can lock station to prevent operations
- **Input validation**: All parameters validated before processing
- **State consistency**: Mission state properly managed throughout lifecycle

## 🚦 Mission Lifecycle

1. **Planning Phase**
   - User calls `plan-mission` with mission parameters
   - Mission assigned unique ID and stored in flight manifest
   - User recorded as mission planner

2. **Preparation Phase**
   - Mission planner can revise details with `revise-mission`
   - Mission planner can abort with `abort-mission`
   - Mission waits for launch window (block height)

3. **Launch Window**
   - Mission becomes executable when current block >= launch block
   - Any user can execute with `execute-mission`
   - Fuel cost transferred from planner to pilot

4. **Completion**
   - Mission marked as executed
   - Pilot information recorded
   - Mission becomes immutable

## 🛠️ Development & Testing

### Prerequisites
- Stacks blockchain environment
- Clarity CLI for testing
- STX tokens for fuel costs

### Testing Checklist
- [ ] Mission planning with various parameters
- [ ] Launch window enforcement
- [ ] Role-based access control
- [ ] STX transfer functionality
- [ ] Emergency lock/unlock operations
- [ ] Error handling for all edge cases