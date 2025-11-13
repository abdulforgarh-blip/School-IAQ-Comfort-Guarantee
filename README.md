# School IAQ Comfort Guarantee

## Overview

The School IAQ Comfort Guarantee is a blockchain-based outcome contract system that ensures healthy air quality and thermal comfort in educational environments. This smart contract platform provides transparent monitoring, verification, and automated payments based on measurable indoor air quality (IAQ) metrics and their correlation with student attendance.

## Purpose

This project addresses critical educational environment challenges by:
- Ensuring consistent monitoring of indoor air quality parameters
- Creating verifiable links between environmental conditions and student outcomes
- Automating performance-based payments for compliance and improvements
- Providing transparent, immutable records of environmental data and outcomes

## System Architecture

The system consists of three interconnected smart contracts that work together to deliver a complete IAQ guarantee solution:

### 1. IAQ Telemetry Contract
**Purpose:** Real-time environmental data logging and validation

**Key Features:**
- Records CO2 levels, PM2.5 particulate matter, temperature, and relative humidity
- Implements calibration verification mechanisms
- Maintains historical data for trend analysis
- Provides data integrity checks and sensor validation
- Supports multiple classroom monitoring zones

**Use Cases:**
- Environmental health compliance monitoring
- Data-driven facility management decisions
- Regulatory reporting and documentation
- Real-time alert systems for threshold violations

### 2. Attendance Linker Contract
**Purpose:** Causal analysis connecting IAQ metrics to student attendance

**Key Features:**
- Statistical modeling of IAQ-attendance relationships
- Trend detection and correlation analysis
- Baseline establishment for absence rate comparisons
- Predictive analytics for intervention planning
- Multi-factor analysis including seasonal variations

**Use Cases:**
- Demonstrating return-on-investment for IAQ improvements
- Identifying high-impact intervention opportunities
- Supporting evidence-based policy decisions
- Validating the effectiveness of environmental controls

### 3. Guarantee Payout Contract
**Purpose:** Automated performance-based compensation

**Key Features:**
- Hours-in-compliance tracking and verification
- Attendance uplift calculation and reward distribution
- Multi-tier payment structures based on achievement levels
- Transparent payment logic with audit trails
- Escrow and conditional release mechanisms

**Use Cases:**
- Performance-based facility management contracts
- Incentivizing proactive environmental maintenance
- Automated compliance reporting to stakeholders
- Budget allocation based on verified outcomes

## Technical Specifications

**Blockchain Platform:** Stacks (Bitcoin-anchored)  
**Smart Contract Language:** Clarity  
**Data Types:** Unsigned integers, strings, booleans, optional types  
**Storage:** On-chain data maps with efficient indexing  
**Security:** Read-only functions for queries, protected write operations

## Data Flow

```
[Sensors] → [IAQ Telemetry] → [Attendance Linker] → [Guarantee Payout] → [Stakeholders]
     ↓              ↓                    ↓                     ↓
[Calibration]  [Validation]      [Analysis]           [Distribution]
```

## Key Metrics Tracked

### Environmental Parameters
- **CO2 Concentration:** Target < 1000 ppm for optimal cognitive performance
- **PM2.5 Levels:** Target < 12 μg/m³ for respiratory health
- **Temperature:** Target 68-74°F (20-23°C) for thermal comfort
- **Relative Humidity:** Target 30-60% for comfort and mold prevention

### Performance Indicators
- **Compliance Hours:** Percentage of time all parameters within target ranges
- **Absenteeism Rate:** Daily and weekly absence tracking
- **Attendance Uplift:** Improvement over baseline absence rates
- **Calibration Status:** Sensor accuracy verification frequency

## Benefits

### For Schools
- Healthier learning environments
- Reduced absenteeism and improved academic outcomes
- Lower maintenance costs through predictive management
- Regulatory compliance documentation

### For Facility Managers
- Performance-based compensation models
- Data-driven maintenance scheduling
- Objective quality verification
- Reduced liability exposure

### For Students & Families
- Improved air quality and comfort
- Reduced illness and absence
- Better learning conditions
- Transparent environmental monitoring

## Contract Deployment

Each contract is deployed independently with defined interfaces:
- No cross-contract dependencies for simplified deployment
- Standardized data structures for interoperability
- Modular design allows for upgrades and extensions
- Clear separation of concerns for maintainability

## Security Considerations

- All payment logic is deterministic and transparent
- Data integrity enforced through blockchain immutability
- Access controls protect sensitive operations
- Calibration requirements prevent data manipulation
- Multi-signature support for high-value operations

## Future Enhancements

- Integration with IoT sensor networks
- Machine learning models for predictive maintenance
- Multi-school aggregation and benchmarking
- Mobile applications for stakeholder access
- Expanded environmental parameters (VOCs, radon, etc.)

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js environment
- Stacks wallet for deployment

### Installation
```bash
clarinet check
clarinet test
clarinet integrate
```

### Testing
Each contract includes comprehensive unit tests covering:
- Normal operation scenarios
- Edge cases and boundary conditions
- Error handling and validation
- Permission and access control

## Support

For questions, issues, or contributions, please refer to the project repository and documentation.

## License

This project is open-source and available for educational and commercial use under standard licensing terms.

---

**Building healthier learning environments through blockchain technology.**
