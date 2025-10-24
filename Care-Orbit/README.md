# HealthVault Smart Contract

## Overview

HealthVault is a blockchain-based decentralized patient health monitoring and medical compliance platform built on the Stacks blockchain using Clarity smart contracts. The system enables real-time tracking of patient vitals, verification by certified physicians, and transparent healthcare data management through IoT health devices and distributed governance protocols.

## Purpose

This smart contract infrastructure provides:

- Immutable storage of patient vital signs and health measurements
- Multi-tier access control for healthcare providers and administrators
- Medical compliance verification and automated health assessment
- Geographic tracking of patient monitoring locations
- IoT medical device integration for automated data collection
- Transparent audit trails for all health records and verifications

## Architecture

### Data Storage

**Patient Vitals Records**
- Composite key structure (patient identifier + timestamp)
- Comprehensive vital parameters: pH levels, oxygen saturation, heart rate, temperature, blood pressure, glucose levels
- Verification status and physician attribution
- Precision handling through integer multiplication (values multiplied by 100 for decimal accuracy)

**Medical Facilities Registry**
- Facility name and address information
- Accreditation status tracking
- Auto-incrementing unique identifiers

**Monitoring Locations**
- Geographic coordinates (latitude/longitude with 6 decimal precision)
- Facility type classification (hospital, clinic, laboratory, etc.)
- Operational status management

### Access Control Hierarchy

1. **Contract Owner**: Highest authority with full administrative privileges
2. **Platform Supervisors**: Maximum of 10 authorized administrators for system management
3. **Medical Device Operators**: Certified operators authorized to submit patient vitals data
4. **Verifying Physicians**: Authorized to verify submitted health measurements

## Key Features

### Patient Vitals Tracking

Record comprehensive health metrics including:
- Blood pH levels (arterial blood acidity)
- Oxygen saturation percentage (SpO2)
- Heart rate (beats per minute)
- Body temperature (Fahrenheit)
- Systolic blood pressure (mmHg)
- Blood glucose levels (mg/dL)

### Medical Safety Standards

Built-in validation against established medical thresholds:
- pH Level: 7.30 - 7.45 (safe arterial blood pH range)
- Oxygen Saturation: Minimum 90% SpO2
- Heart Rate: Maximum 100 BPM (resting)
- Temperature: Maximum 100.4°F

### Verification System

- Physician-verified vitals with digital signatures
- Immutable verification audit trail
- Prevention of duplicate verifications
- Owner-level verification revocation capability

### Geographic Validation

- Coordinate boundary checking within Earth's geographic limits
- Latitude: -90.000000 to +90.000000 degrees
- Longitude: -180.000000 to +180.000000 degrees
- Precise location tracking for patient monitoring sites

## Public Functions

### Administrative Functions

**initialize-health-monitoring-platform**
- Initializes the platform
- Restricted to contract owner

**add-platform-supervisor (supervisor-address)**
- Adds a new platform supervisor
- Maximum capacity: 10 supervisors
- Requires administrative access

**remove-platform-supervisor (supervisor-address)**
- Removes an existing supervisor
- Restricted to contract owner only

**authorize-medical-device-operator (operator-address)**
- Certifies IoT device operators for data submission
- Requires administrative access

**revoke-device-operator-authorization (operator-address)**
- Revokes device operator certification
- Requires administrative access

### Facility Management

**register-medical-facility (name, address)**
- Registers a new medical facility
- Returns unique facility identifier
- Requires administrative access

**deactivate-medical-facility (facility-id)**
- Deactivates a registered facility
- Requires administrative access

**create-patient-monitoring-location (name, latitude, longitude, facility-type)**
- Establishes a new monitoring location with geographic coordinates
- Validates facility type classification
- Returns unique location identifier
- Requires administrative access

**disable-patient-monitoring-location (location-id)**
- Disables an existing monitoring location
- Requires administrative access

### Patient Data Management

**submit-patient-vitals-measurement-data (location-id, timestamp, ph, oxygen, heart-rate, temperature, blood-pressure, glucose)**
- Submits patient vitals data from IoT devices
- Validates all parameters against safety ranges
- Prevents duplicate submissions
- Restricted to certified device operators

**verify-submitted-vitals-measurement (location-id, timestamp)**
- Verifies submitted patient vitals
- Records verifying physician's address
- Prevents double verification
- Requires administrative access

**revoke-vitals-verification-status (location-id, timestamp)**
- Revokes verification status (emergency override)
- Restricted to contract owner only

### Governance

**transfer-contract-ownership (new-owner-address)**
- Transfers contract ownership to new address
- Restricted to current contract owner

**renounce-ownership-to-supervisors**
- Transfers ownership to first supervisor in list
- Requires at least one supervisor to exist
- Restricted to contract owner

## Read-Only Functions

### Data Query Functions

**get-patient-vitals-measurement-data (location-id, timestamp)**
- Retrieves complete vitals record for specified patient and time

**get-patient-location-details (location-id)**
- Returns monitoring location information including coordinates

**get-facility-registration-details (facility-id)**
- Returns medical facility registration details

**get-platform-supervisor-list**
- Returns list of all authorized supervisors

**get-contract-owner-address**
- Returns current contract owner's address

### Status Verification

**check-user-supervisor-status (user-address)**
- Checks if address is an authorized supervisor

**check-contract-owner-status (user-address)**
- Checks if address is the contract owner

**verify-administrative-access-rights (user-address)**
- Verifies if address has administrative privileges

**verify-device-operator-certification (operator-address)**
- Checks if address is a certified device operator

### Compliance and Analytics

**evaluate-patient-health-compliance (location-id, timestamp)**
- Evaluates if patient vitals meet all safety standards
- Returns boolean compliance status

**generate-patient-health-compliance-report (location-id, timestamp)**
- Generates detailed compliance report with individual parameter assessments
- Returns comprehensive health assessment

**get-platform-operational-statistics**
- Returns platform-wide statistics including total locations, facilities, and supervisors

## Error Codes

- ERR-UNAUTHORIZED-ACCESS (u1): Insufficient permissions for operation
- ERR-INVALID-DATA-FORMAT (u2): Data format validation failure
- ERR-RECORD-NOT-FOUND (u3): Requested record does not exist
- ERR-ALREADY-VERIFIED (u4): Vitals already verified by physician
- ERR-VALUE-OUT-OF-RANGE (u5): Parameter value outside acceptable range
- ERR-INVALID-PARAMETERS (u6): Invalid function parameters provided
- ERR-DUPLICATE-RECORD (u7): Record already exists
- ERR-CAPACITY-EXCEEDED (u8): Maximum capacity reached

## Data Precision

To maintain accuracy while using integer types, the contract employs multiplication factors:

- pH levels: Multiplied by 100 (735 represents pH 7.35)
- Oxygen saturation: Multiplied by 100 (9500 represents 95%)
- Heart rate: Multiplied by 100 (7500 represents 75 BPM)
- Temperature: Multiplied by 100 (9860 represents 98.6°F)
- Geographic coordinates: Multiplied by 1,000,000 (40712800 represents 40.712800°)

## Security Considerations

- Role-based access control enforced at all entry points
- Immutable patient vitals records once submitted
- Duplicate record prevention mechanisms
- Timestamp and geographic boundary validation
- Maximum value constraints on all measurements
- Owner-only override capabilities for emergency situations

## Use Cases

- Hospital patient monitoring systems with IoT integration
- Remote health tracking and telemedicine applications
- Multi-facility patient record coordination
- Medical compliance verification and auditing
- Healthcare data transparency initiatives
- Clinical research data collection with verification
- Emergency medical response coordination

## Facility Type Classifications

Supported facility types:
- hospital
- clinic
- laboratory
- urgent-care
- nursing-home
- rehab-center
- hospice
- pharmacy
- diagnostic-center
- outpatient

## Deployment

1. Deploy contract to Stacks blockchain
2. Initialize platform using initialize-health-monitoring-platform
3. Add platform supervisors for distributed governance
4. Register medical facilities and monitoring locations
5. Authorize medical device operators for data submission
6. Begin patient vitals data collection and verification

## Integration Guidelines

For IoT device integration:
1. Obtain device operator certification from platform administrator
2. Convert vitals measurements to contract precision format (multiply by 100)
3. Submit data using submit-patient-vitals-measurement-data function
4. Include accurate timestamp (Unix epoch format)
5. Ensure valid patient location identifier
6. Implement error handling for all submission responses