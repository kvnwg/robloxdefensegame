-- CoopService: co-op helpers (D5). In co-op runs (RunState.IsCoop) players must be at the base
-- shop terminal (Map.CoopShop > Terminal attachment) to roll from the shared Coins pile and to
-- buy run upgrades. Solo players can do both from anywhere.
local RS = game:GetService("ReplicatedStorage")
local GameConfig = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("GameConfig"))
local RunState = RS:WaitForChild("RunState")

local CoopService = {}

function CoopService:IsCoop() return RunState:GetAttribute("IsCoop") == true end

function CoopService:TerminalPosition()
	local shop = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("CoopShop")
	if not shop then return nil end
	for _, d in ipairs(shop:GetDescendants()) do
		if d:IsA("Attachment") and d.Name == "Terminal" then return d.WorldPosition end
	end
	return shop:GetPivot().Position
end

function CoopService:CanUseTerminal(player)
	if not self:IsCoop() then return true end
	local pos = self:TerminalPosition()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return pos ~= nil and root ~= nil and (root.Position - pos).Magnitude <= GameConfig.Coop.TerminalRange
end

return CoopService
