-- RebirthPanel (Reference pass format): light grey header "Rebirth" + red X;
--   [icon] 1.5x Luck  ->  [icon] 2x Luck      (current vs. after the next rebirth, GameConfig.Rebirth)
--   [icon] 1.5x Cash  ->  [icon] 2x Cash
-- a requirement box ("Rebirthing resets your Cash, dice and upgrades!") over a green progress bar
-- (worlds cleared "3/8", or "World 8 cleared" when RebirthReady), a big green Rebirth button
-- (grey when not ready, tap twice to confirm) and a small green up-arrow button with a red badge
-- for unspent Rebirth Points that opens RebirthStatsPanel.
-- After a rebirth: "Rebirth successful!" under the panel, a flash + confetti and the values tick up.
-- API used by ProgressMenuController: RebirthPanel.Build(gui) -> { Frame, Refresh }.
-- Frame is a full-screen transparent holder for both windows, so hiding it hides both.
-- The server decides everything (ShopRequest "Rebirth").
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UIKit = require(script.Parent.UIKit)
local ProfileController = require(script.Parent.ProfileController)
local RebirthStatsPanel = require(script.Parent.RebirthStatsPanel)
local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local RebirthStats = require(ReplicatedStorage.Shared.Data.RebirthStats)

local UI = RebirthStats.UI
local RebirthPanel = {}

local function fmtX(v)
	local s = string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", "")
	return s .. "x"
end

local function runActive()
	local st = ReplicatedStorage:WaitForChild("RunState"):GetAttribute("State")
	return st == "Wave" or st == "Intermission" or st == "AugmentPick"
end

function RebirthPanel.Build(gui)
	local cfg = GameConfig.Rebirth
	local shop = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShopRequest")

	local holder = UIKit.new("Frame", {
		Name = "RebirthMenu", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 3,
	}, gui)

	local W, H = 600, 420
	local win, body, close = RebirthStatsPanel.makeWindow(holder, "Rebirth", "Rebirth", W, H)

	-- status line under the window ("Rebirth successful!" / errors)
	local status = UIKit.label(win, {
		Name = "Status", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 8), Size = UDim2.new(1, 0, 0, 40),
		Text = "", TextColor3 = UI.Green, Max = 32, ZIndex = 6, Visible = false,
	})
	local statusToken = 0
	local function message(text, ok)
		statusToken += 1
		local my = statusToken
		status.Text = tostring(text or "")
		status.TextColor3 = ok and UI.Green or UIKit.Red
		status.Visible = status.Text ~= ""
		UIKit.punch(status, 1.25, 0.3)
		task.delay(UI.SuccessSeconds, function()
			if statusToken == my then status.Visible = false end
		end)
	end

	-- value rows
	local function valueBox(x, y, iconKey)
		local box = UIKit.new("Frame", {
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(240, 62), BackgroundColor3 = UI.BoxColor,
			BorderSizePixel = 0, ZIndex = 4,
		}, body)
		UIKit.corner(box, UIKit.T.Radius.M)
		UIKit.stroke(box, 1, UI.BoxStroke)
		UIKit.icon(box, iconKey, {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(42, 42), ZIndex = 5,
		})
		local l = UIKit.label(box, {
			Position = UDim2.new(0, 62, 0, 14), Size = UDim2.new(1, -72, 1, -28), TextXAlignment = Enum.TextXAlignment.Left,
			Max = 26, NoStroke = true, ZIndex = 5,
		})
		return l, box
	end
	-- chevron drawn from two bars (the arrow glyph isn't in Montserrat)
	local function arrow(y)
		local hold = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2, y + 31), Size = UDim2.fromOffset(20, 28),
			BackgroundTransparency = 1, ZIndex = 4,
		}, body)
		for i, rot in ipairs({ 45, -45 }) do
			local bar = UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, (i == 1 and -7 or 7)),
				Size = UDim2.fromOffset(18, 5), Rotation = rot, BackgroundColor3 = UIKit.T.Color.TextDim, BorderSizePixel = 0, ZIndex = 4,
			}, hold)
			UIKit.corner(bar, 2)
		end
	end
	local luckNow, luckNowBox = valueBox(30, 20, "Luck")
	local luckNext, luckNextBox = valueBox(W - 270, 20, "Luck")
	arrow(20)
	local cashNow, cashNowBox = valueBox(30, 96, "Cash")
	local cashNext, cashNextBox = valueBox(W - 270, 96, "Cash")
	arrow(96)
	-- UI theme: the "after rebirth" side is the reward, so it reads green (green outline + green stroked text)
	for _, pair in ipairs({ { luckNext, luckNextBox }, { cashNext, cashNextBox } }) do
		local l, box = pair[1], pair[2]
		l.TextColor3 = UI.Green
		local st = box:FindFirstChildOfClass("UIStroke")
		if st then st.Color = UI.Green; st.Thickness = 2.5 end
	end

	-- requirement box
	local req = UIKit.new("Frame", {
		Position = UDim2.fromOffset(20, 174), Size = UDim2.new(1, -40, 0, 92), BackgroundColor3 = UI.BoxColor,
		BorderSizePixel = 0, ZIndex = 4,
	}, body)
	UIKit.corner(req, UIKit.T.Radius.M)
	UIKit.stroke(req, 1, UI.BoxStroke)
	UIKit.label(req, {
		Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 24), Text = "Rebirthing resets your Cash, dice and upgrades.",
		TextColor3 = UIKit.T.Color.TextDim, Max = 16, Body = true, NoStroke = true, ZIndex = 5,
	})
	local barBack = UIKit.new("Frame", {
		Position = UDim2.fromOffset(14, 44), Size = UDim2.new(1, -28, 0, 32), BackgroundColor3 = UIKit.T.Color.Well,
		BorderSizePixel = 0, ZIndex = 5,
	}, req)
	UIKit.corner(barBack, UIKit.T.Radius.S)
	local barFill = UIKit.new("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.Green, BorderSizePixel = 0, ZIndex = 6,
	}, barBack)
	UIKit.corner(barFill, 4)
	local barText = UIKit.label(barBack, {
		Size = UDim2.fromScale(1, 1), Max = 17, ZIndex = 7, Text = "",
	})

	-- buttons
	local btn = UIKit.button(body, {
		Name = "RebirthButton", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(W / 2 - 20, 284),
		Size = UDim2.fromOffset(220, 56), Text = "REBIRTH", BackgroundColor3 = UI.Yellow, Max = 24, ZIndex = 5,
		Tooltip = ("Each rebirth: +%d%% Luck, +%d%% Cash and %d Rebirth Point. Resets Cash, dice and upgrades; keeps worlds and the Index.")
			:format(cfg.LuckPerRebirth * 100, cfg.CashPerRebirth * 100, RebirthStats.PointsPerRebirth),
	})
	local statsBtn = UIKit.button(body, {
		Name = "StatsButton", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(W / 2 + 102, 284),
		Size = UDim2.fromOffset(56, 56), Text = "", BackgroundColor3 = UIKit.T.Color.Violet, Max = 36, ZIndex = 5,
		Tooltip = "Rebirth Stats: spend Rebirth Points on permanent boosts",
	})
	UIKit.icon(statsBtn, "Upgrades", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), ZIndex = 6,
	})
	local badge = UIKit.new("Frame", {
		Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = UI.BadgeRed, Visible = false, ZIndex = 8,
	}, statsBtn)
	UIKit.corner(badge, 14)
	UIKit.stroke(badge, 2, Color3.new(1, 1, 1))
	local badgeText = UIKit.label(badge, { Size = UDim2.fromScale(1, 1), Max = 18, ZIndex = 9, Text = "0" })

	-- stats window
	local statsPanel
	local function showMain()
		if statsPanel then statsPanel.Frame.Visible = false end
		win.Visible = true
		UIKit.popIn(win)
	end
	statsPanel = RebirthStatsPanel.Build(holder, { OnBack = showMain, Message = message })
	-- the stats window shares the status line under the Rebirth window: move it when stats is open
	local function openStats()
		win.Visible = false
		statsPanel.Refresh()
		statsPanel.Frame.Visible = true
		UIKit.popIn(statsPanel.Frame)
	end
	statsBtn.Activated:Connect(openStats)
	statsPanel.Frame:GetPropertyChangedSignal("Visible"):Connect(function()
		status.Parent = statsPanel.Frame.Visible and statsPanel.Frame or win
	end)

	close.Activated:Connect(function()
		holder.Visible = false
	end)

	-- celebration: white flash over the window + confetti in the tier-ish colours
	local function celebrate()
		local flash = UIKit.new("Frame", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1,
			BorderSizePixel = 0, ZIndex = 20,
		}, win)
		UIKit.corner(flash, 12)
		TweenService:Create(flash, TweenInfo.new(UI.FlashSeconds), { BackgroundTransparency = 1 }):Play()
		task.delay(UI.FlashSeconds + 0.1, function() flash:Destroy() end)
		local colors = { UI.Green, UI.Yellow, UIKit.Pink, UIKit.Cyan, UIKit.Purple, Color3.new(1, 1, 1) }
		local rng = Random.new()
		for i = 1, UI.Particles do
			local p = UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2 - 20, 316),
				Size = UDim2.fromOffset(rng:NextInteger(8, 16), rng:NextInteger(8, 16)), Rotation = rng:NextInteger(0, 90),
				BackgroundColor3 = colors[(i % #colors) + 1], BorderSizePixel = 0, ZIndex = 21,
			}, win)
			UIKit.corner(p, 3)
			local a = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(140, 340)
			local t = rng:NextNumber(0.7, 1.2)
			TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(W / 2 - 20 + math.cos(a) * d, 316 + math.sin(a) * d * 0.8 - 60),
				Rotation = p.Rotation + rng:NextInteger(-360, 360), BackgroundTransparency = 1,
			}):Play()
			task.delay(t + 0.1, function() p:Destroy() end)
		end
		for _, b in ipairs({ luckNextBox, cashNextBox, luckNowBox, cashNowBox }) do UIKit.punch(b, 1.12, 0.35) end
	end

	local armedUntil = 0
	local shownN = nil
	local refresh

	local function setValues(n, animate)
		local function luck(k) return 1 + cfg.LuckPerRebirth * k end
		local function cash(k) return 1 + cfg.CashPerRebirth * k end
		local pairsList = {
			{ luckNow, luck, 0, " Luck" }, { luckNext, luck, 1, " Luck" },
			{ cashNow, cash, 0, " Cash" }, { cashNext, cash, 1, " Cash" },
		}
		for _, e in ipairs(pairsList) do
			local label, f, off, suffix = e[1], e[2], e[3], e[4]
			local fmt = function(v) return fmtX(math.floor(v * 100 + 0.5) / 100) .. suffix end
			if animate and shownN then
				UIKit.tweenNumber(label, f(shownN + off), f(n + off), fmt, UI.TickSeconds)
			else
				UIKit.cancelNumber(label)
				label.Text = fmt(f(n + off))
			end
		end
		shownN = n
	end

	local function setButton(text, color)
		btn.Text = text
		btn.BackgroundColor3 = color
		btn.AutoButtonColor = color ~= UI.Disabled
	end

	refresh = function()
		local p = ProfileController.Get()
		local n = tonumber(p.Rebirths) or 0
		setValues(n, shownN ~= nil and n > shownN and holder.Visible)
		local cleared = tonumber(p.HighestClearedWorld) or 0
		local need = cfg.RequiredWorldCleared
		if p.RebirthReady then
			barFill.Size = UDim2.fromScale(1, 1)
			barText.Text = ("World %d cleared"):format(need)
		elseif cleared >= need then
			barFill.Size = UDim2.fromScale(0, 1)
			barText.Text = ("Clear world %d again (0/1)"):format(need)
		else
			barFill.Size = UDim2.fromScale(math.clamp(cleared / need, 0, 1), 1)
			barText.Text = ("%d/%d worlds cleared"):format(math.min(cleared, need), need)
		end
		local points = tonumber(p.RebirthPoints) or 0
		badge.Visible = points > 0
		badgeText.Text = points > 99 and "99+" or tostring(points)
		if os.clock() < armedUntil and p.RebirthReady then return end
		armedUntil = 0
		if not p.RebirthReady then
			setButton("REBIRTH", UI.Disabled)
		elseif runActive() then
			setButton("Finish run", UI.Disabled)
		else
			setButton("REBIRTH", UI.Yellow)
		end
	end

	btn.Activated:Connect(function()
		local p = ProfileController.Get()
		if not p.RebirthReady then
			message(("Clear world %d to rebirth"):format(cfg.RequiredWorldCleared), false)
			RebirthStatsPanel.sound("Error")
			return
		end
		if runActive() then
			message("Finish your run first", false)
			RebirthStatsPanel.sound("Error")
			return
		end
		if os.clock() > armedUntil then
			armedUntil = os.clock() + UI.ConfirmSeconds
			setButton("CONFIRM?", UIKit.T.Color.Red)
			task.delay(UI.ConfirmSeconds, function()
				if os.clock() >= armedUntil then refresh() end
			end)
			return
		end
		armedUntil = 0
		setButton("...", UI.Disabled)
		local okCall, ok, msg = pcall(function() return shop:InvokeServer("Rebirth") end)
		if okCall and ok then
			message("Rebirth successful!", true)
			celebrate() -- the Rebirth sound plays from AudioController on the profile update
		else
			message(okCall and msg or "Try again", false)
		end
		refresh()
	end)

	ProfileController.Changed:Connect(function() refresh() end)
	holder:GetPropertyChangedSignal("Visible"):Connect(function()
		if holder.Visible then
			statsPanel.Frame.Visible = false
			win.Visible = true
			UIKit.popIn(win)
			refresh()
		end
	end)
	refresh()
	return { Frame = holder, Refresh = refresh, OpenStats = function() holder.Visible = true openStats() end }
end

return RebirthPanel
