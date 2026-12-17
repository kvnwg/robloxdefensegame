-- QuestsPanel (Luxury pass 5): QUESTS tile of the left rail. Tabs:
--   DAILY    3 daily quests with progress bars, rewards and CLAIM (ProgressRequest "ClaimQuest", slot)
--   ACHIEVE  lifetime achievements (claimable first) with CLAIM ("ClaimAchievement", id) and what they unlock
--   TITLES   titles over your head: preview, how to unlock, EQUIP ("EquipTitle", id / "")
--   SKINS    roll reveal skins: colors, how to unlock, EQUIP ("EquipSkin", id)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Data = ReplicatedStorage.Shared.Data
local Quests = require(Data.Quests)
local Titles = require(Data.Titles)
local RollSkins = require(Data.RollSkins)
local Rarities = require(Data.Rarities)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local ProgressController = require(script.Parent.ProgressController)

local QuestsPanel = {}

local STAT_TEXT = {
	Kills = "Defeat %s enemies", BossKills = "Defeat %s bosses", Rolls = "Roll %s times",
	HighestWave = "Reach wave %s", WorldsCleared = "Clear %s world(s)", Rebirths = "Rebirth %s time(s)",
	IndexPercent = "Complete %s%% of the Item Index", BestStreak = "Reach a %s-day login streak",
	TurretsPlaced = "Place %s turrets", Coins = "Earn %s Coins",
}

local function tierName(order)
	local t = Rarities.List[math.clamp(math.floor(order), 1, #Rarities.List)]
	return t and t.Id or "?"
end

local function achievementDesc(a)
	if a.Stat == "RarestTier" then
		return "Roll a " .. tierName(a.Goal) .. " or rarer item"
	end
	return (STAT_TEXT[a.Stat] or (a.Stat .. " %s")):format(NumberFormat.Short(a.Goal))
end

-- titles / skins unlocked by an achievement
local unlocksOf = {}
for _, t in ipairs(Titles.List) do
	local id = t.Unlock and t.Unlock.Achievement
	if id then unlocksOf[id] = unlocksOf[id] or {}; table.insert(unlocksOf[id], "Title: " .. t.Text) end
end
for _, s in ipairs(RollSkins.List) do
	local id = s.Unlock and s.Unlock.Achievement
	if id then unlocksOf[id] = unlocksOf[id] or {}; table.insert(unlocksOf[id], "Skin: " .. s.Name) end
end

local function unlockText(u)
	if u and u.Achievement then
		local a = Quests.AchievementById[u.Achievement]
		return "Achievement: " .. (a and (a.Name .. " (" .. achievementDesc(a) .. ")") or u.Achievement)
	end
	return Titles.UnlockText(u)
end

-- tier-colored outline on a PanelKit row (reuses its UIStroke)
local function tint(row, tier)
	local st = row:FindFirstChildOfClass("UIStroke")
	if st and tier then
		st.Color = UIKit.tierColor(tier)
		st.Thickness = 2.5
	end
end

local animate = true -- entrance animation only when a tab opens (not on every progress push)
local function listIn(obj, i)
	if animate then UIKit.listIn(obj, math.min(i, 12)) end
end

local function hm(s)
	s = math.max(0, math.ceil(s))
	return string.format("%dh %02dm", s // 3600, (s % 3600) // 60)
end

-- opts.Page: built as the Quests tab of the Index window (ProgressMenuController, user request 2026-12-17)
function QuestsPanel.Build(gui, opts)
	local frame, header, body = PanelKit.make(gui, "QUESTS", "Trophy", opts)
	body.Position = UDim2.new(0, UIKit.T.Space.M, 0, PanelKit.BodyBelowTabs + 22)
	body.Size = UDim2.new(1, -UIKit.T.Space.M * 2 + 8, 1, -PanelKit.BodyBelowTabs - 22 - UIKit.T.Space.M)
	header.Position = UDim2.new(0, UIKit.T.Space.M, 0, PanelKit.BodyBelowTabs - 4)
	PanelKit.list(body)

	local tabsBar = UIKit.new("Frame", {
		Name = "Tabs", BackgroundTransparency = 1, Position = UDim2.new(0, UIKit.T.Space.M, 0, PanelKit.TabsY), Size = UDim2.new(1, -UIKit.T.Space.M * 2, 0, PanelKit.TabsH), ZIndex = 2,
	}, frame)
	UIKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0.015, 0), SortOrder = Enum.SortOrder.LayoutOrder }, tabsBar)
	local TABS = {
		{ Id = "Daily", Text = "DAILY", Icon = "Timer" },
		{ Id = "Achieve", Text = "ACHIEVE", Icon = "Trophy" },
		{ Id = "Titles", Text = "TITLES", Icon = "Crown" },
		{ Id = "Skins", Text = "SKINS", Icon = "Star" },
	}
	local current = "Daily"
	local tabButtons = {}
	local refresh
	for i, t in ipairs(TABS) do
		local b = UIKit.button(tabsBar, {
			Name = "Tab_" .. t.Id, Text = t.Text, Size = UDim2.fromScale(0.235, 1), LayoutOrder = i, Max = 16, Icon = t.Icon, ZIndex = 3,
		})
		local dot = UIKit.new("Frame", {
			Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(12, 12),
			BackgroundColor3 = UIKit.Red, ZIndex = 6, Visible = false,
		}, b)
		UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
		tabButtons[t.Id] = { Button = b, Dot = dot }
		b.Activated:Connect(function()
			current = t.Id
			body.CanvasPosition = Vector2.zero
			animate = true
			refresh()
		end)
	end

	local function clearRows()
		for _, c in ipairs(body:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
	end

	local busy = false
	local function act(action, arg, sound)
		if busy then return end
		busy = true
		task.spawn(function()
			local ok, msg = ProgressController.Request(action, arg)
			busy = false
			PanelKit.flash(header, msg or (ok and "Done" or "Couldn't do that"), ok, function() refresh() end)
			if ok and sound then
				local okA, Audio = pcall(require, script.Parent.AudioController)
				if okA then Audio.Play(sound) end
			end
			if ok and (action == "ClaimQuest" or action == "ClaimAchievement") then
				local okN, Notify = pcall(require, script.Parent.NotifyController)
				if okN then Notify.Toast(msg, action == "ClaimAchievement" and "gold" or "trophy") end
			end
			refresh()
		end)
	end

	local function progressBar(parent, value, goal, text, color)
		local back, fill, label = UIKit.bar(parent, {
			Position = UDim2.fromScale(0.03, 0.56), Size = UDim2.fromScale(0.6, 0.3), ZIndex = 3,
		}, color or UIKit.Blue)
		fill.ZIndex = 3
		fill.Size = UDim2.fromScale(math.clamp(goal > 0 and value / goal or 0, 0, 1), 1)
		fill.Visible = value > 0
		label.Text = text
		label.ZIndex = 5
		return back
	end

	local function actionButton(parent, text, color, iconKey, enabled, onClick)
		local b = UIKit.button(parent, {
			AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.98, 0, 1, -8), Size = UDim2.new(0.3, 0, 0, 40), Text = text,
			BackgroundColor3 = color, Max = 15, Icon = iconKey, ZIndex = 3,
		})
		if enabled then
			b.Activated:Connect(onClick)
		else
			-- not actionable: a quiet status label, no button chrome
			b.AutoButtonColor = false
			b.BackgroundTransparency = 1
			b.TextColor3 = UIKit.T.Color.TextFaint
			local st = b:FindFirstChildOfClass("UIStroke"); if st then st.Enabled = false end
			local lip = b:FindFirstChild("Lip"); if lip then lip.Enabled = false end
		end
		return b
	end

	local function buildDaily(snap)
		local mult = tonumber(snap.QuestCoinMult) or 1
		local list = snap.Quests or {}
		if #list == 0 then
			PanelKit.text(PanelKit.row(body, 60, 1), 0.03, 0.2, 0.94, 0.6, "Loading quests...", UIKit.Muted, 18)
			return
		end
		for i, q in ipairs(list) do
			local r = PanelKit.row(body, 84, i)
			PanelKit.text(r, 0.03, 0.1, 0.62, 0.3, q.Desc, q.Claimed and UIKit.T.Color.TextFaint or UIKit.T.Color.Text, 18)
			progressBar(r, q.Progress or 0, q.Goal or 1, NumberFormat.Short(q.Progress or 0) .. " / " .. NumberFormat.Short(q.Goal or 1),
				q.Done and UIKit.Green or UIKit.Blue)
			local rw = PanelKit.text(r, 0.66, 0.1, 0.32, 0.28, ProgressController.RewardText(q.Reward, mult), UIKit.T.Color.Gold, 15, Enum.TextXAlignment.Right)
			rw.ZIndex = 6
			if q.Claimed then
				actionButton(r, "CLAIMED", UIKit.Grey, nil, false)
			elseif q.Done then
				local b = actionButton(r, "CLAIM", UIKit.Green, "Gift", true, function() act("ClaimQuest", q.Slot, "LevelUp") end)
				UIKit.punch(b, 1.1, 0.3)
			else
				actionButton(r, "IN PROGRESS", UIKit.Grey, nil, false)
			end
			listIn(r, i)
		end
		local foot = PanelKit.row(body, 40, 99)
		foot.BackgroundTransparency = 1
		PanelKit.text(foot, 0.03, 0.1, 0.94, 0.8, "New quests in " .. hm(ProgressController.ResetIn()), UIKit.Muted, 16, Enum.TextXAlignment.Center)
	end

	local function buildAchievements(snap)
		local mult = tonumber(snap.QuestCoinMult) or 1
		local states = snap.Achievements or {}
		local list = {}
		for _, a in ipairs(Quests.Achievements) do
			local st = states[a.Id] or {}
			local value = tonumber(st.Value) or 0
			local rank = (st.State == "Done" and 0) or (st.State == "Claimed" and 3) or (1 + (1 - math.clamp(value / a.Goal, 0, 1)))
			table.insert(list, { A = a, State = st.State or "", Value = value, Rank = rank })
		end
		table.sort(list, function(x, y)
			if x.Rank ~= y.Rank then return x.Rank < y.Rank end
			return x.A.Goal < y.A.Goal
		end)
		for i, e in ipairs(list) do
			local a = e.A
			local r = PanelKit.row(body, 92, i)
			PanelKit.text(r, 0.03, 0.06, 0.62, 0.26, a.Name, e.State == "Claimed" and UIKit.T.Color.TextFaint or UIKit.T.Color.Text, 18)
			local extra = unlocksOf[a.Id] and ("  \u{2022}  " .. table.concat(unlocksOf[a.Id], ", ")) or ""
			local d = PanelKit.text(r, 0.03, 0.32, 0.62, 0.22, achievementDesc(a) .. extra, UIKit.Muted, 14)
			d.TextWrapped = true
			local shown, goalText
			if a.Stat == "RarestTier" then
				shown = math.min(e.Value, a.Goal)
				goalText = (e.Value > 0 and tierName(e.Value) or "none") .. " / " .. tierName(a.Goal)
			else
				shown = math.min(e.Value, a.Goal)
				goalText = NumberFormat.Short(math.floor(shown)) .. " / " .. NumberFormat.Short(a.Goal)
			end
			local bar = progressBar(r, shown, a.Goal, goalText, e.State ~= "" and UIKit.Green or UIKit.T.Color.Blue)
			bar.Position = UDim2.fromScale(0.03, 0.6)
			bar.Size = UDim2.fromScale(0.6, 0.28)
			local rw = PanelKit.text(r, 0.66, 0.08, 0.32, 0.24, ProgressController.RewardText(a.Reward, mult), UIKit.T.Color.Gold, 15, Enum.TextXAlignment.Right)
			rw.ZIndex = 6
			if e.State == "Claimed" then
				actionButton(r, "DONE", UIKit.Grey, "Trophy", false)
			elseif e.State == "Done" then
				local b = actionButton(r, "CLAIM", UIKit.Green, "Gift", true, function() act("ClaimAchievement", a.Id, "LevelUp") end)
				tint(r, "Legendary")
			else
				actionButton(r, "LOCKED", UIKit.Grey, "Lock", false)
			end
			listIn(r, i)
		end
	end

	local function buildTitles(snap)
		local owned = snap.Titles or {}
		local equipped = snap.Title or ""
		local none = PanelKit.row(body, 60, 0)
		PanelKit.text(none, 0.03, 0.2, 0.6, 0.6, "No title", UIKit.Muted, 20)
		if equipped == "" then
			actionButton(none, "EQUIPPED", UIKit.Grey, nil, false)
		else
			actionButton(none, "REMOVE", UIKit.Orange, nil, true, function() act("EquipTitle", "", "UIClick") end)
		end
		local list = table.clone(Titles.List)
		table.sort(list, function(x, y)
			local ox, oy = owned[x.Id] and 0 or 1, owned[y.Id] and 0 or 1
			if ox ~= oy then return ox < oy end
			local tx, ty = (Rarities.ById[x.Tier] or {}).Order or 0, (Rarities.ById[y.Tier] or {}).Order or 0
			if tx ~= ty then return tx > ty end
			return x.Order < y.Order
		end)
		for i, t in ipairs(list) do
			local have = owned[t.Id] == true
			local r = PanelKit.row(body, 70, i)
			if have then tint(r, t.Tier) end
			local preview = PanelKit.text(r, 0.03, 0.06, 0.62, 0.5, t.Text, UIKit.White, 26)
			if have then
				ProgressController.StyleTitle(preview, t)
			else
				preview.TextColor3 = UIKit.Grey
			end
			local u = PanelKit.text(r, 0.03, 0.58, 0.62, 0.34, (have and (t.Tier .. " title  \u{2022}  ") or "") .. unlockText(t.Unlock), UIKit.Muted, 13)
			u.TextWrapped = true
			if not have then
				actionButton(r, "LOCKED", UIKit.Grey, "Lock", false)
			elseif equipped == t.Id then
				actionButton(r, "EQUIPPED", UIKit.Grey, "Crown", false)
			else
				actionButton(r, "EQUIP", UIKit.Green, "Equip", true, function() act("EquipTitle", t.Id, "UIClick") end)
			end
			listIn(r, i)
		end
	end

	local function buildSkins(snap)
		local owned = snap.Skins or {}
		local equipped = snap.Skin or "Default"
		for i, s in ipairs(RollSkins.List) do
			local have = owned[s.Id] == true
			local r = PanelKit.row(body, 76, i)
			PanelKit.text(r, 0.2, 0.08, 0.45, 0.42, s.Name, have and UIKit.White or UIKit.Grey, 22)
			local dsc = PanelKit.text(r, 0.2, 0.52, 0.45, 0.4, s.Desc .. (have and "" or ("  \u{2022}  " .. unlockText(s.Unlock))), UIKit.Muted, 13)
			dsc.TextWrapped = true
			-- swatch: the skin colors in a little orb
			local sw = UIKit.new("Frame", {
				Name = "Swatch", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.03, 0, 0.5, 0), Size = UDim2.fromScale(0.75, 0.75),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = UIKit.White, ZIndex = 3,
			}, r)
			UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, sw)
			UIKit.stroke(sw, 2)
			local cs = s.Colors or { Color3.fromRGB(200, 200, 200), Color3.fromRGB(120, 120, 140) }
			local kps = {}
			for k, c in ipairs(cs) do
				table.insert(kps, ColorSequenceKeypoint.new(#cs > 1 and (k - 1) / (#cs - 1) or 0, have and c or c:Lerp(Color3.new(0.2, 0.2, 0.2), 0.7)))
			end
			if #kps == 1 then table.insert(kps, ColorSequenceKeypoint.new(1, kps[1].Value)) end
			UIKit.new("UIGradient", { Color = ColorSequence.new(kps), Rotation = 45 }, sw)
			if not have then
				actionButton(r, "LOCKED", UIKit.Grey, "Lock", false)
			elseif equipped == s.Id then
				actionButton(r, "EQUIPPED", UIKit.Grey, "Roll", false)
			else
				actionButton(r, "EQUIP", UIKit.Green, "Equip", true, function() act("EquipSkin", s.Id, "UIClick") end)
			end
			listIn(r, i)
		end
	end

	local BUILD = { Daily = buildDaily, Achieve = buildAchievements, Titles = buildTitles, Skins = buildSkins }
	local HEADERS = {
		Daily = "Daily quests: new ones every day",
		Achieve = "Achievements: lifetime goals with rewards, titles and badges",
		Titles = "Titles show over your head for everyone to see",
		Skins = "Roll skins change the look of your roll reveals",
	}

	function refresh()
		local snap = ProgressController.Get()
		header.Text = HEADERS[current] or ""
		header.TextColor3 = UIKit.White
		-- tab highlight + dots
		local dailyClaim, achClaim = 0, 0
		for _, q in ipairs(snap.Quests or {}) do
			if q.Done and not q.Claimed then dailyClaim += 1 end
		end
		for _, st in pairs(snap.Achievements or {}) do
			if st.State == "Done" then achClaim += 1 end
		end
		for id, t in pairs(tabButtons) do
			PanelKit.tabStyle(t.Button, id == current)
			t.Dot.Visible = (id == "Daily" and dailyClaim > 0) or (id == "Achieve" and achClaim > 0)
		end
		clearRows()
		local ok, err = pcall(BUILD[current], snap)
		if not ok then warn("[QuestsPanel] " .. tostring(err)) end
		animate = false
	end

	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not frame.Visible then animate = true end -- next open animates its rows
	end)
	-- progress pushes (up to once a second while fighting): rebuild at most every 2 s
	local pendingRefresh = false
	ProgressController.Changed:Connect(function()
		if not frame.Visible or busy or pendingRefresh then return end
		pendingRefresh = true
		task.delay(2, function()
			pendingRefresh = false
			if frame.Visible and not busy then refresh() end
		end)
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 30 and frame.Visible and current == "Daily" and not busy then
			acc = 0
			refresh()
		end
	end)

	return {
		Frame = frame, Refresh = refresh,
		SetTab = function(id)
			if BUILD[id] then current = id animate = true refresh() end
		end,
	}
end

return QuestsPanel
