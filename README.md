# 🔒⏰ Time-Locked NFT Reveal

A Clarity smart contract that creates NFTs with time-locked metadata reveals! Perfect for learning time-based mechanics in blockchain development.

## 🌟 Features

- 🎨 **Mint NFTs** with hidden metadata
- ⏳ **Time-locked reveals** based on block height
- 🔐 **Hidden metadata** until reveal time
- 💰 **Configurable mint price** and limits
- 👑 **Owner controls** for emergency reveals
- 📊 **Batch minting** capabilities
- 🎯 **Custom metadata** support

## 🚀 Quick Start

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity and Stacks blockchain

### Installation

```bash
git clone <your-repo>
cd time-locked-nft-reveal
clarinet check
```

## 📖 Usage

### 🎨 Minting NFTs

**Basic Mint:**
```clarity
(contract-call? .time-locked-nft-reveal mint-nft u144)
```
*Mints an NFT that reveals after 144 blocks (~24 hours)*

**Custom Metadata Mint:**
```clarity
(contract-call? .time-locked-nft-reveal mint-nft-with-custom-metadata 
  u1008 
  "https://my-custom-metadata.com/special.json")
```
*Costs 2x the regular mint price*

### 🔓 Revealing NFTs

```clarity
(contract-call? .time-locked-nft-reveal reveal-token u1)
```
*Only the token owner can reveal, and only after the reveal time*

### 📊 Checking Token Status

```clarity
(contract-call? .time-locked-nft-reveal get-token-info u1)
```

### 🔍 Reading Functions

| Function | Description |
|----------|-------------|
| `get-token-uri` | Returns metadata URI (hidden or revealed) |
| `can-reveal-token` | Check if token can be revealed now |
| `is-token-revealed` | Check if token is already revealed |
| `get-contract-info` | Get contract statistics |

### 👑 Owner Functions

**Set Mint Price:**
```clarity
(contract-call? .time-locked-nft-reveal set-mint-price u2000000)
```

**Emergency Reveal:**
```clarity
(contract-call? .time-locked-nft-reveal emergency-reveal u1)
```

**Batch Mint:**
```clarity
(contract-call? .time-locked-nft-reveal batch-mint 
  (list 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM 
        'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG) 
  u144)
```

## 🏗️ Contract Architecture

### Core Components

- **NFT Definition**: `time-locked-nft` non-fungible token
- **Time Management**: Block height-based reveal system
- **Metadata System**: Hidden/revealed URI switching
- **Access Control**: Owner-only administrative functions

### Key Maps & Variables

- `token-reveal-times`: Maps token ID to reveal block height
- `token-revealed`: Tracks revelation status
- `token-custom-metadata

