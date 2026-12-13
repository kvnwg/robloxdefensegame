-- RunUpgradeService: per-run upgrades (Data.RunUpgrades) bought with Coins. Levels are shared by
-- the whole run (in co-op they are bought from the shared pile at the base shop terminal).
-- Effects are read by other services through :Level(id) and the helpers below.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local RunUpgrades = require(Data:WaitForChild("RunUpgrades"))

local RunPlayerService = require(script.Parent.RunPlayerService)
local CoreService = require(script.Parent.CoreService)
local CoopService = require(script.Parent.CoopService)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")

local RunUpgradeService = {}
local levels = {}

function RunUpgradeService:Level(id) return levels[id] or 0 end
function RunUpgradeService:Value(id) local u = RunUpgrades.ById[id] return u and u.PerLevel * self:Level(id) or 0 end

local function publish()
	for _, u in ipairs(RunUpgrades.List) do RunState:SetAttribute("RunUpgrade_" .. u.Id, levels[u.Id] or 0) end
end

function RunUpgradeService:Reset()
	table.clear(levels)
	publish()
end

function RunUpgradeService:Buy(player, id)
	local u = type(id) == "string" and RunUpgrades.ById[id]
	if not u then return false, "Unknown upgrade" end
	local st = RunState:GetAttribute("State")
	if st ~= "Intermission" and st ~= "Wave" then return false, "No run in progress" end
	if not CoopService:CanUseTerminal(player) then return false, "Go to the base shop to buy upgrades" end
	local lvl = self:Level(id)
	if lvl >= u.MaxLevel then return false, "Max level" end
	local cost = RunUpgrades.CostFor(id, lvl + 1)
	if not RunPlayerService:SpendCoins(player, cost) then return false, "Not enough Coins" end
	levels[id] = lvl + 1
	publish()
	if id == "CoreHealth" then CoreService:SetMaxMult(1 + self:Value("CoreHealth")) end
	if id == "RunLuck" then
		for _, p in ipairs(Players:GetPlayers()) do
			local s = RunPlayerService:Get(p)
			if s then
				s.LuckMult *= (1 + u.PerLevel * (lvl + 1)) / (1 + u.PerLevel * lvl)
				RunPlayerService:Sync(p)
			end
		end
	end
	if id == "RollDiscount" then
		for _, p in ipairs(Players:GetPlayers()) do p:SetAttribute("RollCost", RunPlayerService:RollCost(p)) end
	end
	return true, u.Name .. " level " .. (lvl + 1)
end

function RunUpgradeService:Init()
	Remotes.RunUpgradeRequest.OnServerInvoke = function(player, id)
		if not require(script.Parent.RateLimit)(player, "RunUpgrade", 0.2) then return false, "Slow down" end
		local ok, a, b = pcall(self.Buy, self, player, id)
		if not ok then warn("[RunUpgradeService] " .. tostring(a)) return false, "Error" end
		return a, b
	end
	publish()
end

return RunUpgradeService
