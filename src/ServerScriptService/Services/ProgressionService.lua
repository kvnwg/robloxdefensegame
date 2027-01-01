-- ProgressionService: permanent progression.
--   Coins (D17): the one currency, kept in the profile (Wallet). Kills, wave clears and sells pay them during a run
--         (RunPlayerService); clearing a world pays Coins.ClearBonusFrac x the run's kill Coins.
--   Shop: buy/equip dice and buy upgrade tree levels with Coins (Remotes.ShopRequest, RemoteFunction).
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
local Wallet = require(script.Parent.Wallet)

local Remotes = RS:WaitForChild("Remotes")
local RunState = RS:WaitForChild("RunState")

local ProgressionService = {}

local function notify(player, text, kind) Remotes.Notify:FireClient(player, text, kind or "info") end

-- Snapshot of the profile for the client UI.
function ProgressionService:Send(player)
	local d = DataService:GetData(player)
	if not d then return end
	local cps = {}
	for worldKey, cp in pairs(d.Checkpoints) do cps[worldKey] = { Wave = cp.Wave } end
	Wallet.Sync(player)
	player:SetAttribute("WalkBonus", LuckService:WalkBonus(player)) -- upgrade tree Walkspeed (also set by RunPlayerService:Sync)
	player:SetAttribute("HighestUnlockedWorld", d.HighestUnlockedWorld)
	player:SetAttribute("RebirthPoints", d.RebirthPoints or 0) -- rail badge / stats button
	local canRebirth = RebirthRules.Next(d).Met
	player:SetAttribute("RebirthReady", canRebirth) -- rail dot: the next rebirth's step is met
	Remotes.ProfileUpdate:FireClient(player, {
		Coins = math.floor(Wallet.Get(player)), OwnedDice = d.OwnedDice, EquippedDie = d.EquippedDie, Upgrades = d.Upgrades,
		Rebirths = d.Rebirths, RebirthReady = d.RebirthReady == true, RebirthCan = canRebirth,
		RebirthPoints = d.RebirthPoints or 0, RebirthStats = d.RebirthStats or {}, HighestUnlockedWorld = d.HighestUnlockedWorld, HighestClearedWorld = d.HighestClearedWorld,
		HighestSoloClearedWorld = d.HighestSoloClearedWorld or 0, -- the rebirth steps count solo records (RebirthRules)
		Index = d.Index, IndexLuckMult = d.IndexLuckMult or 1, Checkpoints = cps,
		Stats = { HighestWave = d.Stats.HighestWave or 0, HighestSoloWave = d.Stats.HighestSoloWave or 0, TotalRolls = d.Stats.TotalRolls or 0, RarestPullN = d.Stats.RarestPullN or 0, RarestPullId = d.Stats.RarestPullId or "" },
	})
	RunPlayerService:Sync(player)
end

-- Coins -----------------------------------------------------------------------------------
function ProgressionService:AddCoins(player, amount: number)
	Wallet.Add(player, amount)
end

-- Free rebirth (daily reward, feel pass): +n rebirths with all their bonuses (Luck, Coins, placement caps) and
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
	PlacementService:SyncLimits(player) -- the turret and structure caps grow with rebirths (D4)
	self:Send(player)
	return d.Rebirths
end

-- Shop ------------------------------------------------------------------------------------
function ProgressionService:Shop(player, action, id, expect)
	local d = DataService:GetData(player)
	if not d or type(action) ~= "string" then return false, "Bad request" end
	if action == "Rebirth" then
		-- Each rebirth has its own step (GameConfig.Rebirth.Steps via Util.RebirthRules: wave 50, World 1, 2, 4, 8,
		-- then a fresh World 8 clear each). Resets Coins, the upgrade tree and the dice (back to the start dice, with
		-- Data.Dice.Start equipped: Wooden since 2027-01-01); keeps unlocked worlds, the Item Index and checkpoints (D6).
		-- +Luck/+Coins per rebirth (GameConfig.Rebirth).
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
		Wallet.Set(player, 0)
		d.OwnedDice = Dice.StartOwned()
		d.EquippedDie = Dice.Start
		for k in pairs(d.Upgrades) do d.Upgrades[k] = 0 end
		Stats.Add(player, "Rebirth", 1)
		DataService:SaveNow(player)
		PlacementService:SyncLimits(player) -- the turret and structure caps grow with rebirths (D4)
		self:Send(player)
		notify(player, ("Rebirth %d! Luck and Coins x%s"):format(d.Rebirths, tostring(1 + cfg.LuckPerRebirth * d.Rebirths)), "success")
		return true, "Rebirth successful!"
	end
	if action == "RebirthStatsReset" then
		-- refunds every spent Rebirth Point (Data.RebirthStats.ResetCost Coins, 0 = free)
		d.RebirthStats = type(d.RebirthStats) == "table" and d.RebirthStats or {}
		local refund = 0
		for _, s in ipairs(RebirthStats.List) do
			local lv = math.max(0, math.floor(tonumber(d.RebirthStats[s.Id]) or 0))
			for l = 1, lv do refund += RebirthStats.CostFor(s.Id, l) end
		end
		if refund <= 0 then return false, "Nothing to reset" end
		local cost = RebirthStats.ResetCost or 0
		if cost > 0 and not Wallet.Spend(player, cost) then return false, "Not enough Coins" end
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
		-- each rebirth unlocks the next group of dice (Data.Dice Rebirths; balance model, D20)
		local need = die.Rebirths or 0
		if (d.Rebirths or 0) < need then
			return false, ("Unlocks at %d rebirth%s"):format(need, need == 1 and "" or "s")
		end
		if not Wallet.Spend(player, die.Price) then return false, "Not enough Coins" end
		d.OwnedDice[id] = true
		d.EquippedDie = id
	elseif action == "EquipDie" then
		if not d.OwnedDice[id] then return false, "You don't own that die" end
		d.EquippedDie = id
	elseif action == "BuyUpgrade" then
		-- id = branch id: buys the next hex of that branch (Data.UpgradeTree). expect (optional): the level the client
		-- means to buy; a request for a level already owned is refused, so a repeated request never buys twice
		local level = d.Upgrades[id] or 0
		local want = expect ~= nil and tonumber(expect) or nil
		if want and want <= level then return false, "Already bought" end
		if want and want > level + 1 then return false, "Try again" end -- the client is ahead of the save: it refreshes
		local okBuy, why = UpgradeTree.CanBuy(d.Upgrades, id)
		if not okBuy then return false, why end
		local cost = UpgradeTree.CostFor(id, level + 1)
		if not Wallet.Spend(player, cost) then return false, "Not enough Coins" end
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
			d.Index.ClaimedRewards[r.Id] = true -- no toast (user request 2026-12-17): the Index shows the section's reward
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

-- [player] = the checkpoint this run saved or was continued from. An older run's checkpoint stays in the save until this
-- run reaches its first one, and the wave gamble (Services.WaveGamble) moves only this run's.
local ownCheckpoint = {}
Players.PlayerRemoving:Connect(function(p) ownCheckpoint[p] = nil end)

-- quiet: no "Checkpoint saved" (and so no chime); the wave gamble moves the checkpoint with a jump (Services.WaveGamble)
function ProgressionService:SaveCheckpoint(player, wave: number, quiet: boolean?)
	local d = DataService:GetData(player)
	local st = RunPlayerService:Get(player)
	if not d or not st then return end
	local inv = {}
	for _, e in ipairs(st.Inventory) do
		table.insert(inv, { ItemId = e.ItemId, Mutation = e.Mutation, Trait = e.Trait, SellValue = e.SellValue, Act = e.Act }) -- (Act: a dragon in the bag)
	end
	local cp = {
		Wave = wave, Inventory = inv, -- Coins are in the wallet (D17), never restored from a checkpoint
		Placed = PlacementService:Serialize(player),
		Castle = GameConfig.Castle.On and require(script.Parent.CastleService):Serialize() or nil,
		Augments = AugmentService:Serialize(player),
		SavedAt = os.time(),
		-- the wave gamble: a lost jump can save the checkpoint below the run's highest wave and its last boss wave
		-- that offered an augment pick; both come back with it (RestoreCheckpoint)
		Peak = tonumber(RunState:GetAttribute("WavePeak")) or 0,
		AugmentsUpTo = tonumber(RunState:GetAttribute("AugmentsUpTo")) or 0,
		Sides = require(script.Parent.SpawnSides):Serialize(), -- the sides monsters come from: their order, how many are open
	}
	d.Checkpoints[worldKey()] = cp
	ownCheckpoint[player] = cp
	DataService:SaveNow(player)
	if not quiet then notify(player, ("Checkpoint saved at wave %d"):format(wave), "success") end
	self:Send(player)
end

function ProgressionService:GetCheckpoint(player, worldOrder: number)
	local d = DataService:GetData(player)
	return d and d.Checkpoints[tostring(worldOrder)]
end

-- This run's own checkpoint (saved in it, or the one it was continued from), else nil.
function ProgressionService:OwnCheckpoint(player)
	local d = DataService:GetData(player)
	local cp = d and d.Checkpoints[worldKey()]
	return cp ~= nil and cp == ownCheckpoint[player] and cp or nil
end

-- Puts an earlier checkpoint of this run back (the wave gamble: the wave jumped to was beaten).
function ProgressionService:PutCheckpoint(player, cp)
	local d = DataService:GetData(player)
	if not d or type(cp) ~= "table" then return end
	d.Checkpoints[worldKey()] = cp
	ownCheckpoint[player] = cp
	DataService:SaveNow(player)
	self:Send(player)
end

-- A run starts (RunManager, before it restores a checkpoint): the checkpoint in the save is an older run's.
function ProgressionService:NewRun()
	table.clear(ownCheckpoint)
end

-- Restores a checkpoint into the fresh run state. Returns the wave to continue after.
function ProgressionService:RestoreCheckpoint(player, worldOrder: number): number
	local cp = self:GetCheckpoint(player, worldOrder)
	local st = RunPlayerService:Get(player)
	if not cp or not st then return 0 end
	for _, e in ipairs(cp.Inventory or {}) do
		-- items that no longer exist (e.g. weapons in old checkpoints) are skipped; an old cp.Weapons field is ignored
		if type(e) == "table" and ItemCatalog.Get(e.ItemId) then RunPlayerService:AddItem(player, table.clone(e)) end
	end
	-- (older checkpoints also hold RunUpgrades, the levels of the removed Run Shop: ignored)
	if GameConfig.Castle.On then -- (its turrets look for it)
		local castle = require(script.Parent.CastleService)
		if cp.Castle then castle:Restore(player, cp.Castle) else castle:FromOld(cp) end
	end
	PlacementService:Restore(player, cp.Placed or {}, worldOrder)
	AugmentService:Restore(player, cp.Augments or {})
	RunPlayerService:Sync(player)
	ownCheckpoint[player] = cp -- the continued run goes on from it
	-- the wave gamble (RunManager resets both to 0 before this): the run's highest wave keeps its slots (D4), and the
	-- boss waves whose augment picks the checkpoint holds don't offer them again. A checkpoint from before the gamble
	-- was saved as its wave was cleared, before that wave's own pick: every boss wave under it had offered one.
	local cpWave = tonumber(cp.Wave) or 0
	RunState:SetAttribute("WavePeak", math.max(tonumber(cp.Peak) or 0, cpWave))
	RunState:SetAttribute("AugmentsUpTo", tonumber(cp.AugmentsUpTo) or math.max(0, cpWave - 1))
	require(script.Parent.SpawnSides):Keep(cp.Sides) -- the same sides (a checkpoint from before them: drawn anew)
	return cp.Wave
end

-- Run hooks (called by RunManager) ----------------------------------------------------------
function ProgressionService:RunStarted(fromWave: number)
	for _, p in ipairs(Players:GetPlayers()) do
		local d = DataService:GetData(p)
		if d then d.Stats.RunsPlayed += 1 end
	end
end

-- A co-op run just did what the player's next rebirth step needs, but the steps count solo runs only (user decision
-- 2026-12-16): say so once, when it happens. wave: the wave just passed; cleared: the world just cleared (or nil).
local function soloOnlyNote(p, d, wave: number, cleared: number?, delay: number?)
	local req = RebirthRules.Next(d)
	if req.Met then return end
	local would = (req.Kind == "Wave" and wave == req.Goal)
		or (cleared ~= nil and req.Kind == "World" and cleared >= req.Goal)
		or (cleared ~= nil and req.Kind == "Again" and cleared >= GameConfig.Rebirth.RequiredWorldCleared)
	if would then task.delay(delay or 0, notify, p, "Rebirth steps count solo runs only", "info") end
end

function ProgressionService:WavePassed(wave: number, isCoop: boolean)
	for _, p in ipairs(Players:GetPlayers()) do
		local d = DataService:GetData(p)
		if d then
			local before = RebirthRules.Next(d).Met
			if wave > (d.Stats.HighestWave or 0) then d.Stats.HighestWave = wave end
			-- the rebirth steps count solo records only (user decision 2026-12-16): a party can't carry you to a rebirth
			if not isCoop and wave > (d.Stats.HighestSoloWave or 0) then d.Stats.HighestSoloWave = wave end
			if not before and RebirthRules.Next(d).Met then
				notify(p, "Rebirth unlocked! Upgrade > Rebirth, in the lobby", "success")
				self:Send(p)
			elseif isCoop then
				soloOnlyNote(p, d, wave, nil)
			end
		end
		Stats.Add(p, "Wave", wave)
	end
	local every = GameConfig.Run.CheckpointEvery
	if wave % every == 0 and wave < GameConfig.Run.WavesToClear then
		if not isCoop then
			for _, p in ipairs(Players:GetPlayers()) do self:SaveCheckpoint(p, wave) end
		end
	end
end

-- isCoop: the run had 2+ players (RunManager); a co-op clear unlocks the next world for everyone but doesn't count
-- for the rebirth steps (HighestSoloClearedWorld, RebirthReady; user decision 2026-12-16).
function ProgressionService:RunEnded(state: string, wave: number, isCoop: boolean?)
	if state ~= "Cleared" then return end
	if isCoop == nil then isCoop = RunState:GetAttribute("IsCoop") == true end
	-- clearing a world pays a bonus on top of the run's kill Coins (Coins.ClearBonusFrac)
	local frac = GameConfig.Coins.ClearBonusFrac or 0
	local paid = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local st = RunPlayerService:Get(p)
		local bonus = st and math.floor((st.KillCoins or 0) * frac) or 0
		if bonus > 0 then
			Wallet.Add(p, bonus)
			require(script.Parent.RunStatsService):AddCoins(p, bonus) -- counts in Run Stats' Coins made this run
			paid[p] = bonus
			notify(p, ("World clear bonus! +%s Coins"):format(require(RS.Shared.Util.NumberFormat).Short(bonus)), "coins")
		end
	end
	local order = RunState:GetAttribute("WorldOrder") or 1
	for _, p in ipairs(Players:GetPlayers()) do
		local d = DataService:GetData(p)
		if d then
			local wasUnlocked = d.HighestUnlockedWorld
			local nextW = Worlds.List[order + 1]
			-- world clear ceremony (ClearCeremonyController): the Coins this run paid + the unlock line
			local st = RunPlayerService:Get(p)
			Remotes.WorldCleared:FireClient(p, {
				WorldOrder = order, WorldName = (Worlds.List[order] or {}).Name, Coins = (paid[p] or 0) + (st and st.Earned or 0), Wave = wave,
				NextWorldName = nextW and nextW.Name or nil, NewUnlock = nextW ~= nil and wasUnlocked < order + 1,
			})
			local rebirthBefore = RebirthRules.Next(d).Met
			d.HighestClearedWorld = math.max(d.HighestClearedWorld, order)
			if not isCoop then
				d.HighestSoloClearedWorld = math.max(d.HighestSoloClearedWorld or 0, order)
				if order >= GameConfig.Rebirth.RequiredWorldCleared then d.RebirthReady = true end
			end
			if not rebirthBefore and RebirthRules.Next(d).Met then
				task.delay(6, notify, p, "Rebirth unlocked! Upgrade > Rebirth, in the lobby", "success") -- after the ceremony
			elseif isCoop then
				soloOnlyNote(p, d, wave, order, 6)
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

-- The rebirth steps count solo records only since 2026-12-16. Older saves can't tell solo from co-op, so their records
-- are copied into the solo ones once (SoloRecordsVersion), keeping what they had earned.
function ProgressionService:MigrateSoloRecords(player)
	local d = DataService:GetData(player)
	if not d or (tonumber(d.SoloRecordsVersion) or 0) >= 1 then return end
	d.Stats.HighestSoloWave = math.max(tonumber(d.Stats.HighestSoloWave) or 0, tonumber(d.Stats.HighestWave) or 0)
	d.HighestSoloClearedWorld = math.max(tonumber(d.HighestSoloClearedWorld) or 0, tonumber(d.HighestClearedWorld) or 0)
	d.SoloRecordsVersion = 1
end

-- Items taken out of the game (version 1: the lanterns, user request 2026-12-16 "remove the fucking lanterns"; version 2:
-- the barrels, crates, fences and other props, the braziers and the launch pads, 2026-12-31 "please remove all boring
-- structures like the barrells and lamps and jump pads") leave older saves once a version (RemovedItemsVersion): their entries go from the solo checkpoints' bags and from the Index, and a rarest pull
-- that no longer exists becomes the rarest Index item that does. Checkpoints' placed lists keep theirs (entries there are
-- referenced by position; PlacementService:Restore skips unknown items), and RestoreCheckpoint skips unknown bag items
-- anyway, so this only tidies the save. Index rewards already claimed stay (ClaimedRewards).
-- Version 3: the 88 old turrets, once the new ones are in the game (GameConfig.NewTurrets, 2026-12-31 "replace all previous
-- turrets with these ideas"); not a day earlier, or saves would lose them while they still roll. The ones standing in a
-- checkpoint become new ones when its run goes on (ItemCatalog.StandIn).
local REMOVED_ITEMS_VERSION = GameConfig.NewTurrets and 3 or 2
function ProgressionService:MigrateRemovedItems(player)
	local d = DataService:GetData(player)
	if not d or (tonumber(d.RemovedItemsVersion) or 0) >= REMOVED_ITEMS_VERSION then return end
	local gone = 0
	for _, cp in pairs(d.Checkpoints or {}) do
		if type(cp) == "table" and type(cp.Inventory) == "table" then
			for i = #cp.Inventory, 1, -1 do
				local e = cp.Inventory[i]
				if type(e) == "table" and not ItemCatalog.Get(e.ItemId) then
					table.remove(cp.Inventory, i)
					gone += 1
				end
			end
		end
	end
	local idx = type(d.Index) == "table" and d.Index or nil
	if idx and type(idx.Items) == "table" then
		for id in pairs(idx.Items) do
			if not ItemCatalog.Get(id) then
				idx.Items[id] = nil
				gone += 1
			end
		end
	end
	if idx and type(idx.ItemMutations) == "table" then
		for _, bucket in pairs(idx.ItemMutations) do
			if type(bucket) == "table" then
				for id in pairs(bucket) do
					if not ItemCatalog.Get(id) then bucket[id] = nil end
				end
			end
		end
	end
	local st = d.Stats
	if type(st) == "table" and type(st.RarestPullId) == "string" and st.RarestPullId ~= "" and not ItemCatalog.Get(st.RarestPullId) then
		local best
		for id, n in pairs((idx and idx.Items) or {}) do
			local item = ItemCatalog.Get(id)
			if item and (tonumber(n) or 0) > 0 and (not best or item.Chance > best.Chance) then best = item end
		end
		st.RarestPullId = best and best.Id or ""
		st.RarestPullN = best and best.Chance or 0
		gone += 1
	end
	d.RemovedItemsVersion = REMOVED_ITEMS_VERSION
	if gone > 0 then print(("[ProgressionService] %s: removed items cleared from the save (%d entries)"):format(player.Name, gone)) end
end

-- Every profile owns the start dice (Dice.StartOwned; only Wooden since 2027-01-01, Data.Dice.Start) and has a die
-- equipped that is at least as good as the start die: one that is missing, unknown or weaker is swapped for the best
-- die the save owns. It only ever gives: nothing is taken from a save, so one from the Iron start (2026-12-18 to
-- 2026-12-31) keeps Stone and Iron, and its Iron die stays equipped. Runs on every load (and after an admin RESTORE);
-- the second time it changes nothing, so it needs no version flag. The caller sends the snapshot. Returns true when it
-- changed the save.
function ProgressionService:EnsureStartDice(player)
	local d = DataService:GetData(player)
	local start = Dice.ById[Dice.Start]
	if not d or not start then return false end
	if type(d.OwnedDice) ~= "table" then d.OwnedDice = {} end
	local startOwned, given = Dice.StartOwned(), {}
	for _, die in ipairs(Dice.List) do
		if startOwned[die.Id] and not d.OwnedDice[die.Id] then
			d.OwnedDice[die.Id] = true
			table.insert(given, die.Name)
		end
	end
	local was = d.EquippedDie
	local die = type(was) == "string" and Dice.ById[was] or nil
	local swap = die == nil or die.Luck < start.Luck
	local best = start
	if swap then
		for _, x in ipairs(Dice.List) do
			if d.OwnedDice[x.Id] and x.Luck > best.Luck then best = x end
		end
		d.EquippedDie = best.Id
	end
	if #given == 0 and not swap then return false end
	local parts = {}
	if #given > 0 then table.insert(parts, table.concat(given, ", ") .. " given") end
	if swap then table.insert(parts, ("%s die equipped (was %s)"):format(best.Name, tostring(was or "none"))) end
	print(("[ProgressionService] %s: start dice: %s"):format(player.Name, table.concat(parts, "; ")))
	return true
end

function ProgressionService:Init()
	local RateLimit = require(script.Parent.RateLimit)
	Remotes.ShopRequest.OnServerInvoke = function(player, action, id, expect)
		if not RateLimit(player, "Shop", 0.2) then return false, "Slow down" end
		local ok, a, b = pcall(self.Shop, self, player, action, id, expect)
		if not ok then warn("[ProgressionService] " .. tostring(a)) return false, "Error" end
		return a, b
	end
	Remotes.ProfileRequest.OnServerEvent:Connect(function(player) if RateLimit(player, "Profile", 1) then self:Send(player) end end)
	local function onLoaded(player)
		Wallet.Migrate(player) -- old Cash -> Coins, once (D17)
		self:MigrateSoloRecords(player)
		self:MigrateRemovedItems(player) -- removed items out of old checkpoints and the Index, once a version
		self:MigrateUpgrades(player)
		self:EnsureStartDice(player) -- the start dice where a save lacks them; the Send below shows them and the Luck
		self:CheckIndex(player)
		self:Send(player)
	end
	DataService.ProfileLoaded.Event:Connect(function(player) onLoaded(player) end)
	for player in pairs(DataService.Profiles) do task.spawn(onLoaded, player) end
end

return ProgressionService
