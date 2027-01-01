-- RebirthPanel (Reference pass format): light grey header "Rebirth" + red X;
--   [icon] 1.5x Luck  ->  [icon] 2x Luck      (current vs. after the next rebirth, GameConfig.Rebirth)
--   [icon] 1.5x Coins  ->  [icon] 2x Coins
-- a requirement box (the next rebirth's step from Util.RebirthRules: "Reach wave 50 solo", "Clear World 2: Desert solo",
-- ...; only solo runs count) over a green progress bar ("Solo: wave 31/50", "Solo: 1/2 worlds cleared"), a big green Rebirth button
-- (grey when not ready, tap twice to confirm) and a small green up-arrow button with a red badge
-- for unspent Rebirth Points that opens RebirthStatsPanel.
-- After a rebirth: "Rebirth successful!" under the panel, a flash + confetti and the values tick up.
-- API used by ProgressMenuController: RebirthPanel.Build(gui, opts) -> { Frame, Refresh }.
-- Frame is a full-screen transparent holder for both windows, so hiding it hides both.
-- opts.Page (since 2026-12-18, user: "where do i even rebirth anymore? it should be a tab in upgrades"): the menu is
-- the Rebirth tab of the Upgrade menu. Frame is then a see-through page filling opts.Page (the tab's window); the
-- content, without its own title bar or X, sits centred in it and scales to fit, and Rebirth Stats opens in it too.
-- The server decides everything (ShopRequest "Rebirth").
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UIKit = require(script.Parent.UIKit)
local ProfileController = require(script.Parent.ProfileController)
local RebirthStatsPanel = require(script.Parent.RebirthStatsPanel)
local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local RebirthStats = require(ReplicatedStorage.Shared.Data.RebirthStats)
local RebirthRules = require(ReplicatedStorage.Shared.Util.RebirthRules)
local Dice = require(ReplicatedStorage.Shared.Data.Dice)

local UI = RebirthStats.UI
local RebirthPanel = {}
-- a rebirth puts your dice back to a new player's: this die equipped (Data.Dice.Start, Wooden since 2027-01-01)
local START_DIE = (Dice.ById[Dice.Start] or {}).Name or tostring(Dice.Start)

local function fmtX(v)
	local s = string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", "")
	return s .. "x"
end

local function runActive()
	local st = ReplicatedStorage:WaitForChild("RunState"):GetAttribute("State")
	return st == "Wave" or st == "Intermission" or st == "AugmentPick"
end

function RebirthPanel.Build(gui, opts)
	local cfg = GameConfig.Rebirth
	local shop = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShopRequest")
	local asPage = type(opts) == "table" and opts.Page ~= nil

	local W, H = 600, 420
	local holder, win, body, close, fitScale
	if asPage then
		holder = UIKit.new("Frame", {
			Name = "Page_Rebirth", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 4,
		}, opts.Page)
		-- the content box (the window's body, 600 x 364) centred and scaled to the tab's window, room left under it for
		-- the status line
		local BH = H - 56
		local fitBox = UIKit.new("Frame", {
			Name = "Fit", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, BH),
			BackgroundTransparency = 1, ZIndex = 4,
		}, holder)
		fitScale = UIKit.new("UIScale", { Name = "FitScale" }, fitBox)
		local function fit()
			local a = holder.AbsoluteSize
			if a.X < 10 or a.Y < 10 then return end
			fitScale.Scale = math.clamp(math.min((a.X - 24) / W, (a.Y - 16) / (BH + 48)), 0.4, 1)
		end
		holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		fit()
		win = UIKit.new("Frame", {
			Name = "Rebirth", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4,
		}, fitBox)
		body = win
	else
		holder = UIKit.new("Frame", {
			Name = "RebirthMenu", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 3,
		}, gui)
		win, body, close = RebirthStatsPanel.makeWindow(holder, "Rebirth", "Rebirth", W, H)
	end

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
	local cashNow, cashNowBox = valueBox(30, 96, "Coin")
	local cashNext, cashNextBox = valueBox(W - 270, 96, "Coin")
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
		Position = UDim2.fromOffset(20, 174), Size = UDim2.new(1, -40, 0, 100), BackgroundColor3 = UI.BoxColor,
		BorderSizePixel = 0, ZIndex = 4,
	}, body)
	UIKit.corner(req, UIKit.T.Radius.M)
	UIKit.stroke(req, 1, UI.BoxStroke)
	-- two lines, wrapped: the longest step ("Clear World 8: Sky Realm solo again") on one scaled line shrank to ~6 px
	-- on a phone. Max 22 in a 52 px box (was 16 in 40): the tab is scaled to ~0.55 on a phone, and at 16 the two lines
	-- read at half the size of the Luck / Coins rows above them (2026-12-18 Studio review)
	local reqLabel = UIKit.label(req, {
		Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 52), Text = "", TextWrapped = true,
		TextColor3 = UIKit.T.Color.TextDim, Max = 22, Body = true, NoStroke = true, ZIndex = 5, RichText = true,
	})
	local barBack = UIKit.new("Frame", {
		Position = UDim2.fromOffset(14, 62), Size = UDim2.new(1, -28, 0, 30), BackgroundColor3 = UIKit.T.Color.Well,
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
		Tooltip = ("Each rebirth: +%d%% Luck, +%d%% Coins and %d Rebirth Point. Resets Coins, upgrades and dice (back to "
			.. "%s); keeps worlds and the Index.")
			:format(cfg.LuckPerRebirth * 100, cfg.CoinsPerRebirth * 100, RebirthStats.PointsPerRebirth, START_DIE),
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
	statsPanel = RebirthStatsPanel.Build(holder, { OnBack = showMain, Message = message, FitTo = asPage and holder or nil })
	-- the stats window shares the status line under the Rebirth window: move it when stats is open
	local function openStats()
		win.Visible = false
		statsPanel.Refresh()
		statsPanel.Frame.Visible = true
		UIKit.popIn(statsPanel.Frame)
	end
	statsBtn.Activated:Connect(openStats)

	-- touch targets: as a tab the content is scaled to fit, and on a phone (about 0.52) the buttons came out 29 px, under
	-- the 44 px rule (Studio phone check 2026-12-18). On touch screens an invisible hit area behind each button reaches
	-- UIKit.T.Touch on screen; a tap on the button itself still presses it.
	local hits = {}
	local function touchHit(target, onTap)
		local hit = UIKit.new("TextButton", {
			Name = target.Name .. "Hit", Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Selectable = false,
			AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = target.ZIndex - 1, Visible = false,
		}, body)
		hit.Activated:Connect(onTap)
		table.insert(hits, { hit = hit, target = target })
	end
	local function sizeHits()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local k = fitScale and fitScale.Scale or 1
		local need = math.ceil((UIKit.T.Touch or 44) / math.max(k, 0.1))
		for _, h in ipairs(hits) do
			local t = h.target
			local w, ht = t.Size.X.Offset, t.Size.Y.Offset
			h.hit.Visible = touch and (w < need or ht < need)
			h.hit.Size = UDim2.fromOffset(math.max(w, need), math.max(ht, need))
			h.hit.Position = UDim2.fromOffset(t.Position.X.Offset + (0.5 - t.AnchorPoint.X) * w, t.Position.Y.Offset + (0.5 - t.AnchorPoint.Y) * ht)
		end
	end
	touchHit(statsBtn, openStats)
	statsPanel.Frame:GetPropertyChangedSignal("Visible"):Connect(function()
		status.Parent = statsPanel.Frame.Visible and statsPanel.Frame or win
	end)

	if close then
		close.Activated:Connect(function()
			holder.Visible = false
		end)
	end

	-- celebration: white flash over the window + confetti in the tier-ish colours
	local function celebrate()
		-- (as a tab: over the whole tab window, not the see-through content box)
		local flash = UIKit.new("Frame", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1,
			BorderSizePixel = 0, ZIndex = 20,
		}, asPage and holder or win)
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
		local function cash(k) return 1 + cfg.CoinsPerRebirth * k end
		local pairsList = {
			{ luckNow, luck, 0, " Luck" }, { luckNext, luck, 1, " Luck" },
			{ cashNow, cash, 0, " Coins" }, { cashNext, cash, 1, " Coins" },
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
		local rq = RebirthRules.Next(p)
		-- the step on its own line, what resets on the next (one run wrapped "(back\nto Iron)." on desktop, 2026-12-18)
		reqLabel.Text = ('<font color="#FFD84A"><b>%s</b></font> to rebirth.\nResets Coins, upgrades and dice (back to %s).')
			:format(rq.Text, START_DIE)
		barFill.Size = UDim2.fromScale(math.clamp(rq.Have / math.max(rq.Goal, 1), 0, 1), 1)
		barText.Text = rq.Progress
		p = table.clone(p)
		p.RebirthReady = rq.Met -- below: "ready" means this rebirth's step is met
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

	local function onRebirth()
		local p = ProfileController.Get()
		local rq = RebirthRules.Next(p)
		if not rq.Met then
			message(rq.Text .. " to rebirth", false)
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
	end
	btn.Activated:Connect(onRebirth)
	touchHit(btn, onRebirth)
	sizeHits()
	if fitScale then fitScale:GetPropertyChangedSignal("Scale"):Connect(sizeHits) end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(sizeHits)

	ProfileController.Changed:Connect(function() refresh() end)
	holder:GetPropertyChangedSignal("Visible"):Connect(function()
		if holder.Visible then
			statsPanel.Frame.Visible = false
			win.Visible = true
			if not asPage then UIKit.popIn(win) end -- a tab just shows, as the other tabs do
			refresh()
		end
	end)
	refresh()
	return { Frame = holder, Refresh = refresh, OpenStats = function() holder.Visible = true openStats() end }
end

return RebirthPanel
