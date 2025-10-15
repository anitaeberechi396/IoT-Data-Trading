# IoT Device Registry and Data Smart Contract

## Overview

This smart contract provides a comprehensive blockchain-based platform for IoT device management, data monetization, access control, device networks, and maintenance scheduling with integrated reputation tracking. Built on the Stacks blockchain using Clarity, it enables secure and transparent IoT device operations.

## Features

### Core Functionality

- **Device Registration and Management**: Register IoT devices with detailed metadata, location, firmware information, and operational status tracking
- **Data Storage and Verification**: Store device data readings with cryptographic hashing and verification signatures
- **Access Control System**: Grant and revoke granular access permissions with time-based expiration
- **Data Monetization**: Enable device owners to set pricing for data access and control operations
- **Device Networks**: Create and manage collaborative device networks with membership controls
- **Maintenance Scheduling**: Plan and track maintenance activities with cost estimation and completion tracking
- **Reputation System**: Track device reliability and earnings history

### Device Categories

1. **Sensor** (category-sensor): Data collection devices
2. **Actuator** (category-actuator): Control and action devices
3. **Gateway** (category-gateway): Network bridge devices
4. **Hybrid** (category-hybrid): Multi-function devices

### Device Status Types

1. **Active** (status-active): Fully operational
2. **Inactive** (status-inactive): Not currently in use
3. **Under Maintenance** (status-under-maintenance): Undergoing service
4. **Offline** (status-offline): Disconnected or unavailable

### Access Permission Levels

1. **Read** (access-level-read): View device data only
2. **Write** (access-level-write): Submit data to device
3. **Admin** (access-level-admin): Full device control

## Public Functions

### Device Management

#### register-device
Register a new IoT device on the platform.

**Parameters:**
- `device-id` (string-ascii 64): Unique device identifier
- `device-category` (uint): Device category (1-4)
- `device-location` (string-ascii 100): Physical location
- `device-metadata` (string-ascii 500): Additional device information
- `device-firmware` (string-ascii 20): Firmware version
- `price-for-data` (uint): Cost for data access per block
- `price-for-control` (uint): Cost for control access per block

**Returns:** Device ID on success

#### update-device-config
Update configuration parameters for an existing device.

**Parameters:**
- `device-id` (string-ascii 64): Target device identifier
- `updated-location` (optional string-ascii 100): New location
- `updated-metadata` (optional string-ascii 500): New metadata
- `updated-firmware` (optional string-ascii 20): New firmware version
- `updated-data-price` (optional uint): New data access price
- `updated-control-price` (optional uint): New control access price

**Returns:** Boolean success indicator

#### change-device-status
Change the operational status of a device.

**Parameters:**
- `device-id` (string-ascii 64): Target device identifier
- `new-status` (uint): New status value (1-4)

**Returns:** Boolean success indicator

### Data Operations

#### store-device-data
Store a new data reading from a device.

**Parameters:**
- `device-id` (string-ascii 64): Source device identifier
- `content-hash` (buff 32): Hash of data content
- `data-category` (string-ascii 50): Type of data
- `sensor-reading` (optional int): Numeric sensor value
- `payload-size` (uint): Size of data payload in bytes
- `verification-sig` (buff 32): Cryptographic signature

**Returns:** Block height of stored data

#### purchase-data-access
Purchase a subscription to access device data.

**Parameters:**
- `device-id` (string-ascii 64): Target device identifier
- `subscription-duration` (uint): Duration in blocks

**Returns:** Boolean success indicator

### Access Control

#### authorize-user
Grant access permissions to another user.

**Parameters:**
- `device-id` (string-ascii 64): Target device identifier
- `target-user` (principal): User to authorize
- `permission-level` (uint): Access level (1-3)
- `access-duration` (uint): Duration in blocks

**Returns:** Boolean success indicator

#### revoke-user-access
Remove user access to a device.

**Parameters:**
- `device-id` (string-ascii 64): Target device identifier
- `target-user` (principal): User to revoke

**Returns:** Boolean success indicator

### Network Management

#### establish-network
Create a new device network.

**Parameters:**
- `network-id` (string-ascii 64): Unique network identifier
- `network-name` (string-ascii 100): Display name
- `network-description` (string-ascii 300): Description
- `is-public` (bool): Public accessibility flag
- `membership-cost` (uint): Fee to join network

**Returns:** Network ID on success

#### add-device-to-network
Join a device to an existing network.

**Parameters:**
- `network-id` (string-ascii 64): Target network identifier
- `device-id` (string-ascii 64): Device to add

**Returns:** Boolean success indicator

### Maintenance Management

#### plan-maintenance
Schedule maintenance work for a device.

**Parameters:**
- `device-id` (string-ascii 64): Target device identifier
- `scheduled-start` (uint): Start block height
- `work-type` (string-ascii 100): Type of maintenance
- `work-notes` (string-ascii 300): Maintenance notes
- `estimated-price` (uint): Estimated cost

**Returns:** Maintenance record ID

#### finalize-maintenance
Mark maintenance work as completed.

**Parameters:**
- `device-id` (string-ascii 64): Target device identifier
- `record-id` (uint): Maintenance record identifier
- `actual-cost` (uint): Final cost

**Returns:** Boolean success indicator

### Administrative Functions

#### toggle-system-pause
Enable or disable the entire platform (admin only).

**Returns:** New pause state

#### adjust-platform-fee
Update the platform commission rate (admin only).

**Parameters:**
- `new-fee` (uint): New fee in basis points (max 1000 = 10%)

**Returns:** New fee value

#### force-status-change
Override device status in emergency situations (admin only).

**Parameters:**
- `device-id` (string-ascii 64): Target device identifier
- `new-status` (uint): New status value

**Returns:** Boolean success indicator

## Read-Only Functions

### fetch-device-info
Retrieve complete information about a device.

**Parameters:**
- `device-id` (string-ascii 64): Device identifier

**Returns:** Device record or none

### fetch-device-data
Retrieve a specific data record.

**Parameters:**
- `device-id` (string-ascii 64): Device identifier
- `recorded-height` (uint): Block height of recording

**Returns:** Data record or none

### fetch-access-details
Get access permission information for a user.

**Parameters:**
- `device-id` (string-ascii 64): Device identifier
- `user` (principal): User address

**Returns:** Permission record or none

### fetch-network-info
Retrieve network information.

**Parameters:**
- `network-id` (string-ascii 64): Network identifier

**Returns:** Network record or none

### fetch-maintenance-record
Get maintenance record details.

**Parameters:**
- `device-id` (string-ascii 64): Device identifier
- `record-id` (uint): Record identifier

**Returns:** Maintenance record or none

### fetch-platform-statistics
Get current platform statistics.

**Returns:** Object containing total devices, networks, fee rate, and pause state

## Error Codes

- **1001**: Unauthorized access
- **1002**: Device not found
- **1003**: Device already exists
- **1004**: Invalid parameters
- **1005**: Insufficient funds
- **1006**: Device offline
- **1007**: Access denied
- **1008**: Data not found
- **1009**: Invalid timestamp
- **1010**: Maintenance mode
- **1011**: Subscription expired
- **1012**: Unsupported type
- **1013**: String too long
- **1014**: Invalid address
- **1015**: Invalid hash format

## Validation Constraints

- Maximum metadata length: 500 characters
- Maximum firmware version: 20 characters
- Maximum description: 300 characters
- Maximum data type: 50 characters
- Maximum maintenance type: 100 characters
- Maximum notes: 300 characters
- Maximum name: 100 characters
- Maximum location: 100 characters
- Maximum price: 1,000,000,000 microSTX
- Hash buffer size: 32 bytes
- Sensor reading range: -2,147,483,648 to 2,147,483,647

## Platform Economics

- Default platform fee: 2.5% (250 basis points)
- Fees are automatically deducted from transactions
- Device owners receive payment minus platform commission
- Network administrators receive membership fees directly

## Security Features

- Ownership verification for all device operations
- Time-based access permission expiration
- Cryptographic data verification with signatures
- Principal address validation
- System-wide emergency pause capability
- Buffer size validation for hash integrity

## Usage Example

```clarity
;; Register a temperature sensor
(contract-call? .iot-contract register-device
  "sensor-temp-001"
  u1  ;; category-sensor
  "Building A, Floor 2"
  "Temperature sensor, calibrated 2024"
  "v1.2.3"
  u100  ;; 100 microSTX per block for data access
  u0    ;; No control access needed
)

;; Store temperature reading
(contract-call? .iot-contract store-device-data
  "sensor-temp-001"
  0x1234...  ;; content hash
  "temperature"
  (some 2350)  ;; 23.50 degrees
  u256
  0x5678...  ;; verification signature
)

;; Purchase data access subscription
(contract-call? .iot-contract purchase-data-access
  "sensor-temp-001"
  u1440  ;; ~1 day of blocks
)
```