-- ProgressService (Luxury pass 5 "progress you can feel"): daily login streak, daily quests,
-- achievements, Roblox badges, titles over the head and roll effect skins. Everything lives in the
-- profile table data.Progress (ProfileTemplate); all numbers come from Data.DailyRewards, Data.Quests,
-- Data.Titles, Data.RollSkins and Data.Badges.
--
-- Progress comes from Services.Stats events (RunPlayerService kills/Coins, RollService rolls,
-- ProgressionService waves/clears/rebirths, PlacementService places).
--
-- Remotes.ProgressRequest (RemoteFunction), every call returns ok, message, snapshot:
--   ("Get")                     snapshot only
--   ("ClaimDaily")              today's login reward (one per UTC day)
--   ("ClaimQuest", slot)        a finished daily quest (slot 1..Quests.DailyCount)
--   ("ClaimAchievement", id)    a finished achievement's reward
--   ("EquipTitle", id | "")     an owned title ("" = none)
--   ("EquipSkin", id)           an owned roll skin
--   ("SeenWorld", order)        the lobby played the unlock animation up to this world
-- Remotes.ProgressUpdate (RemoteEvent) pushes the snapshot when progress changes.
-- Player attributes: DailyClaimable (bool), ProgressClaimable (number of quests + achievements to claim),
--   Title (id), RollSkin (id), SeenUnlockedWorld (number).
-- Title tag: a BillboardGui "TitleTag" on every character's Head (name + equipped title), visible to all.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local BadgeService = game:GetService("BadgeService")
local CollectionService = game:GetService("CollectionService")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local DailyRewards = require(Data:WaitForChild("DailyRewards"))
local Quests = require(Data:WaitForChild("Quests"))
local Titles = require(Data:WaitForChild("Titles"))
local RollSkins = require(Data:WaitForChild("RollSkins"))
local Badges = require(Data:WaitForChild("Badges"))
local Rarities = require(Data:WaitForChild("Rarities"))
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Util = RS.Shared:WaitForChild("Util")
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local NumberFormat = require(Util:WaitForChild("NumberFormat"))

local DataService = require(script.Parent.DataService)
local ProgressionService = require(script.Parent.ProgressionService)
local MetaService = require(script.Parent.MetaService)
local Stats = require(script.Parent.Stats)
local RateLimit = require(script.Parent.RateLimit)

local Remotes = RS:WaitForChild("Remotes")

local ProgressService = {}
local dirty = {}      -- [player] = true: snapshot needs sending
local indexCache = {} -- [player] = percent

local function today() return os.time() // 86400 end
local function notify(player, text, kind) Remotes.Notify:FireClient(player, text, kind or "info") end

---------------------------------------------------------------- helpers
local function worldScale(d, base)
	return (base or 1) ^ math.max(0, (d.HighestUnlockedWorld or 1) - 1)
end

local function computeIndex(player, d)
	local have, total = 0, 0
	for _, item in ipairs(ItemCatalog.All) do
		total += 1
		if (d.Index.Items[item.Id] or 0) > 0 then have += 1 end
	end
	local pct = total > 0 and math.floor(have / total * 1000) / 10 or 0
	indexCache[player] = pct
	return pct
end

local function indexPercent(player, d)
	return indexCache[player] or computeIndex(player, d)
end

local function statValue(player, d, stat)
	local pr = d.Progress
	if stat == "HighestWave" then return d.Stats.HighestWave or 0
	elseif stat == "WorldsCleared" then return d.HighestClearedWorld or 0
	elseif stat == "Rebirths" then return d.Rebirths or 0
	elseif stat == "IndexPercent" then return indexPercent(player, d)
	elseif stat == "BestStreak" then return pr.Daily.BestStreak or 0
	end
	return pr.Lifetime[stat] or 0
end

-- Grants a reward list. coinMult scales Coins. Returns a short text ("+600 Coins, +1 Trait Reroll").
local function grantRewards(player, d, rewards, coinMult)
	local parts = {}
	for _, r in ipairs(rewards or {}) do
		local text = MetaService:GrantOne(player, r, coinMult) -- Coins, TraitRerolls, Potion, SpinTicket, FreeRebirth
		if text ~= "" then table.insert(parts, text) end
	end
	MetaService:Sync(player)
	ProgressionService:Send(player)
	return table.concat(parts, ", ")
end

---------------------------------------------------------------- daily streak
-- Returns canClaim, streakAfterClaim (or current streak), cycleDay (1..7), week (0-based).
local function dailyState(d)
	local D = d.Progress.Daily
	local t = today()
	local can = (D.LastClaimDay or -1) < t
	local streak
	if not can then
		streak = math.max(1, D.Streak or 1)
	elseif (D.LastClaimDay or -1) >= 0 and t - D.LastClaimDay <= 1 + (DailyRewards.GraceDays or 0) then
		streak = (D.Streak or 0) + 1
	else
		streak = 1
	end
	local n = #DailyRewards.Days
	return can, streak, ((streak - 1) % n) + 1, (streak - 1) // n
end

local function dailyCoinMult(d, week)
	return worldScale(d, DailyRewards.CoinWorldScale) * (1 + math.min(DailyRewards.MaxWeekBonus or 0, (DailyRewards.WeekBonus or 0) * week))
end

---------------------------------------------------------------- daily quests
local function ensureQuests(player, d)
	local q = d.Progress.Quests
	local t = today()
	if q.Day == t and #q.List > 0 then return false end
	local rng = Random.new((player.UserId % 1000003) * 7919 + t)
	local pool = table.clone(Quests.Daily)
	local list, usedStat = {}, {}
	for _ = 1, math.min(Quests.DailyCount or 3, #pool) do
		-- prefer a stat not picked yet
		local cands = {}
		for _, e in ipairs(pool) do if not usedStat[e.Stat] then table.insert(cands, e) end end
		if #cands == 0 then cands = pool end
		local total = 0
		for _, e in ipairs(cands) do total += e.Weight or 1 end
		local r, pick = rng:NextNumber() * total, cands[#cands]
		for _, e in ipairs(cands) do
			r -= e.Weight or 1
			if r <= 0 then pick = e break end
		end
		table.insert(list, { Id = pick.Id, Progress = 0, Claimed = false })
		usedStat[pick.Stat] = true
		for i, e in ipairs(pool) do if e == pick then table.remove(pool, i) break end end
	end
	q.Day = t
	q.List = list
	return true
end

---------------------------------------------------------------- badges
local function awardBadge(player, d, key)
	local b = key and Badges[key]
	if not b or (tonumber(b.Id) or 0) == 0 or d.Progress.Badges[key] then return end
	task.spawn(function()
		local ok, res = pcall(function()
			if BadgeService:UserHasBadgeAsync(player.UserId, b.Id) then return true end
			return BadgeService:AwardBadge(player.UserId, b.Id)
		end)
		if ok and res then
			d.Progress.Badges[key] = true
		elseif not ok then
			warn("[ProgressService] badge " .. key .. ": " .. tostring(res))
		end
	end)
end

---------------------------------------------------------------- titles / skins / tag
local function unlockMet(player, d, u)
	if not u then return false end
	local pr = d.Progress
	if u.Default then return true end
	if u.Achievement then return pr.Achievements[u.Achievement] ~= nil end
	if u.IndexPercent then return indexPercent(player, d) >= u.IndexPercent end
	if u.Streak then return (pr.Daily.BestStreak or 0) >= u.Streak end
	return false
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
	ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 220, 80)),
	ColorSequenceKeypoint.new(0.4, Color3.fromRGB(90, 255, 120)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(80, 220, 255)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(190, 110, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 80, 80)),
})

-- Styles a TextLabel for a title (also used by nothing else on the server; the client panel mirrors it).
local function styleTitle(label, title)
	for _, c in ipairs(label:GetChildren()) do
		if c:IsA("UIGradient") then c:Destroy() end
	end
	CollectionService:RemoveTag(label, "TitleShimmer")
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if not title then
		label.Text = ""
		label.Visible = false
		return
	end
	label.Visible = true
	label.Text = title.Text
	label.TextColor3 = Color3.new(1, 1, 1)
	if stroke then
		stroke.Color = Color3.fromRGB(20, 16, 40)
		stroke.Thickness = 2
		stroke.Transparency = 0
	end
	local style = title.Style or "Plain"
	if style == "Plain" or style == "Glow" then
		label.TextColor3 = title.Color or Color3.new(1, 1, 1)
		if style == "Glow" and stroke then
			stroke.Color = (title.Color or Color3.new(1, 1, 1)):Lerp(Color3.new(1, 1, 1), 0.35)
			stroke.Thickness = 2.5
			stroke.Transparency = 0.45
		end
	else
		local g = Instance.new("UIGradient")
		if style == "Rainbow" then
			g.Color = RAINBOW
		else
			local cs = title.Colors or { title.Color or Color3.new(1, 1, 1), Color3.new(1, 1, 1) }
			if style == "Shimmer" then
				g.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, cs[1]), ColorSequenceKeypoint.new(0.5, cs[2] or cs[1]), ColorSequenceKeypoint.new(1, cs[1]),
				})
			else
				g.Color = ColorSequence.new(cs[1], cs[2] or cs[1])
			end
		end
		g.Parent = label
		if style == "Shimmer" or style == "Rainbow" then
			CollectionService:AddTag(label, "TitleShimmer")
		end
	end
end

-- solo runs show no name over the head (user request 2026-12-14 "when solo playing, remove players username")
local RunStateObj = game:GetService("ReplicatedStorage"):WaitForChild("RunState")
local function soloRun()
	return RunStateObj:GetAttribute("Mode") == "Run"
		and (tonumber(RunStateObj:GetAttribute("PlayersInRun")) or #Players:GetPlayers()) <= 1
end
local function applySoloHide()
	local hide = soloRun()
	for _, p in ipairs(Players:GetPlayers()) do
		local head = p.Character and p.Character:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("TitleTag")
		if tag then tag.Enabled = not hide end
	end
end

local function refreshTag(player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then return end
	local d = DataService:GetData(player)
	local cfg = Titles.Tag
	local tag = head:FindFirstChild("TitleTag")
	if not tag then
		tag = Instance.new("BillboardGui")
		tag.Name = "TitleTag"
		tag.Size = UDim2.fromOffset(cfg.Size.X, cfg.Size.Y)
		tag.StudsOffset = cfg.StudsOffset
		tag.MaxDistance = cfg.MaxDistance
		tag.LightInfluence = 0
		tag.AlwaysOnTop = false
		tag.ResetOnSpawn = false
		tag.Adornee = head
		local name = Instance.new("TextLabel")
		name.Name = "PlayerName"
		name.BackgroundTransparency = 1
		name.Size = UDim2.fromScale(1, 0.55)
		name.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		name.TextScaled = true
		name.TextColor3 = cfg.NameColor
		name.Text = player.DisplayName
		local ns = Instance.new("UIStroke")
		ns.Thickness = 2
		ns.Color = Color3.fromRGB(20, 16, 40)
		ns.Parent = name
		name.Parent = tag
		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.BackgroundTransparency = 1
		title.Position = UDim2.fromScale(0, 0.55)
		title.Size = UDim2.fromScale(1, 0.45)
		title.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.SemiBold)
		title.TextScaled = true
		local ts = Instance.new("UIStroke")
		ts.Parent = title
		title.Parent = tag
		tag.Parent = head
	end
	local titleId = d and d.Progress and d.Progress.Title or ""
	local titleLabel, nameLabel = tag:FindFirstChild("Title"), tag:FindFirstChild("PlayerName")
	if not titleLabel or not nameLabel then return end
	styleTitle(titleLabel, titleId ~= "" and Titles.ById[titleId] or nil)
	-- name sits lower (just above the head) when there is no title
	nameLabel.Size = UDim2.fromScale(1, titleLabel.Visible and 0.55 or 0.6)
	nameLabel.Position = UDim2.fromScale(0, titleLabel.Visible and 0 or 0.4)
	if cfg.HideDefaultName then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
	end
	tag.Enabled = not soloRun()
end

local function checkUnlocks(player, d, quiet)
	local pr = d.Progress
	for _, t in ipairs(Titles.List) do
		if not pr.Titles[t.Id] and unlockMet(player, d, t.Unlock) then
			pr.Titles[t.Id] = true
			if not quiet then notify(player, ("New title: %s! Equip it in QUESTS > Titles"):format(t.Text), "trophy") end
		end
	end
	for _, s in ipairs(RollSkins.List) do
		if not pr.Skins[s.Id] and unlockMet(player, d, s.Unlock) then
			pr.Skins[s.Id] = true
			if not quiet then notify(player, ("New roll skin: %s! Equip it in QUESTS > Skins"):format(s.Name), "trophy") end
		end
	end
	-- equipped items must still be valid
	if pr.Title ~= "" and not (pr.Titles[pr.Title] and Titles.ById[pr.Title]) then pr.Title = "" end
	if not (pr.Skins[pr.Skin] and RollSkins.ById[pr.Skin]) then pr.Skin = "Default" end
end

local function checkAchievements(player, d, quiet)
	local pr = d.Progress
	local any = false
	for _, a in ipairs(Quests.Achievements) do
		if not pr.Achievements[a.Id] and statValue(player, d, a.Stat) >= a.Goal then
			pr.Achievements[a.Id] = "Done"
			any = true
			if not quiet then notify(player, ("Achievement unlocked: %s! Claim it in QUESTS"):format(a.Name), "gold") end
			awardBadge(player, d, a.Badge)
		end
	end
	checkUnlocks(player, d, quiet)
	return any
end

---------------------------------------------------------------- snapshot
function ProgressService:Snapshot(player)
	local d = DataService:GetData(player)
	if not d then return nil end
	local pr = d.Progress
	ensureQuests(player, d)
	local can, streak, cycleDay, week = dailyState(d)
	local claimable = 0
	local quests = {}
	for i, e in ipairs(pr.Quests.List) do
		local q = Quests.DailyById[e.Id]
		if q then
			local done = e.Progress >= q.Goal
			if done and not e.Claimed then claimable += 1 end
			table.insert(quests, { Slot = i, Id = e.Id, Desc = Quests.DescOf(q), Goal = q.Goal, Progress = math.min(e.Progress, q.Goal), Claimed = e.Claimed, Done = done, Reward = q.Reward })
		end
	end
	local ach = {}
	for _, a in ipairs(Quests.Achievements) do
		local st = pr.Achievements[a.Id]
		if st == "Done" then claimable += 1 end
		ach[a.Id] = { State = st or "", Value = statValue(player, d, a.Stat) }
	end
	local t = today()
	player:SetAttribute("DailyClaimable", can)
	player:SetAttribute("ProgressClaimable", claimable)
	player:SetAttribute("Title", pr.Title)
	player:SetAttribute("RollSkin", pr.Skin)
	player:SetAttribute("SeenUnlockedWorld", pr.SeenUnlockedWorld)
	return {
		Daily = {
			CanClaim = can, Streak = streak, CycleDay = cycleDay, Week = week, BestStreak = pr.Daily.BestStreak,
			Missed = can and streak == 1 and (pr.Daily.Streak or 0) > 1,
			CoinMult = dailyCoinMult(d, can and week or ((math.max(1, pr.Daily.Streak) - 1) // #DailyRewards.Days)),
		},
		Quests = quests,
		QuestCoinMult = worldScale(d, Quests.CoinWorldScale),
		ResetIn = (t + 1) * 86400 - os.time(),
		Achievements = ach,
		Titles = pr.Titles, Title = pr.Title, Skins = pr.Skins, Skin = pr.Skin,
		IndexPercent = indexPercent(player, d),
		SeenUnlockedWorld = pr.SeenUnlockedWorld,
	}
end

function ProgressService:Send(player)
	dirty[player] = nil
	local snap = self:Snapshot(player)
	if snap then Remotes.ProgressUpdate:FireClient(player, snap) end
	return snap
end

---------------------------------------------------------------- stat events
local LIFETIME_ADD = { Kills = true, BossKills = true, Rolls = true, TurretsPlaced = true, StructuresPlaced = true, Coins = true }

local function onStat(player, key, value)
	local d = DataService:GetData(player)
	if not d or not d.Progress then return end
	local pr = d.Progress
	local L = pr.Lifetime
	ensureQuests(player, d)
	local recheck = false
	if LIFETIME_ADD[key] then
		L[key] = (L[key] or 0) + value
		if key == "Kills" then d.Stats.Kills = (d.Stats.Kills or 0) + value end
		recheck = true
	elseif key == "RolledTier" then
		if value > (L.RarestTier or 0) then L.RarestTier = value end
		computeIndex(player, d)
		recheck = true
	elseif key == "Wave" or key == "WorldCleared" or key == "Rebirth" then
		recheck = true
	end
	for _, e in ipairs(pr.Quests.List) do
		local q = Quests.DailyById[e.Id]
		if q and not e.Claimed and e.Progress < q.Goal then
			local before = e.Progress
			if q.Stat == "Wave" and key == "Wave" then
				e.Progress = math.max(e.Progress, value)
			elseif q.Stat == "RollTier" and key == "RolledTier" then
				if value >= (q.MinTier or 1) then e.Progress += 1 end
			elseif q.Stat == key then
				e.Progress += value
			end
			if e.Progress ~= before then
				e.Progress = math.min(e.Progress, q.Goal)
				if e.Progress >= q.Goal then
					notify(player, ("Quest complete: %s! Claim it in QUESTS"):format(Quests.DescOf(q)), "trophy")
				end
				dirty[player] = true
			end
		end
	end
	if recheck then
		checkAchievements(player, d)
		dirty[player] = true
	end
end

---------------------------------------------------------------- requests
function ProgressService:Request(player, action, arg)
	local d = DataService:GetData(player)
	if not d or not d.Progress then return false, "Still loading" end
	local pr = d.Progress
	ensureQuests(player, d)
	if action == "Get" then
		return true, ""
	elseif action == "ClaimDaily" then
		local can, streak, cycleDay, week = dailyState(d)
		if not can then return false, "Already claimed today. Come back tomorrow!" end
		local day = DailyRewards.Days[cycleDay]
		pr.Daily.Streak = streak
		pr.Daily.BestStreak = math.max(pr.Daily.BestStreak or 0, streak)
		pr.Daily.LastClaimDay = today()
		pr.Daily.Claims = (pr.Daily.Claims or 0) + 1
		local text = grantRewards(player, d, day and day.Rewards, dailyCoinMult(d, week))
		checkAchievements(player, d)
		DataService:SaveNow(player)
		return true, ("Day %d reward: %s"):format(cycleDay, text)
	elseif action == "ClaimQuest" then
		local e = pr.Quests.List[tonumber(arg) or 0]
		local q = e and Quests.DailyById[e.Id]
		if not q then return false, "Unknown quest" end
		if e.Claimed then return false, "Already claimed" end
		if e.Progress < q.Goal then return false, "Not finished yet" end
		e.Claimed = true
		return true, "Quest reward: " .. grantRewards(player, d, q.Reward, worldScale(d, Quests.CoinWorldScale))
	elseif action == "ClaimAchievement" then
		local a = type(arg) == "string" and Quests.AchievementById[arg]
		if not a then return false, "Unknown achievement" end
		if pr.Achievements[a.Id] == "Claimed" then return false, "Already claimed" end
		if pr.Achievements[a.Id] ~= "Done" then return false, "Not finished yet" end
		pr.Achievements[a.Id] = "Claimed"
		return true, a.Name .. ": " .. grantRewards(player, d, a.Reward, worldScale(d, Quests.CoinWorldScale))
	elseif action == "EquipTitle" then
		if arg == "" then
			pr.Title = ""
		elseif type(arg) == "string" and Titles.ById[arg] and pr.Titles[arg] then
			pr.Title = arg
		else
			return false, "You haven't unlocked that title"
		end
		refreshTag(player)
		return true, pr.Title == "" and "Title removed" or ("Title equipped: " .. Titles.ById[pr.Title].Text)
	elseif action == "EquipSkin" then
		if type(arg) ~= "string" or not RollSkins.ById[arg] or not pr.Skins[arg] then return false, "You haven't unlocked that skin" end
		pr.Skin = arg
		return true, "Roll skin equipped: " .. RollSkins.ById[arg].Name
	elseif action == "SeenWorld" then
		local n = math.floor(tonumber(arg) or 0)
		pr.SeenUnlockedWorld = math.clamp(n, pr.SeenUnlockedWorld or 1, math.max(pr.SeenUnlockedWorld or 1, d.HighestUnlockedWorld or 1))
		return true, ""
	end
	return false, "Bad request"
end

---------------------------------------------------------------- load
local function onLoaded(player)
	local d = DataService:GetData(player)
	if not d or not d.Progress then return end
	local pr = d.Progress
	local L = pr.Lifetime
	if (pr.Version or 0) < 1 then
		-- first load with Progress: carry over what older profiles already tracked
		pr.Version = 1
		pr.SeenUnlockedWorld = d.HighestUnlockedWorld or 1
		L.Rolls = math.max(L.Rolls or 0, d.Stats.TotalRolls or 0)
		L.Kills = math.max(L.Kills or 0, d.Stats.Kills or 0)
		local best = ItemCatalog.Get and d.Stats.RarestPullId ~= "" and ItemCatalog.Get(d.Stats.RarestPullId)
		local tier = best and Rarities.ById[best.Rarity]
		if tier then L.RarestTier = math.max(L.RarestTier or 0, tier.Order) end
	end
	computeIndex(player, d)
	ensureQuests(player, d)
	checkAchievements(player, d, true)
	-- retry badges that were skipped (placeholder id then) or failed
	awardBadge(player, d, "Welcome")
	for _, a in ipairs(Quests.Achievements) do
		if pr.Achievements[a.Id] then awardBadge(player, d, a.Badge) end
	end
	ProgressService:Send(player)
	refreshTag(player)
end

function ProgressService:Init()
	Remotes:WaitForChild("ProgressRequest").OnServerInvoke = function(player, action, arg)
		if not RateLimit(player, "Progress", 0.25) then return false, "Slow down" end
		if type(action) ~= "string" then return false, "Bad request" end
		local ok, a, b = pcall(self.Request, self, player, action, arg)
		if not ok then warn("[ProgressService] " .. tostring(a)) return false, "Error" end
		return a, b, self:Send(player)
	end
	Stats.On(onStat)

	local function hookCharacter(player)
		player.CharacterAdded:Connect(function(char)
			char:WaitForChild("Head", 10)
			if char.Parent then refreshTag(player) end
		end)
		if player.Character then task.spawn(refreshTag, player) end
	end
	Players.PlayerAdded:Connect(hookCharacter)
	for _, p in ipairs(Players:GetPlayers()) do hookCharacter(p) end
	RunStateObj:GetAttributeChangedSignal("Mode"):Connect(applySoloHide)
	RunStateObj:GetAttributeChangedSignal("PlayersInRun"):Connect(applySoloHide)
	Players.PlayerRemoving:Connect(function(p)
		dirty[p] = nil
		indexCache[p] = nil
	end)

	DataService.ProfileLoaded.Event:Connect(function(player) task.spawn(onLoaded, player) end)
	for player in pairs(DataService.Profiles) do task.spawn(onLoaded, player) end

	-- batched snapshot pushes + UTC day rollover
	task.spawn(function()
		local day = today()
		while true do
			task.wait(1)
			if today() ~= day then
				day = today()
				for _, p in ipairs(Players:GetPlayers()) do dirty[p] = true end
			end
			for p in pairs(dirty) do
				if p.Parent then task.spawn(self.Send, self, p) else dirty[p] = nil end
			end
		end
	end)
end

return ProgressService
