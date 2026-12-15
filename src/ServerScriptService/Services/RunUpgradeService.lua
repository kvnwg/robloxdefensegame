-- RunUpgradeService: the RUN SHOP (Data.RunUpgrades, D12): power for this run, bought with Coins. Levels are
-- shared by the whole run (in co-op they are bought at the base shop terminal, paid by the buyer), kept in
-- solo checkpoints (:Serialize/:Restore) and reset when a run starts. Effects are read by other services through
-- :Level(id) / :Value(id): TurretDamage/TurretFireRate/TurretRange (TurretService), CoreHealth (CombatService),
-- TurretSlot/WallSlot (LuckService:PlaceLimits), RunLuck/CoinGain (RunPlayerService). Repair is instant.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local RunUpgrades = require(Data:WaitForChild("RunUpgrades"))

local RunPlayerService = require(script.Parent.RunPlayerService)
local CoopService = require(script.Parent.CoopService)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")

local RunUpgradeService = {}
local levels = {}

function RunUpgradeService:Level(id) return levels[id] or 0 end
function RunUpgradeService:Value(id) local u = RunUpgrades.ById[id] return u and u.PerLevel * self:Level(id) or 0 end

local function publish()
	for _, u in ipairs(RunUpgrades.List) do
		if not u.Instant then RunState:SetAttribute("RunUpgrade_" .. u.Id, levels[u.Id] or 0) end
	end
end

-- placement caps follow the Extra Turret / Extra Wall levels
local function syncLimits()
	local ok, PlacementService = pcall(require, script.Parent.PlacementService)
	if not ok then return end
	for _, p in ipairs(Players:GetPlayers()) do pcall(PlacementService.SyncLimits, PlacementService, p) end
end

function RunUpgradeService:Reset()
	table.clear(levels)
	publish()
	syncLimits()
end

-- Solo checkpoints keep the levels (Coins live in the wallet, D17).
function RunUpgradeService:Serialize()
	local out = {}
	for id, lv in pairs(levels) do
		if lv > 0 then out[id] = lv end
	end
	return out
end

function RunUpgradeService:Restore(saved)
	if type(saved) ~= "table" then return end
	for id, lv in pairs(saved) do
		local u = RunUpgrades.ById[id]
		if u and not u.Instant and type(lv) == "number" then levels[id] = math.clamp(math.floor(lv), 0, u.MaxLevel) end
	end
	publish()
	syncLimits()
	pcall(function() require(script.Parent.CombatService):RefreshMaxHealth() end)
	local luck = RunUpgrades.ById.RunLuck
	if luck and (levels.RunLuck or 0) > 0 then
		for _, p in ipairs(Players:GetPlayers()) do
			local s = RunPlayerService:Get(p)
			if s then
				s.LuckMult *= 1 + luck.PerLevel * levels.RunLuck
				RunPlayerService:Sync(p)
			end
		end
	end
end

function RunUpgradeService:Buy(player, id)
	local u = type(id) == "string" and RunUpgrades.ById[id]
	if not u then return false, "Unknown upgrade" end
	local st = RunState:GetAttribute("State")
	if st ~= "Intermission" and st ~= "Wave" then return false, "No run in progress" end
	if not CoopService:CanUseTerminal(player) then return false, "Go to the base shop to buy upgrades" end
	if u.Instant then
		local cost = RunUpgrades.CostFor(id, 1, RunState:GetAttribute("Wave"), RunState:GetAttribute("WorldOrder"))
		local PlacementService = require(script.Parent.PlacementService)
		if id == "Repair" then
			local owner = (not CoopService:IsCoop()) and player or nil -- co-op: one repair fixes everyone's
			if PlacementService:DamagedCount(owner) == 0 then return false, "Nothing needs repairs" end
			if not RunPlayerService:SpendCoins(player, cost) then return false, "Not enough Coins" end
			local n = PlacementService:RepairAll(owner)
			return true, ("Repaired %d thing%s"):format(n, n == 1 and "" or "s")
		end
		return false, "Unknown upgrade"
	end
	local lvl = self:Level(id)
	if lvl >= u.MaxLevel then return false, "Max level" end
	local cost = RunUpgrades.CostFor(id, lvl + 1, nil, RunState:GetAttribute("WorldOrder"))
	if not RunPlayerService:SpendCoins(player, cost) then return false, "Not enough Coins" end
	levels[id] = lvl + 1
	publish()
	if id == "CoreHealth" then require(script.Parent.CombatService):RefreshMaxHealth() end -- player max health (D7)
	if id == "RunLuck" then
		for _, p in ipairs(Players:GetPlayers()) do
			local s = RunPlayerService:Get(p)
			if s then
				s.LuckMult *= (1 + u.PerLevel * (lvl + 1)) / (1 + u.PerLevel * lvl)
				RunPlayerService:Sync(p)
			end
		end
	end
	if id == "TurretSlot" or id == "WallSlot" then syncLimits() end
	return true, ("%s %d: %s"):format(u.Name, lvl + 1, RunUpgrades.EffectText(id, lvl + 1))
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
