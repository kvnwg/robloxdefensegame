-- RunPlayerService: each player's per-run state: Coins, inventory, roll chain.
-- Reset at the start of every run. Mirrors key numbers as Player attributes and sends the
-- inventory with Remotes.InventoryUpdate.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))

local EnemyService = require(script.Parent.EnemyService)
local LuckService = require(script.Parent.LuckService)
local AugmentService = require(script.Parent.AugmentService)
local Stats = require(script.Parent.Stats) -- quest / achievement progress (ProgressService)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")

local RunPlayerService = {}
local states = {} -- [Player] = state
local coopPile = nil -- co-op runs: one shared Coins pile (D5); every player's Coins mirror it

local function runUpgrade(id)
	return require(script.Parent.RunUpgradeService):Value(id)
end

local function setPile(amount)
	coopPile = amount
	RunState:SetAttribute("SharedCoins", math.floor(amount))
	for p, s in pairs(states) do
		s.Coins = amount
		p:SetAttribute("Coins", math.floor(amount))
	end
end

local function newState(player)
	return {
		Coins = LuckService:StartingCoins(player),
		Inventory = {},
		Chain = 1,
		LuckMult = 1,          -- run-only Luck bonuses (augments, run upgrades)
		FreeRolls = 0,          -- from the Wave Gift augment
		LastRoll = 0,
	}
end

function RunPlayerService:Get(player)
	return states[player]
end

function RunPlayerService:RollCost(player): number
	local wave = math.max(1, RunState:GetAttribute("Wave") or 1)
	local c = GameConfig.RollCost
	local discount = math.min(0.5, runUpgrade("RollDiscount"))
	return math.floor(c.Base * c.Growth ^ (wave - 1) * AugmentService:Mult(player, "RollCostMult") * (1 - discount))
end

function RunPlayerService:Sync(player)
	local s = states[player]
	if not s then return end
	player:SetAttribute("Coins", math.floor(s.Coins))
	player:SetAttribute("Luck", LuckService:GetLuck(player, s.LuckMult))
	player:SetAttribute("LuckChain", s.Chain)
	player:SetAttribute("RollCost", self:RollCost(player))
	player:SetAttribute("InventoryCount", #s.Inventory)
	player:SetAttribute("InventoryMax", LuckService:InventorySlots(player))
	player:SetAttribute("RevealSeconds", LuckService:RevealSeconds(player))
	player:SetAttribute("WalkBonus", LuckService:WalkBonus(player)) -- upgrade tree Walkspeed (MovementService / SprintController)
end

function RunPlayerService:SendInventory(player)
	local s = states[player]
	if s then Remotes.InventoryUpdate:FireClient(player, s.Inventory) end
end

function RunPlayerService:Reset(player)
	states[player] = newState(player)
	if coopPile then states[player].Coins = coopPile end
	self:Sync(player)
	self:SendInventory(player)
end

function RunPlayerService:ResetAll()
	coopPile = nil
	RunState:SetAttribute("SharedCoins", nil)
	for _, p in ipairs(Players:GetPlayers()) do self:Reset(p) end
	if RunState:GetAttribute("IsCoop") then
		local total = 0
		for _, s in pairs(states) do total += s.Coins end
		setPile(total)
	end
end

function RunPlayerService:AddCoins(player, amount: number)
	local s = states[player]
	if not s or amount <= 0 then return end
	if coopPile then
		setPile(coopPile + amount)
		for p in pairs(states) do Stats.Add(p, "Coins", amount) end
		return
	end
	Stats.Add(player, "Coins", amount)
	s.Coins += amount
	player:SetAttribute("Coins", math.floor(s.Coins))
end

function RunPlayerService:SpendCoins(player, amount: number): boolean
	local s = states[player]
	if not s or type(amount) ~= "number" or amount ~= amount or amount < 0 then return false end
	if coopPile then
		if coopPile < amount then return false end
		setPile(coopPile - amount)
		return true
	end
	if s.Coins < amount then return false end
	s.Coins -= amount
	player:SetAttribute("Coins", math.floor(s.Coins))
	return true
end

function RunPlayerService:HasRoom(player): boolean
	local s = states[player]
	return s ~= nil and #s.Inventory < LuckService:InventorySlots(player)
end

-- entry = { ItemId, Mutation, Trait, SellValue }. Returns the stored entry.
function RunPlayerService:AddItem(player, entry)
	local s = states[player]
	if not s then return nil end
	entry.Uid = HttpService:GenerateGUID(false)
	table.insert(s.Inventory, entry)
	player:SetAttribute("InventoryCount", #s.Inventory)
	self:SendInventory(player)
	return entry
end

-- Removes items by Uid. Returns the removed entries.
function RunPlayerService:RemoveItems(player, uids)
	local s = states[player]
	if not s then return {} end
	local wanted = {}
	for _, u in ipairs(uids) do wanted[u] = true end
	local kept, removed = {}, {}
	for _, e in ipairs(s.Inventory) do
		if wanted[e.Uid] then table.insert(removed, e) else table.insert(kept, e) end
	end
	s.Inventory = kept
	player:SetAttribute("InventoryCount", #kept)
	self:SendInventory(player)
	return removed
end

local function firstRunPlayer()
	for _, p in ipairs(Players:GetPlayers()) do if states[p] then return p end end
end

local function forEachRunPlayer(fn)
	for _, p in ipairs(Players:GetPlayers()) do
		if states[p] then fn(p, states[p]) end
	end
end

-- Wave cleared bonus for everyone.
function RunPlayerService:WaveCleared(wave: number)
	local c = GameConfig.Coins
	local bonus = math.floor(c.WaveClearBonus * c.WaveClearGrowthPerWave ^ (wave - 1))
	forEachRunPlayer(function(p) if coopPile and p ~= firstRunPlayer() then return end self:AddCoins(p, math.floor(bonus * (1 + runUpgrade("CoinGain")))) end)
end

function RunPlayerService:Init()
	-- Kill rewards (each player gets the full reward; co-op shared pile comes in Phase 8).
	EnemyService.Died.Event:Connect(function(enemyState, killed, source)
		if not killed then return end
		if source and source.Player then Stats.Add(source.Player, "Kills", 1) end
		if enemyState.Data.IsBoss then forEachRunPlayer(function(p) Stats.Add(p, "BossKills", 1) end) end
		local wave = math.max(1, RunState:GetAttribute("Wave") or 1)
		local reward = enemyState.Data.CoinReward * GameConfig.Coins.KillGrowthPerWave ^ (wave - 1)
			* require(RS.Shared.Util.WaveMath).RewardMult(enemyState.Data) -- hordes: each mob is worth less
		reward = math.max(1, math.floor(reward + 0.5))
		forEachRunPlayer(function(p)
			if coopPile and p ~= firstRunPlayer() then return end -- shared pile: add the reward once
			local mult = AugmentService:Mult(p, "CoinMult") * (enemyState.Data.IsBoss and AugmentService:Mult(p, "BossCoinMult") or 1)
			self:AddCoins(p, math.floor(reward * mult * (1 + runUpgrade("CoinGain"))))
		end)
		-- Lucky / Prosperous traits: the killer's item earns extra for its owner
		if source and source.Player and (source.CoinBonus or 1) > 1 then
			self:AddCoins(source.Player, math.floor(reward * (source.CoinBonus - 1)))
		end
	end)
	-- Augments: Luck bonus applies to the run Luck multiplier
	AugmentService:OnPicked(function(p, id)
		local s = states[p]
		local a = require(RS.Shared.Data.Augments).ById[id]
		if s and a and a.Effect == "LuckMult" then s.LuckMult *= a.Params.Mult end
		self:Sync(p)
	end)
	-- Roll cost follows the wave.
	RunState:GetAttributeChangedSignal("Wave"):Connect(function()
		forEachRunPlayer(function(p) p:SetAttribute("RollCost", self:RollCost(p)) end)
	end)
	-- Players joining mid-run get a fresh state.
	Players.PlayerAdded:Connect(function(p)
		local st = RunState:GetAttribute("State")
		if st == "Intermission" or st == "Wave" then
			task.defer(function() self:Reset(p) end)
		end
	end)
	Players.PlayerRemoving:Connect(function(p) states[p] = nil end)
end

return RunPlayerService
