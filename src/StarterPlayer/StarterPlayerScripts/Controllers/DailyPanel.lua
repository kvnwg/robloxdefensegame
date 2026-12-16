-- DailyPanel: the Daily Rewards window, opened by the HUD's Claim pill (and the lobby popup via
-- ProgressMenuController.Open("Daily")). Feel pass (reference recording): a saturated red checkered header with
-- a calendar gift and a red square X, a charcoal body, Day 1-6 as near-black checkered tiles in a 2x3 grid and a
-- tall Day 7 on the right. Each tile shows its headline reward as a big glossy icon (dark ghost + sparkles) with
-- "xN" under it; side rewards sit as small icons in the top-right corner. Borders are coloured per day, today's
-- is gold with a shimmer and a gentle pulse, Day 7 has a white-pink-violet gradient. Claimed days dim with a big
-- green check. Under the panel: a lime "Reward Ready!" (tap it or today's tile to claim) or a countdown + streak.
-- Data: Data.DailyRewards (rewards: boosts, rerolls, spins, a free rebirth on Day 7) and the server snapshot
-- (ProgressController, Daily = { CanClaim, CycleDay, Streak, BestStreak, CoinMult, Missed });
-- claims with ProgressRequest "ClaimDaily". Look: Data.UI.Daily.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local DailyRewards = require(ReplicatedStorage.Shared.Data.DailyRewards)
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

local function stroked(label, t, color)
	local st = label:FindFirstChild("TextStroke")
	if st then
		st.Color = color or BLACK
		st.Thickness = t or 2
		st.Transparency = 0
	end
	return label
end

-- short amount for one reward ("1.2K" Coins, "x2")
local function amountText(r, mult)
	local n = math.floor(tonumber(r.Amount) or 0)
	if r.Kind == "Coins" or r.Kind == "Cash" then
		return NumberFormat.Short(math.floor(n * (mult or 1)))
	end
	return "x" .. n
end

-- the green check: one smooth shape (user request 2026-12-14: the old one showed a ridge where its two bars
-- crossed, because each bar had its own outline and shading). Both arms share one elbow point with round caps;
-- a dark outline layer sits behind, the fill layer is a CanvasGroup so a single gradient shades the whole check.
local function checkMark(parent, size, z)
	local check = UIKit.new("Frame", {
		Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = z,
	}, parent)
	local thick = math.max(7, math.floor(size * 0.17))
	local outline = math.max(3, math.floor(thick * 0.32))
	local s, e, l = Vector2.new(0.15, 0.53) * size, Vector2.new(0.4, 0.77) * size, Vector2.new(0.87, 0.24) * size
	local function arm(layer, a, b, w, color, zi)
		local d = b - a
		local bar = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
			Size = UDim2.fromOffset(d.Magnitude + w, w), Rotation = math.deg(math.atan2(d.Y, d.X)),
			BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = zi,
		}, layer)
		UIKit.corner(bar, w)
		return bar
	end
	local dark = Color3.fromHex("0F2A14")
	arm(check, s, e, thick + outline * 2, dark, z)
	arm(check, e, l, thick + outline * 2, dark, z)
	local fill = UIKit.new("CanvasGroup", {
		Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z + 1,
	}, check)
	arm(fill, s, e, thick, C.CheckColor, z + 1)
	arm(fill, e, l, thick, C.CheckColor, z + 1)
	UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 200, 170)) }, fill)
	return check
end

function DailyPanel.Build(gui)
	local T, GAP, HH, BW = C.Tile, C.TileGap, C.HeaderHeight, C.BigWidth
	local PAD = 12
	local W = PAD * 2 + 3 * T + 3 * GAP + BW
	local TH = T
	local H = HH + PAD * 2 + TH * 2 + GAP

	-- outer: fit scale + visibility (ProgressMenuController toggles outer.Visible); win: the open pop
	local outer = UIKit.new("Frame", {
		Name = "DailyRewards", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47),
		Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Visible = false, ZIndex = 2,
	}, gui)
	local fit = UIKit.new("UIScale", { Name = "FitScale" }, outer)
	local function refit()
		local vp = gui.AbsoluteSize
		if vp.X < 10 then vp = workspace.CurrentCamera.ViewportSize end
		fit.Scale = math.min(1.15, (vp.X * 0.94) / W, (vp.Y * 0.8) / (H + 70))
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	refit()

	local win = UIKit.new("Frame", {
		Name = "Window", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.PanelColor, BorderSizePixel = 0, ZIndex = 2, Active = true,
	}, outer)
	UIKit.corner(win, C.PanelRadius)
	UIKit.stroke(win, 2, C.PanelStroke).Thickness = 4
	-- drop shadow in the same (scaled) space as the window
	local shadow = UIKit.new("Frame", {
		Name = "Shadow", BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 8), Size = UDim2.fromScale(1, 1), ZIndex = 1,
	}, outer)
	UIKit.corner(shadow, C.PanelRadius + 2)
	outer:GetPropertyChangedSignal("Visible"):Connect(function()
		if outer.Visible then UIKit.popIn(win) end
	end)

	-- header bar: saturated red, lighter at the top, faint checker, dark lip under it
	local bar = UIKit.new("Frame", {
		Name = "Header", BackgroundColor3 = C.HeaderColor, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, HH), ZIndex = 3,
	}, win)
	UIKit.corner(bar, C.PanelRadius)
	UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.HeaderTop), ColorSequenceKeypoint.new(0.55, C.HeaderColor), ColorSequenceKeypoint.new(1, C.HeaderColor),
	}) }, bar)
	-- square off the bottom corners of the header (the body continues below)
	UIKit.new("Frame", {
		Name = "Square", BackgroundColor3 = C.HeaderColor, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, C.PanelRadius), ZIndex = 3,
	}, bar)
	UIKit.checker(bar, { Cell = 13, Transparency = C.HeaderChecker, Radius = C.PanelRadius, ZIndex = 4 })
	UIKit.new("Frame", {
		Name = "Lip", BackgroundColor3 = C.HeaderStroke, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), ZIndex = 5,
	}, bar)
	UIKit.glossIcon(bar, "Daily", {
		Name = "CalIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, -2), Size = UDim2.fromOffset(HH + 4, HH + 4),
		ZIndex = 6, Sparkles = false, GhostTransparency = 0.6,
	})
	stroked(UIKit.label(bar, {
		Name = "Title", Text = "Daily Rewards", Position = UDim2.fromOffset(HH + 22, 9), Size = UDim2.new(1, -HH * 2 - 40, 1, -18),
		TextXAlignment = Enum.TextXAlignment.Left, Max = 30, ZIndex = 6,
	}), 2.5, C.HeaderStroke)
	-- red square X
	local close = UIKit.new("TextButton", {
		Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, -1), Size = UDim2.fromOffset(HH - 8, HH - 8),
		BackgroundColor3 = C.CloseColor, Text = "X", FontFace = UIKit.Fonts.Display, TextSize = 28, TextColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false, ZIndex = 7,
	}, bar)
	UIKit.corner(close, 6)
	UIKit.stroke(close, 2, C.CloseStroke).Thickness = 3
	UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)) }, close)
	local cst = UIKit.new("UIStroke", { Color = C.CloseStroke, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, close)
	cst.LineJoinMode = Enum.LineJoinMode.Round
	UIKit.pressFx(close)
	local function hide()
		local done = false
		local function fin()
			if done then return end
			done = true
			outer.Visible = false
		end
		UIKit.popOut(win, fin)
		task.delay(0.25, fin)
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
			x, y, w, h = PAD + 3 * (T + GAP), HH + PAD, BW, TH * 2 + GAP
		else
			local col, row = (i - 1) % 3, (i - 1) // 3
			x, y, w, h = PAD + col * (T + GAP), HH + PAD + row * (TH + GAP), T, TH
		end
		local border = big and C.BigColor or (C.FutureColors[i] or UIKit.Blue)
		local t = UIKit.new("TextButton", {
			Name = "Day" .. i, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = C.TileColor, BorderSizePixel = 0, ZIndex = 3,
		}, win)
		UIKit.corner(t, C.TileRadius)
		UIKit.checker(t, { Cell = 11, Color = Color3.new(1, 1, 1), Transparency = C.TileChecker, Radius = C.TileRadius, ZIndex = 3 })
		local stroke = UIKit.stroke(t, 2, border)
		stroke.Thickness = C.TileStroke
		-- Day 7: white -> pink -> violet border
		local bigGrad
		if big then
			stroke.Color = Color3.new(1, 1, 1)
			bigGrad = UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, C.BigColors[1]), ColorSequenceKeypoint.new(0.5, C.BigColors[2]), ColorSequenceKeypoint.new(1, C.BigColors[3]),
			}) }, stroke)
		end
		local shimmer = UIKit.new("UIGradient", {
			Name = "Shimmer", Enabled = false, Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, C.TodayColor), ColorSequenceKeypoint.new(0.45, C.TodayColor),
				ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.55, C.TodayColor),
				ColorSequenceKeypoint.new(1, C.TodayColor),
			}),
		}, stroke)
		local pulse = UIKit.new("UIScale", { Name = "Pulse" }, t)
		UIKit.growFx(t, pulse) -- pulses from its centre, over its neighbours (user 2026-12-16)

		-- contents (dimmed together once the day is claimed)
		local content = UIKit.new("CanvasGroup", {
			Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4,
		}, t)
		stroked(UIKit.label(content, {
			Name = "DayLabel", Text = "Day " .. i, Position = UDim2.new(0, 4, 0, big and 10 or 6), Size = UDim2.new(1, -8, 0, big and 32 or 24),
			Max = big and 30 or 23, ZIndex = 6,
		}), 2.2)
		local main = day.Rewards[1]
		local share = big and C.BigIconShare or C.IconShare
		local iconSize = math.floor(w * share)
		UIKit.glossIcon(content, ProgressController.RewardIcon(main), {
			Name = "Reward", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, big and 0.4 or 0.52, 0),
			Size = UDim2.fromOffset(iconSize, iconSize), ZIndex = 5,
		})
		local amount = stroked(UIKit.label(content, {
			Name = "Amount", Text = "", AnchorPoint = Vector2.new(0.5, 1),
			Position = big and UDim2.new(0.5, 0, 0.66, 0) or UDim2.new(0.5, 0, 1, -5),
			Size = UDim2.new(1, -8, 0, big and 30 or 25), Max = big and 28 or 25, ZIndex = 7,
		}), 2.6)
		if big then
			-- the headline's name under its icon ("FREE REBIRTH"), gold
			local nameL = stroked(UIKit.label(content, {
				Name = "RewardName", Text = string.upper(ProgressController.RewardName(main)), AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0.66, 2), Size = UDim2.new(1, -10, 0, 26), Max = 22, ZIndex = 7,
				TextColor3 = Color3.fromHex("FFE36B"),
			}), 2.4, Color3.fromHex("5A2A00"))
			UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("FFF6B0"), Color3.fromHex("FFB52E")) }, nameL)
			amount.Visible = (tonumber(main.Amount) or 1) > 1
		end
		-- side rewards: small glossy icons with their amount (top-right corner of small tiles, a row on Day 7)
		local extras = {}
		local ne = #day.Rewards - 1
		for k = 2, #day.Rewards do
			local r = day.Rewards[k]
			local ex
			if big then
				local slot = (k - 1.5) / ne -- 0..1 across the row
				ex = UIKit.new("Frame", {
					Name = "Extra" .. k, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5 + (slot - 0.5) * 0.5 * ne, 0, 1, -8), Size = UDim2.fromOffset(64, 44), ZIndex = 6,
				}, content)
			else
				-- small tiles: a little round badge in the top-right corner (amount in the tooltip)
				ex = UIKit.new("Frame", {
					Name = "Extra" .. k, BackgroundColor3 = C.PanelColor, AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -4, 0, 4 + (k - 2) * 30), Size = UDim2.fromOffset(28, 28), ZIndex = 7,
				}, content)
				UIKit.corner(ex, 14)
				UIKit.stroke(ex, 2, C.TodayColor)
			end
			UIKit.glossIcon(ex, ProgressController.RewardIcon(r), {
				Name = "Icon", AnchorPoint = Vector2.new(big and 0 or 0.5, 0.5), Position = UDim2.fromScale(big and 0 or 0.5, 0.5),
				Size = UDim2.fromScale(big and 0.95 or 0.82, big and 0.95 or 0.82),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 8, Sparkles = false, GhostTransparency = 0.6,
			})
			local l = stroked(UIKit.label(ex, {
				Text = amountText(r, 1), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 0),
				Size = UDim2.new(0.55, 0, 0.55, 0), Max = 18, ZIndex = 8, TextXAlignment = Enum.TextXAlignment.Right, Visible = big,
			}), 1.8)
			extras[k] = { Reward = r, Label = l }
		end
		-- claimed: contents fade back, a big green check stamps in
		local cs = math.floor(math.min(w, h) * (big and 0.7 or 0.66))
		local check = checkMark(t, cs, 9)
		check.Visible = false
		local checkScale = UIKit.new("UIScale", { Name = "Stamp" }, check)
		UIKit.tooltip(t, function()
			return "Day " .. i .. ": " .. ProgressController.RewardText(day.Rewards, (ProgressController.Get().Daily or {}).CoinMult, "  ")
		end)
		tiles[i] = {
			Frame = t, Stroke = stroke, Shimmer = shimmer, BigGrad = bigGrad, Pulse = pulse, Amount = amount, Extras = extras,
			Content = content, Check = check, CheckScale = checkScale, Border = border, Big = big, Day = day,
			Center = Vector2.new(x + w / 2, y + h / 2),
		}
	end
	local fxLayer = UIKit.new("Frame", { Name = "Fx", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, win)

	-- footer under the panel: lime "Reward Ready!" (tap to claim) or the countdown
	local footer = UIKit.new("TextButton", {
		Name = "Footer", Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 12), Size = UDim2.fromOffset(320, 44),
		BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 3,
	}, outer)
	UIKit.pressFx(footer)
	local footerText = stroked(UIKit.label(footer, {
		Name = "Text", Size = UDim2.fromScale(1, 1), Max = 30, TextColor3 = C.ReadyColor, ZIndex = 4,
	}), 3, C.ReadyStroke)
	local streakText = stroked(UIKit.label(outer, {
		Name = "Streak", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 58), Size = UDim2.new(1, 0, 0, 20),
		Max = 16, TextColor3 = Color3.fromRGB(225, 228, 235), ZIndex = 3,
	}), 1.8)

	local busy = false
	local todayIndex = 1
	local canClaim = false

	local function refresh()
		local dsnap = ProgressController.Get().Daily or {}
		canClaim = dsnap.CanClaim == true
		local cycle = math.clamp(tonumber(dsnap.CycleDay) or 1, 1, n)
		todayIndex = cycle
		local mult = tonumber(dsnap.CoinMult) or 1
		for i, tile in ipairs(tiles) do
			tile.Amount.Text = amountText(tile.Day.Rewards[1], mult)
			for _, ex in pairs(tile.Extras) do
				ex.Label.Text = amountText(ex.Reward, mult)
			end
			local claimed = i < cycle or (i == cycle and not canClaim)
			local isToday = i == cycle and canClaim
			tile.Content.GroupTransparency = claimed and 0.72 or 0
			tile.Check.Visible = claimed
			tile.Shimmer.Enabled = isToday
			if tile.BigGrad then tile.BigGrad.Enabled = not isToday end
			tile.Stroke.Color = isToday and C.TodayColor or (claimed and C.ClaimedColor) or (tile.Big and Color3.new(1, 1, 1) or tile.Border)
			if tile.BigGrad and claimed then tile.BigGrad.Enabled = false end
			tile.Stroke.Thickness = isToday and C.TileStroke + 1 or C.TileStroke
			if not isToday then tile.Pulse.Scale = 1 end
		end
		local streak = tonumber(dsnap.Streak) or 0
		local bits = {}
		local fst = footerText:FindFirstChild("TextStroke")
		if busy then
			footerText.Text = "Claiming..."
			footerText.TextColor3 = Color3.new(1, 1, 1)
		elseif canClaim then
			footerText.Text = "Reward Ready!"
			footerText.TextColor3 = C.ReadyColor
		else
			footerText.Text = "Next reward in " .. hms(ProgressController.ResetIn())
			footerText.TextColor3 = Color3.new(1, 1, 1)
		end
		if fst then fst.Color = (canClaim and not busy) and C.ReadyStroke or BLACK end
		if canClaim and dsnap.Missed then
			table.insert(bits, "Streak lost! Back to Day 1")
		else
			table.insert(bits, streak .. "-day streak")
			local best = tonumber(dsnap.BestStreak)
			if best and best > streak then table.insert(bits, "best " .. best) end
		end
		if canClaim then table.insert(bits, "tap Day " .. todayIndex .. " to claim") end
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
		UIKit.corner(flash, C.TileRadius)
		TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1, Size = tile.Frame.Size + UDim2.fromOffset(24, 24) }):Play()
		task.delay(0.4, function() flash:Destroy() end)
		local icon = ProgressController.RewardIcon(tile.Day.Rewards[1])
		for k = 1, C.BurstCount do
			local ang = (k / C.BurstCount) * math.pi * 2 + math.random() * 0.4
			local dist = C.BurstRadius[1] + math.random() * (C.BurstRadius[2] - C.BurstRadius[1])
			local piece
			if k % 3 == 0 then
				piece = UIKit.sparkle(fxLayer, { Position = UDim2.fromOffset(c.X, c.Y), Size = 18, ZIndex = 22, Static = true })
				TweenService:Create(piece, TweenInfo.new(C.BurstSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.fromOffset(c.X + math.cos(ang) * dist, c.Y + math.sin(ang) * dist), Rotation = 180,
					Size = UDim2.fromOffset(4, 4),
				}):Play()
			else
				piece = UIKit.icon(fxLayer, icon, {
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c.X, c.Y), Size = UDim2.fromOffset(30, 30), ZIndex = 22,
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
				local tile = tiles[claimedIndex]
				if okA then Audio.Play(tile and tile.Big and "LevelUp" or "SpinWin") end
				if tile then
					UIKit.punch(tile.Frame, 1.2, 0.35)
					tile.Check.Visible = true
					tile.CheckScale.Scale = 2.6
					TweenService:Create(tile.CheckScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
					task.delay(0.35, function() tile.CheckScale.Scale = 1 end)
					burst(tile)
				end
				local okN, Notify = pcall(require, script.Parent.NotifyController)
				if okN and Notify.Toast then Notify.Toast(msg or "Claimed!", tile and tile.Big and "gold" or "gift") end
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
		local t = os.clock()
		if tile and canClaim then
			tile.Shimmer.Rotation = (t * C.ShimmerSpeed) % 360
			tile.Pulse.Scale = 1 + C.PulseScale * (0.5 + 0.5 * math.sin(t * C.PulseSpeed))
		end
		local big = tiles[n]
		if big and big.BigGrad and big.BigGrad.Enabled then big.BigGrad.Rotation = 90 + math.sin(t * 1.2) * 40 end
		footerText.Rotation = canClaim and math.sin(t * 3) * 2.5 or 0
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
