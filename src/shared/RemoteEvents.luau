--[[
	RemoteEvent definitions for client-server communication
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Create RemoteEvents folder if it doesn't exist
local remoteEventsFolder = ReplicatedStorage:FindFirstChild("RemoteEvents")
if not remoteEventsFolder then
	remoteEventsFolder = Instance.new("Folder")
	remoteEventsFolder.Name = "RemoteEvents"
	remoteEventsFolder.Parent = ReplicatedStorage
end

-- Create RemoteEvents
local function createRemoteEvent(name: string): RemoteEvent
	local existing = remoteEventsFolder:FindFirstChild(name)
	if existing then
		return existing :: RemoteEvent
	end
	
	local remoteEvent = Instance.new("RemoteEvent")
	remoteEvent.Name = name
	remoteEvent.Parent = remoteEventsFolder
	return remoteEvent
end

local RemoteEvents = {
	RequestSpin = createRemoteEvent("RequestSpin"), -- Parameters: (playerSlot: "player1" | "player2" | nil)
	SelectGameMode = createRemoteEvent("SelectGameMode"),
	DuelStateUpdate = createRemoteEvent("DuelStateUpdate"),
	StartDuel = createRemoteEvent("StartDuel"),
	InteractWithTable = createRemoteEvent("InteractWithTable"),
	LeaveDuel = createRemoteEvent("LeaveDuel"), -- Player wants to leave the duel
	PlayerLeftDuel = createRemoteEvent("PlayerLeftDuel"), -- Notify other player that someone left
	PlayAgain = createRemoteEvent("PlayAgain"), -- Player wants to play again
}

return RemoteEvents

