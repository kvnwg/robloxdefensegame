-- RollService: handles roll, sell and settings requests. All rolling happens on the server.
-- Order of a roll: Auto Roll pity (D3) -> Luck multiplier (D2) -> item (D1) with mutation + trait.
-- Big pulls are announced to the server (>= 1 in 1M for that player) and to every server
-- through MessagingService (>= 1 in 1B).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local MessagingService = game:GetService("MessagingService")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Mutations = require(Data:WaitForChild("Mutations"))
local Traits = require(Data:WaitForChild("Traits"))
local RollMultipliers = require(Data:WaitForChild("RollMultipliers"))
local Util = RS.Shared:WaitForChild("Util")
local RollMath = require(Util:WaitForChild("RollMath"))
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))

local DataService = require(script.Parent.DataService)
local LuckService = require(script.Parent.LuckService)
local RunPlayerService = require(script.Parent.RunPlayerService)
local AugmentService = require(script.Parent.AugmentService)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")

local GLOBAL_TOPIC = "BigPulls"

local RollService = {}
local rng = Random.new()
local pity = {} -- [Player] = { JoinedAt, Window, TargetAt, Given, Pending }

local function now() return workspace:GetServerTimeNow() end

local function notify(player, text, kind)
	Remotes.Notify:FireClient(player, text, kind or "info")
end

local function runActive()
	local s = RunState:GetAttribute("State")
	return s == "Intermission" or s == "Wave"
end

-- D3: guaranteed exactly once per window of play time, at a random moment in the window.
local function pityState(player)
	local p = pity[player]
	if not p then
		p = { JoinedAt = os.clock(), Window = -1 }
		pity[player] = p
	end
	local window = GameConfig.AutoRoll.PityWindowSeconds
	local elapsed = os.clock() - p.JoinedAt
	local w = math.floor(elapsed / window)
	if w ~= p.Window then
		if p.Window >= 0 and not p.Given then p.Pending = true end -- missed: give on next roll
		p.Window = w
		p.Given = false
		p.TargetAt = w * window + rng:NextNumber(0, window * 0.9)
	end
	return p, elapsed
end

local function autoRollDue(player)
	local p, elapsed = pityState(player)
	if p.Pending then
		p.Pending = false
		return true
	end
	if not p.Given and elapsed >= p.TargetAt then
		p.Given = true
		return true
	end
	return false
end

local function sellValue(item, mutation)
	local s = GameConfig.Selling
	return math.max(1, math.floor(s.SellBase * item.Chance ^ s.SellExponent * (mutation and mutation.Multiplier or 1)))
end

local function announce(player, item, mutation, effective)
	local r = GameConfig.Reveal
	if effective < r.CutsceneAt then return end
	local payload = {
		PlayerName = player.DisplayName, ItemName = item.Name, Rarity = item.Rarity,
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
	local reveal = LuckService:RevealSeconds(player)
	if os.clock() - s.LastRoll < reveal * 0.95 then return false end
	if not require(script.Parent.CoopService):CanUseTerminal(player) then
		if auto then return false end
		notify(player, "Co-op: roll at the BASE SHOP near the Core", "error")
		return false
	end
	local cost = RunPlayerService:RollCost(player)
	local free = (s.FreeRolls or 0) > 0
	if free then cost = 0 end
	if s.Coins < cost then
		if not auto then notify(player, "Not enough Coins", "error") end
		return false
	end
	if not RunPlayerService:HasRoom(player) then
		if not auto then notify(player, "Inventory full: sell some items", "error") end
		return false
	end
	if free then
		s.FreeRolls -= 1
		player:SetAttribute("FreeRolls", s.FreeRolls)
	else
		RunPlayerService:SpendCoins(player, cost)
	end
	s.LastRoll = os.clock()
	local Stats = require(script.Parent.Stats)
	Stats.Add(player, "Rolls", 1)

	-- D3 Auto Roll
	if autoRollDue(player) then
		local secs = GameConfig.AutoRoll.DurationSeconds
		s.AutoRollUntil = math.max(now(), s.AutoRollUntil) + secs
		player:SetAttribute("AutoRollUntil", s.AutoRollUntil)
		Remotes.RollResult:FireClient(player, { Kind = "AutoRoll", Auto = auto, Seconds = secs, ChainAfter = s.Chain })
		return true
	end

	-- D2 multiplier chain
	local mult = RollMath.RollMultiplier(rng)
	if mult then
		s.Chain = math.min(s.Chain * mult.Multiplier, RollMultipliers.MaxChainMultiplier)
		player:SetAttribute("LuckChain", s.Chain)
		Remotes.RollResult:FireClient(player, {
			Kind = "Multiplier", Auto = auto, Multiplier = mult.Multiplier, Chance = mult.Chance, ChainAfter = s.Chain,
		})
		return true
	end

	-- D1 item at the full chained Luck
	local luck = LuckService:GetLuck(player, s.LuckMult) * s.Chain
	s.Chain = 1
	player:SetAttribute("LuckChain", 1)
	local pool = ItemCatalog.PoolForWorld(RunState:GetAttribute("WorldOrder") or 1)
	local item = RollMath.RollItem(pool, luck, rng)
	local mutation = RollMath.RollMutation(rng, AugmentService:Mult(player, "MutationChanceMult")
		* (1 + LuckService:RebirthStat(player, "MutationLuck")) -- Rebirth Stats (solo)
		* (1 + LuckService:UpgradeValue(player, "Fortune"))) -- upgrade tree Fortune branch (solo)
	local trait = RollMath.RollTrait(item.Category, rng)
	local entry = RunPlayerService:AddItem(player, {
		ItemId = item.Id, Mutation = mutation and mutation.Id or nil, Trait = trait.Id,
		SellValue = sellValue(item, mutation),
	})
	local newItem, newMut, newTrait = recordIndex(player, item, mutation, trait)
	require(script.Parent.ProgressionService):CheckIndex(player)
	local tierInfo = require(RS.Shared.Data.Rarities).ById[item.Rarity]
	Stats.Add(player, "RolledTier", tierInfo and tierInfo.Order or 1)
	local effective = RollMath.EffectiveOdds(item.Chance, luck)
	Remotes.RollResult:FireClient(player, {
		Kind = "Item", Auto = auto, LuckUsed = luck, ChainAfter = 1,
		Uid = entry.Uid, ItemId = item.Id, Name = item.Name, Category = item.Category, Rarity = item.Rarity,
		Chance = item.Chance, EffectiveOdds = effective,
		Mutation = entry.Mutation, Trait = entry.Trait,
		New = newItem, NewMutation = newMut, NewTrait = newTrait,
	})
	announce(player, item, mutation, effective)
	return true
end

function RollService:Sell(player, uids)
	if type(uids) ~= "table" or #uids == 0 or #uids > 200 then return end
	local clean = {}
	for _, u in ipairs(uids) do
		if type(u) == "string" and #u < 64 then table.insert(clean, u) end
	end
	local removed = RunPlayerService:RemoveItems(player, clean)
	local total = 0
	for _, e in ipairs(removed) do total += e.SellValue end
	total = math.floor(total * AugmentService:Mult(player, "SellValueMult") * (1 + LuckService:UpgradeValue(player, "SellValue"))) -- upgrade tree Sell branch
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
		if (key == "CameraShakeOn" or key == "WaveCameraOn" or key == "HitStopOn") and type(value) == "boolean" then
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
		for _, k in ipairs({ "CameraShakeOn", "WaveCameraOn", "HitStopOn" }) do
			if profile.Data.Settings[k] ~= nil then player:SetAttribute(k, profile.Data.Settings[k]) end
		end
	end)
	for player, profile in pairs(DataService.Profiles) do
		player:SetAttribute("SkipRevealBelow", profile.Data.Settings.SkipRevealBelow or 0)
		player:SetAttribute("MusicVolume", profile.Data.Settings.MusicVolume or 0.5)
		player:SetAttribute("SfxVolume", profile.Data.Settings.SfxVolume or 0.7)
		for _, k in ipairs({ "CameraShakeOn", "WaveCameraOn", "HitStopOn" }) do
			if profile.Data.Settings[k] ~= nil then player:SetAttribute(k, profile.Data.Settings[k]) end
		end
	end

	Players.PlayerRemoving:Connect(function(p)
		pity[p] = nil
		lastRequest[p] = nil
	end)

	-- Auto Roll loop
	task.spawn(function()
		while true do
			task.wait(0.2)
			if runActive() then
				for _, player in ipairs(Players:GetPlayers()) do
					local s = RunPlayerService:Get(player)
					if s and (s.AutoRollUntil > now() or player:GetAttribute("AutoRollOn")) then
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
