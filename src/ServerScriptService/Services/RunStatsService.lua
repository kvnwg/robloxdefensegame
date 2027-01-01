-- RunStatsService: this run's numbers for the Run Stats panel (user request 2026-12-16, in the place of the removed
-- Run Shop): your Luck right now and what it is made of, Coins made, kills, bosses, rolls, deaths, your best pull,
-- and every turret's damage done.
--   Turret damage: each placed turret gets a record (obj.RunStat). TurretService adds the damage that landed (never
--   more than the health the monster had left) and the kills to it on every hit. The record follows the turret when
--   it is moved, falls or is picked up and placed again (its bag entry keeps RunStatId), and it stays after the turret
--   is sold or destroyed, so "strongest turret so far" means the whole run.
--   The select card (SelectController, user request 2026-12-19: Range replaced by the damage dealt) reads a placed
--   turret's record as the model attribute DamageDealt. attach writes it as soon as the turret is placed or rebuilt
--   (moved, swapped, fallen, dropped, mounted again, placed again from the bag), so it shows its kept total at once;
--   after that syncDealt writes it at most every Data.RunStats.DealtSyncSeconds, and only when it changed, because a
--   horde can land hundreds of hits a second.
--   Done together (GameConfig.Combos): rec.With[item id] = how much of its damage a turret did with that turret or room
--   (Services.Combos Book). The one it did the most with goes on its model as DealtWith = "<item id>|<damage>" (the
--   select card: "260K of it with ..."), the best pair of all your turrets into the snapshot (Pair).
--   Everything starts from zero when a run starts (RunManager calls Reset) and stays readable after the run ends,
--   until the next one.
-- Remote RunStats (RemoteEvent): the open panel sends "Get" about once a second (Data.RunStats.RefreshSeconds); the
-- server answers that player with a snapshot (at most every MinRequestGap seconds). DEBUG "Run stats" prints
-- everyone's numbers to the Output (Print).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local CFG = require(Data:WaitForChild("RunStats"))
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Dice = require(Data:WaitForChild("Dice"))
local Worlds = require(Data:WaitForChild("Worlds"))
local Monetization = require(Data:WaitForChild("Monetization"))
local Mutations = require(Data:WaitForChild("Mutations"))
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local NumberFormat = require(RS.Shared.Util.NumberFormat)

local DataService = require(script.Parent.DataService)
local LuckService = require(script.Parent.LuckService)
local RunPlayerService = require(script.Parent.RunPlayerService)
local EnemyService = require(script.Parent.EnemyService)
local PlacementService = require(script.Parent.PlacementService)
local CoinDropService = require(script.Parent.CoinDropService)
local Stats = require(script.Parent.Stats)
local RateLimit = require(script.Parent.RateLimit)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")

local RunStatsService = {}

local run = nil     -- this run's totals; nil before the first run
local people = {}   -- [UserId] = one player's numbers (kept when they leave, for Print)
local turrets = {}  -- [RunStatId] = { Id, OwnerId, ItemId, Mutation, Damage, Kills, Live, With }
local inited = false

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

-- a player's numbers for this run (made on first use; nil when no run has started yet)
local function rowOf(player)
	if not run or typeof(player) ~= "Instance" or not player:IsA("Player") then return nil end
	local r = people[player.UserId]
	if not r then
		r = { Name = player.Name, UserId = player.UserId, Coins = 0, Kills = 0, Rolls = 0, Deaths = 0, Best = nil }
		people[player.UserId] = r
	end
	return r
end

local function mutationOf(m)
	return (type(m) == "string" and m ~= "") and m or nil
end

---------------------------------------------------------------- turret records
local DEALT_ATTR = "DamageDealt" -- model attribute: the damage a placed turret has dealt this run (the select card)

local WITH_ATTR = "DealtWith"

-- with whom it did the most, and how much (nil: nothing yet)
local function bestWith(rec)
	local best, most
	for id, d in pairs(rec.With or {}) do
		if d >= 1 and ItemCatalog.ById[id] and (not most or d > most or d == most and id < best) then best, most = id, d end
	end
	return best, most and math.min(most, rec.Damage)
end

-- Puts a placed turret's damage done on its model, if it changed. NaN is never written (it never equals itself, so it
-- would be sent again every time).
local function writeDealt(obj)
	local rec, model = obj.RunStat, obj.Model
	if type(rec) ~= "table" or typeof(model) ~= "Instance" or not model.Parent then return end
	local d = tonumber(rec.Damage) or 0
	if d ~= d then return end
	if model:GetAttribute(DEALT_ATTR) ~= d then model:SetAttribute(DEALT_ATTR, d) end
	local id, n = bestWith(rec)
	local with = id and ("%s|%.0f"):format(id, n) or nil
	if model:GetAttribute(WITH_ATTR) ~= with then model:SetAttribute(WITH_ATTR, with) end
end

-- Every placed turret's damage done onto its model (the loop in Init runs it every DealtSyncSeconds). The hits
-- themselves only add to the records (TurretService), so the attribute changes a few times a second per turret at
-- most, however many monsters a turret hits.
local function syncDealt()
	if not run then return end
	for _, obj in pairs(PlacementService:GetAll()) do
		if obj.RunStat then writeDealt(obj) end
	end
end

RunStatsService.Sync = syncDealt -- (tests)

-- A turret was placed (also after a move, a fall or a drop): give it its record. The id is the bag entry's
-- RunStatId (written on the first placement, from the entry's Uid), so a turret placed again keeps its numbers.
local function attach(obj)
	if not run or type(obj) ~= "table" or obj.Category ~= "Turret" then return end
	local owner = obj.Owner
	if typeof(owner) ~= "Instance" then return end
	local e = type(obj.Entry) == "table" and obj.Entry or nil
	local id = e and (e.RunStatId or e.Uid)
	if type(id) ~= "string" or id == "" then id = HttpService:GenerateGUID(false) end
	if e then e.RunStatId = id end
	local rec = turrets[id]
	if not rec then
		rec = {
			Id = id, OwnerId = owner.UserId, ItemId = (obj.Item and obj.Item.Id) or (e and e.ItemId),
			Mutation = mutationOf(e and e.Mutation), Damage = 0, Kills = 0, Live = 0,
		}
		turrets[id] = rec
	end
	rec.Live += 1 -- a fall builds the new turret before it removes the old one, so this is a count
	obj.RunStat = rec
	writeDealt(obj) -- at once: a turret moved, rebuilt or placed again shows the total it kept
	-- its card's kills come back with it too (a pick-up and place again, or a swap back, started them at 0 while the
	-- damage it had dealt was kept: "625 dealt · 0 kills")
	if rec.Kills > (tonumber(obj.Kills) or 0) then
		obj.Kills = rec.Kills
		if obj.Model and obj.Model.Parent then obj.Model:SetAttribute("Kills", obj.Kills) end
	end
end

local function detach(obj)
	local rec = type(obj) == "table" and obj.RunStat
	if type(rec) == "table" then rec.Live = math.max(0, rec.Live - 1) end
end

local function byDamage(a, b)
	if a.Damage ~= b.Damage then return a.Damage > b.Damage end
	if a.Kills ~= b.Kills then return a.Kills > b.Kills end
	return a.Id < b.Id
end

-- one player's turret records with any damage or kills, strongest first; and the player's total damage
local function turretsOf(userId)
	local list, total = {}, 0
	for _, rec in pairs(turrets) do
		if rec.OwnerId == userId then
			total += rec.Damage
			if rec.Damage > 0 or rec.Kills > 0 then table.insert(list, rec) end
		end
	end
	table.sort(list, byDamage)
	return list, total
end

-- where a turret record's turret is now: "Placed", "Bag" or "Gone" (sold, deleted or destroyed)
local function whereOf(rec, player)
	if rec.Live > 0 then return "Placed" end
	local s = player and RunPlayerService:Get(player)
	if s then
		for _, e in ipairs(s.Inventory) do
			if e.RunStatId == rec.Id then return "Bag" end
		end
	end
	return "Gone"
end

---------------------------------------------------------------- Luck
-- Luck right now: the Luck before the chain (as the roll bar's Luck chip shows it), the chain of Luck badges waiting
-- for the next roll, and what the Luck is made of (each factor a multiplier; a boost not named here shows as "Other").
local function luckOf(player)
	local s = RunPlayerService:Get(player)
	local runMult = s and s.LuckMult or 1
	local chain = s and s.Chain or 1
	local base = LuckService:GetLuck(player, runMult)
	local minShown = CFG.MinPartShown or 1.005
	local parts, known = {}, 1
	local function add(key, name, mult, tier, always)
		mult = tonumber(mult) or 1
		if mult ~= mult or mult <= 0 then return end
		known *= mult
		if always or mult >= minShown or mult <= 1 / minShown then
			table.insert(parts, { Key = key, Name = name, Mult = mult, Tier = tier })
		end
	end
	if RunState:GetAttribute("IsCoop") == true then
		-- co-op: everyone starts from the world's preset; personal boosts don't count (D5)
		local w = Worlds.List[tonumber(RunState:GetAttribute("WorldOrder")) or 1] or Worlds.List[1]
		add("Coop", "Co-op start", w and w.CoopPreset and w.CoopPreset.Luck or 1, nil, true)
	else
		local d = DataService:GetData(player)
		if d then
			local die = Dice.ById[d.EquippedDie] or Dice.ById[Dice.Start] or Dice.List[1]
			add("Die", die.Name .. " die", die.Luck, die.Rarity, true)
			add("Upgrades", "Upgrades", 1 + LuckService:UpgradeValue(player, "Luck"))
			add("Rebirths", "Rebirths", (1 + (GameConfig.Rebirth.LuckPerRebirth or 0) * (tonumber(d.Rebirths) or 0))
				* (1 + LuckService:RebirthStat(player, "Luck")))
			add("Index", "Index", d.IndexLuckMult or 1)
			add("Potions", "Potions", LuckService:BoostMult(player, "LuckMult"))
			add("Passes", "Passes", Monetization.PassMult(d.OwnedPasses, "LuckMult"))
		end
	end
	add("Augments", "Augments", runMult)
	local other = known > 0 and base / known or 1
	if other == other and math.abs(other - 1) > 0.005 then
		table.insert(parts, { Key = "Other", Name = "Other boosts", Mult = other })
	end
	return { Base = base, Chain = chain, Total = base * chain, Parts = parts }
end

---------------------------------------------------------------- snapshot
local function snapshot(player)
	local out = { Now = serverNow() }
	local r = rowOf(player)
	if not r then return out end -- no run has started yet
	out.Run = {
		World = run.World, Wave = run.Wave, Coop = run.Coop, Players = run.PlayerCount,
		Started = run.StartedAt, Ended = run.EndedAt, Result = run.Result,
	}
	out.Luck = luckOf(player)
	out.Coins = r.Coins
	out.Ground = CoinDropService.GroundTotal and CoinDropService:GroundTotal(player) or 0
	out.Kills, out.Rolls, out.Deaths = r.Kills, r.Rolls, r.Deaths
	out.TeamKills, out.Bosses = run.Kills, run.Bosses
	local list, damage = turretsOf(player.UserId)
	local team = 0
	for _, rec in pairs(turrets) do team += rec.Damage end
	out.Damage, out.TeamDamage = damage, team
	out.Top = {}
	for i = 1, math.min(#list, CFG.TopTurrets or 3) do
		local rec = list[i]
		out.Top[i] = { ItemId = rec.ItemId, Mutation = rec.Mutation, Damage = rec.Damage, Kills = rec.Kills, Where = whereOf(rec, player) }
	end
	-- the two of yours that did the most together
	for _, rec in ipairs(list) do
		local id, n = bestWith(rec)
		if id and (not out.Pair or n > out.Pair.Damage) then
			out.Pair = { ItemId = rec.ItemId, Mutation = rec.Mutation, With = id, Damage = n }
		end
	end
	if r.Best then
		out.Best = { ItemId = r.Best.ItemId, Mutation = r.Best.Mutation, Chance = r.Best.Chance }
	end
	return out
end

-- this run's numbers for one player (nil before the first run)
function RunStatsService:Get(player)
	if not rowOf(player) then return nil end
	return snapshot(player)
end

---------------------------------------------------------------- hooks from other services
local function mutationMult(id)
	local m = id and Mutations.ById[id]
	return m and m.Multiplier or 1
end

local function consider(r, itemId, mutation)
	local item = type(itemId) == "string" and ItemCatalog.Get(itemId)
	if not item then return end
	local n = tonumber(item.Chance) or 0
	mutation = mutationOf(mutation)
	local b = r.Best
	if not b or n > b.Chance or (n == b.Chance and mutationMult(mutation) > mutationMult(b.Mutation)) then
		r.Best = { ItemId = item.Id, Mutation = mutation, Chance = n }
	end
end

-- RollService: an item was rolled (twin = the Double Roll pass's second item, or nil). Keeps the rarest pull of
-- the run by the item's own odds ("1 in N" at no Luck, as every roll shows its odds); a better mutation wins a tie.
function RunStatsService:Pulled(player, itemId, mutation, twin)
	local r = rowOf(player)
	if not r then return end
	consider(r, itemId, mutation)
	if type(twin) == "table" then consider(r, twin.ItemId, twin.Mutation) end
end

-- Coins paid outside RunPlayerService:AddCoins (the world clear bonus, ProgressionService).
function RunStatsService:AddCoins(player, amount)
	local r = rowOf(player)
	amount = tonumber(amount)
	if r and amount and amount > 0 and amount == amount then r.Coins += amount end
end

---------------------------------------------------------------- run start / end
-- A run starts: every number goes back to zero.
function RunStatsService:Reset()
	if not inited then self:Init() end
	table.clear(people)
	table.clear(turrets)
	run = {
		StartedAt = serverNow(),
		World = tostring(RunState:GetAttribute("WorldName") or ""),
		Coop = RunState:GetAttribute("IsCoop") == true,
		PlayerCount = tonumber(RunState:GetAttribute("Players")) or #Players:GetPlayers(),
		Wave = tonumber(RunState:GetAttribute("Wave")) or 0,
		Kills = 0, Bosses = 0,
	}
	for _, p in ipairs(Players:GetPlayers()) do rowOf(p) end
	-- turrets already standing (normally none: a run start clears the map first)
	for _, obj in pairs(PlacementService:GetAll()) do
		obj.RunStat = nil
		attach(obj)
	end
end

---------------------------------------------------------------- DEBUG
-- exact numbers for the Output (the panel shows them short, e.g. 12,345 as 12.3K)
local function exact(n): string
	n = tonumber(n) or 0
	if n ~= n then return "NaN" end
	if math.abs(n) < 1e15 then return NumberFormat.Commas(math.floor(n + 0.5)) end
	return ("%.4e"):format(n)
end

local function itemName(itemId, mutation)
	local item = itemId and ItemCatalog.Get(itemId)
	local name = item and item.Name or tostring(itemId)
	if mutation then name = mutation .. " " .. name end
	return name
end

-- DEBUG "Run stats": every player's numbers for this run, to the Output.
function RunStatsService:Print()
	if not run then
		print("[RunStats] no run has started yet")
		return
	end
	local secs = math.max(0, math.floor((run.EndedAt or serverNow()) - run.StartedAt + 0.5))
	print(("[RunStats] %s, wave %d, %s, %d player(s), time %d:%02d%s. Team kills %s, bosses %s"):format(
		run.World, run.Wave, run.Coop and "co-op" or "solo", run.PlayerCount, secs // 60, secs % 60,
		run.Result and (", ended: " .. run.Result) or "", exact(run.Kills), exact(run.Bosses)))
	for userId, r in pairs(people) do
		local p = Players:GetPlayerByUserId(userId)
		local luckText = "(left the game)"
		local ground = 0
		if p then
			local L = luckOf(p)
			local bits = {}
			for _, part in ipairs(L.Parts) do table.insert(bits, ("%s x%.6g"):format(part.Name, part.Mult)) end
			local made = #bits > 0 and (" (" .. table.concat(bits, ", ") .. ")") or ""
			luckText = ("Luck x%.6g%s, chain x%.6g, next roll x%.6g"):format(L.Base, made, L.Chain, L.Total)
			ground = CoinDropService.GroundTotal and CoinDropService:GroundTotal(p) or 0
		end
		local list, damage = turretsOf(userId)
		local best = r.Best and ("%s (1 in %s)"):format(itemName(r.Best.ItemId, r.Best.Mutation), exact(r.Best.Chance)) or "none"
		print(("[RunStats] %s: %s"):format(r.Name, luckText))
		print(("[RunStats] %s: Coins made %s (%s on the ground), kills %s, rolls %s, deaths %s, turret damage %s, best pull %s"):format(
			r.Name, exact(r.Coins), exact(ground), exact(r.Kills), exact(r.Rolls), exact(r.Deaths), exact(damage), best))
		for i = 1, math.min(#list, CFG.TopTurrets or 3) do
			local rec = list[i]
			print(("[RunStats] %s:   #%d %s: damage %s, kills %s, %s"):format(
				r.Name, i, itemName(rec.ItemId, rec.Mutation), exact(rec.Damage), exact(rec.Kills), whereOf(rec, p)))
		end
	end
end

---------------------------------------------------------------- init
function RunStatsService:Init()
	if inited then return end
	inited = true

	local remote = Remotes:FindFirstChild("RunStats")
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "RunStats"
		remote.Parent = Remotes
	end
	remote.OnServerEvent:Connect(function(player, what)
		if what ~= "Get" then return end
		if not RateLimit(player, "RunStats", CFG.MinRequestGap or 0.5) then return end
		local ok, snap = pcall(snapshot, player)
		if ok then
			remote:FireClient(player, snap)
		else
			warn("[RunStatsService] " .. tostring(snap))
		end
	end)

	-- kills: the team's, and each player's (the owner of the turret that killed it)
	EnemyService.Died.Event:Connect(function(enemyState, killed, source)
		if not killed or not run or run.EndedAt then return end
		run.Kills += 1
		if type(enemyState) == "table" and type(enemyState.Data) == "table" and enemyState.Data.IsBoss == true then
			run.Bosses += 1
		end
		local r = rowOf(type(source) == "table" and source.Player or nil)
		if r then r.Kills += 1 end
	end)

	-- Coins made (every Coin a run pays through RunPlayerService:AddCoins) and rolls
	Stats.On(function(player, key, value)
		if key ~= "Coins" and key ~= "Rolls" then return end
		local r = rowOf(player)
		if not r then return end
		if key == "Coins" then r.Coins += value else r.Rolls += value end
	end)

	PlacementService:OnAdded(attach)
	PlacementService:OnRemoved(detach)

	-- the select card's damage number (attribute DamageDealt): at most every DealtSyncSeconds per turret
	task.spawn(function()
		local gap = math.clamp(tonumber(CFG.DealtSyncSeconds) or 0.3, 0.1, 2)
		while true do
			task.wait(gap)
			local ok, err = pcall(syncDealt)
			if not ok then warn("[RunStatsService] DamageDealt: " .. tostring(err)) end
		end
	end)

	-- the wave reached; one jumped to (Services.WaveGamble) counts once it is beaten
	local function waveReached()
		if run and not run.EndedAt and (tonumber(RunState:GetAttribute("GambleWave")) or 0) <= 0 then
			run.Wave = math.max(run.Wave, tonumber(RunState:GetAttribute("Wave")) or 0)
		end
	end
	RunState:GetAttributeChangedSignal("Wave"):Connect(waveReached)
	RunState:GetAttributeChangedSignal("GambleWave"):Connect(waveReached)
	RunState:GetAttributeChangedSignal("State"):Connect(function()
		local st = RunState:GetAttribute("State")
		if run and not run.EndedAt and (st == "GameOver" or st == "Cleared" or st == "Idle") then
			run.EndedAt = serverNow()
			run.Result = st == "Idle" and "Stopped" or st
		end
	end)

	-- deaths while the run is being played
	local function onCharacter(player, character)
		local hum = character:WaitForChild("Humanoid", 10)
		if not hum then return end
		hum.Died:Connect(function()
			local st = RunState:GetAttribute("State")
			if run and not run.EndedAt and (st == "Wave" or st == "Intermission" or st == "AugmentPick") then
				local r = rowOf(player)
				if r then r.Deaths += 1 end
			end
		end)
	end
	local function onPlayer(player)
		player.CharacterAdded:Connect(function(ch) onCharacter(player, ch) end)
		if player.Character then task.spawn(onCharacter, player, player.Character) end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do onPlayer(p) end
end

return RunStatsService
