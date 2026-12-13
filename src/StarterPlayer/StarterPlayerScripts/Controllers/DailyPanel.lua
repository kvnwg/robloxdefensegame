-- DailyPanel (reference pass): the Daily Rewards window, opened by the HUD's Claim pill (and the lobby popup
-- via ProgressMenuController.Open("Daily")). Dark panel, red header bar with a calendar and a red square X,
-- Day 1-6 as square tiles in a 2x3 grid and a tall Day 7 tile on the right. Claimed days are dimmed with a
-- big green check, today's tile has a shimmering gold border and a gentle pulse, later days a coloured border.
-- Footer under the panel: green "Reward Ready!" (tap it or today's tile to claim) or a countdown + streak.
-- Data: Data.DailyRewards (rewards, week bonus, grace) and the server snapshot (ProgressController, Daily =
-- { CanClaim, CycleDay, Streak, BestStreak, CashMult, Missed }); claims with ProgressRequest "ClaimDaily".
-- Look: Data.UI.Daily.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local DailyRewards = require(ReplicatedStorage.Shared.Data.DailyRewards)
local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIData = require(ReplicatedStorage.Shared.Data.UI)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)
local ProgressController = require(script.Parent.ProgressController)

local DailyPanel = {}
local C = UIData.Daily
local BLACK = Color3.new(0, 0, 0)

local function hms(s)
	s = math.max(0, math.ceil(s))
	return string.format("%02d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
end

local function blackStroke(label, t)
	local st = label:FindFirstChild("TextStroke")
	if st then st.Color = BLACK; st.Thickness = t or 2 end
	return label
end

-- short amount for one reward ("$1.2K", "x2")
local function amountText(r, mult)
	local n = math.floor(tonumber(r.Amount) or 0)
	if r.Kind == "Cash" then
		return "$" .. NumberFormat.Short(math.floor(n * (mult or 1)))
	end
	return "x" .. n
end

local function rewardName(r)
	if r.Kind == "Cash" then return "Cash" end
	if r.Kind == "TraitRerolls" then return "Trait Rerolls" end
	if r.Kind == "Potion" then
		local p = GameConfig.Potions and GameConfig.Potions[r.PotionId]
		return p and p.Name or "Potion"
	end
	return "Reward"
end

function DailyPanel.Build(gui)
	local T, GAP, HH, BW = C.Tile, C.TileGap, C.HeaderHeight, C.BigWidth
	local W = 20 + 3 * T + 3 * GAP + BW
	local H = C.Height
	local TH = math.floor((H - HH - 20 - GAP) / 2)

	-- outer: fit scale + visibility (ProgressMenuController toggles outer.Visible); inner: open pop
	local outer = UIKit.new("Frame", {
		Name = "DailyRewards", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47),
		Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Visible = false, ZIndex = 2,
	}, gui)
	local fit = UIKit.new("UIScale", { Name = "FitScale" }, outer)
	local function refit()
		local vp = gui.AbsoluteSize
		if vp.X < 10 then vp = workspace.CurrentCamera.ViewportSize end
		fit.Scale = math.min(1, (vp.X * 0.94) / W, (vp.Y * 0.84) / (H + 64))
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	refit()

	local win = UIKit.new("Frame", {
		Name = "Window", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.PanelColor, BorderSizePixel = 0, ZIndex = 2, Active = true,
	}, outer)
	UIKit.corner(win, UIKit.T.Radius.L)
	UIKit.stroke(win, UIKit.T.Stroke.Outline, UIKit.T.Color.Ink)
	UIKit.shadow(win, 6, 14)
	outer:GetPropertyChangedSignal("Visible"):Connect(function()
		if outer.Visible then UIKit.popIn(win) end
	end)

	-- header bar
	local bar = UIKit.new("Frame", {
		Name = "Header", BackgroundColor3 = C.HeaderColor, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, HH), ZIndex = 3,
	}, win)
	bar.BackgroundTransparency = 1
	UIKit.new("Frame", {
		Name = "Divider", BackgroundColor3 = UIKit.T.Color.Line, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, 0), Size = UDim2.new(1, -20, 0, 1), ZIndex = 3,
	}, bar)
	local well = UIKit.new("Frame", {
		Name = "IconWell", BackgroundColor3 = UIKit.T.Color.Raised, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(HH - 14, HH - 14), ZIndex = 4,
	}, bar)
	UIKit.corner(well, UIKit.T.Radius.S)
	UIKit.icon(well, "Free", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78), ZIndex = 5,
	})
	UIKit.label(bar, {
		Name = "Title", Text = "DAILY REWARDS", Position = UDim2.fromOffset(HH + 4, 12), Size = UDim2.new(1, -HH * 2 - 10, 1, -24),
		TextXAlignment = Enum.TextXAlignment.Left, Max = 22, NoStroke = true, ZIndex = 4,
	})
	local close = UIKit.new("TextButton", {
		Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(UIKit.T.Touch, UIKit.T.Touch),
		BackgroundColor3 = UIKit.T.Color.Raised, BackgroundTransparency = 1, Text = "X", FontFace = UIKit.Fonts.Display, TextSize = 20,
		TextColor3 = UIKit.T.Color.TextDim, AutoButtonColor = false, ZIndex = 5,
	}, bar)
	UIKit.corner(close, UIKit.T.Radius.M)
	close.MouseEnter:Connect(function() close.BackgroundTransparency = 0; close.TextColor3 = UIKit.T.Color.Red end)
	close.MouseLeave:Connect(function() close.BackgroundTransparency = 1; close.TextColor3 = UIKit.T.Color.TextDim end)
	UIKit.pressFx(close)
	local function hide()
		local done = false
		local function fin()
			if done then return end
			done = true
			outer.Visible = false
		end
		UIKit.popOut(win, fin)
		task.delay(0.2, fin)
	end
	close.Activated:Connect(hide)

	-- tiles
	local tiles = {}
	local n = math.min(#DailyRewards.Days, 7)
	for i = 1, n do
		local day = DailyRewards.Days[i]
		local big = i == n
		local x, y, w, h
		if big then
			x, y, w, h = 10 + 3 * (T + GAP), HH + 10, BW, TH * 2 + GAP
		else
			local col, row = (i - 1) % 3, (i - 1) // 3
			x, y, w, h = 10 + col * (T + GAP), HH + 10 + row * (TH + GAP), T, TH
		end
		local border = big and C.BigColor or (C.FutureColors[i] or UIKit.Blue)
		local t = UIKit.new("TextButton", {
			Name = "Day" .. i, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = C.TileColor, BorderSizePixel = 0, ZIndex = 3,
		}, win)
		UIKit.corner(t, UIKit.T.Radius.M)
		local stroke = UIKit.stroke(t, 2, border)
		local shimmer = UIKit.new("UIGradient", {
			Enabled = false, Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, C.TodayColor), ColorSequenceKeypoint.new(0.45, C.TodayColor),
				ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.55, C.TodayColor),
				ColorSequenceKeypoint.new(1, C.TodayColor),
			}),
		}, stroke)
		local pulse = UIKit.new("UIScale", { Name = "Pulse" }, t)

		blackStroke(UIKit.label(t, {
			Name = "DayLabel", Text = "Day " .. i, Position = UDim2.new(0, 2, 0, big and 8 or 4), Size = UDim2.new(1, -4, 0, big and 28 or 22),
			Max = big and 26 or 20, ZIndex = 4,
		}))
		local main = day.Rewards[1]
		local iconSize = big and math.floor(w * 0.72) or math.floor(math.min(w, h) * 0.5)
		UIKit.icon(t, ProgressController.RewardIcon(main), {
			Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, big and 0.42 or 0.5, big and 0 or 2),
			Size = UDim2.fromOffset(iconSize, iconSize), ZIndex = 4,
		})
		local amount = blackStroke(UIKit.label(t, {
			Name = "Amount", Text = "", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, big and 0.78 or 1, big and 0 or -3),
			Size = UDim2.new(1, -6, 0, big and 32 or 24), Max = big and 30 or 22, ZIndex = 5,
		}), 2.2)
		-- extra rewards: small icon + amount (corner on small tiles, a row on Day 7)
		local extras = {}
		for k = 2, #day.Rewards do
			local r = day.Rewards[k]
			local ex
			if big then
				ex = UIKit.new("Frame", {
					Name = "Extra" .. k, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new((k - 1) / #day.Rewards, 0, 1, -8), Size = UDim2.fromOffset(58, 30), ZIndex = 4,
				}, t)
			else
				ex = UIKit.new("Frame", {
					Name = "Extra" .. k, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -2, 0, 22 + (k - 2) * 24), Size = UDim2.fromOffset(44, 24), ZIndex = 5,
				}, t)
			end
			UIKit.icon(ex, ProgressController.RewardIcon(r), {
				AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 1, 0),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 5,
			})
			local l = blackStroke(UIKit.label(ex, {
				Text = amountText(r, 1), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.6, 0),
				Size = UDim2.new(0.55, 0, 0.7, 0), Max = 16, ZIndex = 6, TextXAlignment = Enum.TextXAlignment.Right,
			}), 1.5)
			extras[k] = { Reward = r, Label = l }
		end
		local cover = UIKit.new("Frame", {
			Name = "Cover", BackgroundColor3 = BLACK, BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), ZIndex = 7, Visible = false,
		}, t)
		UIKit.corner(cover, 8)
		-- check mark drawn from two bars (the glyph isn't in Montserrat)
		local cs = math.min(w, h) * 0.42
		local check = UIKit.new("Frame", {
			Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(cs, cs), BackgroundTransparency = 1, ZIndex = 8,
		}, cover)
		for _, d in ipairs({
			{ Pos = UDim2.fromScale(0.3, 0.62), Size = UDim2.new(0.42, 0, 0, 7), Rot = 45 },
			{ Pos = UDim2.fromScale(0.6, 0.47), Size = UDim2.new(0.78, 0, 0, 7), Rot = -50 },
		}) do
			local bar2 = UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = d.Pos, Size = d.Size, Rotation = d.Rot,
				BackgroundColor3 = UIKit.T.Color.Green, BorderSizePixel = 0, ZIndex = 8,
			}, check)
			UIKit.corner(bar2, 3)
		end
		local checkScale = UIKit.new("UIScale", { Name = "Stamp" }, check)
		UIKit.tooltip(t, function()
			return "Day " .. i .. ": " .. ProgressController.RewardText(day.Rewards, (ProgressController.Get().Daily or {}).CashMult, "  ")
		end)
		tiles[i] = {
			Frame = t, Stroke = stroke, Shimmer = shimmer, Pulse = pulse, Amount = amount, Extras = extras, Cover = cover,
			Check = check, CheckScale = checkScale, Border = border, Big = big, Day = day, Center = Vector2.new(x + w / 2, y + h / 2),
		}
	end
	local fxLayer = UIKit.new("Frame", { Name = "Fx", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, win)

	-- footer under the panel
	local footer = UIKit.new("TextButton", {
		Name = "Footer", Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 10), Size = UDim2.fromOffset(240, 48),
		BackgroundColor3 = C.TodayColor, BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 3,
	}, outer)
	UIKit.corner(footer, UIKit.T.Radius.M)
	local footerStroke = UIKit.stroke(footer, UIKit.T.Stroke.Outline, UIKit.T.Color.Ink)
	UIKit.pressFx(footer)
	local footerText = UIKit.label(footer, {
		Name = "Text", Position = UDim2.fromOffset(10, 12), Size = UDim2.new(1, -20, 1, -24), Max = 20, TextColor3 = C.ReadyColor, ZIndex = 4,
	})
	local footerTextStroke = footerText:FindFirstChildOfClass("UIStroke")
	local streakText = UIKit.label(outer, {
		Name = "Streak", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 64), Size = UDim2.new(1, 0, 0, 18),
		Max = 14, TextColor3 = UIKit.T.Color.TextDim, Body = true, ZIndex = 3,
	})
	-- footer is a gold CLAIM button when a reward is waiting, plain text otherwise
	local function footerMode(claimable)
		footer.BackgroundTransparency = claimable and 0 or 1
		footerStroke.Enabled = claimable
		if footerTextStroke then footerTextStroke.Enabled = not claimable end
	end

	local busy = false
	local todayIndex = 1
	local canClaim = false

	local function refresh()
		local dsnap = ProgressController.Get().Daily or {}
		canClaim = dsnap.CanClaim == true
		local cycle = math.clamp(tonumber(dsnap.CycleDay) or 1, 1, n)
		todayIndex = cycle
		local mult = tonumber(dsnap.CashMult) or 1
		for i, tile in ipairs(tiles) do
			tile.Amount.Text = amountText(tile.Day.Rewards[1], mult)
			for _, ex in pairs(tile.Extras) do
				ex.Label.Text = amountText(ex.Reward, mult)
			end
			local claimed = i < cycle or (i == cycle and not canClaim)
			local isToday = i == cycle and canClaim
			tile.Cover.Visible = claimed
			tile.Shimmer.Enabled = isToday
			tile.Stroke.Color = isToday and C.TodayColor or tile.Border
			tile.Stroke.Thickness = isToday and 3 or 2
			if not isToday then tile.Pulse.Scale = 1 end
		end
		local streak = tonumber(dsnap.Streak) or 0
		local bits = {}
		if busy then
			footerText.Text = "Claiming..."
			footerText.TextColor3 = UIKit.T.Color.Ink
			footerMode(true)
		elseif canClaim then
			footerText.Text = "CLAIM DAY " .. todayIndex
			footerText.TextColor3 = UIKit.T.Color.Ink
			footerMode(true)
		else
			footerText.Text = "Next reward in " .. hms(ProgressController.ResetIn())
			footerText.TextColor3 = UIKit.T.Color.Text
			footerMode(false)
		end
		if canClaim and dsnap.Missed then
			table.insert(bits, "Streak lost! Back to Day 1")
		else
			table.insert(bits, streak .. "-day streak")
			local best = tonumber(dsnap.BestStreak)
			if best and best > streak then table.insert(bits, "best " .. best) end
		end
		if mult > 1.001 then
			table.insert(bits, "Cash x" .. (math.floor(mult * 100 + 0.5) / 100))
		end
		if (DailyRewards.GraceDays or 0) > 0 then
			table.insert(bits, DailyRewards.GraceDays .. " missed day forgiven")
		end
		streakText.Text = table.concat(bits, "  \u{2022}  ")
	end

	local function burst(tile)
		local c = tile.Center
		local flash = UIKit.new("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(c.X, c.Y), Size = tile.Frame.Size, ZIndex = 21,
		}, fxLayer)
		UIKit.corner(flash, 8)
		TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1, Size = tile.Frame.Size + UDim2.fromOffset(24, 24) }):Play()
		task.delay(0.4, function() flash:Destroy() end)
		local icon = ProgressController.RewardIcon(tile.Day.Rewards[1])
		for k = 1, C.BurstCount do
			local ang = (k / C.BurstCount) * math.pi * 2 + math.random() * 0.4
			local dist = C.BurstRadius[1] + math.random() * (C.BurstRadius[2] - C.BurstRadius[1])
			local piece
			if k % 3 == 0 then
				piece = UIKit.new("Frame", {
					BackgroundColor3 = Color3.fromRGB(255, 240, 150), Size = UDim2.fromOffset(9, 9), Rotation = 45,
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c.X, c.Y), ZIndex = 22,
				}, fxLayer)
				TweenService:Create(piece, TweenInfo.new(C.BurstSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.fromOffset(c.X + math.cos(ang) * dist, c.Y + math.sin(ang) * dist),
					BackgroundTransparency = 1, Rotation = 225,
				}):Play()
			else
				piece = UIKit.icon(fxLayer, icon, {
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c.X, c.Y), Size = UDim2.fromOffset(26, 26), ZIndex = 22,
				})
				local goal = {
					Position = UDim2.fromOffset(c.X + math.cos(ang) * dist, c.Y + math.sin(ang) * dist),
					Rotation = math.random(-180, 180), Size = UDim2.fromOffset(14, 14),
				}
				if piece:IsA("ImageLabel") then goal.ImageTransparency = 1 else goal.TextTransparency = 1 end
				TweenService:Create(piece, TweenInfo.new(C.BurstSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
			end
			task.delay(C.BurstSeconds + 0.1, function() piece:Destroy() end)
		end
	end

	local function claim()
		local dsnap = ProgressController.Get().Daily or {}
		if busy or not dsnap.CanClaim then return end
		busy = true
		refresh()
		task.spawn(function()
			local claimedIndex = todayIndex
			local ok, msg = ProgressController.Request("ClaimDaily")
			busy = false
			refresh()
			local okA, Audio = pcall(require, script.Parent.AudioController)
			if ok then
				if okA then Audio.Play(tiles[claimedIndex] and tiles[claimedIndex].Big and "LevelUp" or "SpinWin") end
				local tile = tiles[claimedIndex]
				if tile then
					UIKit.punch(tile.Frame, 1.2, 0.35)
					tile.Cover.Visible = true
					tile.CheckScale.Scale = 2.6
					TweenService:Create(tile.CheckScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
					task.delay(0.35, function() tile.CheckScale.Scale = 1 end)
					burst(tile)
				end
				local okN, Notify = pcall(require, script.Parent.NotifyController)
				if okN and Notify.Toast then Notify.Toast(msg or "Claimed!", tile and tile.Big and "gold" or "cash") end
			else
				if okA then Audio.Play("Error") end
				footerText.Text = tostring(msg or "Couldn't claim")
				footerText.TextColor3 = UIKit.Red
				task.delay(2, refresh)
			end
		end)
	end
	footer.Activated:Connect(claim)
	for i, tile in ipairs(tiles) do
		tile.Frame.Activated:Connect(function()
			if i == todayIndex and canClaim then claim() end
		end)
	end

	ProgressController.Changed:Connect(function()
		if outer.Visible then refresh() end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		if not outer.Visible then return end
		local tile = tiles[todayIndex]
		if tile and canClaim then
			local t = os.clock()
			tile.Shimmer.Rotation = (t * C.ShimmerSpeed) % 360
			tile.Pulse.Scale = 1 + C.PulseScale * (0.5 + 0.5 * math.sin(t * C.PulseSpeed))
		end
		footerText.Rotation = canClaim and math.sin(os.clock() * 3) * 2 or 0
		acc += dt
		if acc >= 0.5 then
			acc = 0
			if not canClaim then refresh() end
		end
	end)

	refresh()
	return { Frame = outer, Refresh = refresh }
end

return DailyPanel
