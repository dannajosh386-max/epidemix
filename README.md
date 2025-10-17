
An immutable blockchain-based system for logging and tracking disease outbreaks with transparent alert mechanisms.

## Overview

Epidemix is a decentralized epidemic alert network built on the Stacks blockchain using Clarity smart contracts. The system provides immutable logging of disease outbreaks, transparent alert mechanisms, and decentralized reporting to ensure data integrity and prevent tampering with critical public health information.

## Features

### Outbreak Registry Contract
- **Immutable Outbreak Logging**: Record disease outbreaks with complete metadata
- **Geographic Tracking**: Link outbreaks to specific locations with coordinate data
- **Severity Classification**: Multi-level severity system (Low, Medium, High, Critical)
- **Status Management**: Track outbreak progression from Active to Contained to Resolved
- **Authority Verification**: Only authorized health officials can log outbreaks
- **Data Integrity**: All outbreak data is permanently stored on-chain

### Alert System Contract
- **Alert Broadcasting**: Create and manage public health alerts
- **Priority Levels**: Emergency, High, Medium, Low priority classification
- **Geographic Targeting**: Alerts can target specific regions or be global
- **Alert Lifecycle**: Track alerts from creation to resolution
- **Response Tracking**: Monitor community and authority responses to alerts
- **Historical Records**: Maintain complete alert history for analysis

## Contract Architecture

The system consists of two main smart contracts:

1. **outbreak-registry.clar**: Core outbreak logging and management
2. **alert-system.clar**: Alert broadcasting and response coordination

## Data Models

### Outbreak Record
```clarity
{
  id: uint,
  disease-name: string,
  location: {
    country: string,
    region: string,
    coordinates: {lat: int, lng: int}
  },
  severity: string,
  status: string,
  case-count: uint,
  death-count: uint,
  reporter: principal,
  timestamp: uint,
  verified: bool,
  additional-info: string
}
```

### Alert Record
```clarity
{
  id: uint,
  outbreak-id: uint,
  priority: string,
  message: string,
  geographic-scope: string,
  target-regions: list,
  creator: principal,
  timestamp: uint,
  active: bool,
  response-count: uint
}
```

## Key Features

### Security & Access Control
- Only whitelisted health authorities can create outbreak records
- Role-based permissions for different operations
- Contract owner management functions
- Emergency pause functionality

### Data Validation
- Comprehensive input validation for all data fields
- Geographic coordinate validation
- Disease name standardization
- Case count verification

### Query Capabilities
- Search outbreaks by disease, location, severity, or status
- Filter alerts by priority, region, or active status
- Historical data retrieval
- Statistical summaries

### Immutability Guarantees
- All outbreak records are permanent once created
- Alert history is preserved
- Audit trails for all modifications
- Cryptographic proof of data integrity

## Usage Examples

### Recording an Outbreak
```clarity
(contract-call? .outbreak-registry log-outbreak 
  "COVID-19" 
  "USA" 
  "California" 
  37774900 
  -122419400 
  "High" 
  u1000 
  u25 
  "Rapid community transmission observed")
```

### Creating an Alert
```clarity
(contract-call? .alert-system create-alert 
  u1 
  "Emergency" 
  "Immediate isolation measures required" 
  "regional" 
  (list "California" "Nevada"))
```

### Querying Outbreaks
```clarity
(contract-call? .outbreak-registry get-outbreaks-by-severity "High")
(contract-call? .outbreak-registry get-active-outbreaks)
```

## Development Setup

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) - Clarity development toolkit
- Node.js (for testing framework)
- Stacks CLI (optional)

### Installation
```bash
# Clone the repository
cd epidemix

# Install dependencies
npm install

# Check contracts
clarinet check

# Run tests
clarinet test
```

### Testing
```bash
# Validate contract syntax
clarinet check

# Run unit tests
clarinet test

# Interactive console for testing
clarinet console
```

## Contract Deployment

### Local Development
```bash
clarinet integrate
```

### Testnet Deployment
```bash
clarinet publish --testnet
```

### Mainnet Deployment
```bash
clarinet publish --mainnet
```

## API Reference

### Outbreak Registry Functions

#### Public Functions
- `log-outbreak`: Record a new disease outbreak
- `update-outbreak-status`: Change outbreak status
- `update-case-count`: Update case and death counts
- `verify-outbreak`: Mark outbreak as verified by authorities

#### Read-Only Functions
- `get-outbreak`: Retrieve outbreak by ID
- `get-outbreaks-by-disease`: Filter by disease name
- `get-outbreaks-by-location`: Filter by geographic location
- `get-outbreaks-by-severity`: Filter by severity level
- `get-active-outbreaks`: Get all active outbreaks
- `get-outbreak-count`: Total number of recorded outbreaks

### Alert System Functions

#### Public Functions
- `create-alert`: Create new public health alert
- `update-alert-status`: Activate/deactivate alerts
- `record-alert-response`: Log community responses

#### Read-Only Functions
- `get-alert`: Retrieve alert by ID
- `get-alerts-by-outbreak`: Get alerts for specific outbreak
- `get-alerts-by-priority`: Filter by priority level
- `get-active-alerts`: Get all currently active alerts
- `get-alerts-by-region`: Filter by geographic region

## Data Integrity & Security

### Blockchain Benefits
- **Immutability**: Outbreak records cannot be altered or deleted
- **Transparency**: All data is publicly verifiable
- **Decentralization**: No single point of failure
- **Censorship Resistance**: Data cannot be suppressed by any authority

### Privacy Considerations
- Patient identities are not stored
- Only aggregate case data is recorded
- Geographic data is limited to region/country level
- Personal health information is excluded

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Ensure all contracts pass `clarinet check`
5. Submit a pull request with detailed description

## License

MIT License - see LICENSE file for details

## Support

For questions or support:
- Create an issue in the GitHub repository
- Contact the development team
- Check the documentation wiki

## Roadmap

- [ ] Integration with WHO disease classification systems
- [ ] Mobile app for field reporting
- [ ] Real-time dashboard for health officials
- [ ] Machine learning outbreak prediction models
- [ ] Multi-language support for global adoption
- [ ] Integration with existing health information systems

## Disclaimer

This system is designed to supplement, not replace, official public health reporting mechanisms. Always follow local health authority guidelines and reporting requirements.