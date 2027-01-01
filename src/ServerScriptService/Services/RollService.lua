-- RollService: handles roll, sell and settings requests. All rolling happens on the server.
-- Order of a roll: Luck multiplier (D2) -> item (D1) with mutation + trait.
-- Auto Roll (D3) is free: a loop rolls for every player with the AutoRollOn attribute (saved in
-- Settings.AutoRollOn, default GameConfig.AutoRoll.DefaultOn), once per RevealSeconds + GapSeconds.
-- Big pulls are announced to the server (>= 1 in 1M for that player) and to every server
-- through MessagingService (>= 1 in 1B).
-- Shop (user requests 2026-12-15): a Jackpot spin queued with QueueJackpot replaces the next roll's multiplier step
-- with a x1000 (Mega x10,000) Luck badge, so the item after it is rolled with that Luck (chain rules, D2). With the
-- Double Roll pass every item roll gives two items: the rarer one is the main result, the other rides along as
-- RollResult.Twin (RevealController shows it beside the slot).
-- Rolling only during waves (user requests 2026-12-16, Shared.Util.RollGate): every roll (Auto Roll, a roll request,
-- a Jackpot) happens only while a wave is fought (RunState WaveLive). Before the first wave of a run each player gets
-- the First Round Buff: GameConfig.AutoRoll.FirstRoundRolls rolls (player attribute FirstRoundRolls counts them down;
-- nil once the first wave starts). The Nonstop Rolling pass (KeepRolling) rolls between waves too. A Jackpot that
-- was already on its way when the wave ended still finishes.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local MessagingService = game:GetService("MessagingService")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Mutations = require(Data:WaitForChild("Mutations"))
local Traits = require(Data:WaitForChild("Traits"))
local RollMultipliers = require(Data:WaitForChild("RollMultipliers"))
local Monetization = require(Data:WaitForChild("Monetization"))
local Util = RS.Shared:WaitForChild("Util")
local RollMath = require(Util:WaitForChild("RollMath"))
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local CastleTough = require(Util:WaitForChild("CastleTough"))
local PullMoment = require(Util:WaitForChild("PullMoment"))
local RollGate = require(Util:WaitForChild("RollGate"))
local WaveGambleRules = require(Util:WaitForChild("WaveGambleRules"))

local DataService = require(script.Parent.DataService)
local LuckService = require(script.Parent.LuckService)
local RunPlayerService = require(script.Parent.RunPlayerService)
local AugmentService = require(script.Parent.AugmentService)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")

local GLOBAL_TOPIC = "BigPulls"

local RollService = {}
local rng = Random.new()

local function notify(player, text, kind)
	Remotes.Notify:FireClient(player, text, kind or "info")
end

local function runActive()
	local s = RunState:GetAttribute("State")
	return s == "Intermission" or s == "Wave"
end

-- First Round Buff and the roll gate (RollGate). buff[player] = rolls left while the buff is open (before the first
-- wave of a run), mirrored to the player attribute FirstRoundRolls.
local buffOpen = false
local buff = {}
local noteAt = {} -- player -> os.clock() of the last "rolling waits" message
local rollLog = false -- Studio DEBUG "Roll log": one Output line per roll with the wave state (SetLog)
local logCount = {} -- player -> rolls this run (for the log)

local function setBuff(player, n)
	buff[player] = n
	if player.Parent then player:SetAttribute("FirstRoundRolls", n) end
end

local function nonstop(player)
	local d = DataService:GetData(player)
	return d ~= nil and Monetization.PassHas(d.OwnedPasses, "KeepRolling")
end

local BREAK_NOTES = {
	Break = "Rolls happen during waves: start the next wave to keep rolling",
	BuffUsed = "First Round Buff used up: rolling goes on when wave %d starts",
}
-- the wave the buff's break leads to: wave 1, or the next one after a checkpoint CONTINUE (the texts said "wave 1"
-- there too until 2026-12-17)
local function nextWave()
	return WaveGambleRules.NextWave(RunState) -- (a wave gamble's jump: the wave jumped to)
end
local function breakNote(player, why)
	local t = os.clock()
	if t - (noteAt[player] or -1e9) < (GameConfig.AutoRoll.BreakNoteSeconds or 4) then return end
	noteAt[player] = t
	notify(player, (BREAK_NOTES[why] or BREAK_NOTES.Break):format(nextWave()), "info")
end

local function logLine(text)
	print(("[RollLog] t=%.2f %s"):format(workspace:GetServerTimeNow() % 10000, text))
end
local function logRoll(player, why, auto)
	if not rollLog then return end
	logCount[player] = (logCount[player] or 0) + 1
	logLine(("%s roll #%d  state=%s wave=%s live=%s via=%s buffLeft=%s auto=%s"):format(player.Name, logCount[player],
		tostring(RunState:GetAttribute("State")), tostring(RunState:GetAttribute("Wave")),
		tostring(RunState:GetAttribute("WaveLive") == true), tostring(why), tostring(buff[player]), tostring(auto == true)))
end

local function sellValue(item, mutation)
	local s = GameConfig.Selling
	return math.max(1, math.floor(s.SellBase * item.Chance ^ s.SellExponent * (mutation and mutation.Multiplier or 1)))
end

local function announce(player, item, mutation, effective)
	local r = GameConfig.Reveal
	if effective < (r.ServerAnnounceAt or r.CutsceneAt) then return end -- the cutscene starts at 1K, the server message at 1M (D18)
	local payload = {
		PlayerName = player.DisplayName, ItemName = item.Name, Rarity = item.Rarity,
		Chance = item.Chance, -- shown in the message: the item's own odds at no Luck (user request 2026-12-16)
		EffectiveOdds = effective, Mutation = mutation and mutation.Name or nil, Scope = "server",
	}
	Remotes.Announce:FireAllClients("BigPull", payload)
	if effective >= r.GlobalAnnounceAt then
		local msg = table.clone(payload)
		msg.Scope = "global"
		msg.JobId = game.JobId
		task.spawn(function()
			local ok, err = pcall(function() MessagingService:PublishAsync(GLOBAL_TOPIC, msg) end)
			if not ok then warn("[RollService] Global announce failed: " .. tostring(err)) end
		end)
	end
end

-- Returns isNewItem, isNewMutation, isNewTrait (first time in the Index; client shows "+1 Index entry!").
local function recordIndex(player, item, mutation, trait)
	local data = DataService:GetData(player)
	if not data then return false, false, false end
	local newItem = (data.Index.Items[item.Id] or 0) == 0
	local newMut = mutation ~= nil and (data.Index.Mutations[mutation.Id] or 0) == 0
	local newTrait = (data.Index.Traits[trait.Id] or 0) == 0
	data.Index.Items[item.Id] = (data.Index.Items[item.Id] or 0) + 1
	if mutation then data.Index.Mutations[mutation.Id] = (data.Index.Mutations[mutation.Id] or 0) + 1 end
	-- per-item mutation collection (Index panel mutation tabs): ItemMutations[mutationId][itemId] = count
	if mutation then
		data.Index.ItemMutations = data.Index.ItemMutations or {}
		local bucket = data.Index.ItemMutations[mutation.Id] or {}
		data.Index.ItemMutations[mutation.Id] = bucket
		bucket[item.Id] = (bucket[item.Id] or 0) + 1
	end
	data.Index.Traits[trait.Id] = (data.Index.Traits[trait.Id] or 0) + 1
	data.Stats.TotalRolls += 1
	-- rarest pull ever (lobby leaderboard, LeaderboardService reads it)
	if item.Chance > (data.Stats.RarestPullN or 0) then
		data.Stats.RarestPullN = item.Chance
		data.Stats.RarestPullId = item.Id
	end
	return newItem, newMut, newTrait
end

-- Performs one roll. Returns true if a roll happened.
function RollService:Roll(player, auto: boolean)
	local s = RunPlayerService:Get(player)
	if not s or not runActive() then return false end
	-- only during waves, the First Round Buff or with Nonstop Rolling; a Jackpot already on its way finishes
	local allowed, why = self:CanRoll(player)
	if not allowed then
		if not (s.PendingJackpot or s.JackpotRoll) then
			if not auto then breakNote(player, why) end
			return false
		end
		why = "Jackpot"
	end
	local reveal = LuckService:RevealSeconds(player)
	local gap = auto and reveal + (GameConfig.AutoRoll.GapSeconds or 0) or reveal * 0.95
	if os.clock() - s.LastRoll < gap then return false end
	if not require(script.Parent.CoopService):CanUseTerminal(player) then
		if auto then return false end
		notify(player, "Co-op: roll at the ROLL STATION in the base", "error")
		return false
	end
	local cost = RunPlayerService:RollCost(player)
	local free = (s.FreeRolls or 0) > 0
	if free then cost = 0 end
	if RunPlayerService:Coins(player) < cost then
		if not auto then notify(player, "Not enough Coins", "error") end
		return false
	end
	-- a full bag never stops rolling: after the roll the weakest item is deleted, for no Coins (see DiscardOverflow)
	if free then
		s.FreeRolls -= 1
		player:SetAttribute("FreeRolls", s.FreeRolls)
	else
		RunPlayerService:SpendCoins(player, cost)
	end
	s.LastRoll = os.clock()
	if why == "Buff" then setBuff(player, RollGate.Spend(buff[player], why)) end
	logRoll(player, why, auto)
	local Stats = require(script.Parent.Stats)
	Stats.Add(player, "Rolls", 1)

	-- A queued Jackpot spin (QueueJackpot): this roll slams its Luck badge into the slot, and the next roll is an
	-- item (never a Luck badge) at the Luck x the chain x the jackpot. The charge is used by that item roll.
	local queued = s.PendingJackpot
	if queued then
		s.PendingJackpot = nil
		local J = Monetization.Jackpots[queued]
		local d = DataService:GetData(player)
		if J and d and d.Jackpots and (d.Jackpots[queued] or 0) > 0 then
			s.JackpotRoll = queued
			player:SetAttribute("LuckChain", s.Chain * J.Mult) -- shown in the roll UI; the item roll applies it
			Remotes.RollResult:FireClient(player, {
				Kind = "Multiplier", Auto = auto, Multiplier = J.Mult, ChainAfter = s.Chain * J.Mult, Jackpot = queued,
			})
			notify(player, ("%s! x%s Luck on this roll"):format(J.Name, J.Mult >= 10000 and "10,000" or "1,000"), "success")
			return true
		end
	end
	local jackpotTier = s.JackpotRoll
	local jp = jackpotTier and Monetization.Jackpots[jackpotTier] or nil
	if jackpotTier then
		s.JackpotRoll = nil
		local d = DataService:GetData(player)
		if jp and d and d.Jackpots and (d.Jackpots[jackpotTier] or 0) > 0 then
			d.Jackpots[jackpotTier] -= 1
			player:SetAttribute(jp.Attr, d.Jackpots[jackpotTier])
		else
			jp = nil
		end
	end

	-- D2 multiplier chain (not on a jackpot's item roll)
	local mult = not jp and RollMath.RollMultiplier(rng) or nil
	if mult then
		s.Chain = math.min(s.Chain * mult.Multiplier, RollMultipliers.MaxChainMultiplier)
		player:SetAttribute("LuckChain", s.Chain)
		Remotes.RollResult:FireClient(player, {
			Kind = "Multiplier", Auto = auto, Multiplier = mult.Multiplier, Chance = mult.Chance, ChainAfter = s.Chain,
		})
		return true
	end

	-- D1 item at the full chained Luck (x the jackpot). A jackpot pull is judged for the reveal and the announcements
	-- at the Luck without the jackpot, so a great hit still gets its SURGE / CATACLYSM.
	local base = LuckService:GetLuck(player, s.LuckMult) * s.Chain
	local luck = base * (jp and jp.Mult or 1)
	s.Chain = 1
	player:SetAttribute("LuckChain", 1)
	local pool = ItemCatalog.PoolForWorld(RunState:GetAttribute("WorldOrder") or 1)
	local item = RollMath.RollItem(pool, luck, rng)
	-- Double Roll pass: a second item at the same Luck; the rarer of the two leads
	local twin = nil
	local d = DataService:GetData(player)
	if d and Monetization.PassMult(d.OwnedPasses, "Rolls") >= 2 then
		twin = RollMath.RollItem(pool, luck, rng)
		if twin.Chance > item.Chance then item, twin = twin, item end
	end
	local forced = jp and RollMath.EffectiveOdds(item.Chance, base) or nil
	return RollService:GiveItem(player, s, item, luck, auto, forced, twin, jp and { JudgeLuck = base, Jackpot = jackpotTier } or nil)
end

-- May this player roll now? (Shared.Util.RollGate) Returns ok, why ("Wave" / "Nonstop" / "Buff" or, refused,
-- "Break" / "BuffUsed" / "NoRun").
function RollService:CanRoll(player)
	return RollGate.Check({
		State = RunState:GetAttribute("State"),
		WaveLive = RunState:GetAttribute("WaveLive"),
		Nonstop = nonstop(player),
		BuffLeft = buff[player],
	})
end

-- RunManager: a run starts (fresh or from a checkpoint): every player gets the First Round Buff.
function RollService:OpenFirstRoundBuff()
	buffOpen = true
	table.clear(buff)
	table.clear(logCount)
	local n = math.max(0, math.floor(GameConfig.AutoRoll.FirstRoundRolls or 0))
	for _, p in ipairs(Players:GetPlayers()) do setBuff(p, n) end
	if rollLog then logLine(("First Round Buff open: %d rolls each"):format(n)) end
end

-- RunManager: the first wave starts, or the run ends: unused First Round Buff rolls are gone.
function RollService:CloseFirstRoundBuff()
	local was = buffOpen
	buffOpen = false
	table.clear(buff)
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("FirstRoundRolls") ~= nil then p:SetAttribute("FirstRoundRolls", nil) end
	end
	if was and rollLog then logLine("First Round Buff closed") end
end

-- Is this player still rolling their First Round Buff? (the buff is open, rolls are left, and they are spent: a
-- Nonstop owner's rolls in the break don't use it). Such rolls go on even with AUTO paused (2026-12-18).
local function buffRolling(player)
	return buffOpen and (buff[player] or 0) > 0 and not nonstop(player)
end

-- RunManager: First Round Buff rolls still to come, summed over the players who are rolling them now. The run's
-- first wave waits while it is above 0 (user request 2026-12-18, "the start of every map needs 20 rolls or else how
-- tf will someone play"). A co-op player away from the ROLL STATION can't roll there, so they don't hold the others.
function RollService:BuffHold()
	if not buffOpen then return 0 end
	local CoopService = require(script.Parent.CoopService)
	local n = 0
	for _, p in ipairs(Players:GetPlayers()) do
		if buffRolling(p) and RunPlayerService:Get(p) and CoopService:CanUseTerminal(p) then
			n += buff[p]
		end
	end
	return n
end

-- Studio DEBUG "Buff 20 / 5 / 0": the First Round Buff at n rolls for every player (nil = the full buff).
function RollService:SetFirstRoundRolls(n)
	buffOpen = true
	n = math.clamp(math.floor(tonumber(n) or GameConfig.AutoRoll.FirstRoundRolls or 0), 0, 1000)
	for _, p in ipairs(Players:GetPlayers()) do setBuff(p, n) end
	if rollLog then logLine(("First Round Buff set to %d"):format(n)) end
end

-- Studio DEBUG "Roll log": print every roll with the wave state (on = nil toggles). Returns the new setting.
function RollService:SetLog(on)
	if on == nil then on = not rollLog end
	rollLog = on == true
	print("[RollLog] " .. (rollLog and "on: one line per roll, plus wave starts and ends" or "off"))
	return rollLog
end

-- Queue a Jackpot spin (Monetization.Jackpots tier) for the player's next roll. Rolls at once when the pacing allows,
-- else the next roll (Auto Roll or a retry here for up to 6 s) picks it up. Returns ok, message.
function RollService:QueueJackpot(player, tier)
	local J = Monetization.Jackpots[tier]
	local s = RunPlayerService:Get(player)
	local d = DataService:GetData(player)
	if not J or not d then return false, "Bad request" end
	if not s or not runActive() then return false, "Use it during a run" end
	-- co-op ignores personal boosts (D5): the spins stay saved for a solo run
	if RunState:GetAttribute("IsCoop") == true then return false, "Jackpots work in solo runs (kept for later)" end
	if ((d.Jackpots or {})[tier] or 0) <= 0 then return false, "No " .. J.Name .. " spins left" end
	if s.PendingJackpot or s.JackpotRoll then return false, "A Jackpot is already on its way" end
	-- rolls happen during waves (RollGate); a Jackpot is two rolls (its badge, then the item), so before the first
	-- wave it needs two First Round Buff rolls
	local allowed, why = self:CanRoll(player)
	if not allowed then
		return false, why == "BuffUsed" and ("First Round Buff used up: use it when wave %d starts"):format(nextWave())
			or "Jackpots roll during waves: start the next wave"
	end
	if why == "Buff" and (buff[player] or 0) < 2 then
		return false, ("Not enough First Round Buff rolls left: use it when wave %d starts"):format(nextWave())
	end
	s.PendingJackpot = tier
	task.spawn(function()
		-- two rolls as soon as the pacing allows (a rare-pull cutscene can hold it for ~10 s): the badge, then the
		-- item; Auto Roll may make either of them first
		local t0 = os.clock()
		while (s.PendingJackpot == tier or s.JackpotRoll == tier) and player.Parent and runActive() and os.clock() - t0 < 25 do
			if os.clock() - s.LastRoll >= LuckService:RevealSeconds(player) * 0.95 then
				if not self:Roll(player, false) then task.wait(0.1) end
			else
				task.wait(0.05)
			end
		end
		if s.PendingJackpot == tier or s.JackpotRoll == tier then
			s.PendingJackpot, s.JackpotRoll = nil, nil -- not rolled (the run ended): the spin is kept
			if player.Parent then
				player:SetAttribute("LuckChain", s.Chain)
				notify(player, J.Name .. " kept for later", "info")
			end
		end
	end)
	return true, J.Name .. " ready!"
end

-- A SURGE / CATACLYSM is starting for this player (Shared.Util.PullMoment, D18): they can't be hurt until it ends;
-- a CATACLYSM also stops time for monsters near them from its Blackout to its Shatter, then blasts them back, and
-- every client in the server draws its light column at their spot (Announce "PullPillar").
local function pullMoment(player, plan, item, at)
	local M = GameConfig.Reveal.Moment or {}
	local lead = plan.Lead or 0
	require(script.Parent.CombatService):PullShield(player, lead + plan.Length + (M.ShieldPad or 0.6))
	-- the wave clock (GameConfig.Run.WaveClock) stops while the cutscene plays (co-op: anyone's; they don't add up)
	require(script.Parent.WaveClock):Hold(lead + plan.Length + (M.ShieldPad or 0.6))
	if plan.Kind ~= "Cataclysm" then
		return
	end
	local EnemyService = require(script.Parent.EnemyService)
	local function spot()
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		return hrp and hrp.Position
	end
	local pos = spot()
	task.delay(lead + plan.BlackoutAt, function()
		pos = spot() or pos
		if pos and player.Parent then
			EnemyService:Freeze(pos, M.FreezeRadius or 80, plan.ShatterAt - plan.BlackoutAt + 0.1)
		end
	end)
	task.delay(lead + plan.ShatterAt, function()
		pos = spot() or pos
		if pos then
			EnemyService:Knockback(pos, M.FreezeRadius or 80, M.KnockbackStuds or 25, M.StunSeconds or 1.5,
				M.KnockbackTime or 0.35, M.BossKnockback or 0.5)
		end
	end)
	Remotes.Announce:FireAllClients("PullPillar", {
		UserId = player.UserId, Rarity = item.Rarity, Odds = plan.Odds, At = at + lead, Position = pos,
	})
end

-- The item part of a roll (D1): mutation, trait, bag, Index, the RollResult, a rare-pull moment and announcements.
-- forcedOdds (Studio DEBUG "Pull 1K" ...) replaces the odds for the player.
-- Bag, Index and stats for one rolled item (shared by the main result and a Double Roll twin).
local function stash(player, item)
	local mutation = RollMath.RollMutation(rng, AugmentService:Mult(player, "MutationChanceMult")
		* (1 + LuckService:RebirthStat(player, "MutationLuck")) -- Rebirth Stats (solo)
		* (1 + LuckService:UpgradeValue(player, "Fortune")) -- upgrade tree Fortune branch (solo)
		* LuckService:BoostMult(player, "MutationMult")) -- Mutation potion (solo)
	local trait = RollMath.RollTrait(item.TraitGroup or item.Category, rng) -- (TraitGroup: barracks roll squad traits)
	local entry = RunPlayerService:AddItem(player, {
		ItemId = item.Id, Mutation = mutation and mutation.Id or nil, Trait = trait.Id,
		SellValue = sellValue(item, mutation),
	})
	-- (tougher: this roll is the castle's best one so far, CastleService:Rolled)
	local tougher = GameConfig.Castle.On and item.Category == "Structure" and require(script.Parent.CastleService):Rolled(item, entry) or nil
	local discarded = RollService:DiscardOverflow(player, entry)
	local newItem, newMut, newTrait = recordIndex(player, item, mutation, trait)
	require(script.Parent.ProgressionService):CheckIndex(player)
	local tierInfo = require(RS.Shared.Data.Rarities).ById[item.Rarity]
	require(script.Parent.Stats).Add(player, "RolledTier", tierInfo and tierInfo.Order or 1)
	return entry, mutation, discarded, newItem, newMut, newTrait, tougher
end

-- opts (optional): JudgeLuck = the Luck the twin is judged at (a jackpot's Luck without the jackpot),
-- Jackpot = the jackpot tier this item was rolled with (sent to the client).
function RollService:GiveItem(player, s, item, luck, auto, forcedOdds, twinItem, opts)
	local entry, mutation, discarded, newItem, newMut, newTrait, tougher = stash(player, item)
	local effective = forcedOdds or RollMath.EffectiveOdds(item.Chance, luck)
	local twin = nil
	if twinItem then
		local e2, m2, disc2, n2, nm2, nt2, t2 = stash(player, twinItem)
		twin = {
			Uid = e2.Uid, ItemId = twinItem.Id, Name = twinItem.Name, Category = twinItem.Category, Rarity = twinItem.Rarity,
			Chance = twinItem.Chance, EffectiveOdds = RollMath.EffectiveOdds(twinItem.Chance, (opts and opts.JudgeLuck) or luck),
			Mutation = e2.Mutation, Trait = e2.Trait, New = n2, NewMutation = nm2, NewTrait = nt2, Discarded = disc2,
			Castle = t2,
		}
		announce(player, twinItem, m2, twin.EffectiveOdds)
	end
	-- rare pulls: give the reveal room even while auto rolling. A SURGE / CATACLYSM holds the auto roller for its
	-- whole length (fixed, Roll Speed doesn't shorten it), so the next roll never lands mid-cutscene.
	local plan = PullMoment.PlanFor(effective, player:GetAttribute("SkipRevealBelow"))
	local rareAuto = false
	if plan then
		s.LastRoll = math.max(s.LastRoll, os.clock() + plan.Lead + plan.Length + ((GameConfig.Reveal.Moment or {}).PausePad or 0.6))
		rareAuto = auto == true
	elseif auto and effective >= GameConfig.Reveal.GlowAt then
		s.LastRoll = os.clock() + ((GameConfig.AutoRoll.RarePauseSeconds or {}).Glow or 0)
		rareAuto = true
	end
	local at = workspace:GetServerTimeNow()
	Remotes.RollResult:FireClient(player, {
		Kind = "Item", Auto = auto and not rareAuto, LuckUsed = luck, ChainAfter = 1,
		Uid = entry.Uid, ItemId = item.Id, Name = item.Name, Category = item.Category, Rarity = item.Rarity,
		Chance = item.Chance, EffectiveOdds = effective,
		Mutation = entry.Mutation, Trait = entry.Trait,
		New = newItem, NewMutation = newMut, NewTrait = newTrait,
		Discarded = discarded, -- { Name, Rarity, IsNew } when the bag was full (the weakest item was deleted)
		MomentAt = plan and at or nil, -- server time the rare-pull cutscene was planned from
		Castle = tougher, -- { From, To, Now }: a structure that makes the castle tougher (only with GameConfig.Castle.On)
		Twin = twin, -- the Double Roll pass's second item (same fields, no cutscene of its own)
		Jackpot = opts and opts.Jackpot or nil, -- rolled with a Jackpot / Mega Jackpot spin
	})
	if plan then
		local ok, err = pcall(pullMoment, player, plan, item, at)
		if not ok then warn("[RollService] pull moment: " .. tostring(err)) end
	end
	announce(player, item, mutation, effective)
	require(script.Parent.RunStatsService):Pulled(player, item.Id, entry.Mutation, twin) -- best pull (Run Stats)
	return true
end

-- Studio DEBUG "Pull 1K / 10K / 1M / 1B": a real roll for the player (bag, Index, shield, freeze, pillar) whose odds
-- for the player are `odds`. The item is one whose own odds at the player's Luck are closest to that (or of `rarity`).
function RollService:ForcePull(player, odds, rarity)
	local s = RunPlayerService:Get(player)
	if not s or not runActive() then return false end
	odds = math.max(tonumber(odds) or 1e3, 1)
	local luck = LuckService:GetLuck(player, s.LuckMult) * s.Chain
	s.Chain = 1
	player:SetAttribute("LuckChain", 1)
	local pool = ItemCatalog.PoolForWorld(RunState:GetAttribute("WorldOrder") or 1)
	local best, bestD = nil, math.huge
	local list = {}
	for _, it in ipairs(pool) do
		if type(rarity) ~= "string" or it.Rarity == rarity then
			table.insert(list, it)
		end
	end
	if #list == 0 then list = pool end
	for _, it in ipairs(list) do
		local d = math.abs(math.log10(math.max(it.Chance / luck, 1)) - math.log10(odds)) + rng:NextNumber(0, 0.3)
		if d < bestD then best, bestD = it, d end
	end
	if not best then return false end
	s.LastRoll = os.clock()
	return RollService:GiveItem(player, s, best, luck, false, odds)
end

-- Coins for selling these bag entries (augment and upgrade-tree sell bonuses included).
local function sellTotal(player, entries)
	local total = 0
	for _, e in ipairs(entries) do total += e.SellValue or 0 end
	return math.floor(total * AugmentService:Mult(player, "SellValueMult") * (1 + LuckService:UpgradeValue(player, "SellValue")))
end

-- How strong a bag entry is, for a full bag: its rarity (1 in N) times its mutation multiplier. With the castle on, the
-- walls and rooms it takes the place of can't be placed (they counted when they were rolled): those go before anything else.
-- What is a special room of the castle (Util.RoomRules) can be, and stays.
local function power(e)
	local it = ItemCatalog.Get(e.ItemId)
	local m = e.Mutation and require(RS.Shared.Data.Mutations).ById[e.Mutation]
	if CastleTough.Replaced(it) then return -1 / (it.Chance * (m and m.Multiplier or 1)) end
	return (it and it.Chance or 1) * (m and m.Multiplier or 1)
end

-- Bag over its limit after a roll (user request 2026-12-14: rolling never stops on a full bag): delete the weakest
-- entries until it fits. Nothing is sold and no Coins are paid (user decision 2026-12-15, "not sell when ur inventory
-- is full and it should be deleted"). The new roll counts too: if it is the weakest (ties included) it is the one
-- deleted. Returns { Name, Rarity, IsNew } for the last one deleted, or nil.
function RollService:DiscardOverflow(player, newEntry)
	local s = RunPlayerService:Get(player)
	local max = player:GetAttribute("InventoryMax") or math.huge
	if not s or #s.Inventory <= max then return nil end
	local info
	while #s.Inventory > max do
		local weakest, wp = nil, math.huge
		for _, e in ipairs(s.Inventory) do
			local p = power(e)
			if p < wp or (p == wp and e == newEntry) then weakest, wp = e, p end
		end
		if not weakest then break end
		if #RunPlayerService:RemoveItems(player, { weakest.Uid }) == 0 then break end
		require(script.Parent.TurretActs):Junk(player, weakest.ItemId) -- (what the junk cannon fires: looks only)
		local it = ItemCatalog.Get(weakest.ItemId)
		info = { Name = it and it.Name or weakest.ItemId, Rarity = it and it.Rarity, IsNew = weakest == newEntry }
	end
	if info and os.clock() - (s.FullWarnAt or -1e9) >= (GameConfig.AutoRoll.FullWarnSeconds or 10) then
		s.FullWarnAt = os.clock()
		notify(player, "Bag full: the weakest item is deleted. Place or sell items to make room.", "info")
	end
	return info
end

function RollService:Sell(player, uids)
	if type(uids) ~= "table" or #uids == 0 or #uids > 200 then return end
	local clean = {}
	for _, u in ipairs(uids) do
		if type(u) == "string" and #u < 64 then table.insert(clean, u) end
	end
	local removed = RunPlayerService:RemoveItems(player, clean)
	local total = sellTotal(player, removed) -- augment + upgrade tree Sell branch
	if total > 0 then
		RunPlayerService:AddCoins(player, total)
		notify(player, ("Sold %d item%s for %d Coins"):format(#removed, #removed == 1 and "" or "s", total), "success")
	end
end

local lastRequest = {}
local function throttled(player, gap)
	local t = os.clock()
	if lastRequest[player] and t - lastRequest[player] < gap then return true end
	lastRequest[player] = t
	return false
end

function RollService:Init()
	Remotes.RollRequest.OnServerEvent:Connect(function(player)
		self:Roll(player, false)
	end)
	Remotes.SellRequest.OnServerEvent:Connect(function(player, uids)
		if throttled(player, 0.2) then return end
		self:Sell(player, uids)
	end)
	Remotes.SettingsRequest.OnServerEvent:Connect(function(player, key, value)
		if (key == "CameraShakeOn" or key == "WaveCameraOn" or key == "HitStopOn" or key == "VibrationOn" or key == "AutoRollOn" or key == "AutoWaveOn") and type(value) == "boolean" then
			local data = DataService:GetData(player)
			if data then data.Settings[key] = value end
			player:SetAttribute(key, value)
			return
		end
		if (key == "MusicVolume" or key == "SfxVolume") and type(value) == "number" and value == value then
			value = math.clamp(value, 0, 1)
			local data = DataService:GetData(player)
			if data then data.Settings[key] = value end
			player:SetAttribute(key, value)
			return
		end
		if key == "SkipRevealBelow" and type(value) == "number" and table.find(GameConfig.Reveal.SkipOptions, value) then
			local data = DataService:GetData(player)
			if data then data.Settings.SkipRevealBelow = value end
			player:SetAttribute("SkipRevealBelow", value)
		end
	end)

	-- Settings attribute on load
	DataService.ProfileLoaded.Event:Connect(function(player, profile)
		player:SetAttribute("SkipRevealBelow", profile.Data.Settings.SkipRevealBelow or 0)
		player:SetAttribute("MusicVolume", profile.Data.Settings.MusicVolume or 0.5)
		player:SetAttribute("SfxVolume", profile.Data.Settings.SfxVolume or 0.7)
		for _, k in ipairs({ "CameraShakeOn", "WaveCameraOn", "HitStopOn", "VibrationOn" }) do
			if profile.Data.Settings[k] ~= nil then player:SetAttribute(k, profile.Data.Settings[k]) end
		end
	end)
	for player, profile in pairs(DataService.Profiles) do
		player:SetAttribute("SkipRevealBelow", profile.Data.Settings.SkipRevealBelow or 0)
		player:SetAttribute("MusicVolume", profile.Data.Settings.MusicVolume or 0.5)
		player:SetAttribute("SfxVolume", profile.Data.Settings.SfxVolume or 0.7)
		for _, k in ipairs({ "CameraShakeOn", "WaveCameraOn", "HitStopOn", "VibrationOn" }) do
			if profile.Data.Settings[k] ~= nil then player:SetAttribute(k, profile.Data.Settings[k]) end
		end
	end

	-- Auto Roll preference (free, on by default; AUTO toggle -> SettingsRequest "AutoRollOn")
	local function applyAutoPref(player, profile)
		local v = profile.Data.Settings.AutoRollOn
		if type(v) ~= "boolean" then v = GameConfig.AutoRoll.DefaultOn ~= false end
		player:SetAttribute("AutoRollOn", v)
		-- AUTO WAVE check box by the START WAVE button (RunManager intermission)
		local w = profile.Data.Settings.AutoWaveOn
		if type(w) ~= "boolean" then w = GameConfig.Run.AutoWaveDefault == true end
		player:SetAttribute("AutoWaveOn", w)
	end
	DataService.ProfileLoaded.Event:Connect(applyAutoPref)
	for player, profile in pairs(DataService.Profiles) do applyAutoPref(player, profile) end

	Players.PlayerRemoving:Connect(function(p)
		lastRequest[p] = nil
		buff[p], noteAt[p], logCount[p] = nil, nil, nil
	end)
	-- joining while the First Round Buff is open (co-op): the buff too
	Players.PlayerAdded:Connect(function(p)
		if buffOpen then setBuff(p, math.max(0, math.floor(GameConfig.AutoRoll.FirstRoundRolls or 0))) end
	end)
	-- Roll log: wave starts and ends (RunManager sets WaveLive); workspace attribute RollLog = true turns it on at start
	if workspace:GetAttribute("RollLog") == true then self:SetLog(true) end
	-- (a run start sets WaveLive false from unset: no wave ended there, so only a live wave's end is logged)
	local wasLive = RunState:GetAttribute("WaveLive") == true
	RunState:GetAttributeChangedSignal("WaveLive"):Connect(function()
		local live = RunState:GetAttribute("WaveLive") == true
		if rollLog and live ~= wasLive then
			logLine(("wave %s %s"):format(tostring(RunState:GetAttribute("Wave")),
				live and "STARTED (rolling)" or "OVER (break: rolling waits)"))
		end
		wasLive = live
	end)

	-- Auto Roll loop (free, D3): rolls for each player with AutoRollOn; Roll() checks the wave (RollGate), pacing,
	-- Coins, bag space and (co-op) the ROLL STATION's range.
	task.spawn(function()
		while true do
			task.wait(GameConfig.AutoRoll.TickSeconds or 0.2)
			if runActive() then
				for _, player in ipairs(Players:GetPlayers()) do
					local s = RunPlayerService:Get(player)
					-- AUTO paused still rolls the First Round Buff: the run's opening rolls (2026-12-18)
					if s and (player:GetAttribute("AutoRollOn") == true or buffRolling(player)) then
						self:Roll(player, true)
					end
				end
			end
		end
	end)

	-- Global big-pull announcements from other servers
	task.spawn(function()
		local ok, err = pcall(function()
			MessagingService:SubscribeAsync(GLOBAL_TOPIC, function(message)
				local d = message.Data
				if type(d) == "table" and d.JobId ~= game.JobId then
					Remotes.Announce:FireAllClients("BigPull", d)
				end
			end)
		end)
		if not ok then warn("[RollService] Global announcements unavailable here: " .. tostring(err)) end
	end)
end

return RollService
