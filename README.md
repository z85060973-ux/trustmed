## Overview

TrustMed is a decentralized reputation system for healthcare institutions built on the Stacks blockchain using Clarity smart contracts. The platform enables transparent, immutable, and publicly verifiable quality ratings for hospitals and medical facilities.

## Features

### Core Functionality
- **Hospital Registration**: Medical institutions can register themselves on the blockchain
- **Patient Ratings**: Verified patients can submit ratings and reviews for hospitals
- **Reputation Tracking**: Automatic calculation of hospital reputation scores based on ratings
- **Public Verification**: All ratings and hospital information are publicly accessible and verifiable
- **Tamper-Proof**: Immutable blockchain storage ensures rating integrity

### Key Components
- Hospital profile management
- Rating submission system with validation
- Reputation score calculation
- Public query functions for transparency
- Administrative controls for system governance

## Smart Contract Architecture

### Data Structures
- **Hospitals**: Registered medical facilities with profile information
- **Ratings**: Individual patient ratings with scores and feedback
- **Reputation Scores**: Aggregated reputation data for each hospital
- **Patient Verification**: System to track verified reviewers

### Core Functions
- `register-hospital`: Register a new medical facility
- `submit-rating`: Submit a patient rating for a hospital
- `get-hospital-info`: Retrieve hospital profile information
- `get-reputation-score`: Get calculated reputation score
- `get-ratings`: Retrieve ratings for a specific hospital

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Stacks wallet for deployment

### Installation
1. Clone this repository
2. Navigate to the project directory
3. Install dependencies: `npm install`
4. Check contracts: `clarinet check`
5. Run tests: `clarinet test`

### Usage Example

```clarity
;; Register a hospital
(contract-call? .hospital-reputation register-hospital 
  "City General Hospital" 
  "123 Main St" 
  "Cardiology,Emergency,Surgery")

;; Submit a rating
(contract-call? .hospital-reputation submit-rating 
  u1 ;; hospital-id
  u5 ;; rating (1-5 stars)
  "Excellent care and professional staff")
```

## Contract Functions

### Public Functions
- `register-hospital(name, address, specialties)` - Register a new hospital
- `submit-rating(hospital-id, rating, comment)` - Submit patient rating
- `update-hospital-info(hospital-id, name, address, specialties)` - Update hospital details

### Read-Only Functions
- `get-hospital-info(hospital-id)` - Get hospital details
- `get-reputation-score(hospital-id)` - Get aggregated reputation score
- `get-ratings(hospital-id)` - Get all ratings for a hospital
- `get-total-hospitals()` - Get total number of registered hospitals

## Data Privacy & Security

- Patient identities are pseudonymized using Stacks addresses
- No personal health information is stored on-chain
- Rating validation prevents spam and manipulation
- Administrative controls ensure system integrity

## Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

## Deployment

Deploy to Stacks testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/testnet.devnet-plan.yaml
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and ensure they pass
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Roadmap

- [ ] Multi-signature hospital verification
- [ ] Patient identity verification system
- [ ] Integration with healthcare APIs
- [ ] Mobile app development
- [ ] Analytics dashboard
- [ ] NFT certificates for top-rated hospitals

## Support

For questions and support, please open an issue on GitHub or contact the development team.

---

**Disclaimer**: This is a prototype system for demonstration purposes. Always verify healthcare provider credentials through official channels.