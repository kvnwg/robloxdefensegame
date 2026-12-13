-- RebirthStatsPanel (Reference pass): spend Rebirth Points on stat rows (Data.RebirthStats).
-- Light grey header "Rebirth Stats" + red X (back to the Rebirth window), a scrolling list of
-- full-width coloured gradient rows ([icon] Luck (+30%)   Lv. 3   [+]), footer "Rebirth Points: N"
-- and a yellow Reset (tap twice). The server decides: ShopRequest "RebirthStat" (id) / "RebirthStatsReset".
-- Also exposes makeWindow(), the shared window frame used by RebirthPanel.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UIKit = require(script.Parent.UIKit)
local ProfileController = require(script.Parent.ProfileController)
local RebirthStats = require(ReplicatedStorage.Shared.Data.RebirthStats)

local UI = RebirthStats.UI
local RebirthStatsPanel = {}

local function sound(name)
	local ok, Audio = pcall(require, script.Parent.AudioController)
	if ok and Audio and Audio.Play then pcall(Audio.Play, name) end
end
RebirthStatsPanel.sound = sound

-- Window with a light grey header bar (icon + title + red X). Design size w x h (offsets),
-- scaled down to fit the screen. Returns window, body (Frame under the header), closeButton.
function RebirthStatsPanel.makeWindow(parent, name, title, w, h)
	local win = UIKit.new("Frame", {
		Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(w, h), BackgroundColor3 = UI.PanelColor, BorderSizePixel = 0, Active = true,
		ZIndex = 3,
	}, parent)
	UIKit.corner(win, UIKit.T.Radius.L)
	UIKit.stroke(win, UIKit.T.Stroke.Outline, UIKit.T.Color.Ink)
	UIKit.shadow(win, 6, 14)
	local sc = UIKit.new("UIScale", { Name = "FitScale" }, win)
	local function fit()
		local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
		sc.Scale = math.clamp(math.min((vp.X - 24) / w, (vp.Y - 90) / (h + 50)), 0.45, 1)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()

	local header = UIKit.new("Frame", {
		Name = "Header", BackgroundColor3 = UI.HeaderColor, BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 56), ZIndex = 4,
	}, win)
	header.BackgroundTransparency = 1
	UIKit.new("Frame", {
		Name = "Divider", BackgroundColor3 = UIKit.T.Color.Line, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, 0), Size = UDim2.new(1, -32, 0, 1), ZIndex = 4,
	}, header)
	local well = UIKit.new("Frame", {
		Name = "IconWell", BackgroundColor3 = UIKit.T.Color.Raised, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(36, 36), ZIndex = 5,
	}, header)
	UIKit.corner(well, UIKit.T.Radius.S)
	UIKit.icon(well, "Rebirth", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78), ZIndex = 6,
	})
	UIKit.label(header, {
		Name = "Title", Position = UDim2.new(0, 64, 0, 14), Size = UDim2.new(1, -140, 0, 28), Text = string.upper(title),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UI.HeaderTextColor, Max = 24, NoStroke = true, ZIndex = 5,
	})
	local close = UIKit.new("TextButton", {
		Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, 28), Size = UDim2.fromOffset(44, 44),
		Text = "X", FontFace = UIKit.Fonts.Display, TextSize = 20, TextColor3 = UIKit.T.Color.TextDim,
		BackgroundColor3 = UIKit.T.Color.Raised, BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 6,
	}, win)
	UIKit.corner(close, UIKit.T.Radius.M)
	close.MouseEnter:Connect(function() close.BackgroundTransparency = 0; close.TextColor3 = UIKit.T.Color.Red end)
	close.MouseLeave:Connect(function() close.BackgroundTransparency = 1; close.TextColor3 = UIKit.T.Color.TextDim end)
	UIKit.pressFx(close)
	local body = UIKit.new("Frame", {
		Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 1, -56), ZIndex = 3,
	}, win)
	return win, body, close
end

local function fmtLevel(s, lv)
	if lv >= s.MaxLevel then return "MAX" end
	return ("Lv. %d"):format(lv)
end

function RebirthStatsPanel.Build(parent, opts)
	opts = opts or {}
	local shop = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShopRequest")
	local W, H = 520, 430
	local win, body, close = RebirthStatsPanel.makeWindow(parent, "RebirthStats", "Rebirth Stats", W, H)
	win.Visible = false
	close.Activated:Connect(function()
		if opts.OnBack then opts.OnBack() else win.Visible = false end
	end)

	local list = UIKit.new("ScrollingFrame", {
		Name = "Rows", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 10),
		Size = UDim2.new(1, -24, 1, -86), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6, ScrollBarImageColor3 = UI.Yellow, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 4,
	}, body)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	UIKit.new("UIPadding", { PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4) }, list)

	local rows = {}
	local busy = false
	local refresh

	for _, s in ipairs(RebirthStats.List) do
		local row = UIKit.new("Frame", {
			Name = "Row_" .. s.Id, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 60), LayoutOrder = s.Order, ZIndex = 5,
		}, list)
		UIKit.corner(row, 8)
		UIKit.stroke(row, 2.5, Color3.fromRGB(20, 20, 24))
		UIKit.new("UIGradient", { Color = ColorSequence.new(s.Colors[1], s.Colors[2]), Rotation = 0 }, row)
		local pop = UIKit.new("UIScale", { Name = "Pop" }, row)
		UIKit.icon(row, s.Icon, {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(42, 42), ZIndex = 6,
		})
		local name = UIKit.label(row, {
			Name = "StatName", Position = UDim2.new(0, 60, 0, 10), Size = UDim2.new(1, -240, 1, -20),
			TextXAlignment = Enum.TextXAlignment.Left, Max = 24, ZIndex = 6,
		})
		local lvl = UIKit.label(row, {
			Name = "Level", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -72, 0, 12), Size = UDim2.new(0, 100, 1, -24),
			TextXAlignment = Enum.TextXAlignment.Right, Max = 24, ZIndex = 6,
		})
		local plus = UIKit.button(row, {
			Name = "Plus", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(52, 46),
			Text = "+", BackgroundColor3 = UI.Yellow, Max = 34, ZIndex = 7,
			Tooltip = s.Description,
		})
		UIKit.tooltip(row, s.Description)
		local st = { Row = row, Name = name, Level = lvl, Plus = plus, Pop = pop, Shown = nil }
		rows[s.Id] = st

		plus.Activated:Connect(function()
			if busy then return end
			local p = ProfileController.Get()
			local lv = (p.RebirthStats and tonumber(p.RebirthStats[s.Id])) or 0
			if lv >= s.MaxLevel then sound("Error") return end
			if (p.RebirthPoints or 0) < RebirthStats.CostFor(s.Id, lv + 1) then
				sound("Error")
				if opts.Message then opts.Message("Not enough Rebirth Points", false) end
				return
			end
			busy = true
			local okCall, ok, msg = pcall(function() return shop:InvokeServer("RebirthStat", s.Id) end)
			busy = false
			if okCall and ok then
				sound("Upgrade")
				pop.Scale = UI.RowPopScale
				TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				task.delay(0.4, function() pop.Scale = 1 end) -- fallback if tweens don't render
			else
				sound("Error")
				if opts.Message then opts.Message(okCall and msg or "Try again", false) end
			end
			refresh()
		end)
	end

	-- footer
	local footer = UIKit.new("Frame", {
		Name = "Footer", BackgroundTransparency = 1, Position = UDim2.new(0, 16, 1, -68), Size = UDim2.new(1, -32, 0, 56), ZIndex = 4,
	}, body)
	local pointsLabel = UIKit.label(footer, {
		Name = "Points", Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, -170, 1, -16), Text = "Rebirth Points: 0",
		TextXAlignment = Enum.TextXAlignment.Left, Max = 24, ZIndex = 5,
	})
	local reset = UIKit.button(footer, {
		Name = "Reset", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(150, 46),
		Text = "Reset", BackgroundColor3 = UI.Yellow, Max = 24, ZIndex = 5,
		Tooltip = (RebirthStats.ResetCost or 0) > 0 and ("Refund all spent points for %d Cash"):format(RebirthStats.ResetCost)
			or "Refund all spent Rebirth Points (free)",
	})
	local armedUntil = 0
	reset.Activated:Connect(function()
		if busy then return end
		if os.clock() > armedUntil then
			armedUntil = os.clock() + UI.ConfirmSeconds
			reset.Text = "Sure?"
			reset.BackgroundColor3 = UIKit.Red
			task.delay(UI.ConfirmSeconds, function()
				if os.clock() >= armedUntil then refresh() end
			end)
			return
		end
		armedUntil = 0
		busy = true
		local okCall, ok, msg = pcall(function() return shop:InvokeServer("RebirthStatsReset") end)
		busy = false
		if okCall and ok then sound("Sell") else sound("Error") end
		if opts.Message then opts.Message(okCall and msg or "Try again", okCall and ok == true) end
		refresh()
	end)

	refresh = function()
		local p = ProfileController.Get()
		local levels = type(p.RebirthStats) == "table" and p.RebirthStats or {}
		local points = tonumber(p.RebirthPoints) or 0
		for _, s in ipairs(RebirthStats.List) do
			local st = rows[s.Id]
			local lv = tonumber(levels[s.Id]) or 0
			local function fmt(v)
				return ("%s (%s)"):format(s.Name, RebirthStats.EffectText(s.Id, v))
			end
			if st.Shown and lv > st.Shown and win.Visible then
				UIKit.tweenNumber(st.Name, st.Shown, lv, fmt, 0.5)
				UIKit.punch(st.Level, 1.3, 0.3)
			else
				UIKit.cancelNumber(st.Name)
				st.Name.Text = fmt(lv)
			end
			st.Shown = lv
			st.Level.Text = fmtLevel(s, lv)
			local can = lv < s.MaxLevel and points >= RebirthStats.CostFor(s.Id, lv + 1)
			st.Plus.BackgroundColor3 = can and UI.Yellow or UI.Disabled
			st.Plus.AutoButtonColor = can
		end
		pointsLabel.Text = ("Rebirth Points: %d"):format(points)
		if os.clock() > armedUntil then
			reset.Text = "Reset"
			reset.BackgroundColor3 = UI.Yellow
		end
	end

	ProfileController.Changed:Connect(function() refresh() end)
	refresh()
	return { Frame = win, Refresh = refresh }
end

return RebirthStatsPanel
