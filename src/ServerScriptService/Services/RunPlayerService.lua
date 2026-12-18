-- RunPlayerService: each player's per-run state: inventory, roll chain, run Luck, and the Coins earned in the run.
-- Reset at the start of every run. Mirrors key numbers as Player attributes and sends the
-- inventory with Remotes.InventoryUpdate.
-- Coins (D17) live in the saved wallet (Wallet): kills, wave clears and sells pay into it. In co-op every player
-- earns their own Coins (no shared pile any more).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))

local EnemyService = require(script.Parent.EnemyService)
local LuckService = require(script.Parent.LuckService)
local AugmentService = require(script.Parent.AugmentService)
local Stats = require(script.Parent.Stats) -- quest / achievement progress (ProgressService)
local Wallet = require(script.Parent.Wallet)
local CoinDropService = require(script.Parent.CoinDropService) -- kill Coins land on the ground (user 2026-12-16)
local Worlds = require(Data:WaitForChild("Worlds"))

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")

local RunPlayerService = {}
local states = {} -- [Player] = state

local function newState(player)
	return {
		Earned = 0,             -- Coins earned in this run (all sources)
		KillCoins = 0,          -- Coins from kills in this run (the world clear bonus is a share of these)
		Inventory = {},
		Chain = 1,
		LuckMult = 1,          -- run-only Luck bonuses (augments)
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
	return math.floor(c.Base * c.Growth ^ (wave - 1) * AugmentService:Mult(player, "RollCostMult"))
end

function RunPlayerService:Sync(player)
	local s = states[player]
	Wallet.Sync(player)
	if not s then
		-- lobby: Luck from permanent progress only (shown under the HUD Coins and in the Dice Shop)
		player:SetAttribute("Luck", LuckService:GetLuck(player, 1))
		return
	end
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
	CoinDropService:ClearPlayer(player)
	states[player] = newState(player)
	self:Sync(player)
	self:SendInventory(player)
end

function RunPlayerService:ResetAll()
	for _, p in ipairs(Players:GetPlayers()) do self:Reset(p) end
end

-- Coins earned in a run go into the saved wallet (kill Coins once their gold is picked up, CoinDropService).
-- Counts toward "Earn N Coins" quests.
function RunPlayerService:AddCoins(player, amount: number, fromKill: boolean?)
	local s = states[player]
	if not s or type(amount) ~= "number" or amount < 1 then return end
	local added = Wallet.Add(player, amount)
	if added <= 0 then return end
	s.Earned += added
	if fromKill then s.KillCoins += added end
	Stats.Add(player, "Coins", added)
end

function RunPlayerService:Coins(player): number
	return Wallet.Get(player)
end

function RunPlayerService:SpendCoins(player, amount: number): boolean
	return Wallet.Spend(player, amount)
end

-- Coins growth with the world: everything that pays or costs Coins in a run scales by this (GameConfig.Coins).
function RunPlayerService:WorldScale(): number
	local world = Worlds.List[RunState:GetAttribute("WorldOrder") or 1] or Worlds.List[1]
	return (GameConfig.Coins.WorldMultiplier or 1) ^ (world.Order - 1)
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

-- Empties the bag (admin panel, D32). Returns how many items went.
function RunPlayerService:ClearBag(player): number
	local s = states[player]
	if not s then return 0 end
	local n = #s.Inventory
	s.Inventory = {}
	player:SetAttribute("InventoryCount", 0)
	self:SendInventory(player)
	return n
end

local function firstRunPlayer()
	for _, p in ipairs(Players:GetPlayers()) do if states[p] then return p end end
end

local function forEachRunPlayer(fn)
	for _, p in ipairs(Players:GetPlayers()) do
		if states[p] then fn(p, states[p]) end
	end
end

-- Wave cleared bonus for everyone (x the Wave Bonus upgrades).
function RunPlayerService:WaveCleared(wave: number)
	local c = GameConfig.Coins
	local bonus = c.WaveClearBonus * c.WaveClearGrowthPerWave ^ (wave - 1) * self:WorldScale()
	forEachRunPlayer(function(p)
		local mult = LuckService:CoinMultiplier(p) * LuckService:WaveBonusMult(p)
		self:AddCoins(p, math.floor(bonus * mult))
	end)
end

function RunPlayerService:Init()
	-- Kill rewards: every player in the run gets the full reward, by monster (D17, was Cash per kill in D6):
	-- CoinReward x KillGrowthPerWave^(wave-1) x WorldMultiplier^(world-1) x the horde share, then per player x their
	-- Coin multiplier (upgrade tree, rebirths, 2x Coins pass, Coin potion; co-op: preset only) and augments.
	-- Bosses pay a bounty (Coins.BossBounty x) with a toast.
	EnemyService.Died.Event:Connect(function(enemyState, killed, source)
		if not killed then return end
		if source and source.Player then Stats.Add(source.Player, "Kills", 1) end
		local boss = enemyState.Data.IsBoss == true
		if boss then forEachRunPlayer(function(p) Stats.Add(p, "BossKills", 1) end) end
		local c = GameConfig.Coins
		local wave = math.max(1, RunState:GetAttribute("Wave") or 1)
		local reward = (enemyState.Data.CoinReward or 0) * c.KillGrowthPerWave ^ (wave - 1) * self:WorldScale()
			* require(RS.Shared.Util.WaveMath).RewardMult(enemyState.Data) -- hordes: each mob is worth less
			* (boss and (c.BossBounty or 1) or 1)
			-- monster powers (EnemyService:Spawn CoinMult): a summoned minion or a split copy pays its CoinFrac, an elite
			-- Data.Elites CoinMult (a boss of a pair pays its full Coins)
			* (tonumber(enemyState.CoinMult) or 1)
		-- the gold drops where the monster fell (on the ground under flyers); walk over it to collect it
		local g = enemyState.Ground or enemyState.Position
		local dropAt = g and Vector3.new(g.X, EnemyService:GroundY(g.X, g.Z), g.Z)
		forEachRunPlayer(function(p)
			local mult = LuckService:CoinMultiplier(p) * AugmentService:Mult(p, "CoinMult")
				* (boss and AugmentService:Mult(p, "BossCoinMult") or 1)
			local amount = math.max(1, math.floor(reward * mult + 0.5))
			CoinDropService:Drop(p, dropAt, amount, true)
			if boss then
				Remotes.Notify:FireClient(p, ("Boss bounty! +%s Coins on the ground"):format(require(RS.Shared.Util.NumberFormat).Short(amount)), "coins")
			end
		end)
		-- Lucky / Prosperous traits: the killer's item earns extra for its owner (into the same pile)
		if source and source.Player and states[source.Player] and (source.CoinBonus or 1) > 1 then
			CoinDropService:Drop(source.Player, dropAt, math.floor(reward * LuckService:CoinMultiplier(source.Player) * (source.CoinBonus - 1)), true)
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
