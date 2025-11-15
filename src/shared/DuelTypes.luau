--[[
	Type definitions and constants for the PVP Slot Machine Duel System
]]

export type GameMode = "FixedSpins" | "TargetAmount"

export type DuelState = "Waiting" | "ModeSelection" | "Active" | "Finished"

export type PlayerData = {
	player: Player,
	money: number,
	spinsRemaining: number?,
}

export type DuelSessionData = {
	player1: PlayerData,
	player2: PlayerData,
	gameMode: GameMode?,
	state: DuelState,
	targetAmount: number?,
}

-- Configuration constants
local Config = {
	DEFAULT_SPINS = 10,
	DEFAULT_TARGET_AMOUNT = 1000,
	DEFAULT_TIME_LIMIT = 25, -- seconds for time-based mode
	SPIN_COOLDOWN = 1, -- seconds between spins
}

return Config

