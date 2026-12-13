-- Client copy of the permanent profile snapshot sent by the server (Remotes.ProfileUpdate).
-- Other controllers read ProfileController.Get() and listen to ProfileController.Changed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local profile = {}
local changed = Instance.new("BindableEvent")

local ProfileController = {}
ProfileController.Changed = changed.Event

function ProfileController.Get()
	return profile
end

function ProfileController.Cash()
	return tonumber(player:GetAttribute("Cash")) or tonumber(profile.Cash) or 0
end

function ProfileController.Checkpoint(worldOrder)
	local c = profile.Checkpoints and profile.Checkpoints[tostring(worldOrder)]
	return c
end

function ProfileController:Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild("ProfileUpdate").OnClientEvent:Connect(function(snapshot)
		if type(snapshot) == "table" then
			profile = snapshot
			changed:Fire(profile)
		end
	end)
	remotes:WaitForChild("ProfileRequest"):FireServer()
end

return ProfileController
