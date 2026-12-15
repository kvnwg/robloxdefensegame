-- LobbyController: client side of the premium lobby hub (Luxury pass 2).
-- Waits for workspace.Lobby (it does not exist on run servers), starts the area modules
-- (LobbyDiceShop, LobbyMuseum, LobbyPortals) and runs one proximity check for every walk-up card:
-- the nearest registered spot within its range shows its LobbyCard.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lobby = require(ReplicatedStorage.Shared.Data.Lobby)
local LobbyCard = require(script.Parent.LobbyCard)
local ProfileController = require(script.Parent.ProfileController)

local LobbyController = {}
local spots = {} -- { Key, Position = Vector3 | fn, Range, Card = fn -> spec }

-- Area modules register their walk-up spots here.
function LobbyController.Register(spot)
	table.insert(spots, spot)
end

function LobbyController:Start()
	local player = Players.LocalPlayer
	local lobby = workspace:WaitForChild("Lobby", 60)
	if not lobby then return end
	local alive = true
	lobby.AncestryChanged:Connect(function()
		if not lobby:IsDescendantOf(workspace) then
			alive = false
			LobbyCard.Hide()
		end
	end)
	local ctx = {
		Lobby = lobby,
		Register = LobbyController.Register,
		Alive = function() return alive end,
	}
	for _, name in ipairs({ "LobbyDiceShop", "LobbyMuseum", "LobbyPortals", "LobbyTrain" }) do
		task.spawn(function()
			local ok, err = pcall(function()
				require(script.Parent:WaitForChild(name)).Setup(ctx)
			end)
			if not ok then warn("[LobbyController] " .. name .. ": " .. tostring(err)) end
		end)
	end

	ProfileController.Changed:Connect(function() LobbyCard.Refresh() end)
	player:GetAttributeChangedSignal("Coins"):Connect(function() LobbyCard.Refresh() end)

	local cfg = Lobby.Interact
	local nearKey
	task.spawn(function()
		while alive do
			task.wait(cfg.CheckInterval)
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local best, bestScore
			if root then
				local pos = root.Position
				for _, s in ipairs(spots) do
					local p = type(s.Position) == "function" and s.Position() or s.Position
					if p then
						local d = Vector3.new(p.X - pos.X, (p.Y - pos.Y) * 0.5, p.Z - pos.Z).Magnitude
						local score = d / s.Range
						if score <= 1 and (not bestScore or score < bestScore) then
							best, bestScore = s, score
						end
					end
				end
			end
			local key = best and best.Key or nil
			if key ~= nearKey then
				if nearKey then LobbyCard.Leave(nearKey) end
				nearKey = key
				if best then
					if best.OnEnter then pcall(best.OnEnter) end
					LobbyCard.Show(best.Key, best.Card)
				end
			end
		end
	end)
end

return LobbyController
