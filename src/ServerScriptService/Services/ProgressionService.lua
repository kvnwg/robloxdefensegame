-- ProgressionService: permanent progression.
--   Cash: paid at checkpoints and at the end of a run for the waves since the last payout (D6):
--         floor(PerWave * waves * WorldMultiplier^(world-1) * CashMultiplier).
--   Shop: buy/equip dice and buy upgrade tree levels (Remotes.ShopRequest, RemoteFunction).
--   Index: claims IndexRewards sections when complete (data.IndexLuckMult, used by LuckService).
--   Worlds: clearing wave 100 unlocks the next world (every player in the run).
--   Checkpoints: solo runs save the run state every GameConfig.Run.CheckpointEvery waves;
--         RunManager restores it with :RestoreCheckpoint. Co-op runs never checkpoint (D5).
-- Sends a profile snapshot to the client with Remotes.ProfileUpdate.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Dice = require(Data:WaitForChild("Dice"))
local UpgradeTree = require(Data:WaitForChild("UpgradeTree"))
local Worlds = require(Data:WaitForChild("Worlds"))
local Mutations = require(Data:WaitForChild("Mutations"))
local Traits = require(Data:WaitForChild("Traits"))
local IndexRewards = require(Data:WaitForChild("IndexRewards"))
local RebirthStats = require(Data:WaitForChild("RebirthStats"))
local ItemCatalog = require(RS.Shared:WaitForChild("Util"):WaitForChild("ItemCatalog"))
local RebirthRules = require(RS.Shared.Util:WaitForChild("RebirthRules")) -- what the next rebirth needs

local DataService = require(script.Parent.DataService)
local LuckService = require(script.Parent.LuckService)
local RunPlayerService = require(script.Parent.RunPlayerService)
local PlacementService = require(script.Parent.PlacementService)
local AugmentService = require(script.Parent.AugmentService)
local Stats = require(script.Parent.Stats) -- quest / achievement progress (ProgressService)

local Remotes = RS:WaitForChild("Remotes")
local RunState = RS:WaitForChild("RunState")

local ProgressionService = {}
local lastPaidWave = 0

local function notify(player, text, kind) Remotes.Notify:FireClient(player, text, kind or "info") end

-- Snapshot of the profile for the client UI.
function ProgressionService:Send(player)
	local d = DataService:GetData(player)
	if not d then return end
	local cps = {}
	for worldKey, cp in pairs(d.Checkpoints) do cps[worldKey] = { Wave = cp.Wave } end
	player:SetAttribute("Cash", d.Cash)
	player:SetAttribute("WalkBonus", LuckService:WalkBonus(player)) -- upgrade tree Walkspeed (also set by RunPlayerService:Sync)
	player:SetAttribute("HighestUnlockedWorld", d.HighestUnlockedWorld)
	player:SetAttribute("RebirthPoints", d.RebirthPoints or 0) -- rail badge / stats button
	local canRebirth = RebirthRules.Next(d).Met
	player:SetAttribute("RebirthReady", canRebirth) -- rail dot: the next rebirth's step is met
	Remotes.ProfileUpdate:FireClient(player, {
		Cash = d.Cash, OwnedDice = d.OwnedDice, EquippedDie = d.EquippedDie, Upgrades = d.Upgrades,
		Rebirths = d.Rebirths, RebirthReady = d.RebirthReady == true, RebirthCan = canRebirth,
		RebirthPoints = d.RebirthPoints or 0, RebirthStats = d.RebirthStats or {}, HighestUnlockedWorld = d.HighestUnlockedWorld, HighestClearedWorld = d.HighestClearedWorld,
		Index = d.Index, IndexLuckMult = d.IndexLuckMult or 1, Checkpoints = cps,
		Stats = { HighestWave = d.Stats.HighestWave or 0, TotalRolls = d.Stats.TotalRolls or 0, RarestPullN = d.Stats.RarestPullN or 0, RarestPullId = d.Stats.RarestPullId or "" },
	})
	RunPlayerService:Sync(player)
end

-- Cash ------------------------------------------------------------------------------------
function ProgressionService:CashFor(player, waves: number): number
	local world = Worlds.List[RunState:GetAttribute("WorldOrder") or 1] or Worlds.List[1]
	local c = GameConfig.Cash
	return math.floor(c.PerWave * waves * c.WorldMultiplier ^ (world.Order - 1) * LuckService:CashMultiplier(player))
end

function ProgressionService:AddCash(player, amount: number)
	local d = DataService:GetData(player)
	if not d or amount <= 0 then return end
	d.Cash += amount
	d.TotalCashEarned = (d.TotalCashEarned or 0) + amount
	player:SetAttribute("Cash", d.Cash)
end

-- Cash from kills (user request 2026-12-14: "cash should be paid out depending on the monster"). Each kill pays every
-- player in the run the monster's Cash: Enemies.<e>.CashReward, or its CoinReward x Cash.PerCoin, growing with the wave
-- (Cash.KillGrowthPerWave) and the world (Cash.WorldMultiplier), times the player's Cash multiplier (Money upgrades,
-- rebirths, 2x Cash pass, Cash potion; co-op: preset Money only). Fractions carry over to the next kill.
local cashFrac, runCash, cashDirty = {}, {}, {}

function ProgressionService:KillCashBase(enemy, wave: number): number
	local c = GameConfig.Cash
	local world = Worlds.List[RunState:GetAttribute("WorldOrder") or 1] or Worlds.List[1]
	local base = enemy.CashReward or (enemy.CoinReward or 0) * (c.PerCoin or 0)
	return base * (c.KillGrowthPerWave or 1) ^ (math.max(1, wave) - 1) * c.WorldMultiplier ^ (world.Order - 1)
		* require(RS.Shared.Util.WaveMath).RewardMult(enemy) -- hordes: each mob is worth less
end

function ProgressionService:GiveCash(player, amount: number)
	if amount <= 0 then return end
	cashFrac[player] = (cashFrac[player] or 0) + amount
	local whole = math.floor(cashFrac[player])
	if whole >= 1 then
		cashFrac[player] -= whole
		self:AddCash(player, whole)
		runCash[player] = (runCash[player] or 0) + whole
		cashDirty[player] = true
	end
end

-- Cash this player earned from kills in the current run (world clear ceremony)
function ProgressionService:RunCash(player): number
	return runCash[player] or 0
end

-- Pays every player for the waves since the last payout. Returns { [player] = amount }.
function ProgressionService:PayOut(uptoWave: number, reason: string)
	local paid = {}
	local waves = uptoWave - lastPaidWave
	if waves <= 0 then return paid end
	lastPaidWave = uptoWave
	for _, p in ipairs(Players:GetPlayers()) do
		local amount = self:CashFor(p, waves)
		if amount > 0 then
			self:AddCash(p, amount)
			paid[p] = amount
			notify(p, ("+%d Cash (%s)"):format(amount, reason), "success")
			self:Send(p)
		end
	end
	return paid
end

-- Free rebirth (daily reward, feel pass): +n rebirths with all their bonuses (Luck, Cash, placement caps) and
-- Rebirth Points, without the reset and without needing a world clear. Returns the new rebirth count.
function ProgressionService:FreeRebirth(player, n)
	local d = DataService:GetData(player)
	if not d then return 0 end
	n = math.max(1, math.floor(tonumber(n) or 1))
	d.Rebirths = (d.Rebirths or 0) + n
	d.FreeRebirths = (d.FreeRebirths or 0) + n
	d.RebirthPoints = (d.RebirthPoints or 0) + RebirthStats.PointsPerRebirth * n
	Stats.Add(player, "Rebirth", n)
	RunPlayerService:Sync(player)
	self:Send(player)
	return d.Rebirths
end

-- Shop ------------------------------------------------------------------------------------
function ProgressionService:Shop(player, action, id)
	local d = DataService:GetData(player)
	if not d or type(action) ~= "string" then return false, "Bad request" end
	if action == "Rebirth" then
		-- Each rebirth has its own step (GameConfig.Rebirth.Steps via Util.RebirthRules: wave 50, World 1, 2, 4, 8,
		-- then a fresh World 8 clear each). Resets Cash, dice and the upgrade tree; keeps unlocked worlds, the
		-- Item Index and checkpoints (D6). +Luck/+Cash per rebirth (GameConfig.Rebirth).
		local cfg = GameConfig.Rebirth
		local req = RebirthRules.Next(d)
		if not req.Met then
			return false, req.Text .. " to rebirth"
		end
		local st = RunState:GetAttribute("State")
		if st == "Wave" or st == "Intermission" or st == "AugmentPick" then return false, "Finish your run first" end
		d.RebirthReady = false
		d.Rebirths = (d.Rebirths or 0) + 1
		d.RebirthPoints = (d.RebirthPoints or 0) + RebirthStats.PointsPerRebirth -- kept through rebirths
		d.Cash = 0
		d.OwnedDice = { Wooden = true }
		d.EquippedDie = "Wooden"
		for k in pairs(d.Upgrades) do d.Upgrades[k] = 0 end
		Stats.Add(player, "Rebirth", 1)
		DataService:SaveNow(player)
		self:Send(player)
		notify(player, ("Rebirth %d! Luck and Cash x%s"):format(d.Rebirths, tostring(1 + cfg.LuckPerRebirth * d.Rebirths)), "success")
		return true, "Rebirth successful!"
	end
	if action == "RebirthStatsReset" then
		-- refunds every spent Rebirth Point (Data.RebirthStats.ResetCost Cash, 0 = free)
		d.RebirthStats = type(d.RebirthStats) == "table" and d.RebirthStats or {}
		local refund = 0
		for _, s in ipairs(RebirthStats.List) do
			local lv = math.max(0, math.floor(tonumber(d.RebirthStats[s.Id]) or 0))
			for l = 1, lv do refund += RebirthStats.CostFor(s.Id, l) end
		end
		if refund <= 0 then return false, "Nothing to reset" end
		local cost = RebirthStats.ResetCost or 0
		if cost > 0 and d.Cash < cost then return false, "Not enough Cash" end
		d.Cash -= cost
		for _, s in ipairs(RebirthStats.List) do d.RebirthStats[s.Id] = 0 end
		d.RebirthPoints = (d.RebirthPoints or 0) + refund
		self:Send(player)
		return true, ("Refunded %d point%s"):format(refund, refund == 1 and "" or "s")
	end
	if type(id) ~= "string" then return false, "Bad request" end
	if action == "RebirthStat" then
		local s = RebirthStats.ById[id]
		if not s then return false, "Unknown stat" end
		d.RebirthStats = type(d.RebirthStats) == "table" and d.RebirthStats or {}
		local lv = math.max(0, math.floor(tonumber(d.RebirthStats[id]) or 0))
		if lv >= s.MaxLevel then return false, "Max level" end
		local cost = RebirthStats.CostFor(id, lv + 1)
		if (d.RebirthPoints or 0) < cost then return false, "Not enough Rebirth Points" end
		d.RebirthPoints -= cost
		d.RebirthStats[id] = lv + 1
		self:Send(player)
		return true, ("%s %s"):format(s.Name, RebirthStats.EffectText(id, lv + 1))
	end
	if action == "BuyDie" then
		local die = Dice.ById[id]
		if not die then return false, "Unknown die" end
		if d.OwnedDice[id] then return false, "You already own it" end
		if d.Cash < die.Price then return false, "Not enough Cash" end
		d.Cash -= die.Price
		d.OwnedDice[id] = true
		d.EquippedDie = id
	elseif action == "EquipDie" then
		if not d.OwnedDice[id] then return false, "You don't own that die" end
		d.EquippedDie = id
	elseif action == "BuyUpgrade" then
		-- id = branch id: buys the next hex of that branch (Data.UpgradeTree)
		local okBuy, why = UpgradeTree.CanBuy(d.Upgrades, id)
		if not okBuy then return false, why end
		local level = d.Upgrades[id] or 0
		local cost = UpgradeTree.CostFor(id, level + 1)
		if d.Cash < cost then return false, "Not enough Cash" end
		d.Cash -= cost
		d.Upgrades[id] = level + 1
	else
		return false, "Bad request"
	end
	self:Send(player)
	return true, "Done"
end

-- One-time conversion of the old 50-level upgrade tree to hex counts (rounded down to the
-- hex count with the same or a smaller total). data.UpgradeTreeVersion marks it done.
function ProgressionService:MigrateUpgrades(player)
	local d = DataService:GetData(player)
	if not d then return end
	d.Upgrades = type(d.Upgrades) == "table" and d.Upgrades or {}
	if (tonumber(d.UpgradeTreeVersion) or 0) < UpgradeTree.Version then
		for _, b in ipairs(UpgradeTree.List) do
			local old = tonumber(d.Upgrades[b.Id]) or 0
			d.Upgrades[b.Id] = b.Legacy and UpgradeTree.HexesFromLegacy(b.Id, old) or 0
		end
		d.UpgradeTreeVersion = UpgradeTree.Version
	end
	for _, b in ipairs(UpgradeTree.List) do
		d.Upgrades[b.Id] = math.clamp(math.floor(tonumber(d.Upgrades[b.Id]) or 0), 0, #b.Hexes)
	end
end

-- Index -----------------------------------------------------------------------------------
local function sectionComplete(d, r)
	local idx = d.Index
	if r.Kind == "Mutations" then
		for _, m in ipairs(Mutations.List) do if not idx.Mutations[m.Id] then return false end end
		return true
	elseif r.Kind == "Traits" then
		for _, t in ipairs(Traits.List) do if not idx.Traits[t.Id] then return false end end
		return true
	end
	local any = false
	for _, item in ipairs(ItemCatalog.All) do
		local inSection = (r.Kind == "Category" and item.Category == r.Category and item.World == nil)
			or (r.Kind == "WorldExclusives" and item.World == r.World)
		if inSection then
			any = true
			if not idx.Items[item.Id] then return false end
		end
	end
	return any
end

function ProgressionService:CheckIndex(player)
	local d = DataService:GetData(player)
	if not d then return end
	local mult = 1
	for _, r in ipairs(IndexRewards) do
		if not d.Index.ClaimedRewards[r.Id] and sectionComplete(d, r) then
			d.Index.ClaimedRewards[r.Id] = true
			notify(player, ("Index complete: %s! +%d%% Luck forever"):format(r.Name, r.LuckBonus * 100), "success")
		end
		if d.Index.ClaimedRewards[r.Id] then mult *= 1 + r.LuckBonus end
	end
	if mult ~= (d.IndexLuckMult or 1) then
		d.IndexLuckMult = mult
		self:Send(player)
	end
end

-- Checkpoints -----------------------------------------------------------------------------
local function worldKey() return tostring(RunState:GetAttribute("WorldOrder") or 1) end

function ProgressionService:SaveCheckpoint(player, wave: number)
	local d = DataService:GetData(player)
	local st = RunPlayerService:Get(player)
	if not d or not st then return end
	local inv = {}
	for _, e in ipairs(st.Inventory) do
		table.insert(inv, { ItemId = e.ItemId, Mutation = e.Mutation, Trait = e.Trait, SellValue = e.SellValue })
	end
	d.Checkpoints[worldKey()] = {
		Wave = wave, Coins = math.floor(st.Coins), Inventory = inv,
		Placed = PlacementService:Serialize(player),
		Augments = AugmentService:Serialize(player),
		RunUpgrades = require(script.Parent.RunUpgradeService):Serialize(),
		SavedAt = os.time(),
	}
	DataService:SaveNow(player)
	notify(player, ("Checkpoint saved at wave %d"):format(wave), "success")
	self:Send(player)
end

function ProgressionService:GetCheckpoint(player, worldOrder: number)
	local d = DataService:GetData(player)
	return d and d.Checkpoints[tostring(worldOrder)]
end

-- Restores a checkpoint into the fresh run state. Returns the wave to continue after.
function ProgressionService:RestoreCheckpoint(player, worldOrder: number): number
	local cp = self:GetCheckpoint(player, worldOrder)
	local st = RunPlayerService:Get(player)
	if not cp or not st then return 0 end
	st.Coins = cp.Coins or st.Coins
	for _, e in ipairs(cp.Inventory or {}) do
		-- items that no longer exist (e.g. weapons in old checkpoints) are skipped; an old cp.Weapons field is ignored
		if type(e) == "table" and ItemCatalog.Get(e.ItemId) then RunPlayerService:AddItem(player, table.clone(e)) end
	end
	require(script.Parent.RunUpgradeService):Restore(cp.RunUpgrades) -- before Placed: Extra Turret/Wall raise the caps
	PlacementService:Restore(player, cp.Placed or {})
	AugmentService:Restore(player, cp.Augments or {})
	RunPlayerService:Sync(player)
	lastPaidWave = cp.Wave
	return cp.Wave
end

-- Run hooks (called by RunManager) ----------------------------------------------------------
function ProgressionService:RunStarted(fromWave: number)
	lastPaidWave = fromWave or 0
	table.clear(runCash)
	for _, p in ipairs(Players:GetPlayers()) do
		local d = DataService:GetData(p)
		if d then d.Stats.RunsPlayed += 1 end
	end
end

function ProgressionService:WavePassed(wave: number, isCoop: boolean)
	for _, p in ipairs(Players:GetPlayers()) do
		local d = DataService:GetData(p)
		if d and wave > (d.Stats.HighestWave or 0) then
			local before = RebirthRules.Next(d).Met
			d.Stats.HighestWave = wave
			if not before and RebirthRules.Next(d).Met then
				notify(p, "Rebirth unlocked! Open REBIRTH in the lobby", "success")
				self:Send(p)
			end
		end
		Stats.Add(p, "Wave", wave)
	end
	local every = GameConfig.Run.CheckpointEvery
	if wave % every == 0 and wave < GameConfig.Run.WavesToClear then
		self:PayOut(wave, "checkpoint")
		if not isCoop then
			for _, p in ipairs(Players:GetPlayers()) do self:SaveCheckpoint(p, wave) end
		end
	end
end

function ProgressionService:RunEnded(state: string, wave: number)
	local paid = self:PayOut(wave, state == "Cleared" and "world cleared" or "run over")
	if state ~= "Cleared" then return end
	-- D12: clearing a world pays a bonus on top of the run's kill Cash
	local frac = GameConfig.Cash.ClearBonusFrac or 0
	if frac > 0 then
		for _, p in ipairs(Players:GetPlayers()) do
			local bonus = math.floor((runCash[p] or 0) * frac)
			if bonus > 0 then
				self:AddCash(p, bonus)
				paid[p] = (paid[p] or 0) + bonus
				notify(p, ("World clear bonus! +$%s Cash"):format(require(RS.Shared.Util.NumberFormat).Short(bonus)), "cash")
			end
		end
	end
	local order = RunState:GetAttribute("WorldOrder") or 1
	for _, p in ipairs(Players:GetPlayers()) do
		local d = DataService:GetData(p)
		if d then
			local wasUnlocked = d.HighestUnlockedWorld
			local nextW = Worlds.List[order + 1]
			-- world clear ceremony (ClearCeremonyController): Cash from this payout + the unlock line
			Remotes.WorldCleared:FireClient(p, {
				WorldOrder = order, WorldName = (Worlds.List[order] or {}).Name, Cash = (paid[p] or 0) + (runCash[p] or 0), Wave = wave,
				NextWorldName = nextW and nextW.Name or nil, NewUnlock = nextW ~= nil and wasUnlocked < order + 1,
			})
			local rebirthBefore = RebirthRules.Next(d).Met
			d.HighestClearedWorld = math.max(d.HighestClearedWorld, order)
			if order >= GameConfig.Rebirth.RequiredWorldCleared then d.RebirthReady = true end
			if not rebirthBefore and RebirthRules.Next(d).Met then
				task.delay(6, notify, p, "Rebirth unlocked! Open REBIRTH in the lobby", "success") -- after the ceremony
			end
			d.HighestUnlockedWorld = math.clamp(math.max(d.HighestUnlockedWorld, order + 1), 1, #Worlds.List)
			d.Checkpoints[tostring(order)] = nil
			local nextWorld = Worlds.List[order + 1]
			notify(p, nextWorld and ("World cleared! %s unlocked"):format(nextWorld.Name) or "You cleared the final world!", "success")
			DataService:SaveNow(p)
			self:Send(p)
			Stats.Add(p, "WorldCleared", order)
		end
	end
end

function ProgressionService:Init()
	local RateLimit = require(script.Parent.RateLimit)
	Remotes.ShopRequest.OnServerInvoke = function(player, action, id)
		if not RateLimit(player, "Shop", 0.2) then return false, "Slow down" end
		local ok, a, b = pcall(self.Shop, self, player, action, id)
		if not ok then warn("[ProgressionService] " .. tostring(a)) return false, "Error" end
		return a, b
	end
	-- Pay Cash for unpaid waves to a player who leaves (or when the server closes) mid-run.
	table.insert(DataService.BeforeRelease, function(p)
		local st = RunState:GetAttribute("State")
		if st ~= "Wave" and st ~= "Intermission" and st ~= "AugmentPick" then return end
		local w = RunState:GetAttribute("Wave") or 0
		local passed = (st == "Wave") and w - 1 or w
		local waves = passed - lastPaidWave
		if waves > 0 then self:AddCash(p, self:CashFor(p, waves)) end
	end)
	Remotes.ProfileRequest.OnServerEvent:Connect(function(player) if RateLimit(player, "Profile", 1) then self:Send(player) end end)
	-- Cash per kill, by monster (see KillCashBase)
	require(script.Parent.EnemyService).Died.Event:Connect(function(enemyState, killed)
		if not killed then return end
		local base = self:KillCashBase(enemyState.Data, RunState:GetAttribute("Wave") or 1)
		local boss = enemyState.Data.IsBoss == true
		local bounty = boss and (GameConfig.Cash.BossBounty or 1) or 1 -- D12: bosses pay a Cash bounty
		for _, p in ipairs(Players:GetPlayers()) do
			if RunPlayerService:Get(p) then
				local amount = base * bounty * LuckService:CashMultiplier(p)
				self:GiveCash(p, amount)
				if boss and amount >= 1 then
					notify(p, ("Boss bounty! +$%s Cash"):format(require(RS.Shared.Util.NumberFormat).Short(math.floor(amount))), "cash")
				end
			end
		end
	end)
	-- profile snapshots for kill Cash at most once a second
	task.spawn(function()
		while true do
			task.wait(1)
			for p in pairs(cashDirty) do
				cashDirty[p] = nil
				if p.Parent then self:Send(p) end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p) cashFrac[p], runCash[p], cashDirty[p] = nil, nil, nil end)
	local function onLoaded(player)
		self:MigrateUpgrades(player)
		self:CheckIndex(player)
		self:Send(player)
	end
	DataService.ProfileLoaded.Event:Connect(function(player) onLoaded(player) end)
	for player in pairs(DataService.Profiles) do task.spawn(onLoaded, player) end
end

return ProgressionService
