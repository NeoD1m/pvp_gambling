--[[
	Manages UI visibility and updates
	Handles mode selection UI, updates player stats display, animates slot spins
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local RemoteEvents = require(ReplicatedStorage.Shared.RemoteEvents)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Track if player is at table
local isAtTable = false

-- Create UI structure
local function createUI()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "DuelUI"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui
	
	-- Main frame (fullscreen, transparent)
	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.Size = UDim2.new(1, 0, 1, 0)
	mainFrame.Position = UDim2.new(0, 0, 0, 0)
	mainFrame.BackgroundTransparency = 1
	mainFrame.Visible = false
	mainFrame.Parent = screenGui
	
	-- Mode Selection Frame
	local modeSelectionFrame = Instance.new("Frame")
	modeSelectionFrame.Name = "ModeSelectionFrame"
	modeSelectionFrame.Size = UDim2.new(0.4, 0, 0.3, 0)
	modeSelectionFrame.Position = UDim2.new(0.3, 0, 0.35, 0)
	modeSelectionFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	modeSelectionFrame.BorderSizePixel = 2
	modeSelectionFrame.BorderColor3 = Color3.fromRGB(255, 215, 0)
	modeSelectionFrame.Visible = false
	modeSelectionFrame.Parent = mainFrame
	
	-- Close button for mode selection
	local modeCloseButton = Instance.new("TextButton")
	modeCloseButton.Name = "CloseButton"
	modeCloseButton.Size = UDim2.new(0.15, 0, 0.25, 0)
	modeCloseButton.Position = UDim2.new(0.82, 0, 0.05, 0)
	modeCloseButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
	modeCloseButton.BorderSizePixel = 2
	modeCloseButton.BorderColor3 = Color3.fromRGB(255, 255, 255)
	modeCloseButton.Text = "X"
	modeCloseButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	modeCloseButton.TextSize = 24
	modeCloseButton.Font = Enum.Font.GothamBold
	modeCloseButton.ZIndex = 10 -- Ensure it's on top
	modeCloseButton.Active = true
	modeCloseButton.Parent = modeSelectionFrame
	
	local modeTitle = Instance.new("TextLabel")
	modeTitle.Name = "Title"
	modeTitle.Size = UDim2.new(1, 0, 0.3, 0)
	modeTitle.Position = UDim2.new(0, 0, 0, 0)
	modeTitle.BackgroundTransparency = 1
	modeTitle.Text = "Select Game Mode"
	modeTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	modeTitle.TextSize = 24
	modeTitle.Font = Enum.Font.GothamBold
	modeTitle.Parent = modeSelectionFrame
	
	local fixedSpinsButton = Instance.new("TextButton")
	fixedSpinsButton.Name = "FixedSpinsButton"
	fixedSpinsButton.Size = UDim2.new(0.75, 0, 0.25, 0) -- Made smaller to avoid overlap
	fixedSpinsButton.Position = UDim2.new(0.05, 0, 0.35, 0)
	fixedSpinsButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
	fixedSpinsButton.Text = "Fixed Spins (10 spins)"
	fixedSpinsButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	fixedSpinsButton.TextSize = 18
	fixedSpinsButton.Font = Enum.Font.Gotham
	fixedSpinsButton.ZIndex = 5
	fixedSpinsButton.Parent = modeSelectionFrame
	
	local timeBasedButton = Instance.new("TextButton")
	timeBasedButton.Name = "TimeBasedButton"
	timeBasedButton.Size = UDim2.new(0.75, 0, 0.25, 0) -- Made smaller to avoid overlap
	timeBasedButton.Position = UDim2.new(0.05, 0, 0.65, 0)
	timeBasedButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
	timeBasedButton.Text = "Time Based (25 seconds)"
	timeBasedButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	timeBasedButton.TextSize = 18
	timeBasedButton.Font = Enum.Font.Gotham
	timeBasedButton.ZIndex = 5
	timeBasedButton.Parent = modeSelectionFrame
	
	-- Game Frame
	local gameFrame = Instance.new("Frame")
	gameFrame.Name = "GameFrame"
	gameFrame.Size = UDim2.new(1, 0, 1, 0)
	gameFrame.Position = UDim2.new(0, 0, 0, 0)
	gameFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	gameFrame.BackgroundTransparency = 0.3
	gameFrame.Visible = false
	gameFrame.Parent = mainFrame
	
	-- Close Button (top right)
	local closeButton = Instance.new("TextButton")
	closeButton.Name = "CloseButton"
	closeButton.Size = UDim2.new(0.08, 0, 0.08, 0)
	closeButton.Position = UDim2.new(0.9, 0, 0.02, 0)
	closeButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
	closeButton.BorderSizePixel = 2
	closeButton.BorderColor3 = Color3.fromRGB(255, 255, 255)
	closeButton.Text = "X"
	closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeButton.TextSize = 32
	closeButton.Font = Enum.Font.GothamBold
	closeButton.Parent = gameFrame
	
	-- Status Label (center)
	local statusLabel = Instance.new("TextLabel")
	statusLabel.Name = "StatusLabel"
	statusLabel.Size = UDim2.new(0.4, 0, 0.1, 0)
	statusLabel.Position = UDim2.new(0.3, 0, 0.05, 0)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Text = "Game Starting..."
	statusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	statusLabel.TextSize = 28
	statusLabel.Font = Enum.Font.GothamBold
	statusLabel.Parent = gameFrame
	
	-- Player 1 Panel (left)
	local player1Panel = Instance.new("Frame")
	player1Panel.Name = "Player1Panel"
	player1Panel.Size = UDim2.new(0.45, 0, 0.8, 0)
	player1Panel.Position = UDim2.new(0.025, 0, 0.15, 0)
	player1Panel.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	player1Panel.BorderSizePixel = 2
	player1Panel.BorderColor3 = Color3.fromRGB(0, 150, 255)
	player1Panel.Parent = gameFrame
	
	local p1NameLabel = Instance.new("TextLabel")
	p1NameLabel.Name = "PlayerNameLabel"
	p1NameLabel.Size = UDim2.new(1, 0, 0.1, 0)
	p1NameLabel.Position = UDim2.new(0, 0, 0, 0)
	p1NameLabel.BackgroundTransparency = 1
	p1NameLabel.Text = "Player 1"
	p1NameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	p1NameLabel.TextSize = 24
	p1NameLabel.Font = Enum.Font.GothamBold
	p1NameLabel.Parent = player1Panel
	
	local p1MoneyLabel = Instance.new("TextLabel")
	p1MoneyLabel.Name = "MoneyLabel"
	p1MoneyLabel.Size = UDim2.new(1, 0, 0.1, 0)
	p1MoneyLabel.Position = UDim2.new(0, 0, 0.15, 0)
	p1MoneyLabel.BackgroundTransparency = 1
	p1MoneyLabel.Text = "Money: $0"
	p1MoneyLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
	p1MoneyLabel.TextSize = 20
	p1MoneyLabel.Font = Enum.Font.Gotham
	p1MoneyLabel.Parent = player1Panel
	
	-- Payout label for Player 1 (shows money won from last spin)
	local p1PayoutLabel = Instance.new("TextLabel")
	p1PayoutLabel.Name = "PayoutLabel"
	p1PayoutLabel.Size = UDim2.new(1, 0, 0.08, 0)
	p1PayoutLabel.Position = UDim2.new(0, 0, 0.25, 0)
	p1PayoutLabel.BackgroundTransparency = 1
	p1PayoutLabel.Text = ""
	p1PayoutLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
	p1PayoutLabel.TextSize = 16
	p1PayoutLabel.Font = Enum.Font.GothamBold
	p1PayoutLabel.Visible = false
	p1PayoutLabel.Parent = player1Panel
	
	local p1SpinsLabel = Instance.new("TextLabel")
	p1SpinsLabel.Name = "SpinsRemainingLabel"
	p1SpinsLabel.Size = UDim2.new(1, 0, 0.1, 0)
	p1SpinsLabel.Position = UDim2.new(0, 0, 0.33, 0)
	p1SpinsLabel.BackgroundTransparency = 1
	p1SpinsLabel.Text = "Spins: --"
	p1SpinsLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	p1SpinsLabel.TextSize = 18
	p1SpinsLabel.Font = Enum.Font.Gotham
	p1SpinsLabel.Parent = player1Panel
	
	-- Slot Machine Display for Player 1
	local p1SlotDisplay = Instance.new("Frame")
	p1SlotDisplay.Name = "SlotMachineDisplay"
	p1SlotDisplay.Size = UDim2.new(0.9, 0, 0.4, 0)
	p1SlotDisplay.Position = UDim2.new(0.05, 0, 0.45, 0)
	p1SlotDisplay.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	p1SlotDisplay.BorderSizePixel = 2
	p1SlotDisplay.BorderColor3 = Color3.fromRGB(255, 255, 255)
	p1SlotDisplay.Parent = player1Panel
	
	-- Create 3 reels for Player 1
	local p1Reels = {}
	for i = 1, 3 do
		local reel = Instance.new("TextLabel")
		reel.Name = "Reel" .. i
		reel.Size = UDim2.new(0.3, 0, 1, 0)
		reel.Position = UDim2.new((i - 1) * 0.33, 0, 0, 0)
		reel.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
		reel.BorderSizePixel = 1
		reel.BorderColor3 = Color3.fromRGB(255, 255, 255)
		reel.Text = "?"
		reel.TextColor3 = Color3.fromRGB(255, 255, 255)
		reel.TextSize = 48
		reel.Font = Enum.Font.GothamBold
		reel.TextScaled = true -- Allow emojis to scale properly
		reel.Parent = p1SlotDisplay
		table.insert(p1Reels, reel)
	end
	
	local p1SpinButton = Instance.new("TextButton")
	p1SpinButton.Name = "SpinButton"
	p1SpinButton.Size = UDim2.new(0.5, 0, 0.15, 0)
	p1SpinButton.Position = UDim2.new(0.25, 0, 0.9, 0)
	p1SpinButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
	p1SpinButton.Text = "SPIN"
	p1SpinButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	p1SpinButton.TextSize = 24
	p1SpinButton.Font = Enum.Font.GothamBold
	p1SpinButton.Parent = player1Panel
	
	-- Player 2 Panel (right) - same structure
	local player2Panel = Instance.new("Frame")
	player2Panel.Name = "Player2Panel"
	player2Panel.Size = UDim2.new(0.45, 0, 0.8, 0)
	player2Panel.Position = UDim2.new(0.525, 0, 0.15, 0)
	player2Panel.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	player2Panel.BorderSizePixel = 2
	player2Panel.BorderColor3 = Color3.fromRGB(255, 0, 150)
	player2Panel.Parent = gameFrame
	
	local p2NameLabel = Instance.new("TextLabel")
	p2NameLabel.Name = "PlayerNameLabel"
	p2NameLabel.Size = UDim2.new(1, 0, 0.1, 0)
	p2NameLabel.Position = UDim2.new(0, 0, 0, 0)
	p2NameLabel.BackgroundTransparency = 1
	p2NameLabel.Text = "Player 2"
	p2NameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	p2NameLabel.TextSize = 24
	p2NameLabel.Font = Enum.Font.GothamBold
	p2NameLabel.Parent = player2Panel
	
	local p2MoneyLabel = Instance.new("TextLabel")
	p2MoneyLabel.Name = "MoneyLabel"
	p2MoneyLabel.Size = UDim2.new(1, 0, 0.1, 0)
	p2MoneyLabel.Position = UDim2.new(0, 0, 0.15, 0)
	p2MoneyLabel.BackgroundTransparency = 1
	p2MoneyLabel.Text = "Money: $0"
	p2MoneyLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
	p2MoneyLabel.TextSize = 20
	p2MoneyLabel.Font = Enum.Font.Gotham
	p2MoneyLabel.Parent = player2Panel
	
	-- Payout label for Player 2 (shows money won from last spin)
	local p2PayoutLabel = Instance.new("TextLabel")
	p2PayoutLabel.Name = "PayoutLabel"
	p2PayoutLabel.Size = UDim2.new(1, 0, 0.08, 0)
	p2PayoutLabel.Position = UDim2.new(0, 0, 0.25, 0)
	p2PayoutLabel.BackgroundTransparency = 1
	p2PayoutLabel.Text = ""
	p2PayoutLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
	p2PayoutLabel.TextSize = 16
	p2PayoutLabel.Font = Enum.Font.GothamBold
	p2PayoutLabel.Visible = false
	p2PayoutLabel.Parent = player2Panel
	
	local p2SpinsLabel = Instance.new("TextLabel")
	p2SpinsLabel.Name = "SpinsRemainingLabel"
	p2SpinsLabel.Size = UDim2.new(1, 0, 0.1, 0)
	p2SpinsLabel.Position = UDim2.new(0, 0, 0.33, 0)
	p2SpinsLabel.BackgroundTransparency = 1
	p2SpinsLabel.Text = "Spins: --"
	p2SpinsLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	p2SpinsLabel.TextSize = 18
	p2SpinsLabel.Font = Enum.Font.Gotham
	p2SpinsLabel.Parent = player2Panel
	
	local p2SlotDisplay = Instance.new("Frame")
	p2SlotDisplay.Name = "SlotMachineDisplay"
	p2SlotDisplay.Size = UDim2.new(0.9, 0, 0.4, 0)
	p2SlotDisplay.Position = UDim2.new(0.05, 0, 0.45, 0)
	p2SlotDisplay.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	p2SlotDisplay.BorderSizePixel = 2
	p2SlotDisplay.BorderColor3 = Color3.fromRGB(255, 255, 255)
	p2SlotDisplay.Parent = player2Panel
	
	local p2Reels = {}
	for i = 1, 3 do
		local reel = Instance.new("TextLabel")
		reel.Name = "Reel" .. i
		reel.Size = UDim2.new(0.3, 0, 1, 0)
		reel.Position = UDim2.new((i - 1) * 0.33, 0, 0, 0)
		reel.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
		reel.BorderSizePixel = 1
		reel.BorderColor3 = Color3.fromRGB(255, 255, 255)
		reel.Text = "?"
		reel.TextColor3 = Color3.fromRGB(255, 255, 255)
		reel.TextSize = 48
		reel.Font = Enum.Font.GothamBold
		reel.TextScaled = true -- Allow emojis to scale properly
		reel.Parent = p2SlotDisplay
		table.insert(p2Reels, reel)
	end
	
	local p2SpinButton = Instance.new("TextButton")
	p2SpinButton.Name = "SpinButton"
	p2SpinButton.Size = UDim2.new(0.5, 0, 0.15, 0)
	p2SpinButton.Position = UDim2.new(0.25, 0, 0.9, 0)
	p2SpinButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
	p2SpinButton.Text = "SPIN"
	p2SpinButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	p2SpinButton.TextSize = 24
	p2SpinButton.Font = Enum.Font.GothamBold
	p2SpinButton.Parent = player2Panel
	
	-- Winner Frame (shown after game ends) - parent to mainFrame so it's always on top
	local winnerFrame = Instance.new("Frame")
	winnerFrame.Name = "WinnerFrame"
	winnerFrame.Size = UDim2.new(0.5, 0, 0.4, 0)
	winnerFrame.Position = UDim2.new(0.25, 0, 0.3, 0)
	winnerFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	winnerFrame.BorderSizePixel = 3
	winnerFrame.BorderColor3 = Color3.fromRGB(255, 215, 0)
	winnerFrame.Visible = false
	winnerFrame.ZIndex = 20
	winnerFrame.Parent = mainFrame
	
	local winnerTitle = Instance.new("TextLabel")
	winnerTitle.Name = "WinnerTitle"
	winnerTitle.Size = UDim2.new(1, 0, 0.3, 0)
	winnerTitle.Position = UDim2.new(0, 0, 0.1, 0)
	winnerTitle.BackgroundTransparency = 1
	winnerTitle.Text = "GAME OVER"
	winnerTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	winnerTitle.TextSize = 32
	winnerTitle.Font = Enum.Font.GothamBold
	winnerTitle.ZIndex = 21
	winnerTitle.Parent = winnerFrame
	
	local winnerLabel = Instance.new("TextLabel")
	winnerLabel.Name = "WinnerLabel"
	winnerLabel.Size = UDim2.new(1, 0, 0.2, 0)
	winnerLabel.Position = UDim2.new(0, 0, 0.35, 0)
	winnerLabel.BackgroundTransparency = 1
	winnerLabel.Text = "Winner: Player Name"
	winnerLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
	winnerLabel.TextSize = 28
	winnerLabel.Font = Enum.Font.GothamBold
	winnerLabel.ZIndex = 21
	winnerLabel.Parent = winnerFrame
	
	-- Opponent vote status label
	local opponentVoteLabel = Instance.new("TextLabel")
	opponentVoteLabel.Name = "OpponentVoteLabel"
	opponentVoteLabel.Size = UDim2.new(1, 0, 0.15, 0)
	opponentVoteLabel.Position = UDim2.new(0, 0, 0.55, 0)
	opponentVoteLabel.BackgroundTransparency = 1
	opponentVoteLabel.Text = ""
	opponentVoteLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
	opponentVoteLabel.TextSize = 18
	opponentVoteLabel.Font = Enum.Font.Gotham
	opponentVoteLabel.ZIndex = 21
	opponentVoteLabel.Parent = winnerFrame
	
	local playAgainButton = Instance.new("TextButton")
	playAgainButton.Name = "PlayAgainButton"
	playAgainButton.Size = UDim2.new(0.4, 0, 0.2, 0)
	playAgainButton.Position = UDim2.new(0.05, 0, 0.7, 0)
	playAgainButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
	playAgainButton.Text = "Play Again"
	playAgainButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	playAgainButton.TextSize = 20
	playAgainButton.Font = Enum.Font.GothamBold
	playAgainButton.ZIndex = 25 -- Higher ZIndex to ensure it's on top
	playAgainButton.Active = true
	playAgainButton.Visible = true
	playAgainButton.Selectable = true -- Make sure it can be selected/clicked
	playAgainButton.Parent = winnerFrame
	
	local leaveButton = Instance.new("TextButton")
	leaveButton.Name = "LeaveButton"
	leaveButton.Size = UDim2.new(0.4, 0, 0.2, 0)
	leaveButton.Position = UDim2.new(0.55, 0, 0.7, 0)
	leaveButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
	leaveButton.Text = "Leave"
	leaveButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	leaveButton.TextSize = 20
	leaveButton.Font = Enum.Font.GothamBold
	leaveButton.ZIndex = 21
	leaveButton.Active = true
	leaveButton.Parent = winnerFrame
	
	return {
		screenGui = screenGui,
		mainFrame = mainFrame,
		modeSelectionFrame = modeSelectionFrame,
		modeCloseButton = modeCloseButton,
		gameFrame = gameFrame,
		statusLabel = statusLabel,
		closeButton = closeButton,
		player1Panel = player1Panel,
		player2Panel = player2Panel,
		p1Reels = p1Reels,
		p2Reels = p2Reels,
		p1PayoutLabel = p1PayoutLabel,
		p2PayoutLabel = p2PayoutLabel,
		fixedSpinsButton = fixedSpinsButton,
		timeBasedButton = timeBasedButton,
		p1SpinButton = p1SpinButton,
		p2SpinButton = p2SpinButton,
		winnerFrame = winnerFrame,
		winnerLabel = winnerLabel,
		opponentVoteLabel = opponentVoteLabel,
		playAgainButton = playAgainButton,
		leaveButton = leaveButton,
	}
end

local ui = createUI()

-- Emoji mapping for symbols
local SYMBOL_EMOJIS = {
	Cherry = "🍒",
	Lemon = "🍋",
	Orange = "🍊",
	Bell = "🔔",
	Bar = "💎",
	Seven = "7️⃣",
}

-- Track spinning state per player
local p1Spinning = false
local p2Spinning = false

-- Animation function for slot spin
local function animateSpin(reels, symbols, duration, isPlayer1, payoutAmount, newMoneyAmount)
	-- Random emojis for animation
	local animEmojis = {"🍒", "🍋", "🍊", "🔔", "💎", "7️⃣"}
	
	-- Set spinning state for the correct player
	if isPlayer1 then
		p1Spinning = true
		-- Hide payout label during spin
		ui.p1PayoutLabel.Visible = false
		-- Disable only player 1's button
		if ui.p1SpinButton.Visible then
			ui.p1SpinButton.Active = false
			ui.p1SpinButton.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
			ui.p1SpinButton.Text = "SPINNING..."
		end
	else
		p2Spinning = true
		-- Hide payout label during spin
		ui.p2PayoutLabel.Visible = false
		-- Disable only player 2's button
		if ui.p2SpinButton.Visible then
			ui.p2SpinButton.Active = false
			ui.p2SpinButton.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
			ui.p2SpinButton.Text = "SPINNING..."
		end
	end
	
	local finishedReels = 0
	
	-- Animate each reel
	for i, reel in ipairs(reels) do
		local startTime = tick()
		local endTime = startTime + duration
		
		-- Spin animation
		task.spawn(function()
			while tick() < endTime do
				local randomEmoji = animEmojis[math.random(1, #animEmojis)]
				reel.Text = randomEmoji
				task.wait(0.05)
			end
			
			-- Set final symbol emoji
			if symbols[i] then
				local symbolName = symbols[i]
				local emoji = SYMBOL_EMOJIS[symbolName] or "?"
				reel.Text = emoji
			end
			
			finishedReels = finishedReels + 1
			
			-- After all reels finish, update money and show payout
			if finishedReels == #reels then
				task.wait(0.1) -- Small delay after last reel
				
				-- Update money and show payout
				if isPlayer1 then
					-- Update money label
					ui.player1Panel:FindFirstChild("MoneyLabel").Text = "Money: $" .. newMoneyAmount
					
					-- Show payout label
					if payoutAmount and payoutAmount > 0 then
						ui.p1PayoutLabel.Text = "+$" .. payoutAmount
						ui.p1PayoutLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
						ui.p1PayoutLabel.Visible = true
						-- Hide payout after 3 seconds
						task.spawn(function()
							task.wait(3)
							ui.p1PayoutLabel.Visible = false
						end)
					else
						ui.p1PayoutLabel.Visible = false
					end
					
					p1Spinning = false
					if ui.p1SpinButton.Visible then
						ui.p1SpinButton.Active = true
						ui.p1SpinButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
						ui.p1SpinButton.Text = "SPIN"
					end
				else
					-- Update money label
					ui.player2Panel:FindFirstChild("MoneyLabel").Text = "Money: $" .. newMoneyAmount
					
					-- Show payout label
					if payoutAmount and payoutAmount > 0 then
						ui.p2PayoutLabel.Text = "+$" .. payoutAmount
						ui.p2PayoutLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
						ui.p2PayoutLabel.Visible = true
						-- Hide payout after 3 seconds
						task.spawn(function()
							task.wait(3)
							ui.p2PayoutLabel.Visible = false
						end)
					else
						ui.p2PayoutLabel.Visible = false
					end
					
					p2Spinning = false
					if ui.p2SpinButton.Visible then
						ui.p2SpinButton.Active = true
						ui.p2SpinButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
						ui.p2SpinButton.Text = "SPIN"
					end
				end
			end
		end)
	end
end

-- Update UI with game state
local function updateUI(sessionData)
	-- Store current session data
	currentSession = sessionData
	
	-- Store local start time for timer when game becomes Active
	if sessionData.state == "Active" and sessionData.timeLimit and sessionData.elapsedTime then
		if not currentSession.localStartTime then
			-- Calculate local start time based on server's elapsed time
			currentSession.localStartTime = tick() - sessionData.elapsedTime
			print("Timer: Set local start time in updateUI, elapsed from server:", sessionData.elapsedTime, "timeLimit:", sessionData.timeLimit)
		end
	elseif sessionData.state ~= "Active" then
		-- Reset local start time when game is not active
		currentSession.localStartTime = nil
	end
	
	-- Determine if local player is in this session
	local isPlayerInSession = false
	if sessionData.player1 and sessionData.player1.playerUserId == player.UserId then
		isPlayerInSession = true
		hasLeftDuel = false -- Reset flag when receiving valid session data
	elseif sessionData.player2 and sessionData.player2.playerUserId == player.UserId then
		isPlayerInSession = true
		hasLeftDuel = false -- Reset flag when receiving valid session data
	end
	
	-- If player has explicitly left, don't process updates unless it's a new session
	if hasLeftDuel and not isPlayerInSession then
		return
	end
	
	-- Reset flag if we're receiving valid session data
	if isPlayerInSession then
		hasLeftDuel = false
	end
	
	if not isPlayerInSession then
		return
	end
	
	print("updateUI called with state:", sessionData.state)
	
	-- Reset spinning states if game state changed
	if sessionData.state ~= "Active" then
		p1Spinning = false
		p2Spinning = false
	end
	
	-- SIMPLE STATE-BASED UI RENDERING
	if sessionData.state == "Waiting" then
		print("STATE: Waiting - Hiding UI, waiting for players")
		ui.mainFrame.Visible = false
		ui.modeSelectionFrame.Visible = false
		ui.gameFrame.Visible = false
		ui.winnerFrame.Visible = false
	elseif sessionData.state == "ModeSelection" then
		print("STATE: ModeSelection - Showing mode selection UI")
		ui.mainFrame.Visible = true
		ui.modeSelectionFrame.Visible = true
		ui.gameFrame.Visible = false
		ui.winnerFrame.Visible = false
		
		-- Show voting status
		local p1Vote = sessionData.modeVotes and sessionData.modeVotes.player1Vote
		local p2Vote = sessionData.modeVotes and sessionData.modeVotes.player2Vote
		local localUserId = player.UserId
		local p1UserId = sessionData.player1.playerUserId
		local p2UserId = sessionData.player2.playerUserId
		
		local isPlayer1 = (localUserId == p1UserId)
		local isPlayer2 = (localUserId == p2UserId)
		local localVote = nil
		local opponentVote = nil
		local opponentName = ""
		
		if isPlayer1 then
			localVote = p1Vote
			opponentVote = p2Vote
			opponentName = sessionData.player2.player.Name
		elseif isPlayer2 then
			localVote = p2Vote
			opponentVote = p1Vote
			opponentName = sessionData.player1.player.Name
		end
		
		-- Update button text to show voting status
		local function getModeDisplayName(gameMode)
			if gameMode == "FixedSpins" then
				return "Fixed Spins"
			elseif gameMode == "TimeBased" then
				return "Time Based"
			end
			return ""
		end
		
		-- Update Fixed Spins button
		if localVote and localVote.gameMode == "FixedSpins" then
			ui.fixedSpinsButton.Text = "Fixed Spins (10 spins) - YOU VOTED"
			ui.fixedSpinsButton.BackgroundColor3 = Color3.fromRGB(100, 150, 100)
		elseif opponentVote and opponentVote.gameMode == "FixedSpins" then
			ui.fixedSpinsButton.Text = "Fixed Spins (10 spins) - " .. opponentName .. " VOTED"
			ui.fixedSpinsButton.BackgroundColor3 = Color3.fromRGB(150, 150, 100)
		else
			ui.fixedSpinsButton.Text = "Fixed Spins (10 spins)"
			ui.fixedSpinsButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
		end
		
		-- Update Time Based button
		if localVote and localVote.gameMode == "TimeBased" then
			ui.timeBasedButton.Text = "Time Based (25 seconds) - YOU VOTED"
			ui.timeBasedButton.BackgroundColor3 = Color3.fromRGB(100, 150, 100)
		elseif opponentVote and opponentVote.gameMode == "TimeBased" then
			ui.timeBasedButton.Text = "Time Based (25 seconds) - " .. opponentName .. " VOTED"
			ui.timeBasedButton.BackgroundColor3 = Color3.fromRGB(150, 150, 100)
		else
			ui.timeBasedButton.Text = "Time Based (25 seconds)"
			ui.timeBasedButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
		end
		
		-- Show waiting message if other player hasn't voted
		if p1Vote and p2Vote then
			-- Both voted, game should start soon
			ui.statusLabel.Text = "Both players voted! Starting game..."
			ui.statusLabel.Visible = true
		elseif localVote then
			ui.statusLabel.Text = "Waiting for " .. opponentName .. " to vote..."
			ui.statusLabel.Visible = true
		elseif opponentVote then
			ui.statusLabel.Text = opponentName .. " voted for " .. getModeDisplayName(opponentVote.gameMode) .. ". Choose your mode!"
			ui.statusLabel.Visible = true
		else
			ui.statusLabel.Text = "Choose a game mode!"
			ui.statusLabel.Visible = true
		end
	elseif sessionData.state == "Active" then
		print("STATE: Active - Showing game UI")
		ui.mainFrame.Visible = true
		ui.modeSelectionFrame.Visible = false
		ui.gameFrame.Visible = true
		ui.winnerFrame.Visible = false
		
		-- Update player 1 info
		local p1Data = sessionData.player1
		ui.player1Panel:FindFirstChild("PlayerNameLabel").Text = p1Data.player.Name
		
		-- Only update money if not currently spinning (to avoid updating during animation)
		if not p1Spinning then
			ui.player1Panel:FindFirstChild("MoneyLabel").Text = "Money: $" .. p1Data.money
		end
		
		if p1Data.spinsRemaining ~= nil then
			ui.player1Panel:FindFirstChild("SpinsRemainingLabel").Text = "Spins: " .. p1Data.spinsRemaining
		elseif sessionData.timeLimit then
			local remaining = sessionData.timeLimit - (sessionData.elapsedTime or 0)
			remaining = math.max(0, math.floor(remaining))
			ui.player1Panel:FindFirstChild("SpinsRemainingLabel").Text = "Time: " .. remaining .. "s"
		end
		
		-- Update player 2 info
		local p2Data = sessionData.player2
		ui.player2Panel:FindFirstChild("PlayerNameLabel").Text = p2Data.player.Name
		
		-- Only update money if not currently spinning (to avoid updating during animation)
		if not p2Spinning then
			ui.player2Panel:FindFirstChild("MoneyLabel").Text = "Money: $" .. p2Data.money
		end
		
		if p2Data.spinsRemaining ~= nil then
			ui.player2Panel:FindFirstChild("SpinsRemainingLabel").Text = "Spins: " .. p2Data.spinsRemaining
		elseif sessionData.timeLimit then
			local remaining = sessionData.timeLimit - (sessionData.elapsedTime or 0)
			remaining = math.max(0, math.floor(remaining))
			ui.player2Panel:FindFirstChild("SpinsRemainingLabel").Text = "Time: " .. remaining .. "s"
		end
		
	elseif sessionData.state == "Finished" then
		print("STATE: Finished - Showing winner frame")
		-- SIMPLE: Game finished - show winner and voting UI
		ui.mainFrame.Visible = true
		ui.modeSelectionFrame.Visible = false
		ui.gameFrame.Visible = false
		ui.winnerFrame.Visible = true
		
		-- Get player data
		local p1Data = sessionData.player1
		local p2Data = sessionData.player2
		
		-- Determine winner
		local winner = nil
		if p1Data.money > p2Data.money then
			winner = p1Data.player
		elseif p2Data.money > p1Data.money then
			winner = p2Data.player
		end
		
		-- Display winner
		if winner then
			local winnerUserId = sessionData.player1.playerUserId == winner.UserId and sessionData.player1.playerUserId or sessionData.player2.playerUserId
			local isLocalWinner = (winnerUserId == player.UserId) or (winner == player)
			
			if isLocalWinner then
				ui.winnerLabel.Text = "YOU WIN!"
				ui.winnerLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
			else
				ui.winnerLabel.Text = winner.Name .. " WINS!"
				ui.winnerLabel.TextColor3 = Color3.fromRGB(255, 0, 0)
			end
		else
			ui.winnerLabel.Text = "TIE!"
			ui.winnerLabel.TextColor3 = Color3.fromRGB(255, 255, 0)
		end
		
		-- Update play again button text based on voting status
		local p1Vote = sessionData.playAgainVotes and sessionData.playAgainVotes.player1Vote
		local p2Vote = sessionData.playAgainVotes and sessionData.playAgainVotes.player2Vote
		local localUserId = player.UserId
		local p1UserId = sessionData.player1.playerUserId
		local p2UserId = sessionData.player2.playerUserId
		
		local isPlayer1 = (localUserId == p1UserId)
		local isPlayer2 = (localUserId == p2UserId)
		local localVote = nil
		local opponentVote = nil
		local opponentName = ""
		
		if isPlayer1 then
			localVote = p1Vote
			opponentVote = p2Vote
			opponentName = sessionData.player2.player.Name
		elseif isPlayer2 then
			localVote = p2Vote
			opponentVote = p1Vote
			opponentName = sessionData.player1.player.Name
		end
		
		local hasLocalVoted = localVote == true
		local hasOpponentVoted = opponentVote == true
		
		-- Update play again button
		if hasLocalVoted then
			ui.playAgainButton.Text = "Play Again (YOU VOTED)"
			ui.playAgainButton.BackgroundColor3 = Color3.fromRGB(100, 150, 100)
		else
			ui.playAgainButton.Text = "Play Again"
			ui.playAgainButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
		end
		
		-- Update opponent vote status label
		if hasOpponentVoted then
			ui.opponentVoteLabel.Text = opponentName .. " wants to play again!"
			ui.opponentVoteLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
			ui.opponentVoteLabel.Visible = true
		else
			ui.opponentVoteLabel.Text = "Waiting for " .. opponentName .. " to vote..."
			ui.opponentVoteLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
			ui.opponentVoteLabel.Visible = true
		end
		
		-- Ensure buttons are active and visible - FORCE them to be clickable
		ui.playAgainButton.Active = true
		ui.playAgainButton.Visible = true
		ui.playAgainButton.Selectable = true
		ui.playAgainButton.ZIndex = 25 -- Ensure it's on top
		ui.leaveButton.Active = true
		ui.leaveButton.Visible = true
		ui.leaveButton.Selectable = true
		ui.leaveButton.ZIndex = 25
		
		if p1Vote and p2Vote then
			-- Both voted, game should restart soon
			ui.statusLabel.Text = "Both players voted! Restarting game..."
			ui.opponentVoteLabel.Text = opponentName .. " wants to play again!"
			ui.opponentVoteLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
		elseif hasLocalVoted then
			ui.statusLabel.Text = "Waiting for " .. opponentName .. " to vote..."
		else
			ui.statusLabel.Text = "Game Finished!"
		end
		ui.statusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
	
	-- Handle spin result animation - show for BOTH players (only during Active state)
	if sessionData.state == "Active" and sessionData.spinResult and sessionData.spinningPlayer then
		-- Determine which player spun by comparing UserId
		local spinningPlayerUserId = sessionData.spinningPlayerUserId or (sessionData.spinningPlayer and sessionData.spinningPlayer.UserId)
		local p1Data = sessionData.player1
		local p2Data = sessionData.player2
		local p1UserId = p1Data.playerUserId or (p1Data.player and p1Data.player.UserId)
		local p2UserId = p2Data.playerUserId or (p2Data.player and p2Data.player.UserId)
		
		local reels = nil
		local isPlayer1Spin = false
		local payoutAmount = sessionData.spinResult and sessionData.spinResult.totalPayout or 0
		local newMoneyAmount = 0
		
		if spinningPlayerUserId == p1UserId then
			reels = ui.p1Reels
			isPlayer1Spin = true
			-- Store money before spin for this player
			p1MoneyBeforeSpin = p1Data.money - payoutAmount
			newMoneyAmount = p1Data.money
		elseif spinningPlayerUserId == p2UserId then
			reels = ui.p2Reels
			isPlayer1Spin = false
			-- Store money before spin for this player
			p2MoneyBeforeSpin = p2Data.money - payoutAmount
			newMoneyAmount = p2Data.money
		end
		
		if reels then
			local symbolNames = {}
			for _, symbol in ipairs(sessionData.spinResult.symbols) do
				table.insert(symbolNames, symbol.name)
			end
			-- Pass payout amount and new money amount to animation function
			animateSpin(reels, symbolNames, 1.0, isPlayer1Spin, payoutAmount, newMoneyAmount)
		end
	end
	
	-- Update spin button visibility (only during Active state)
	if sessionData.state == "Active" then
		local p1Data = sessionData.player1
		local p2Data = sessionData.player2
		local isPlayer1 = (p1Data.playerUserId == player.UserId) or (p1Data.player == player)
		local isPlayer2 = (p2Data.playerUserId == player.UserId) or (p2Data.player == player)
		
		-- Player 1 button - only show if local player is player 1
		if isPlayer1 then
			ui.p1SpinButton.Visible = true
			local p1CanSpin = true
			if p1Data.spinsRemaining and p1Data.spinsRemaining <= 0 then
				p1CanSpin = false
			elseif sessionData.timeLimit and sessionData.elapsedTime and sessionData.elapsedTime >= sessionData.timeLimit then
				p1CanSpin = false
			end
			
			if p1Spinning then
				ui.p1SpinButton.Text = "SPINNING..."
				ui.p1SpinButton.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
				ui.p1SpinButton.Active = false
			elseif not p1CanSpin then
				ui.p1SpinButton.Text = "NO SPINS LEFT"
				ui.p1SpinButton.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
				ui.p1SpinButton.Active = false
			else
				ui.p1SpinButton.Text = "SPIN"
				ui.p1SpinButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
				ui.p1SpinButton.Active = true
			end
		else
			ui.p1SpinButton.Visible = false
		end
		
		-- Player 2 button - only show if local player is player 2
		if isPlayer2 then
			ui.p2SpinButton.Visible = true
			local p2CanSpin = true
			if p2Data.spinsRemaining and p2Data.spinsRemaining <= 0 then
				p2CanSpin = false
			elseif sessionData.timeLimit and sessionData.elapsedTime and sessionData.elapsedTime >= sessionData.timeLimit then
				p2CanSpin = false
			end
			
			if p2Spinning then
				ui.p2SpinButton.Text = "SPINNING..."
				ui.p2SpinButton.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
				ui.p2SpinButton.Active = false
			elseif not p2CanSpin then
				ui.p2SpinButton.Text = "NO SPINS LEFT"
				ui.p2SpinButton.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
				ui.p2SpinButton.Active = false
			else
				ui.p2SpinButton.Text = "SPIN"
				ui.p2SpinButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
				ui.p2SpinButton.Active = true
			end
		else
			ui.p2SpinButton.Visible = false
		end
	else
		ui.p1SpinButton.Visible = false
		ui.p2SpinButton.Visible = false
	end
end

-- Button connections
ui.fixedSpinsButton.MouseButton1Click:Connect(function()
	-- Only select mode if close button wasn't just clicked
	if ui.modeSelectionFrame.Visible then
		RemoteEvents.SelectGameMode:FireServer("FixedSpins", 10)
	end
end)

ui.timeBasedButton.MouseButton1Click:Connect(function()
	-- Only select mode if close button wasn't just clicked
	if ui.modeSelectionFrame.Visible then
		RemoteEvents.SelectGameMode:FireServer("TimeBased", 25)
	end
end)

ui.p1SpinButton.MouseButton1Click:Connect(function()
	if not p1Spinning and ui.p1SpinButton.Active and ui.p1SpinButton.Visible then
		RemoteEvents.RequestSpin:FireServer()
	end
end)

ui.p2SpinButton.MouseButton1Click:Connect(function()
	if not p2Spinning and ui.p2SpinButton.Active and ui.p2SpinButton.Visible then
		RemoteEvents.RequestSpin:FireServer()
	end
end)

-- Function to leave duel and reset everything
local function leaveDuel()
	print("leaveDuel called - closing UI and leaving")
	-- Set flag FIRST to prevent any state updates from showing UI
	hasLeftDuel = true
	
	-- Hide UI immediately - do this before anything else
	ui.mainFrame.Visible = false
	ui.modeSelectionFrame.Visible = false
	ui.gameFrame.Visible = false
	ui.winnerFrame.Visible = false
	ui.opponentVoteLabel.Visible = false
	currentSession = nil
	p1Spinning = false
	p2Spinning = false
	
	-- Reset camera
	local camera = Workspace.CurrentCamera
	if camera then
		local character = player.Character
		if character then
			local humanoid = character:FindFirstChild("Humanoid")
			if humanoid then
				camera.CameraSubject = humanoid
			end
		end
	end
	
	-- Notify server that player wants to leave
	RemoteEvents.LeaveDuel:FireServer()
	
	-- Double-check UI is hidden after a short delay
	task.wait(0.1)
	ui.mainFrame.Visible = false
	ui.modeSelectionFrame.Visible = false
	ui.gameFrame.Visible = false
	ui.winnerFrame.Visible = false
	ui.opponentVoteLabel.Visible = false
end

-- Winner frame buttons
-- Play Again button - ALWAYS fire when clicked, no conditions
ui.playAgainButton.MouseButton1Click:Connect(function()
	print("=== Play Again button clicked ===")
	print("Button Active:", ui.playAgainButton.Active)
	print("Button Visible:", ui.playAgainButton.Visible)
	print("Winner Frame Visible:", ui.winnerFrame.Visible)
	print("Current Session State:", currentSession and currentSession.state or "nil")
	-- ALWAYS fire the event - remove all conditions
	print("Firing PlayAgain RemoteEvent NOW")
	RemoteEvents.PlayAgain:FireServer()
	print("PlayAgain RemoteEvent fired")
end)

-- Also connect Activated event as backup
ui.playAgainButton.Activated:Connect(function()
	print("=== Play Again button ACTIVATED ===")
	print("Firing PlayAgain RemoteEvent via Activated event")
	RemoteEvents.PlayAgain:FireServer()
end)

ui.leaveButton.MouseButton1Click:Connect(function()
	print("Leave button clicked from winner frame")
	print("Button Active:", ui.leaveButton.Active, "Visible:", ui.leaveButton.Visible, "Winner Frame Visible:", ui.winnerFrame.Visible)
	-- Always call leaveDuel if the button is clicked, regardless of visibility checks
	-- This ensures it works even if there are UI state issues
	print("Calling leaveDuel() immediately")
	leaveDuel()
end)

-- Close button - leave the duel (during game)
ui.closeButton.MouseButton1Click:Connect(function()
	leaveDuel()
end)

-- Close button - leave the duel (during mode selection)
ui.modeCloseButton.MouseButton1Click:Connect(function()
	print("Mode selection close button clicked")
	-- Stop any event propagation
	-- Leave the duel immediately
	leaveDuel()
end)

-- Also handle Activated event to catch all input methods
ui.modeCloseButton.Activated:Connect(function()
	print("Mode selection close button activated")
	leaveDuel()
end)

-- Setup ProximityPrompt handler
local function setupTableInteraction()
	local duelTable = Workspace:WaitForChild("DuelTable", 10)
	if duelTable then
		local prompt = duelTable:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Triggered:Connect(function()
				isAtTable = true
				-- UI will show when duel starts
			end)
		end
	end
end

-- Track current session
local currentSession = nil
local hasLeftDuel = false -- Flag to prevent processing updates after leaving

-- Listen for duel state updates
RemoteEvents.DuelStateUpdate.OnClientEvent:Connect(function(sessionData)
	-- Don't process updates if player has left
	if hasLeftDuel then
		print("UI: Ignoring state update - player has left the duel")
		return
	end
	print("UI: Received DuelStateUpdate - State:", sessionData.state)
	print("UI: Player1:", sessionData.player1 and sessionData.player1.player and sessionData.player1.player.Name or "nil")
	print("UI: Player2:", sessionData.player2 and sessionData.player2.player and sessionData.player2.player.Name or "nil")
	print("UI: Local player:", player.Name)
	print("UI: IsSinglePlayer:", sessionData.isSinglePlayer)
	
	-- Only show UI if player is part of this session
	local isPlayerInSession = false
	
	-- Check if player is in the session (handle both single and multi-player)
	-- Use UserId comparison as Player objects might not serialize correctly
	local localUserId = player.UserId
	
	if sessionData.player1 then
		local p1UserId = sessionData.player1.playerUserId or (sessionData.player1.player and sessionData.player1.player.UserId)
		if p1UserId == localUserId then
			isPlayerInSession = true
			print("UI: Match found - Player1 UserId matches local player")
		end
	end
	
	if sessionData.player2 then
		local p2UserId = sessionData.player2.playerUserId or (sessionData.player2.player and sessionData.player2.player.UserId)
		if p2UserId == localUserId then
			isPlayerInSession = true
			print("UI: Match found - Player2 UserId matches local player")
		end
	end
	
	-- In single-player mode, always show UI if UserId matches
	if sessionData.isSinglePlayer then
		if sessionData.player1 then
			local p1UserId = sessionData.player1.playerUserId or (sessionData.player1.player and sessionData.player1.player.UserId)
			if p1UserId == localUserId then
				isPlayerInSession = true
				print("UI: Single-player mode - showing UI (UserId match)")
			end
		end
	end
	
	if isPlayerInSession then
		currentSession = sessionData
		hasLeftDuel = false -- Reset flag when joining a session
		-- Store local start time for timer when game becomes Active
		if sessionData.state == "Active" and sessionData.timeLimit and sessionData.elapsedTime then
			-- Calculate local start time based on server's elapsed time
			if not currentSession.localStartTime then
				currentSession.localStartTime = tick() - sessionData.elapsedTime
				print("Timer: Set local start time in DuelStateUpdate, elapsed from server:", sessionData.elapsedTime, "timeLimit:", sessionData.timeLimit)
			end
		elseif sessionData.state ~= "Active" then
			-- Reset local start time when game is not active
			currentSession.localStartTime = nil
		end
		print("UI: Showing duel UI, state:", sessionData.state)
		updateUI(sessionData)
	else
		-- Hide UI if not in session
		print("UI: Hiding - player not in session")
		print("UI: Player1 UserId:", sessionData.player1 and sessionData.player1.player and sessionData.player1.player.UserId or "nil")
		print("UI: Player2 UserId:", sessionData.player2 and sessionData.player2.player and sessionData.player2.player.UserId or "nil")
		print("UI: Local UserId:", player.UserId)
		ui.mainFrame.Visible = false
		currentSession = nil
	end
end)

-- Listen for duel start
RemoteEvents.StartDuel.OnClientEvent:Connect(function(otherPlayer)
	print("StartDuel received - resetting leave flag")
	isAtTable = true
	hasLeftDuel = false -- Reset flag when starting a new duel
	-- UI will be shown when state update comes
end)

-- Listen for when other player leaves
RemoteEvents.PlayerLeftDuel.OnClientEvent:Connect(function()
	print("Other player left the duel")
	-- If we were in an active game, show winner first, then close after delay
	if currentSession and currentSession.state == "Active" then
		-- Show winner frame briefly
		ui.mainFrame.Visible = true
		ui.winnerFrame.Visible = true
		ui.gameFrame.Visible = false
		ui.modeSelectionFrame.Visible = false
		ui.winnerLabel.Text = "YOU WIN!"
		ui.winnerLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
		ui.statusLabel.Text = "Opponent left the game"
		ui.statusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		-- Hide buttons since opponent left
		ui.playAgainButton.Visible = false
		ui.leaveButton.Visible = false
		ui.opponentVoteLabel.Visible = false
		
		-- Wait a moment to show winner, then close UI
		task.spawn(function()
			task.wait(3)
			-- Hide all UI and reset camera
			ui.mainFrame.Visible = false
			ui.winnerFrame.Visible = false
			ui.gameFrame.Visible = false
			ui.modeSelectionFrame.Visible = false
			ui.opponentVoteLabel.Visible = false
			currentSession = nil
			p1Spinning = false
			p2Spinning = false
			hasLeftDuel = false -- Reset flag so player can rejoin
			
			-- Reset camera
			local camera = Workspace.CurrentCamera
			if camera then
				local character = player.Character
				if character then
					local humanoid = character:FindFirstChild("Humanoid")
					if humanoid then
						camera.CameraSubject = humanoid
					end
				end
			end
			print("UI closed - waiting for new opponent")
		end)
	else
		-- Hide all UI immediately if not in active game
		ui.mainFrame.Visible = false
		ui.winnerFrame.Visible = false
		ui.gameFrame.Visible = false
		ui.modeSelectionFrame.Visible = false
		ui.opponentVoteLabel.Visible = false
		currentSession = nil
		p1Spinning = false
		p2Spinning = false
		hasLeftDuel = false -- Reset flag so player can rejoin
		
		-- Reset camera
		local camera = Workspace.CurrentCamera
		if camera then
			local character = player.Character
			if character then
				local humanoid = character:FindFirstChild("Humanoid")
				if humanoid then
					camera.CameraSubject = humanoid
				end
			end
		end
		print("UI closed - waiting for new opponent")
	end
end)

-- Initialize table interaction
setupTableInteraction()

-- Update timer display continuously for time-based mode
RunService.Heartbeat:Connect(function()
	if currentSession and currentSession.state == "Active" and currentSession.timeLimit then
		local remaining = 0
		
		if currentSession.localStartTime then
			-- Calculate elapsed time from local start time
			local elapsed = tick() - currentSession.localStartTime
			remaining = math.max(0, math.floor(currentSession.timeLimit - elapsed))
		elseif currentSession.elapsedTime then
			-- Fallback: use elapsed time from server
			remaining = math.max(0, math.floor(currentSession.timeLimit - currentSession.elapsedTime))
		end
		
		if ui.player1Panel and ui.player1Panel:FindFirstChild("SpinsRemainingLabel") then
			ui.player1Panel:FindFirstChild("SpinsRemainingLabel").Text = "Time: " .. remaining .. "s"
		end
		if ui.player2Panel and ui.player2Panel:FindFirstChild("SpinsRemainingLabel") then
			ui.player2Panel:FindFirstChild("SpinsRemainingLabel").Text = "Time: " .. remaining .. "s"
		end
	end
end)

