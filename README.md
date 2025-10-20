# FinalBlock

A last-man-standing blockchain game built on Stacks with dynamic entry costs that decrease as the block deadline approaches, creating strategic timing decisions for players.

## Overview

FinalBlock is a competitive smart contract game where players compete to be the last person to enter before a predetermined block deadline. The unique mechanic features decreasing entry costs over time, encouraging strategic decision-making about when to make your move. The last player to enter before the deadline wins the entire prize pool.

## Features

- **Dynamic Pricing**: Entry costs decrease linearly from the initial cost to minimum cost as the deadline approaches
- **Last-Man-Standing Mechanic**: The final player to enter before the deadline wins the entire prize pool
- **Transparent Game State**: All game parameters and status are publicly queryable
- **Owner-Controlled Game Management**: Contract owner can start new games and end games early if needed
- **Prize Pool Accumulation**: All entry fees contribute to the prize pool for the winner
- **Entry Tracking**: Track the number of entries per player throughout the game
- **Block-Based Timing**: Uses Stacks blockchain height for deterministic and tamper-proof timing

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Default Parameters**:
  - Initial Entry Cost: 1,000,000 microSTX (1 STX)
  - Minimum Entry Cost: 100,000 microSTX (0.1 STX)
  - Default Duration: 144 blocks (~24 hours with 10-minute blocks)

## Contract Architecture

### Constants

- `contract-owner`: The deployer address with administrative privileges
- Error codes (u100-u108) for various validation failures

### Data Variables

- `game-active`: Boolean indicating if a game is currently running
- `deadline-block`: The block height when the game ends
- `initial-entry-cost`: Starting entry fee in microSTX
- `minimum-entry-cost`: Lowest possible entry fee in microSTX
- `last-player`: Principal address of the most recent entrant
- `prize-pool`: Total accumulated prize money in microSTX
- `winner-claimed`: Boolean indicating if the prize has been claimed
- `total-blocks-duration`: Total game duration in blocks

### Data Maps

- `player-entries`: Maps player principals to their total number of entries

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- [Stacks CLI](https://docs.stacks.co/docs/stacks-cli) - For deployment
- Node.js (optional, for testing scripts)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/FinalBlock.git
cd FinalBlock
```

2. Navigate to the contract directory:
```bash
cd FinalBlock_contract
```

3. Install dependencies (if using package.json):
```bash
npm install
```

4. Test the contract with Clarinet:
```bash
clarinet check
```

## Usage Examples

### Starting a New Game (Owner Only)

```clarity
;; Start a game lasting 144 blocks with initial cost of 1 STX and minimum cost of 0.1 STX
(contract-call? .FinalBlock start-game u144 u1000000 u100000)
```

### Checking Game Status

```clarity
;; Returns current game state including active status, deadline, last player, and prize pool
(contract-call? .FinalBlock get-game-status)
```

### Viewing Current Entry Cost

```clarity
;; Returns the current entry cost based on blocks remaining until deadline
(contract-call? .FinalBlock get-current-entry-cost)
```

### Entering the Game

```clarity
;; Enter the game by paying the current entry cost
(contract-call? .FinalBlock enter-game)
```

### Checking Player Entries

```clarity
;; Get total entries for a specific player
(contract-call? .FinalBlock get-player-entries 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Claiming the Prize (Winner Only)

```clarity
;; Claim the prize after the deadline if you are the last player
(contract-call? .FinalBlock claim-prize)
```

### Ending Game Early (Owner Only)

```clarity
;; Terminate the game before the deadline
(contract-call? .FinalBlock end-game)
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-game-status`
Returns the current state of the game.

**Returns**:
```clarity
{
  active: bool,
  deadline-block: uint,
  current-block: uint,
  last-player: (optional principal),
  prize-pool: uint,
  winner-claimed: bool
}
```

#### `get-current-entry-cost`
Calculates the current entry cost based on blocks remaining until deadline. The cost decreases linearly from initial-entry-cost to minimum-entry-cost.

**Returns**: `uint` - Current entry cost in microSTX

**Formula**:
- Progress Ratio = (Total Duration - Blocks Remaining) / Total Duration
- Cost = Initial Cost - (Progress Ratio × Cost Range)
- Cost is capped at minimum-entry-cost

#### `get-player-entries (player principal)`
Returns the total number of times a player has entered the current game.

**Parameters**:
- `player`: Principal address to query

**Returns**: `uint` - Number of entries

#### `can-claim-prize (player principal)`
Checks if a specific player is eligible to claim the prize.

**Parameters**:
- `player`: Principal address to check

**Returns**: `bool` - True if player can claim prize

**Conditions**:
- Game must be inactive
- Current block must be at or past the deadline
- Player must be the last player to enter
- Prize must not have been claimed already

### Public Functions

#### `start-game (blocks-until-deadline uint) (initial-cost uint) (min-cost uint)`
Initializes a new game with specified parameters. Only callable by contract owner.

**Parameters**:
- `blocks-until-deadline`: Number of blocks until game ends
- `initial-cost`: Starting entry fee in microSTX
- `min-cost`: Minimum entry fee in microSTX

**Returns**: `(response bool uint)`

**Validations**:
- Caller must be contract owner
- No game can be currently active
- blocks-until-deadline must be > 0
- initial-cost must be > min-cost
- min-cost must be > 0

#### `enter-game`
Allows a player to enter the game by paying the current entry cost.

**Returns**:
```clarity
(response
  {
    entry-cost: uint,
    new-deadline: uint,
    prize-pool: uint
  }
  uint
)
```

**Validations**:
- Game must be active
- Current block must be before deadline
- Entry cost must be > 0 (game not ended)

**Effects**:
- Transfers entry cost from player to contract
- Updates last-player to current sender
- Increments prize pool by entry cost
- Increments player's entry count

#### `claim-prize`
Allows the winner to claim the prize pool after the deadline.

**Returns**: `(response uint uint)` - Amount of prize claimed

**Validations**:
- Current block must be at or past deadline
- Caller must be the last player
- Prize must not have been claimed already

**Effects**:
- Sets winner-claimed to true
- Sets game-active to false
- Transfers entire prize pool to winner

#### `end-game`
Terminates the current game early. Only callable by contract owner.

**Returns**: `(response bool uint)`

**Validations**:
- Caller must be contract owner
- Game must be active

**Effects**:
- Sets game-active to false

**Note**: This function does not include refunds to maintain simplicity. Prize pool remains in contract until claimed or a new game starts.

## Deployment Guide

### Using Clarinet

1. Configure your deployment in `Clarinet.toml`:
```toml
[contracts.FinalBlock]
path = "contracts/FinalBlock.clar"
```

2. Deploy to testnet:
```bash
clarinet integrate
```

3. Deploy to mainnet:
```bash
clarinet deployment generate --mainnet
clarinet deployment apply -p deployment-plan.yaml
```

### Using Stacks CLI

1. Ensure you have STX in your wallet:
```bash
stx balance <your-address>
```

2. Deploy the contract:
```bash
stx deploy_contract FinalBlock contracts/FinalBlock.clar --testnet
```

3. Verify deployment:
```bash
stx contract-call <contract-address> FinalBlock get-game-status --testnet
```

## Game Strategy

### For Players

1. **Early Entry**: Higher cost but guaranteed entry before potential rush
2. **Mid-Game Entry**: Balanced risk and cost
3. **Late Entry**: Lowest cost but highest risk of being outpaced by another player
4. **Multiple Entries**: Increase your chances by entering multiple times as costs decrease

### Cost Dynamics

The entry cost follows this pattern:
- At game start: Full initial cost (e.g., 1 STX)
- At 50% progress: ~50% reduction (e.g., 0.55 STX)
- Near deadline: Minimum cost (e.g., 0.1 STX)

Example timeline for 144-block game:
- Block 0-48: 1.0 - 0.7 STX (Early phase)
- Block 48-96: 0.7 - 0.4 STX (Mid phase)
- Block 96-144: 0.4 - 0.1 STX (Late phase)

## Security Notes

### Audited Behaviors

- **No Reentrancy**: All state changes occur before external calls
- **Access Control**: Owner-only functions are properly protected
- **Integer Overflow**: Clarity prevents overflow by design
- **Prize Pool Security**: Funds held in contract until rightful claim

### Known Limitations

1. **No Refund Mechanism**: Early game termination does not refund players
2. **Single Winner**: Only the last player can claim the entire prize
3. **No Emergency Withdrawal**: Contract owner cannot withdraw funds (by design)
4. **Unclaimed Prizes**: If winner never claims, funds remain locked in contract

### Recommendations

1. **Game Duration**: Choose appropriate durations for your use case
   - Shorter games (50-100 blocks): More intense, faster resolution
   - Longer games (200+ blocks): More strategic, broader participation

2. **Cost Parameters**: Set initial and minimum costs based on expected participation
   - Higher variance (10x difference): Rewards late entries more
   - Lower variance (2-3x difference): More consistent cost throughout

3. **Testing**: Thoroughly test on testnet before mainnet deployment
   - Simulate full game lifecycle
   - Test edge cases (simultaneous entries, exact deadline block)
   - Verify prize claiming mechanism

4. **Monitoring**: Track game progress and participant behavior
   - Watch for last-block congestion
   - Monitor entry patterns for future parameter tuning

## Error Codes

- `u100`: Owner-only function called by non-owner
- `u101`: Game not started
- `u102`: Game already started
- `u103`: Game ended
- `u104`: Insufficient payment
- `u105`: No winner
- `u106`: Prize already claimed
- `u107`: Caller is not the winner
- `u108`: Invalid parameters

## Development

### Running Tests

```bash
clarinet test
```

### Contract Checks

```bash
clarinet check
```

### Interactive Console

```bash
clarinet console
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is open source and available under the MIT License.

## Support

For questions, issues, or feature requests, please open an issue on the GitHub repository.

## Roadmap

Potential future enhancements:

- Multiple simultaneous games support
- Team-based gameplay
- Configurable prize distribution (e.g., top 3 players split)
- Refund mechanism for cancelled games
- Time-based extensions when new players enter
- Integration with Stacks NFTs for special game modes
- Leaderboard tracking across multiple games

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Inspired by last-man-standing game mechanics and auction theory.
