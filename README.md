# 🐾 Animal Adoption Smart Contract

A blockchain-powered pet adoption system where NFT ownership represents responsibility for beloved animals! Each adopted pet becomes a unique digital asset, ensuring transparent and secure ownership tracking.

## 🌟 Features

- 🏠 **NFT Pet Ownership**: Each animal is represented as a unique NFT
- 🏥 **Shelter Management**: Authorized shelters can list animals for adoption
- 💰 **Adoption Fees**: Configurable fees that go directly to shelters
- 📋 **Animal Profiles**: Store name, breed, age, and shelter information
- 🔄 **Return System**: Ability to return animals to shelters when needed
- 📊 **Adoption History**: Track previous owners for each animal
- 👥 **Bulk Operations**: List multiple animals at once

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for transactions

### Installation

1. Clone the repository
```bash
git clone [your-repo-url]
cd Animal-Adoption-Smart-Contract
```

2. Install dependencies
```bash
npm install
```

3. Deploy the contract
```bash
clarinet deploy
```

## 📖 Usage

### For Shelter Admins 🏥

#### Add a Shelter Admin
```clarity
(contract-call? .animal-adoption-smart-contract add-shelter-admin 'SP1234567890)
```

#### List an Animal for Adoption
```clarity
(contract-call? .animal-adoption-smart-contract list-animal-for-adoption 
  "Buddy" 
  "Golden Retriever" 
  u3 
  "SHELTER001"
)
```

#### Bulk List Animals
```clarity
(contract-call? .animal-adoption-smart-contract bulk-list-animals 
  (list 
    {name: "Max", breed: "Labrador", age: u2, shelter-id: "SHELTER001"}
    {name: "Luna", breed: "Husky", age: u4, shelter-id: "SHELTER001"}
  )
)
```

### For Adopters 🏡

#### Adopt an Animal
```clarity
(contract-call? .animal-adoption-smart-contract adopt-animal u1)
```

#### Return an Animal
```clarity
(contract-call? .animal-adoption-smart-contract return-animal u1 "Moving to apartment")
```

#### Update Animal Information
```clarity
(contract-call? .animal-adoption-smart-contract update-animal-info 
  u1 
  "Buddy Jr" 
  "Golden Retriever" 
  u4
)
```

### Read-Only Functions 🔍

#### Get Animal Data
```clarity
(contract-call? .animal-adoption-smart-contract get-animal-data u1)
```

#### Check Adoption Fee
```clarity
(contract-call? .animal-adoption-smart-contract get-adoption-fee)
```

#### View Adoption History
```clarity
(contract-call? .animal-adoption-smart-contract get-adoption-history u1)
```

## 🔧 Contract Functions

| Function | Type | Description |
|----------|------|-------------|
| `list-animal-for-adoption` | Public | List a new animal for adoption (shelter admin only) |
| `adopt-animal` | Public | Adopt an available animal |
| `return-animal` | Public | Return an adopted animal to shelter |
| `update-animal-info` | Public | Update animal information |
| `add-shelter-admin` | Public | Add authorized shelter admin (owner only) |
| `set-adoption-fee` | Public | Set adoption fee (owner only) |
| `get-animal-data` | Read-only | Get animal information |
| `get-adoption-history` | Read-only | Get adoption history |
| `is-shelter-admin` | Read-only | Check if address is shelter admin |

## 💎 NFT Standards

This contract implements the SIP-009 NFT trait for compatibility with Stacks wallets and marketplaces.

## 🛡️ Security Features

- Only authorized shelter admins can list animals
- Adoption fees protect against spam adoptions  
- Emergency transfer function for contract owner
- Age validation prevents unrealistic animal ages
- Return system ensures animal welfare

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 📝 Error Codes

- `u400`: Bad request (invalid parameters)
- `u403`: Unauthorized (insufficient permissions)
- `u404`: Not found (animal/token doesn't exist)
- `u409`: Conflict (animal already adopted)
- `u500`: Internal server error

## 🤝 Contributing

1. Fork the project
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License.

## 🆘 Support

Need help? Open an issue or contact our support team!

---

*Made with ❤️ for our furry friends* 🐕🐱
