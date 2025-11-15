--[[
	Manages individual duel session logic
	Handles game mode selection, spin processing, and winner determination
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RemoteEvents = require(ReplicatedStorage.Shared.RemoteEvents)
local SlotMachine = require(ReplicatedStorage.Shared.SlotMachine)
local Config = require(ReplicatedStorage.Shared.DuelTypes)

local DuelSession = {}
DuelSession.__index = DuelSession

function DuelSession.new(player1, player2)
	local self = setmetatable({}, DuelSession)
	
	-- Handle single-player testing mode (same player in both seats)
	local isSinglePlayer = player1 == player2
	
	self.player1 = {
		player = player1,
		money = 0,
		spinsRemaining = nil,
	}
	
	self.player2 = {
		player = player2,
		money = 0,
		spinsRemaining = nil,
	}
	
	self.isSinglePlayer = isSinglePlayer
	self.state = "ModeSelection"
	self.gameMode = nil
	self.timeLimit = nil
	self.startTime = nil
	self.lastSpinTime = {}
	self.lastSpinTime[player1.UserId] = 0
	self.lastSpinTime[player2.UserId] = 0
	
	-- Voting system for game mode
	self.modeVotes = {}
	self.modeVotes[player1.UserId] = nil
	self.modeVotes[player2.UserId] = nil
	
	-- Voting system for play again
	self.playAgainVotes = {}
	self.playAgainVotes[player1.UserId] = false
	self.playAgainVotes[player2.UserId] = false
	
	-- Notify clients to show mode selection
	self:updateClients()
	
	return self
end

function DuelSession:selectGameMode(player, gameMode, value)
	-- Verify player is in this session
	if self.player1.player ~= player and self.player2.player ~= player then
		return false, "You are not in this duel"
	end
	
	-- Only allow mode selection during ModeSelection state
	if self.state ~= "ModeSelection" then
		return false, "Game mode already selected"
	end
	
	-- Record the vote
	local playerUserId = player.UserId
	self.modeVotes[playerUserId] = {gameMode = gameMode, value = value}
	
	-- Check if both players have voted
	local p1Vote = self.modeVotes[self.player1.player.UserId]
	local p2Vote = self.modeVotes[self.player2.player.UserId]
	
	if p1Vote and p2Vote then
		-- Both players voted
		local selectedMode = nil
		local selectedValue = nil
		
		if p1Vote.gameMode == p2Vote.gameMode then
			-- Votes match - use that mode
			selectedMode = p1Vote.gameMode
			selectedValue = p1Vote.value
		else
			-- Votes differ - choose randomly
			local random = math.random(1, 2)
			if random == 1 then
				selectedMode = p1Vote.gameMode
				selectedValue = p1Vote.value
			else
				selectedMode = p2Vote.gameMode
				selectedValue = p2Vote.value
			end
		end
		
		-- Set the selected game mode
		self.gameMode = selectedMode
		
		if selectedMode == "FixedSpins" then
			local spins = selectedValue or Config.DEFAULT_SPINS
			self.player1.spinsRemaining = spins
			self.player2.spinsRemaining = spins
		elseif selectedMode == "TimeBased" then
			self.timeLimit = selectedValue or Config.DEFAULT_TIME_LIMIT
			self.startTime = tick() -- Record when game starts
		end
		
		-- Start the game
		self.state = "Active"
		self:updateClients()
		return true, nil
	else
		-- Only one player voted so far - update clients to show vote status
		self:updateClients()
		return true, "Waiting for other player to vote"
	end
end

function DuelSession:processSpin(player, playerSlot)
	-- Verify player is in this session
	local playerData = nil
	local isPlayer1 = false
	
	-- Multi-player mode: determine by player (no single-player mode)
	if self.player1.player == player then
		playerData = self.player1
		isPlayer1 = true
	elseif self.player2.player == player then
		playerData = self.player2
		isPlayer1 = false
	else
		return false, "You are not in this duel"
	end
	
	-- Check if game is active
	if self.state ~= "Active" then
		return false, "Game is not active"
	end
	
	-- Check cooldown
	local currentTime = tick()
	if currentTime - self.lastSpinTime[player.UserId] < Config.SPIN_COOLDOWN then
		return false, "Please wait before spinning again"
	end
	
	-- Check spins remaining (for FixedSpins mode)
	if self.gameMode == "FixedSpins" then
		if playerData.spinsRemaining == nil then
			return false, "Spins not initialized"
		end
		if playerData.spinsRemaining <= 0 then
			return false, "No spins remaining"
		end
	end
	
	-- Check if time limit reached (for TimeBased mode)
	if self.gameMode == "TimeBased" then
		if self.startTime then
			local elapsed = tick() - self.startTime
			if elapsed >= (self.timeLimit or Config.DEFAULT_TIME_LIMIT) then
				return false, "Time limit reached"
			end
		end
	end
	
	-- Generate spin result
	local result = SlotMachine.spin()
	playerData.money = playerData.money + result.totalPayout
	
	-- Update spins remaining
	if self.gameMode == "FixedSpins" and playerData.spinsRemaining then
		playerData.spinsRemaining = playerData.spinsRemaining - 1
	end
	
	-- Update last spin time
	self.lastSpinTime[player.UserId] = currentTime
	
	-- Update clients with spin result
	self:updateClients(result, player)
	
	-- Check for win conditions after updating clients
	-- Only check if game is still active (not already finished)
	if self.state == "Active" then
		local winner = self:checkWinCondition()
		if winner then
			print("Game finished! Winner:", winner.Name)
			print("P1 spins remaining:", self.player1.spinsRemaining, "P2 spins remaining:", self.player2.spinsRemaining)
			print("P1 money:", self.player1.money, "P2 money:", self.player2.money)
			self.state = "Finished"
			-- Send final update with winner
			self:updateClients()
		end
	end
	
	return true, nil
end

function DuelSession:checkWinCondition()
	-- Only check win conditions if game is active
	if self.state ~= "Active" then
		return nil
	end
	
	-- Check TimeBased mode
	if self.gameMode == "TimeBased" then
		if self.startTime then
			local elapsed = tick() - self.startTime
			local timeLimit = self.timeLimit or Config.DEFAULT_TIME_LIMIT
			if elapsed >= timeLimit then
				-- Time's up! Highest money wins
				print("TimeBased mode: Time limit reached. Elapsed:", elapsed, "Limit:", timeLimit)
				if self.player1.money > self.player2.money then
					return self.player1.player
				elseif self.player2.money > self.player1.money then
					return self.player2.player
				else
					-- Tie
					return nil
				end
			end
		end
		-- For TimeBased mode, don't check FixedSpins conditions
		return nil
	end
	
	-- Check FixedSpins mode
	if self.gameMode == "FixedSpins" then
		-- Only check if spinsRemaining is not nil (it should be set for FixedSpins mode)
		if self.player1.spinsRemaining ~= nil and self.player2.spinsRemaining ~= nil then
			local p1Done = self.player1.spinsRemaining <= 0
			local p2Done = self.player2.spinsRemaining <= 0
			
			print("FixedSpins check: P1 spins:", self.player1.spinsRemaining, "P2 spins:", self.player2.spinsRemaining)
			print("P1 done:", p1Done, "P2 done:", p2Done)
			
			-- Game only ends when BOTH players have used all their spins
			if p1Done and p2Done then
				print("Both players finished all spins - determining winner")
				-- Both done, highest money wins
				if self.player1.money > self.player2.money then
					return self.player1.player
				elseif self.player2.money > self.player1.money then
					return self.player2.player
				else
					-- Tie
					return nil
				end
			else
				-- At least one player still has spins - game continues
				print("Game continues - at least one player has spins remaining")
			end
		else
			print("ERROR: FixedSpins mode but spinsRemaining is nil!")
			print("P1 spinsRemaining:", self.player1.spinsRemaining, "P2 spinsRemaining:", self.player2.spinsRemaining)
		end
	end
	
	return nil
end

function DuelSession:updateClients(spinResult, spinningPlayer)
	-- Create session data with player references
	-- Include UserId as Player objects might not serialize correctly through RemoteEvents
	local sessionData = {
		player1 = {
			player = self.player1.player,
			playerUserId = self.player1.player.UserId,
			money = self.player1.money,
			spinsRemaining = self.player1.spinsRemaining,
		},
		player2 = {
			player = self.player2.player,
			playerUserId = self.player2.player.UserId,
			money = self.player2.money,
			spinsRemaining = self.player2.spinsRemaining,
		},
		gameMode = self.gameMode,
		state = self.state,
		timeLimit = self.timeLimit,
		startTime = self.startTime,
		elapsedTime = self.startTime and (tick() - self.startTime) or nil,
		spinResult = spinResult,
		spinningPlayer = spinningPlayer,
		spinningPlayerUserId = spinningPlayer and spinningPlayer.UserId or nil,
		isSinglePlayer = self.isSinglePlayer,
		-- Include voting status
		modeVotes = {
			player1Vote = self.modeVotes[self.player1.player.UserId],
			player2Vote = self.modeVotes[self.player2.player.UserId],
		},
		playAgainVotes = {
			player1Vote = self.playAgainVotes and self.playAgainVotes[self.player1.player.UserId] or false,
			player2Vote = self.playAgainVotes and self.playAgainVotes[self.player2.player.UserId] or false,
		},
	}
	
	-- Send update to BOTH players
	print("DuelSession: Sending to player1:", self.player1.player.Name, "and player2:", self.player2.player.Name)
	RemoteEvents.DuelStateUpdate:FireClient(self.player1.player, sessionData)
	RemoteEvents.DuelStateUpdate:FireClient(self.player2.player, sessionData)
	
	print("DuelSession: Sent state update - State:", self.state, "SinglePlayer:", self.isSinglePlayer)
end

function DuelSession:getWinner()
	if self.state ~= "Finished" then
		return nil
	end
	
	return self:checkWinCondition()
end

function DuelSession:cleanup()
	self.state = "Waiting"
	self:updateClients()
end

function DuelSession:reset()
	-- Reset session for a new game
	print("Resetting session for new game")
	self.player1.money = 0
	self.player2.money = 0
	self.player1.spinsRemaining = nil
	self.player2.spinsRemaining = nil
	self.gameMode = nil
	self.timeLimit = nil
	self.startTime = nil
	self.state = "ModeSelection"
	self.modeVotes = {}
	self.modeVotes[self.player1.player.UserId] = nil
	self.modeVotes[self.player2.player.UserId] = nil
	self.playAgainVotes = {}
	self.playAgainVotes[self.player1.player.UserId] = false
	self.playAgainVotes[self.player2.player.UserId] = false
	self.lastSpinTime[self.player1.player.UserId] = 0
	self.lastSpinTime[self.player2.player.UserId] = 0
	
	-- Notify clients - this will trigger mode selection UI
	self:updateClients()
	print("Session reset for new game - back to mode selection")
end

function DuelSession:votePlayAgain(player)
	-- SIMPLE STATE CHECK: Only allow voting if game is finished
	print("=== votePlayAgain called ===")
	print("Current state:", self.state)
	print("Player:", player.Name, "UserId:", player.UserId)
	
	if self.state ~= "Finished" then
		print("ERROR: Cannot vote - game state is:", self.state, "not Finished")
		return false
	end
	
	-- Initialize votes table if needed
	if not self.playAgainVotes then
		self.playAgainVotes = {}
	end
	
	-- Record the vote - SIMPLE: just mark this player voted
	local playerUserId = player.UserId
	self.playAgainVotes[playerUserId] = true
	
	print("Vote recorded for player:", player.Name, "UserId:", playerUserId)
	
	-- Get both player UserIds
	local p1UserId = self.player1.player.UserId
	local p2UserId = self.player2.player.UserId
	
	-- Check votes - SIMPLE: check if both UserIds have votes
	local p1Vote = self.playAgainVotes[p1UserId] == true
	local p2Vote = self.playAgainVotes[p2UserId] == true
	
	print("P1 UserId:", p1UserId, "Voted:", p1Vote)
	print("P2 UserId:", p2UserId, "Voted:", p2Vote)
	print("All votes:", self.playAgainVotes)
	
	-- SIMPLE CHECK: If both voted, reset game
	if p1Vote and p2Vote then
		print("=== BOTH PLAYERS VOTED YES - RESETTING GAME ===")
		self:reset()
		return true
	else
		-- Only one voted - update UI to show vote status
		print("Only one player voted - updating clients with vote status")
		self:updateClients()
		return false
	end
end

return DuelSession

