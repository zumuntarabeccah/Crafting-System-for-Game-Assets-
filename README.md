# 🎮 Crafting System for Game Assets

A smart contract-based crafting system that enables players to combine materials and create new game items through combinatory asset logic.

## ✨ Features

- 🔨 **Item Creation**: Admins can create new items with different rarities and types
- 📜 **Recipe Management**: Define crafting recipes with multiple material requirements  
- 🎒 **Inventory System**: Track player item balances across all game assets
- ⚡ **Crafting Engine**: Combine materials to create new items following recipes
- 💱 **Item Trading**: Transfer tradeable items between players
- 🔥 **Item Burning**: Remove items from circulation
- 🚀 **Batch Operations**: Transfer multiple items in a single transaction

## 🏗️ Contract Structure

### 📦 Core Data Types

- **Items**: Name, rarity level, type, and tradeable status
- **Recipes**: Output item, quantity, required materials, and active status
- **Inventory**: Player balances for each item type

### 🔑 Key Functions

#### Admin Functions
- `create-item` - Create new item types
- `create-recipe` - Define new crafting recipes
- `mint-item` - Give items to players
- `toggle-recipe-status` - Enable/disable recipes

#### Player Functions  
- `craft-item` - Craft items using recipes
- `transfer-item` - Trade items with other players
- `burn-item` - Destroy owned items
- `batch-transfer` - Transfer multiple items at once

#### Read-Only Functions
- `get-item` - Get item details
- `get-recipe` - Get recipe information
- `get-player-item-balance` - Check player's item quantity
- `check-crafting-materials` - Verify if player can craft

## 🚀 Quick Start

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing

### Setup
```bash
git clone <your-repo>
cd crafting-system-for-game-assets
clarinet check
```

### Testing
```bash
clarinet test
```

### Deploy
```bash
clarinet deploy --testnet
```

## 📖 Usage Examples

### 1. Create Basic Items
```clarity
;; Create wood material
(contract-call? .crafting-system-for-game-assets create-item "Wood" u1 "material" true)

;; Create stone material  
(contract-call? .crafting-system-for-game-assets create-item "Stone" u1 "material" true)

;; Create sword item
(contract-call? .crafting-system-for-game-assets create-item "Iron Sword" u3 "weapon" true)
```

### 2. Define Crafting Recipe
```clarity
;; Recipe: 2 Wood + 1 Stone = 1 Iron Sword
(contract-call? .crafting-system-for-game-assets create-recipe 
  u3  ;; output item (Iron Sword)
  u1  ;; output quantity
  (list {item-id: u1, quantity: u2} {item-id: u2, quantity: u1})  ;; materials
)
```

### 3. Give Materials to Player
```clarity
;; Give player some wood and stone
(contract-call? .crafting-system-for-game-assets mint-item u1 u5 'ST1PLAYER...)  ;; 5 wood
(contract-call? .crafting-system-for-game-assets mint-item u2 u3 'ST1PLAYER...)  ;; 3 stone
```

### 4. Craft Item
```clarity
;; Player crafts using recipe 1
(contract-call? .crafting-system-for-game-assets craft-item u1)
```

### 5. Check Inventory
```clarity
;; Check player's wood balance
(contract-call? .crafting-system-for-game-assets get-player-item-balance 'ST1PLAYER... u1)
```

## 🎯 Game Design Patterns

### Rarity System
- **u1**: Common materials
- **u2**: Uncommon components  
- **u3**: Rare equipment
- **u4**: Epic items
- **u5**: Legendary artifacts

### Item Types
- `"material"` - Basic crafting components
- `"component"` - Intermediate crafting parts
- `"weapon"` - Combat equipment
- `"armor"` - Defensive gear
- `"consumable"` - Single-use items

### Recipe Complexity
- Simple: 1-2 materials → 1 item
- Intermediate: 3-4 materials → 1 item  
- Complex: 5 materials → 1 rare item

## ⚠️ Error Codes

- `u100` - Owner only operation
- `u101` - Item/recipe not found
- `u102` - Insufficient materials
- `u103` - Invalid recipe
- `u104` - Item already exists
- `u105` - Invalid quantity

## 🔐 Security Features

- ✅ Owner-only admin functions
- ✅ Material requirement validation
- ✅ Balance checking before transfers
- ✅ Recipe activation controls
- ✅ Tradeable item restrictions

## 🛠️ Development

### Contract Testing
```bash
clarinet test tests/crafting-system_test.ts
```

### Local Console
```bash
clarinet console
```

### Integration Testing
```bash
clarinet integrate
```

## 📄 License

MIT License - Build amazing games! 🎮

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Add tests for new functionality  
4. Submit pull request

---

*Built with ❤️ for the Stacks ecosystem*
