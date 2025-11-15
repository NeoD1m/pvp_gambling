--[[
	Handles table interaction and player seating detection
	Creates duel sessions when 2 players sit
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

-- Wait for modules to load
local DuelSessionModule = script.Parent:WaitForChild("DuelSession", 10)
if not DuelSessionModule then
	error("DuelSession module not found! Make sure Rojo is syncing properly.")
end
local DuelSession = require(DuelSessionModule)

local SharedFolder = ReplicatedStorage:WaitForChild("Shared", 10)
if not SharedFolder then
	error("Shared folder not found! Make sure Rojo is syncing properly.")
end
local RemoteEventsModule = SharedFolder:WaitForChild("RemoteEvents", 10)
if not RemoteEventsModule then
	error("RemoteEvents module not found! Make sure Rojo is syncing properly.")
end
local RemoteEvents = require(RemoteEventsModule)

local DuelTable = {}

-- Find the DuelTable in workspace
local function findDuelTable()
	local table = workspace:FindFirstChild("DuelTable")
	if not table then
		warn("DuelTable not found in workspace! Please create it according to the plan.")
		return nil
	end
	return table
end

-- Find seats in the table
-- Expected structure: DuelTable -> Seat1 (Model) -> Seat (Seat object)
--                      DuelTable -> Seat2 (Model) -> Seat (Seat object)
local function findSeats(table)
	-- Find the Seat1 and Seat2 models (direct children of table)
	local seat1Model = table:FindFirstChild("Seat1")
	local seat2Model = table:FindFirstChild("Seat2")
	
	-- If not found as direct children, search recursively
	if not seat1Model then
		seat1Model = table:FindFirstChild("Seat1", true)
	end
	if not seat2Model then
		seat2Model = table:FindFirstChild("Seat2", true)
	end
	
	local seat1 = nil
	local seat2 = nil
	
	-- Find the actual Seat objects inside the models
	if seat1Model then
		seat1 = seat1Model:FindFirstChildOfClass("Seat")
		if not seat1 then
			-- Try finding by name "Seat"
			seat1 = seat1Model:FindFirstChild("Seat")
			if seat1 and not seat1:IsA("Seat") then
				seat1 = nil
			end
		end
	end
	
	if seat2Model then
		seat2 = seat2Model:FindFirstChildOfClass("Seat")
		if not seat2 then
			-- Try finding by name "Seat"
			seat2 = seat2Model:FindFirstChild("Seat")
			if seat2 and not seat2:IsA("Seat") then
				seat2 = nil
			end
		end
	end
	
	-- Fallback: search for any Seat objects if models not found
	if not seat1 or not seat2 then
		local allSeats = {}
		for _, descendant in ipairs(table:GetDescendants()) do
			if descendant:IsA("Seat") then
				table.insert(allSeats, descendant)
			end
		end
		
		if #allSeats >= 2 then
			if not seat1 then seat1 = allSeats[1] end
			if not seat2 then seat2 = allSeats[2] end
			print("Found seats by fallback:", seat1.Name, "and", seat2.Name)
		end
	end
	
	if not seat1 or not seat2 then
		warn("Seats not found in DuelTable!")
		warn("  Expected structure: DuelTable -> Seat1 (Model) -> Seat (Seat object)")
		warn("                      DuelTable -> Seat2 (Model) -> Seat (Seat object)")
		warn("  Found Seat objects:")
		for _, descendant in ipairs(table:GetDescendants()) do
			if descendant:IsA("Seat") then
				warn("    - " .. descendant.Name .. " (Parent: " .. descendant.Parent.Name .. ")")
			end
		end
		return nil, nil
	end
	
	-- Final verification
	if not seat1:IsA("Seat") or not seat2:IsA("Seat") then
		warn("Could not find valid Seat objects!")
		return nil, nil
	end
	
	print("✓ Found seats:", seat1.Name, "(in", seat1.Parent.Name .. ") and", seat2.Name, "(in", seat2.Parent.Name .. ")")
	return seat1, seat2
end

-- Track active sessions
local activeSessions = {}
local tableOccupants = {}
local ENABLE_SINGLE_PLAYER_TESTING = false -- Disabled - require two players

-- Handle seat occupancy function (accessible from anywhere)
local function onSeatOccupied(seat, player)
	local table = findDuelTable()
	if not table then
		return
	end
	
	local seat1, seat2 = findSeats(table)
	if not seat1 or not seat2 then
		return
	end
	
	tableOccupants[seat] = player
	
	-- Check if both seats are occupied
	local p1 = tableOccupants[seat1]
	local p2 = tableOccupants[seat2]
	
	-- Require TWO different players to start
	local canStart = false
	local player1 = p1
	local player2 = p2
	
	-- Multi-player mode: require both seats with different players
	canStart = p1 and p2 and p1 ~= p2
	if canStart then
		player1 = p1
		player2 = p2
		
		-- Check if there's an existing session for these players
		local existingSession1 = activeSessions[player1]
		local existingSession2 = activeSessions[player2]
		
		-- If both players have the same session, check if it's still valid
		if existingSession1 and existingSession2 and existingSession1 == existingSession2 then
			-- Session exists - check if both players are still the same
			if existingSession1.player1.player == player1 and existingSession1.player2.player == player2 then
				print("Session already exists for these players:", player1.Name, "and", player2.Name)
				-- If session is in Waiting state, reset it to ModeSelection
				if existingSession1.state == "Waiting" then
					print("Session was waiting - resetting to ModeSelection")
					existingSession1:reset()
				else
					-- Update clients to show current state
					existingSession1:updateClients()
				end
				return
			else
				-- Session exists but players don't match - clean it up
				print("Cleaning up mismatched session")
				existingSession1:cleanup()
				activeSessions[player1] = nil
				activeSessions[player2] = nil
			end
		else
			-- Clean up any stale sessions for these players
			if existingSession1 then
				print("Cleaning up stale session for player1:", player1.Name)
				existingSession1:cleanup()
				activeSessions[player1] = nil
				-- Also clean up other player's reference if it exists
				for otherPlayer, otherSession in pairs(activeSessions) do
					if otherSession == existingSession1 then
						activeSessions[otherPlayer] = nil
					end
				end
			end
			if existingSession2 then
				print("Cleaning up stale session for player2:", player2.Name)
				existingSession2:cleanup()
				activeSessions[player2] = nil
				-- Also clean up other player's reference if it exists
				for otherPlayer, otherSession in pairs(activeSessions) do
					if otherSession == existingSession2 then
						activeSessions[otherPlayer] = nil
					end
				end
			end
		end
		
		-- Create new duel session
		print("Starting NEW duel session - Player1:", player1.Name, "Player2:", player2.Name)
		local session = DuelSession.new(player1, player2)
		activeSessions[player1] = session
		activeSessions[player2] = session
		
		-- Notify clients
		print("Firing StartDuel to player:", player1.Name)
		RemoteEvents.StartDuel:FireClient(player1, player2)
		print("Firing StartDuel to player:", player2.Name)
		RemoteEvents.StartDuel:FireClient(player2, player1)
		
		-- Force an immediate state update to show UI
		task.wait(0.1)
		session:updateClients()
	else
		print("Cannot start - p1:", p1 and p1.Name or "nil", "p2:", p2 and p2.Name or "nil")
	end
end

local function onSeatVacated(seat, player)
	print("onSeatVacated called for player:", player.Name)
	tableOccupants[seat] = nil
	
	-- Clean up session if player leaves
	local session = activeSessions[player]
	if session then
		print("Player", player.Name, "left - Session state:", session.state)
		
		-- Find the other player
		local otherPlayer = nil
		if session.player1.player == player then
			otherPlayer = session.player2.player
		elseif session.player2.player == player then
			otherPlayer = session.player1.player
		end
		
		-- If game is active, declare the other player as winner before cleanup
		if session.state == "Active" and otherPlayer then
			print("Game was active - declaring", otherPlayer.Name, "as winner")
			-- Set the other player as winner by giving them more money
			if session.player1.player == otherPlayer then
				session.player1.money = session.player2.money + 1
			else
				session.player2.money = session.player1.money + 1
			end
			-- Mark game as finished
			session.state = "Finished"
			-- Send final state update to show winner
			session:updateClients()
			-- Wait a moment for UI to show winner
			task.wait(2)
		end
		
		-- Clean up session - set to Waiting state
		session:cleanup()
		activeSessions[player] = nil
		
		-- Clean up other player's reference and notify them
		if otherPlayer then
			activeSessions[otherPlayer] = nil
			-- Notify the other player that the duel ended
			if otherPlayer.Parent then -- Check if player is still in game
				print("Notifying", otherPlayer.Name, "that opponent left")
				RemoteEvents.PlayerLeftDuel:FireClient(otherPlayer)
			end
		end
		
		-- After cleanup, state is now "Waiting" - session will be reused when both players sit again
	else
		print("No active session found for player:", player.Name)
	end
	
	-- Check if the other seat is still occupied - if so, allow a new player to join
	local table = findDuelTable()
	if table then
		local seat1, seat2 = findSeats(table)
		if seat1 and seat2 then
			local p1 = tableOccupants[seat1]
			local p2 = tableOccupants[seat2]
			print("After player left - Seat1 occupant:", p1 and p1.Name or "nil", "Seat2 occupant:", p2 and p2.Name or "nil")
			-- If one seat is still occupied, that player can wait for a new opponent
			-- The next time someone sits down, onSeatOccupied will handle creating a new session
		end
	end
end

local function initializeTable()
	local table = findDuelTable()
	if not table then
		return
	end
	
	local seat1, seat2 = findSeats(table)
	if not seat1 or not seat2 then
		return
	end
	
	-- Set seat positions relative to table (if not already set)
	-- Position seats relative to table center
	-- if seat1.Position == Vector3.new(0, 0, 0) or seat2.Position == Vector3.new(0, 0, 0) then
	-- 	local tableCFrame = table:GetPivot()
	-- 	seat1:PivotTo(tableCFrame * CFrame.new(-2, 0.5, 0))
	-- 	seat2:PivotTo(tableCFrame * CFrame.new(2, 0.5, 0))
	-- end
	
	-- Track seat occupancy
	tableOccupants[seat1] = nil
	tableOccupants[seat2] = nil
	
	-- Enable seats and connect events
	-- Seat objects use PropertyChangedSignal for Occupant property (not OccupantChanged event)
	if seat1:IsA("Seat") then
		seat1.Disabled = false
		seat1.CanTouch = true
		
		-- Check initial occupant state
		if seat1.Occupant then
			local player = Players:GetPlayerFromCharacter(seat1.Occupant)
			if player then
				print("Seat1 already has occupant:", player.Name)
				onSeatOccupied(seat1, player)
			end
		end
		
		-- Use GetPropertyChangedSignal for Occupant property
		local connection1 = seat1:GetPropertyChangedSignal("Occupant"):Connect(function()
			print("Seat1 Occupant changed")
			local occupant = seat1.Occupant
			if occupant then
				local player = Players:GetPlayerFromCharacter(occupant)
				if player then
					print("Seat1 occupied by:", player.Name)
					onSeatOccupied(seat1, player)
				end
			else
				-- Player left the seat
				local player = tableOccupants[seat1]
				if player then
					print("Seat1 vacated by:", player.Name)
					onSeatVacated(seat1, player)
				end
			end
		end)
		print("✓ Connected to Seat1 using PropertyChangedSignal")
	else
		warn("Seat1 is not a Seat object! It's a:", seat1.ClassName)
	end
	
	if seat2:IsA("Seat") then
		seat2.Disabled = false
		seat2.CanTouch = true
		
		-- Check initial occupant state
		if seat2.Occupant then
			local player = Players:GetPlayerFromCharacter(seat2.Occupant)
			if player then
				print("Seat2 already has occupant:", player.Name)
				onSeatOccupied(seat2, player)
			end
		end
		
		-- Use GetPropertyChangedSignal for Occupant property
		local connection2 = seat2:GetPropertyChangedSignal("Occupant"):Connect(function()
			print("Seat2 Occupant changed")
			local occupant = seat2.Occupant
			if occupant then
				local player = Players:GetPlayerFromCharacter(occupant)
				if player then
					print("Seat2 occupied by:", player.Name)
					onSeatOccupied(seat2, player)
				end
			else
				-- Player left the seat
				local player = tableOccupants[seat2]
				if player then
					print("Seat2 vacated by:", player.Name)
					onSeatVacated(seat2, player)
				end
			end
		end)
		print("✓ Connected to Seat2 using PropertyChangedSignal")
	else
		warn("Seat2 is not a Seat object! It's a:", seat2.ClassName)
	end
	
	-- Handle player leaving
	Players.PlayerRemoving:Connect(function(player)
		local session = activeSessions[player]
		if session then
			session:cleanup()
			activeSessions[player] = nil
			
			-- Clean up other player's reference
			for otherPlayer, otherSession in pairs(activeSessions) do
				if otherSession == session then
					activeSessions[otherPlayer] = nil
				end
			end
		end
		
		-- Clear seat occupancy
		local table = findDuelTable()
		if table then
			local s1, s2 = findSeats(table)
			if s1 and tableOccupants[s1] == player then
				tableOccupants[s1] = nil
			end
			if s2 and tableOccupants[s2] == player then
				tableOccupants[s2] = nil
			end
		end
	end)
end

-- Handle ProximityPrompt interaction
local function setupProximityPrompt(table)
	print("Setting up ProximityPrompt for DuelTable...")
	
	-- List all children for debugging
	print("DuelTable children:")
	for _, child in ipairs(table:GetChildren()) do
		print("  - " .. child.Name .. " (" .. child.ClassName .. ")")
	end
	
	-- Try multiple methods to find the ProximityPrompt
	local prompt = table:FindFirstChild("ProximityPrompt")
	if not prompt then
		prompt = table:FindFirstChildOfClass("ProximityPrompt")
	end
	
	-- If still not found, wait for it
	if not prompt then
		print("ProximityPrompt not found immediately, waiting...")
		local success, result = pcall(function()
			return table:WaitForChild("ProximityPrompt", 10)
		end)
		if success and result then
			prompt = result
		else
			local success2, result2 = pcall(function()
				return table:WaitForChildOfClass("ProximityPrompt", 10)
			end)
			if success2 and result2 then
				prompt = result2
			end
		end
	end
	
	if prompt then
		-- CRITICAL: Set RequiresLineOfSight to false FIRST - this is why you can't interact!
		prompt.RequiresLineOfSight = false
		prompt.Enabled = true
		prompt.ActionText = "Sit at Duel Table"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 20
		prompt.ObjectText = ""
		
		-- Make sure the prompt is visible by ensuring it's properly configured
		-- If prompt is on the table itself, it might be inside - try to find a better attachment
		local tablePart = table:IsA("Part") and table or table:FindFirstChildOfClass("Part")
		if tablePart and prompt.Parent ~= tablePart then
			-- Try moving prompt to a visible part
			prompt.Parent = tablePart
		end
		
		print("✓ ProximityPrompt found on DuelTable:", prompt.Name)
		print("  - Parent:", prompt.Parent.Name)
		print("  - Enabled:", prompt.Enabled)
		print("  - ActionText:", prompt.ActionText)
		print("  - KeyboardKeyCode:", prompt.KeyboardKeyCode)
		print("  - HoldDuration:", prompt.HoldDuration)
		print("  - RequiresLineOfSight:", prompt.RequiresLineOfSight)
		print("  - MaxActivationDistance:", prompt.MaxActivationDistance)
		
		-- Connect the triggered event
		local connection = prompt.Triggered:Connect(function(playerWhoTriggered)
			print("✓ ProximityPrompt triggered by", playerWhoTriggered.Name)
			-- Find an empty seat and make player sit
			local seat1, seat2 = findSeats(table)
			if seat1 and seat2 then
				local char = playerWhoTriggered.Character
				if char then
					local humanoidRootPart = char:FindFirstChild("HumanoidRootPart")
					local humanoid = char:FindFirstChild("Humanoid")
					if humanoidRootPart and humanoid then
						-- Check which seat is closer or empty
						local seat1Pos = seat1:GetPivot().Position
						local seat2Pos = seat2:GetPivot().Position
						local playerPos = humanoidRootPart.Position
						
						local dist1 = (seat1Pos - playerPos).Magnitude
						local dist2 = (seat2Pos - playerPos).Magnitude
						
						local targetSeat = (dist1 < dist2) and seat1 or seat2
						
						-- If seat is empty or same player, sit them down
						if not targetSeat.Occupant or targetSeat.Occupant == humanoid then
							-- Use Seat:Sit() to seat the player
							targetSeat:Sit(humanoid)
							print("✓ Seated", playerWhoTriggered.Name, "in", targetSeat.Name)
							
							-- Wait a moment for the seat to register the occupant
							task.wait(0.2)
							
							-- Manually trigger seat occupied if PropertyChangedSignal didn't fire
							if targetSeat.Occupant == humanoid then
								print("Manually checking seat occupancy after seating")
								local player = Players:GetPlayerFromCharacter(char)
								if player then
									-- Check if onSeatOccupied was already called
									local p1 = tableOccupants[seat1]
									local p2 = tableOccupants[seat2]
									if targetSeat == seat1 and p1 ~= player then
										print("Manually calling onSeatOccupied for Seat1")
										onSeatOccupied(seat1, player)
									elseif targetSeat == seat2 and p2 ~= player then
										print("Manually calling onSeatOccupied for Seat2")
										onSeatOccupied(seat2, player)
									end
								end
							end
						else
							print("⚠ Seat", targetSeat.Name, "is already occupied")
						end
					else
						warn("HumanoidRootPart or Humanoid not found for", playerWhoTriggered.Name)
					end
				else
					warn("Character not found for", playerWhoTriggered.Name)
				end
			else
				warn("Seats not found!")
			end
		end)
		
		print("✓ ProximityPrompt connection established and configured")
		return true
	else
		warn("⚠ ProximityPrompt not found on DuelTable!")
		warn("  Please add a ProximityPrompt as a direct child of DuelTable")
		warn("  The script will check again when the table is found...")
		return false
	end
end

-- Handle RemoteEvents
RemoteEvents.SelectGameMode.OnServerEvent:Connect(function(player, gameMode, value)
	local session = activeSessions[player]
	if session then
		session:selectGameMode(player, gameMode, value)
	end
end)

RemoteEvents.RequestSpin.OnServerEvent:Connect(function(player)
	local session = activeSessions[player]
	if session then
		-- Determine player slot automatically based on which player is making the request
		local success, errorMsg = session:processSpin(player)
		if not success and errorMsg then
			-- Could send error to client if needed
			warn("Spin failed for", player.Name, ":", errorMsg)
		end
	end
end)

RemoteEvents.InteractWithTable.OnServerEvent:Connect(function(player)
	-- This is handled by ProximityPrompt, but keeping for compatibility
end)

RemoteEvents.LeaveDuel.OnServerEvent:Connect(function(player)
	-- Player wants to leave the duel
	local session = activeSessions[player]
	if session then
		print("Player", player.Name, "is leaving the duel via LeaveDuel RemoteEvent")
		print("Session state:", session.state)
		
		-- Find the other player in the session
		local otherPlayer = nil
		if session.player1.player == player then
			otherPlayer = session.player2.player
		elseif session.player2.player == player then
			otherPlayer = session.player1.player
		end
		
		-- If game is active, declare the other player as winner before cleanup
		if session.state == "Active" and otherPlayer then
			print("Game was active - declaring", otherPlayer.Name, "as winner")
			-- Set the other player as winner by giving them more money
			if session.player1.player == otherPlayer then
				session.player1.money = session.player2.money + 1
			else
				session.player2.money = session.player1.money + 1
			end
			-- Mark game as finished
			session.state = "Finished"
			-- Send final state update to show winner
			session:updateClients()
			-- Wait a moment for UI to show winner
			task.wait(2)
		end
		
		-- Clean up the session - set to Waiting state
		session:cleanup()
		activeSessions[player] = nil
		
		-- Clean up other player's reference
		if otherPlayer then
			activeSessions[otherPlayer] = nil
			-- Notify other player that the duel ended
			if otherPlayer.Parent then -- Check if player is still in game
				print("Notifying", otherPlayer.Name, "that opponent left")
				RemoteEvents.PlayerLeftDuel:FireClient(otherPlayer)
			end
		end
		
		-- After cleanup, state is now "Waiting" - session will be reused when both players sit again
		
		-- Clear seat occupancy and unsit player
		local table = findDuelTable()
		if table then
			local seat1, seat2 = findSeats(table)
			if seat1 and tableOccupants[seat1] == player then
				tableOccupants[seat1] = nil
				-- Make player stand up by disabling the seat
				if seat1.Occupant then
					local humanoid = seat1.Occupant
					seat1.Disabled = true
					task.wait(0.1)
					seat1.Disabled = false
					-- Force unsit by setting Sit to false
					if humanoid and humanoid.Parent then
						humanoid.Sit = false
					end
				end
			end
			if seat2 and tableOccupants[seat2] == player then
				tableOccupants[seat2] = nil
				-- Make player stand up by disabling the seat
				if seat2.Occupant then
					local humanoid = seat2.Occupant
					seat2.Disabled = true
					task.wait(0.1)
					seat2.Disabled = false
					-- Force unsit by setting Sit to false
					if humanoid and humanoid.Parent then
						humanoid.Sit = false
					end
				end
			end
		end
		
		-- After leaving, if the other player is still seated, they can wait for a new opponent
		-- The next time someone sits down, onSeatOccupied will handle creating a new session
		print("Player", player.Name, "has left. Other player can wait for new opponent.")
	else
		print("No active session found for player leaving:", player.Name)
	end
end)

-- Handle play again request - SIMPLE: just process the vote
RemoteEvents.PlayAgain.OnServerEvent:Connect(function(player)
	print("=== SERVER: PlayAgain RemoteEvent received from:", player.Name, "===")
	
	-- SIMPLE: Find session for this player
	local session = activeSessions[player]
	if not session then
		print("ERROR: No session found for player:", player.Name)
		return
	end
	
	print("Session found - State:", session.state)
	print("Player1:", session.player1.player.Name)
	print("Player2:", session.player2.player.Name)
	
	-- SIMPLE CHECK: State must be "Finished" to vote
	if session.state ~= "Finished" then
		print("ERROR: Cannot vote - game state is:", session.state)
		return
	end
	
	-- SIMPLE: Process the vote - this will check if both voted and reset if needed
	local bothVoted = session:votePlayAgain(player)
	
	if bothVoted then
		print("=== GAME RESET - BOTH PLAYERS VOTED ===")
		-- Session is reset, state is now "ModeSelection"
		-- updateClients is called in reset()
	else
		print("=== Waiting for other player to vote ===")
		-- Only one player voted - updateClients already called in votePlayAgain
	end
end)

-- Initialize when server starts
initializeTable()

-- Setup proximity prompt - try multiple times to ensure it works
spawn(function()
	-- Wait a bit for everything to load
	task.wait(1)
	
	local table = findDuelTable()
	if table then
		-- Try setting up immediately
		if not setupProximityPrompt(table) then
			-- If not found, wait a bit more and try again
			task.wait(2)
			setupProximityPrompt(table)
		end
	else
		-- Table doesn't exist yet, wait for it
		workspace.ChildAdded:Connect(function(child)
			if child.Name == "DuelTable" then
				task.wait(1) -- Wait a bit for ProximityPrompt to be added
				setupProximityPrompt(child)
			end
		end)
	end
end)

-- Also check if ProximityPrompt is added to existing table
workspace.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("ProximityPrompt") and descendant.Parent and descendant.Parent.Name == "DuelTable" then
		print("ProximityPrompt detected on DuelTable, setting up...")
		task.wait(0.1) -- Small delay to ensure it's fully loaded
		setupProximityPrompt(descendant.Parent)
	end
end)

-- Continuously check time-based mode sessions for time limit
RunService.Heartbeat:Connect(function()
	-- Check all active sessions for time-based mode
	local checkedSessions = {}
	for player, session in pairs(activeSessions) do
		-- Avoid checking the same session twice (it's stored for both players)
		if not checkedSessions[session] then
			checkedSessions[session] = true
			
			-- Only check if game is active and in TimeBased mode
			if session.state == "Active" and session.gameMode == "TimeBased" then
				local winner = session:checkWinCondition()
				if winner then
					print("Time limit reached! Winner:", winner and winner.Name or "TIE")
					print("P1 money:", session.player1.money, "P2 money:", session.player2.money)
					session.state = "Finished"
					session:updateClients()
				end
			end
		end
	end
end)

