--[[
	Switches camera to focus on slot machines when both players sit
	Returns camera to normal when duel ends
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RemoteEvents = require(ReplicatedStorage.Shared.RemoteEvents)

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

-- Store original camera state
local originalCameraType = camera.CameraType
local originalCameraSubject = nil
local isInDuel = false

-- Function to focus camera on UI (essentially just lock it)
local function focusOnDuel()
	isInDuel = true
	-- Lock camera to character but keep it in first person or adjust as needed
	-- For UI-focused game, we can keep camera normal or adjust FOV
	camera.CameraType = Enum.CameraType.Custom
	-- Camera will focus on UI, so we don't need to move it
	-- But we can adjust FOV for better UI visibility
	camera.FieldOfView = 70
end

-- Function to return camera to normal
local function returnCameraToNormal()
	if not isInDuel then
		return -- Already reset
	end
	
	isInDuel = false
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70 -- Default FOV
	
	-- Ensure camera follows character
	local character = player.Character
	if character then
		local humanoid = character:FindFirstChild("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
end

-- Listen for duel state updates
RemoteEvents.DuelStateUpdate.OnClientEvent:Connect(function(sessionData)
	if sessionData.state == "ModeSelection" or sessionData.state == "Active" then
		focusOnDuel()
	elseif sessionData.state == "Finished" then
		-- Wait a bit before returning camera
		task.wait(3)
		returnCameraToNormal()
	end
end)

-- Also listen for when duel starts
RemoteEvents.StartDuel.OnClientEvent:Connect(function(otherPlayer)
	focusOnDuel()
end)

-- Note: LeaveDuel is fired FROM client TO server, not the other way around
-- We handle camera reset when UI closes or when other player leaves

