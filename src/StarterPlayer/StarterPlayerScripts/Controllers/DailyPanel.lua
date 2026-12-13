-- DailyPanel (Luxury pass 5): the daily login calendar, built by ProgressMenuController (DAILY tile).
-- 7 day tiles (claimed = check, today = glowing gold, later = locked) from Data.DailyRewards and the
-- server snapshot (ProgressController), a streak line and a CLAIM button (ProgressRequest "ClaimDaily").
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local DailyRewards = require(ReplicatedStorage.Shared.Data.DailyRewards)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local ProgressController = require(script.Parent.ProgressController)

local DailyPanel = {}

local function hms(s)
	s = math.max(0, math.ceil(s))
	return string.format("%02d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
end

function DailyPanel.Build(gui)
	local frame, header, body = PanelKit.make(gui, "DAILY REWARDS", "Gift")
	body.Visible = false

	local row = UIKit.new("Frame", {
		Name = "Days", BackgroundTransparency = 1, Position = UDim2.fromScale(0.03, 0.22), Size = UDim2.fromScale(0.94, 0.46), ZIndex = 2,
	}, frame)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0.012, 0), SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, row)

	local n = #DailyRewards.Days
	local tiles = {}
	for i, day in ipairs(DailyRewards.Days) do
		local big = day.Big == true
		local w = big and 0.19 or (0.81 - 0.012 * (n - 1)) / (n - 1)
		local t = UIKit.new("Frame", {
			Name = "Day" .. i, BackgroundColor3 = big and Color3.fromRGB(120, 84, 14) or UIKit.Dark, Size = UDim2.fromScale(w, big and 1 or 0.9),
			LayoutOrder = i, ZIndex = 2,
		}, row)
		UIKit.corner(t, 10)
		local stroke = UIKit.stroke(t, big and 3 or 2, big and UIKit.Yellow or nil)
		UIKit.gradient(t, Color3.fromRGB(170, 165, 195))
		UIKit.label(t, {
			Name = "DayLabel", Text = "DAY " .. i, Position = UDim2.fromScale(0, 0.03), Size = UDim2.fromScale(1, 0.16),
			TextColor3 = big and UIKit.Yellow or UIKit.White, Max = 16, ZIndex = 3,
		})
		UIKit.icon(t, ProgressController.RewardIcon(day.Rewards[#day.Rewards > 1 and big and 1 or 1]), {
			Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.21), Size = UDim2.fromScale(0.62, 0.3),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, ZIndex = 3,
		})
		local reward = UIKit.label(t, {
			Name = "Reward", Text = "", Position = UDim2.new(0, 3, 0.56, 0), Size = UDim2.new(1, -6, 0.42, 0),
			Max = 13, Body = true, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3,
		})
		local shade = UIKit.new("Frame", {
			Name = "Cover", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), ZIndex = 4, Visible = false,
		}, t)
		UIKit.corner(shade, 10)
		local mark = UIKit.label(shade, {
			Name = "Mark", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.9, 0.4),
			Max = 34, ZIndex = 5,
		})
		local lock = UIKit.icon(shade, "Lock", {
			Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.42, 0.42),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, ZIndex = 5,
		})
		tiles[i] = { Frame = t, Stroke = stroke, Reward = reward, Shade = shade, Mark = mark, Lock = lock, Big = big, Day = day }
	end

	local streakLabel = PanelKit.text(frame, 0.04, 0.7, 0.92, 0.08, "", UIKit.Yellow, 22, Enum.TextXAlignment.Center)
	local claimBtn = UIKit.button(frame, {
		Name = "ClaimButton", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromScale(0.5, 0.14),
		Max = 24, Icon = "Gift", Tooltip = "Claim today's reward",
	})
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(0, 44) }, claimBtn)

	local baseHeader = "Log in every day! Missing a day resets your streak."
	header.Text = baseHeader
	local busy = false
	local todayIndex = 1

	local function refresh()
		local snap = ProgressController.Get()
		local dsnap = snap.Daily or {}
		local can = dsnap.CanClaim == true
		local cycle = tonumber(dsnap.CycleDay) or 1
		todayIndex = cycle
		local mult = tonumber(dsnap.CashMult) or 1
		for i, tile in ipairs(tiles) do
			tile.Reward.Text = ProgressController.RewardText(tile.Day.Rewards, mult, "\n")
			local claimed = i < cycle or (i == cycle and not can)
			local isToday = i == cycle and can
			tile.Shade.Visible = not isToday
			tile.Mark.Visible = claimed
			tile.Mark.Text = claimed and "\u{2713}" or ""
			tile.Mark.TextColor3 = UIKit.Green
			tile.Lock.Visible = not claimed and not isToday
			tile.Shade.BackgroundTransparency = claimed and 0.35 or 0.5
			if tile.Stroke then
				tile.Stroke.Color = isToday and UIKit.Yellow or (tile.Big and UIKit.Yellow or UIKit.Stroke)
				tile.Stroke.Thickness = isToday and 4 or (tile.Big and 3 or 2)
			end
		end
		local streak = tonumber(dsnap.Streak) or 0
		if can then
			streakLabel.Text = dsnap.Missed and "Streak lost! Starting again at Day 1"
				or ("Claim Day %d to keep your %d-day streak going!"):format(cycle, math.max(0, streak - 1))
		else
			streakLabel.Text = ("%d-day streak  \u{2022}  best %d"):format(streak, tonumber(dsnap.BestStreak) or streak)
		end
		if busy then
			PanelKit.setButton(claimBtn, "Claiming...", UIKit.Grey)
		elseif can then
			PanelKit.setButton(claimBtn, "CLAIM DAY " .. cycle, UIKit.Green)
		else
			PanelKit.setButton(claimBtn, "Next reward in " .. hms(ProgressController.ResetIn()), UIKit.Grey)
		end
	end

	claimBtn.Activated:Connect(function()
		local dsnap = ProgressController.Get().Daily or {}
		if busy or not dsnap.CanClaim then return end
		busy = true
		refresh()
		task.spawn(function()
			local claimedIndex = todayIndex
			local ok, msg = ProgressController.Request("ClaimDaily")
			busy = false
			refresh()
			PanelKit.flash(header, msg or (ok and "Claimed!" or "Couldn't claim"), ok, function() header.Text = baseHeader end)
			if ok then
				local okA, Audio = pcall(require, script.Parent.AudioController)
				if okA then Audio.Play(tiles[claimedIndex] and tiles[claimedIndex].Big and "LevelUp" or "SpinWin") end
				local tile = tiles[claimedIndex]
				if tile then
					UIKit.punch(tile.Frame, 1.18, 0.35)
					tile.Mark.TextTransparency = 1
					TweenService:Create(tile.Mark, TweenInfo.new(0.35, Enum.EasingStyle.Back), { TextTransparency = 0 }):Play()
				end
				local okN, Notify = pcall(require, script.Parent.NotifyController)
				if okN then Notify.Toast(msg, tile and tile.Big and "gold" or "cash") end
			end
		end)
	end)

	ProgressController.Changed:Connect(function()
		if frame.Visible then refresh() end
	end)
	-- countdown + gentle pulse of today's tile
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		if not frame.Visible then return end
		acc += dt
		local tile = tiles[todayIndex]
		if tile and tile.Stroke and not tile.Shade.Visible then
			tile.Stroke.Transparency = 0.35 + 0.35 * math.sin(os.clock() * 5)
		end
		if acc >= 0.5 then
			acc = 0
			if not (ProgressController.Get().Daily or {}).CanClaim then refresh() end
		end
	end)

	return { Frame = frame, Refresh = refresh }
end

return DailyPanel
