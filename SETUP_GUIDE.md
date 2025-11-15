# PVP Slot Machine Duel System - Setup Guide

## Step-by-Step Setup Instructions

### 1. Scene Setup in Roblox Studio

#### Create the Duel Table
1. In **Workspace**, create a new **Part** and rename it to `DuelTable`
2. Set the following properties:
   - **Size**: (8, 1, 4) studs
   - **Position**: (0, 5, 0)
   - **Material**: Wood or Neon (your choice)
   - **Anchored**: true
   - **CanCollide**: true

#### Create the Seats
1. In **Workspace**, find `DuelTable`
2. Create a new **Seat** object as a child of `DuelTable`
   - Rename it to `Seat1`
   - **Position will be set automatically** by the script relative to the table
   - Set **Disabled**: false
   - Set **Anchored**: false
3. Create another **Seat** object as a child of `DuelTable`
   - Rename it to `Seat2`
   - **Position will be set automatically** by the script relative to the table
   - Set **Disabled**: false
   - Set **Anchored**: false

**Note**: The seats must be children of DuelTable. Their positions will be automatically set relative to the table's position when the game starts.

#### Add Proximity Prompt (Required for Interaction)
1. Select `DuelTable`
2. Add a **ProximityPrompt** object
   - **ActionText**: "Sit at Duel Table"
   - **KeyboardKeyCode**: Enum.KeyCode.E
   - **HoldDuration**: 0
   - **RequiresLineOfSight**: false

**Important**: The ProximityPrompt is required for the interaction button to work. When players press E near the table, they will be automatically seated.

### 2. Script Connection

The scripts are already set up in the project structure. Make sure you:

1. **Build the project** using Rojo:
   ```bash
   rojo build -o "PVP_Gambling.rbxlx"
   ```

2. **Open the built file** in Roblox Studio

3. **Start the Rojo server** to sync changes:
   ```bash
   rojo serve
   ```

4. **Connect to Rojo** in Roblox Studio (Plugins → Rojo → Connect)

### 3. How It Works

#### Game Flow:
1. **Player Approach**: Players walk up to the DuelTable
2. **Interaction**: Press **E** when near the table (ProximityPrompt) to sit down
3. **Sitting**: Players are automatically seated in the nearest available seat
4. **Single-Player Testing**: For testing, you can sit in both seats yourself - the system supports single-player mode!
5. **Mode Selection**: When both seats are occupied (or same player in both for testing), a UI appears allowing players to select:
   - **Fixed Spins Mode**: Each player gets 10 spins, highest money wins
   - **Target Amount Mode**: First player to reach 1000 coins wins
4. **Gameplay**: Players spin their slot machines by clicking the SPIN button
5. **Winner**: Game ends when:
   - (Fixed Spins) Both players use all spins → highest money wins
   - (Target Amount) A player reaches the target amount → that player wins

#### UI Elements:
- **UI Only Shows When Active**: The UI is hidden by default and only appears when you interact with the table and start a duel
- **Mode Selection Frame**: Appears when both seats are occupied (or same player in both for testing)
- **Game Frame**: Shows during active gameplay with:
  - Player 1 Panel (left): Name, money, spins remaining, slot machine display, spin button
  - Player 2 Panel (right): Name, money, spins remaining, slot machine display, spin button
  - Status Label (center): Shows game status and winner

#### Slot Machine Symbols:
- Cherry: 10 coins
- Lemon: 20 coins
- Orange: 30 coins
- Bell: 50 coins
- Bar: 100 coins
- Seven: 200 coins

Each spin shows 3 random symbols, and the payout is the sum of all three symbols.

### 4. Testing

1. **Single-Player Testing** (Recommended for initial testing):
   - Walk up to the table and press **E** to interact
   - You'll be seated in Seat1
   - Press **E** again to sit in Seat2 (or walk to the other side and press E)
   - Mode selection UI will appear
   - Select a game mode
   - Both spin buttons will be visible - you can spin either slot independently
   - Test spinning and verify UI updates for both slots
   - Test win conditions

2. **Test with 2 players**:
   - Have Player 1 press E near the table to sit in Seat1
   - Have Player 2 press E near the table to sit in Seat2
   - Verify mode selection UI appears
   - Select a game mode
   - Each player can only see their own spin button
   - Test spinning and verify UI updates
   - Test win conditions

3. **Test edge cases**:
   - Player leaves mid-game
   - Both players finish spins simultaneously
   - Target amount reached
   - UI should hide when not at table

### 5. Future Upgrades

The system is designed to be extensible. To add upgrades:

1. **Modify Symbol Payouts**: Edit `src/shared/SlotMachine.luau` - modify the `SYMBOLS` table
2. **Add New Symbols**: Add entries to the `SYMBOLS` table in `SlotMachine.luau`
3. **Change Default Values**: Edit `src/shared/DuelTypes.luau` - modify `DEFAULT_SPINS` or `DEFAULT_TARGET_AMOUNT`
4. **Add Upgrade System**: Create a new module that modifies symbol payouts based on player upgrades

### 6. Troubleshooting

**UI doesn't appear:**
- Check that RemoteEvents are created in ReplicatedStorage
- Verify both players are seated
- Check Output for errors

**Spins not working:**
- Verify RemoteEvents are connected properly
- Check server Output for error messages
- Ensure game state is "Active"

**Camera not focusing:**
- Check CameraController.client.luau is running
- Verify RemoteEvents.StartDuel is firing

### Notes

- The UI is created dynamically by the client script, so no manual UI setup is needed
- All game logic is server-authoritative for security
- The system handles player disconnections gracefully
- Spin cooldown is 1 second to prevent spam

