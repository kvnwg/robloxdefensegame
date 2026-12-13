-- UIKit: shared UI theme + helpers for every UI controller (no Start needed).
-- Design tokens (UIKit.T, see docs/design-review/ui-system/NOTE.md): quiet dark flat panels, 2 px ink outlines,
-- tactile buttons with a darker bottom lip, warm off-white text, Montserrat Heavy for titles/numbers and
-- Montserrat SemiBold for labels (docs/design-review/typography), colour only where it means something
-- (gold = main action / Coins, green = Cash / confirm, red = health / danger, teal = Luck, blue = selection),
-- rarity colors from Data.Rarities, icons from Data.Icons. Helpers: label/button/panel, icon, tooltip (hover or long-press),
-- pressFx (squash + hover lift), popIn/popOut (window open/close), shadow, listIn (list fade-in).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local Mutations = require(ReplicatedStorage.Shared.Data.Mutations)
local Traits = require(ReplicatedStorage.Shared.Data.Traits)
local Icons = require(ReplicatedStorage.Shared.Data.Icons)
local UIData = require(ReplicatedStorage.Shared.Data.UI)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)

local UIKit = {}

---------------------------------------------------------------- theme
local MONTSERRAT = "rbxasset://fonts/families/Montserrat.json"
UIKit.Fonts = {
	Display = Font.new(MONTSERRAT, Enum.FontWeight.Heavy), -- titles, numbers, buttons
	Bold = Font.new(MONTSERRAT, Enum.FontWeight.Bold), -- small emphasised labels
	Body = Font.new(MONTSERRAT, Enum.FontWeight.SemiBold), -- labels, descriptions, toasts
}
UIKit.Font = Enum.Font.MontserratBlack -- legacy Enum (prefer FontFace = UIKit.Fonts.Display)
UIKit.TitleFont = UIKit.Fonts.Display
UIKit.BodyFont = UIKit.Fonts.Body

local hex = Color3.fromHex
-- Design tokens: every screen uses only these.
UIKit.T = {
	Color = {
		Ink = hex("0E1016"), Panel = hex("1B1E27"), Raised = hex("252935"), Well = hex("12151C"), Line = hex("343947"),
		Text = hex("F5F0E6"), TextDim = hex("B4ADA2"), TextFaint = hex("7A756D"),
		Gold = hex("FFC53D"), GoldDeep = hex("B9780F"),
		Green = hex("58CC6A"), GreenDeep = hex("2E8A3E"),
		Red = hex("EF4E4E"), RedDeep = hex("A42A2A"),
		Blue = hex("4DA3FF"), BlueDeep = hex("2463B8"),
		Teal = hex("4FD8C4"), TealDeep = hex("1F8C7E"),
		Violet = hex("A879FF"), VioletDeep = hex("6A3FC2"),
	},
	Radius = { XS = 4, S = 6, M = 10, L = 14 },
	Stroke = { Outline = 2, Row = 1, Selected = 2, Text = 1.5 },
	Space = { XS = 4, S = 8, M = 16, L = 24, XL = 32 }, -- 8 px grid
	Touch = 44, -- minimum touch target
	Shadow = { Transparency = 0.5, Offset = 4 },
	Lip = 0.12, -- bottom share of a button drawn darker (3D lip)
	Motion = {
		Press = TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		Release = TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		Hover = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		Open = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		Close = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		Stagger = 0.025,
		Number = 0.35,
	},
}
local C = UIKit.T.Color

-- Legacy colour names, mapped onto the token palette.
UIKit.Panel = C.Panel
UIKit.PanelBottom = C.Panel
UIKit.Dark = C.Well -- rows, wells, bar backs
UIKit.Raised = C.Raised
UIKit.Line = C.Line
UIKit.Stroke = C.Ink -- outlines
UIKit.Muted = C.TextDim -- secondary text
UIKit.Faint = C.TextFaint
UIKit.Yellow = C.Gold
UIKit.Green = C.Green
UIKit.Blue = C.Blue
UIKit.Purple = C.Violet
UIKit.Pink = hex("E9689A")
UIKit.Orange = hex("F2994A")
UIKit.Cyan = C.Teal
UIKit.Teal = C.Teal
UIKit.Grey = C.Raised -- neutral / secondary button fill
UIKit.Red = C.Red
UIKit.White = C.Text

-- consistent max text sizes
UIKit.Size = { Title = 28, Header = 20, Body = 16, Small = 13 }

-- Darker partner of a fill colour (button lips, outlines).
function UIKit.deep(c)
	for k, v in pairs(C) do
		if v == c and C[k .. "Deep"] then return C[k .. "Deep"] end
	end
	local h, sat, val = c:ToHSV()
	return Color3.fromHSV(h, math.min(1, sat * 1.1), val * 0.62)
end

UIKit.Icons = Icons

local function shade(c, f)
	return c:Lerp(Color3.new(0, 0, 0), f)
end
UIKit.shade = shade

function UIKit.new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

function UIKit.corner(parent, r)
	return UIKit.new("UICorner", { CornerRadius = UDim.new(0, r or UIKit.T.Radius.M) }, parent)
end

function UIKit.stroke(parent, thickness, color)
	return UIKit.new("UIStroke", {
		Thickness = math.min(thickness or 2, 2),
		Color = color or UIKit.Stroke,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, parent)
end

-- Vertical shading: multiplies the object's own color (top = full, bottom = `bottom`).
function UIKit.gradient(parent, bottom)
	bottom = bottom or Color3.fromRGB(190, 190, 205)
	return UIKit.new("UIGradient", {
		Name = "Shade",
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), bottom),
	}, parent)
end

-- Outlined text stroke (UIStroke Contextual) that fades with TextTransparency.
local function textStroke(l, max)
	local st = Instance.new("UIStroke")
	st.Name = "TextStroke"
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.Color = UIKit.Stroke
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Thickness = max >= 26 and 1.5 or 1
	st.Transparency = 0.15
	st.Transparency = math.max(0.15, l.TextTransparency)
	st.Parent = l
	l:GetPropertyChangedSignal("TextTransparency"):Connect(function()
		st.Transparency = math.max(0.15, l.TextTransparency)
	end)
	return st
end

-- Themed text. props.Max = max text size; props.Body = small Builder Sans text; props.NoStroke.
function UIKit.label(parent, props)
	props = props or {}
	local max = props.Max or 22
	local body, noStroke = props.Body, props.NoStroke
	props.Max, props.Body, props.NoStroke = nil, nil, nil
	local base = {
		BackgroundTransparency = 1,
		FontFace = body and UIKit.Fonts.Body or UIKit.Fonts.Display,
		TextColor3 = UIKit.White,
		TextScaled = true,
		TextStrokeColor3 = UIKit.Stroke,
		TextStrokeTransparency = 1,
		Text = "",
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	local l = UIKit.new("TextLabel", base, parent)
	UIKit.new("UITextSizeConstraint", { MaxTextSize = max, MinTextSize = 6 }, l)
	if not noStroke then
		textStroke(l, max)
	end
	return l
end

---------------------------------------------------------------- icons
-- Image icon (or emoji fallback) for a key in Data.Icons.
function UIKit.icon(parent, key, props)
	local id = Icons[key]
	local o
	if type(id) == "string" and id ~= "" then
		o = UIKit.new("ImageLabel", {
			Name = "Icon", BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Fit,
		}, nil)
	else
		o = Instance.new("TextLabel")
		o.Name = "Icon"
		o.BackgroundTransparency = 1
		o.TextScaled = true
		o.FontFace = UIKit.Fonts.Display
		o.TextColor3 = UIKit.White
		o.Text = (Icons.Emoji and Icons.Emoji[key]) or "?"
	end
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

function UIKit.iconImage(key)
	return Icons[key] or ""
end

-- Icon at the left of a button's text (or centered when the button has no text). key=nil removes it.
function UIKit.setIcon(button, key)
	local holder = button:FindFirstChild("BtnIcon")
	local pad = button:FindFirstChild("IconPad")
	if not key then
		if holder then holder:Destroy() end
		if pad then pad:Destroy() end
		return
	end
	if holder and holder:GetAttribute("Key") == key then
		return
	end
	if holder then
		holder:Destroy()
	end
	holder = UIKit.icon(button, key, { Name = "BtnIcon", ZIndex = button.ZIndex + 1 })
	holder:SetAttribute("Key", key)
	if not pad then
		pad = UIKit.new("UIPadding", { Name = "IconPad" }, button)
	end
	local function fit()
		if not holder.Parent then return end
		local h = button.AbsoluteSize.Y
		local s = math.max(14, math.floor(math.min(h * 0.74, button.AbsoluteSize.X * 0.6)))
		holder.Size = UDim2.fromOffset(s, s)
		if button.Text == "" then
			holder.AnchorPoint = Vector2.new(0.5, 0.5)
			holder.Position = UDim2.fromScale(0.5, 0.5)
			pad.PaddingLeft = UDim.new(0, 0)
		else
			holder.AnchorPoint = Vector2.new(1, 0.5)
			holder.Position = UDim2.new(0, -3, 0.5, 0)
			pad.PaddingLeft = UDim.new(0, s + 9)
			pad.PaddingRight = UDim.new(0, 6)
		end
	end
	if not button:GetAttribute("IconFitHooked") then
		button:SetAttribute("IconFitHooked", true)
		button:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			local f = button:FindFirstChild("BtnIcon")
			if f then UIKit._fitIcon(button) end
		end)
		button:GetPropertyChangedSignal("Text"):Connect(function()
			if button:FindFirstChild("BtnIcon") then UIKit._fitIcon(button) end
		end)
	end
	UIKit._fitters = UIKit._fitters or setmetatable({}, { __mode = "k" })
	UIKit._fitters[button] = fit
	fit()
end

function UIKit._fitIcon(button)
	local f = UIKit._fitters and UIKit._fitters[button]
	if f then f() end
end

---------------------------------------------------------------- tooltips
local tipGui, tipFrame, tipLabel
local tipOwner = nil
local function ensureTip()
	if tipGui and tipGui.Parent then return end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	tipGui = UIKit.new("ScreenGui", {
		Name = "TooltipUI", ResetOnSpawn = false, DisplayOrder = 100, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, pg)
	tipFrame = UIKit.new("Frame", {
		Name = "Tip", BackgroundColor3 = Color3.fromRGB(20, 15, 44), BackgroundTransparency = 0.05,
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), Visible = false,
	}, tipGui)
	UIKit.corner(tipFrame, 8)
	UIKit.stroke(tipFrame, 2, UIKit.Yellow)
	UIKit.new("UIPadding", {
		PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
	}, tipFrame)
	tipLabel = UIKit.new("TextLabel", {
		BackgroundTransparency = 1, FontFace = UIKit.BodyFont, TextSize = 15, TextColor3 = UIKit.White,
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, Text = "",
	}, tipFrame)
	UIKit.new("UISizeConstraint", { MaxSize = Vector2.new(240, 400) }, tipLabel)
end

local function showTip(owner, text, at)
	if type(text) == "function" then
		local ok, t = pcall(text)
		text = ok and t or nil
	end
	if not text or text == "" then return end
	ensureTip()
	tipOwner = owner
	tipLabel.Text = tostring(text)
	tipFrame.Visible = true
	task.defer(function()
		if tipOwner ~= owner then return end
		local vp = tipGui.AbsoluteSize
		local sz = tipFrame.AbsoluteSize
		local x = math.clamp(at.X + 14, 4, math.max(4, vp.X - sz.X - 4))
		local y = at.Y + 20
		if y + sz.Y > vp.Y - 4 then
			y = at.Y - sz.Y - 12
		end
		tipFrame.Position = UDim2.fromOffset(x, math.max(4, y))
	end)
	-- watchdog: MouseLeave doesn't always fire (panels opening on top, instant cursor jumps), so close the
	-- tip once its owner is hidden or (hover tips) the mouse is no longer over it
	task.spawn(function()
		while tipOwner == owner do
			task.wait(0.2)
			if tipOwner ~= owner then return end
			local shown = owner.Parent ~= nil and owner.AbsoluteSize.X > 0
			local a = owner
			while shown and a and not a:IsA("LayerCollector") do
				if a:IsA("GuiObject") and not a.Visible then shown = false end
				a = a.Parent
			end
			if shown and a and a:IsA("ScreenGui") and not a.Enabled then shown = false end
			if shown and UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
				local m = UserInputService:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()
				local p, s = owner.AbsolutePosition, owner.AbsoluteSize
				if a and a:IsA("ScreenGui") and a.IgnoreGuiInset then m += game:GetService("GuiService"):GetGuiInset() end
				if m.X < p.X - 4 or m.Y < p.Y - 4 or m.X > p.X + s.X + 4 or m.Y > p.Y + s.Y + 4 then shown = false end
			end
			if not shown then
				if tipFrame and tipOwner == owner then tipFrame.Visible = false tipOwner = nil end
				return
			end
		end
	end)
end

local function hideTip(owner)
	if tipFrame and (owner == nil or tipOwner == owner) then
		tipFrame.Visible = false
		tipOwner = nil
	end
end
UIKit.hideTooltip = hideTip

-- Hover (mouse, 0.3 s) or long-press (touch, 0.5 s) shows a small description. text may be a function.
function UIKit.tooltip(obj, text)
	obj:SetAttribute("Tooltip", type(text) == "string" and text or "")
	local hoverToken, pressToken = 0, 0
	obj.MouseEnter:Connect(function(x, y)
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then return end
		hoverToken += 1
		local my = hoverToken
		task.delay(0.3, function()
			if my == hoverToken and obj.Visible then
				local m = UserInputService:GetMouseLocation()
				showTip(obj, text, m)
			end
		end)
	end)
	obj.MouseLeave:Connect(function()
		hoverToken += 1
		hideTip(obj)
	end)
	obj.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch then return end
		pressToken += 1
		local my = pressToken
		task.delay(0.5, function()
			if my == pressToken then
				local p = obj.AbsolutePosition
				local guiInset = tipGui and tipGui.IgnoreGuiInset and game:GetService("GuiService"):GetGuiInset() or Vector2.zero
				showTip(obj, text, Vector2.new(p.X, p.Y + guiInset.Y - 70))
			end
		end)
	end)
	obj.InputEnded:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch then return end
		pressToken += 1
		task.delay(1.4, function()
			hideTip(obj)
		end)
	end)
	obj:GetPropertyChangedSignal("Visible"):Connect(function()
		if not obj.Visible then hideTip(obj) end
	end)
end

---------------------------------------------------------------- motion
local BACK = UIKit.T.Motion.Open

-- Press feedback: squash-and-bounce on Activated, slight lift while hovered with a mouse.
-- (Skipped if the button already has its own UIScale.)
function UIKit.pressFx(button)
	local hovering = false
	local function scale()
		local sc = button:FindFirstChildOfClass("UIScale")
		if not sc then
			sc = Instance.new("UIScale")
			sc.Name = "PressScale"
			sc.Parent = button
		elseif sc.Name ~= "PressScale" then
			return nil
		end
		return sc
	end
	local M = UIKit.T.Motion
	button.MouseButton1Down:Connect(function()
		local sc = scale()
		if not sc then return end
		TweenService:Create(sc, M.Press, { Scale = 0.94 }):Play()
	end)
	button.Activated:Connect(function()
		local sc = scale()
		if not sc then return end
		sc.Scale = math.min(sc.Scale, 0.94)
		TweenService:Create(sc, M.Release, { Scale = hovering and 1.03 or 1 }):Play()
	end)
	button.MouseEnter:Connect(function()
		if UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then return end
		local sc = scale()
		if not sc then return end
		hovering = true
		TweenService:Create(sc, M.Hover, { Scale = 1.03 }):Play()
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		local sc = button:FindFirstChild("PressScale")
		if sc then
			TweenService:Create(sc, M.Hover, { Scale = 1 }):Play()
		end
	end)
end

-- Window open: scale 0.85 -> 1 with Back easing.
function UIKit.popIn(frame)
	local sc = frame:FindFirstChild("OpenScale") or UIKit.new("UIScale", { Name = "OpenScale" }, frame)
	sc.Scale = 0.92
	TweenService:Create(sc, BACK, { Scale = 1 }):Play()
end

-- Window close: quick shrink, then done() (which should hide it).
function UIKit.popOut(frame, done)
	local sc = frame:FindFirstChild("OpenScale")
	if not sc or not frame.Visible then
		done()
		return
	end
	local tw = TweenService:Create(sc, UIKit.T.Motion.Close, { Scale = 0.92 })
	tw.Completed:Once(function()
		done()
		sc.Scale = 1
	end)
	tw:Play()
end

-- Pop frame in whenever it becomes visible (and/or whenever watchGui gets Enabled).
function UIKit.autoPop(frame, watchGui)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then UIKit.popIn(frame) end
	end)
	if watchGui then
		watchGui:GetPropertyChangedSignal("Enabled"):Connect(function()
			if watchGui.Enabled and frame.Visible then UIKit.popIn(frame) end
		end)
	end
end

-- Drop shadow: a dark sibling that follows the frame's absolute rect (incl. UIScale) and visibility.
function UIKit.shadow(frame, offset, radius)
	offset = offset or 6
	local parent = frame.Parent
	local s = UIKit.new("Frame", {
		Name = frame.Name .. "_Shadow", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55,
		BorderSizePixel = 0, ZIndex = frame.ZIndex - 1, Visible = frame.Visible, Active = false,
	}, parent)
	UIKit.corner(s, radius or 16)
	local function sync()
		if not s.Parent then return end
		local pa = parent:IsA("GuiBase2d") and parent.AbsolutePosition or Vector2.zero
		local p, z = frame.AbsolutePosition, frame.AbsoluteSize
		s.Position = UDim2.fromOffset(p.X - pa.X, p.Y - pa.Y + offset)
		s.Size = UDim2.fromOffset(z.X, z.Y)
		s.Visible = frame.Visible
	end
	frame:GetPropertyChangedSignal("AbsolutePosition"):Connect(sync)
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
	frame:GetPropertyChangedSignal("Visible"):Connect(sync)
	frame.Destroying:Connect(function() s:Destroy() end)
	task.defer(sync)
	return s
end

-- List item entrance: small scale-up with a short stagger (i = position in the list).
function UIKit.listIn(obj, i)
	local sc = obj:FindFirstChild("ListScale") or UIKit.new("UIScale", { Name = "ListScale" }, obj)
	sc.Scale = 0.8
	task.delay(math.min((i or 0) * 0.02, 0.3), function()
		TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
end

---------------------------------------------------------------- widgets
-- Tactile lip: the bottom UIKit.T.Lip of the object is drawn darker (3D button feel).
function UIKit.lip(obj, share)
	share = share or UIKit.T.Lip
	local g = obj:FindFirstChild("Lip") or UIKit.new("UIGradient", { Name = "Lip", Rotation = 90 }, obj)
	local dark = Color3.fromRGB(150, 150, 158)
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1 - share - 0.001, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1 - share, dark),
		ColorSequenceKeypoint.new(1, dark),
	})
	return g
end

-- Themed button: shaded fill, outline in a darker shade of its color, rounded, press/hover fx.
-- props.Max = max text size, props.Icon = Data.Icons key, props.Tooltip = text.
function UIKit.button(parent, props)
	props = props or {}
	local max = props.Max or 22
	local icon, tip = props.Icon, props.Tooltip
	props.Max, props.Icon, props.Tooltip = nil, nil, nil
	local base = {
		FontFace = UIKit.Fonts.Display,
		TextColor3 = UIKit.White,
		TextScaled = true,
		TextStrokeColor3 = UIKit.Stroke,
		TextStrokeTransparency = 1,
		BackgroundColor3 = UIKit.Green,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	local b = UIKit.new("TextButton", base, parent)
	UIKit.new("UITextSizeConstraint", { MaxTextSize = max, MinTextSize = 6 }, b)
	UIKit.corner(b, UIKit.T.Radius.M)
	UIKit.stroke(b, UIKit.T.Stroke.Outline, UIKit.Stroke)
	UIKit.lip(b)
	-- dark text on light fills (gold, green, teal), light text on dark ones
	local function ink()
		local _, _, v = b.BackgroundColor3:ToHSV()
		local light = v > 0.75 and b.BackgroundColor3 ~= UIKit.Red
		b.TextColor3 = light and C.Ink or C.Text
	end
	if props.TextColor3 == nil then
		ink()
		b:GetPropertyChangedSignal("BackgroundColor3"):Connect(ink)
	end
	UIKit.pressFx(b)
	if icon then
		UIKit.setIcon(b, icon)
	end
	if tip then
		UIKit.tooltip(b, tip)
	end
	return b
end

-- Square tile: icon on top, short label underneath (menu / roll bar tiles).
function UIKit.tile(parent, props)
	props = props or {}
	local icon, label, tip = props.Icon, props.Label or "", props.Tooltip
	props.Icon, props.Label, props.Tooltip = nil, nil, nil
	props.Text = ""
	local b = UIKit.button(parent, props)
	UIKit.icon(b, icon, {
		Name = "TileIcon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3),
		Size = UDim2.new(0.8, 0, 0.62, -3), ZIndex = b.ZIndex + 1,
	})
	local l = UIKit.label(b, {
		Name = "TileLabel", Text = label, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2),
		Size = UDim2.new(1, -4, 0.34, 0), Max = 15, ZIndex = b.ZIndex + 1,
	})
	if tip then
		UIKit.tooltip(b, tip)
	end
	return b, l
end

-- Themed panel: navy/purple fill with a vertical gradient, thick dark outline, rounded corners.
function UIKit.panel(parent, props)
	local base = { BackgroundColor3 = UIKit.Panel, BorderSizePixel = 0 }
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	local p = UIKit.new("Frame", base, parent)
	UIKit.corner(p, UIKit.T.Radius.L)
	UIKit.stroke(p, UIKit.T.Stroke.Outline)
	return p
end

-- Rounded progress bar: returns back, fill, text label.
function UIKit.bar(parent, props, fillColor)
	local back = UIKit.new("Frame", {
		BackgroundColor3 = UIKit.Dark, BorderSizePixel = 0,
	}, parent)
	for k, v in pairs(props or {}) do
		back[k] = v
	end
	UIKit.corner(back, UIKit.T.Radius.S)
	UIKit.stroke(back, UIKit.T.Stroke.Outline)
	local fill = UIKit.new("Frame", {
		Name = "Fill", BackgroundColor3 = fillColor or UIKit.Green, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
	}, back)
	UIKit.corner(fill, UIKit.T.Radius.S)
	UIKit.gradient(fill, Color3.fromRGB(205, 205, 210))
	local text = UIKit.label(back, { Name = "Text", Size = UDim2.fromScale(1, 1), Max = 16, ZIndex = back.ZIndex + 2 })
	return back, fill, text
end

-- Small rounded chip (icon + value), e.g. HUD stats. Returns frame, valueLabel.
function UIKit.chip(parent, iconKey, props, color)
	local f = UIKit.new("Frame", { BackgroundColor3 = UIKit.Dark, BackgroundTransparency = 0.1, BorderSizePixel = 0 }, parent)
	for k, v in pairs(props or {}) do
		f[k] = v
	end
	UIKit.corner(f, UIKit.T.Radius.M)
	UIKit.stroke(f, UIKit.T.Stroke.Outline)
	UIKit.icon(f, iconKey, {
		Name = "ChipIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.new(1, 0, 1, -4), SizeConstraint = Enum.SizeConstraint.RelativeYY,
	})
	local l = UIKit.label(f, {
		Name = "Value", Position = UDim2.new(0, 0, 0, 2), Size = UDim2.new(1, -6, 1, -4),
		TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = color or UIKit.White, Max = 20,
	})
	-- keep text clear of the icon
	local pad = UIKit.new("UIPadding", {}, l)
	local function fit()
		pad.PaddingLeft = UDim.new(0, f.AbsoluteSize.Y + 4)
	end
	f:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return f, l
end

function UIKit.gui(name)
	return Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild(name)
end

-- Scale for corner HUD rails so they fit phone landscape (~390 px tall) and tablets.
function UIKit.hudScale(viewport)
	viewport = viewport or workspace.CurrentCamera.ViewportSize
	return math.clamp(math.min(viewport.Y / 640, viewport.X / 1000), 0.72, 1)
end

---------------------------------------------------------------- rarity / item helpers
function UIKit.rarity(tier)
	return Rarities.ById[tier]
end

function UIKit.isRainbow(tier)
	local r = Rarities.ById[tier]
	return r ~= nil and r.Rainbow == true
end

function UIKit.tierColor(tier)
	local r = Rarities.ById[tier]
	return r and r.Color or UIKit.White
end

function UIKit.hue(t, speed)
	return Color3.fromHSV((t * (speed or 0.6)) % 1, 0.65, 1)
end

function UIKit.mutationInfo(id)
	local m = id and Mutations.ById[id]
	if not m then
		return nil
	end
	return string.upper(m.Name or tostring(id)) .. " x" .. tostring(m.Multiplier or 1), m.Color or UIKit.Yellow, m
end

function UIKit.traitName(id)
	local t = id and Traits.ById[id]
	return t and t.Name or (id and tostring(id)) or nil
end

function UIKit.traitDescription(id)
	local t = id and Traits.ById[id]
	return t and t.Description or nil
end

function UIKit.mutationMult(id)
	local m = id and Mutations.ById[id]
	return m and m.Multiplier or 1
end

---------------------------------------------------------------- per-frame driver (number tweens, rarity borders)
local numStates = setmetatable({}, { __mode = "k" }) -- label -> state
local activeNums = {} -- label -> state (tweening)
local rarityGrads = setmetatable({}, { __mode = "k" }) -- UIGradient -> speed (deg/s)
local driver

local function ensureDriver()
	if driver then return end
	driver = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for label, s in pairs(activeNums) do
			if not label.Parent then
				activeNums[label] = nil
			elseif now >= s.T0 then
				local a = math.clamp((now - s.T0) / s.Dur, 0, 1)
				local e = 1 - (1 - a) ^ 3 -- ease out cubic
				local v
				if s.Log then
					v = 10 ^ (s.LogFrom + (s.LogTo - s.LogFrom) * e)
				else
					v = s.From + (s.To - s.From) * e
				end
				if a >= 1 then
					v = s.To
				elseif s.Int then
					v = math.floor(v + 0.5)
				end
				s.Shown = v
				local ok, text = pcall(s.Fmt, v)
				if ok then label.Text = text end
				if a >= 1 then
					activeNums[label] = nil
				end
			end
		end
		for g, speed in pairs(rarityGrads) do
			if g.Parent then
				g.Rotation = (now * speed) % 360
			else
				rarityGrads[g] = nil
			end
		end
	end)
end

-- Bump a GuiObject's size briefly (UIScale named "PunchScale").
function UIKit.punch(obj, scale, seconds)
	if not obj or not obj.Parent then return end
	local sc = obj:FindFirstChild("PunchScale") or UIKit.new("UIScale", { Name = "PunchScale" }, obj)
	sc.Scale = scale or UIData.NumberTween.PunchScale
	TweenService:Create(sc, TweenInfo.new(seconds or UIData.NumberTween.PunchSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Count a label from `from` to `to` over `seconds` (after `delay`), text = formatter(value).
-- formatter defaults to NumberFormat.Short.
function UIKit.tweenNumber(label, from, to, formatter, seconds, delay)
	formatter = formatter or NumberFormat.Short
	from, to = tonumber(from) or 0, tonumber(to) or 0
	local cfg = UIData.NumberTween
	local s = numStates[label] or {}
	numStates[label] = s
	s.From, s.To, s.Fmt = from, to, formatter
	s.Shown = s.Shown or from
	s.Int = from == math.floor(from) and to == math.floor(to)
	s.Log = false
	if from > 0 and to > 0 then
		local ratio = math.max(from, to) / math.min(from, to)
		if ratio > (cfg.LogRatio or 50) then
			s.Log, s.LogFrom, s.LogTo = true, math.log10(from), math.log10(to)
		end
	end
	if not seconds then
		local mags = 0
		if from > 0 and to > 0 then
			mags = math.abs(math.log10(to) - math.log10(from))
		end
		seconds = math.min(cfg.Seconds + cfg.PerMagnitude * mags, cfg.MaxSeconds)
	end
	s.Dur = math.max(seconds, 0.01)
	s.T0 = os.clock() + (delay or 0)
	if from == to then
		activeNums[label] = nil
		s.Shown = to
		label.Text = formatter(to)
		return
	end
	if (delay or 0) <= 0 then
		label.Text = formatter(from)
	end
	activeNums[label] = s
	ensureDriver()
end

-- Ease a label to a new target from whatever it shows now. The first call sets it instantly.
-- opts = { Delay = s, Seconds = s, Punch = bool (bump the label's parent when going up), Instant = bool }
function UIKit.numberTo(label, to, formatter, opts)
	to = tonumber(to) or 0
	formatter = formatter or NumberFormat.Short
	local s = numStates[label]
	if s and s.To == to then
		s.Fmt = formatter
		if not activeNums[label] then
			local text = formatter(to)
			if label.Text ~= text then label.Text = text end
		end
		return
	end
	if not s or s.To == nil or (opts and opts.Instant) then
		activeNums[label] = nil
		numStates[label] = { To = to, Shown = to, Fmt = formatter }
		label.Text = formatter(to)
		return
	end
	local from = s.Shown or to
	UIKit.tweenNumber(label, from, to, formatter, opts and opts.Seconds, opts and opts.Delay)
	if opts and opts.Punch and to > from then
		local target = typeof(opts.Punch) == "Instance" and opts.Punch or label
		task.delay(opts.Delay or 0, function()
			UIKit.punch(target)
		end)
	end
end

-- Stop a running number tween (e.g. before showing a message in the label). The next numberTo
-- call sets the text again.
function UIKit.cancelNumber(label)
	activeNums[label] = nil
	local s = numStates[label]
	if s then
		s.To = nil
	end
end

---------------------------------------------------------------- rarity frames
-- Tier-colored border on an item card. Reuses the card's Border UIStroke (or makes one), sets the tier
-- color and thickness; Mythic+ get a rotating highlight gradient, Rainbow tiers (Infinite) a rainbow one.
-- tier = nil resets the stroke to the default dark outline. Returns the stroke.
function UIKit.rarityFrame(obj, tier, opts)
	opts = opts or {}
	local cfg = UIData.RarityFrame
	local st = opts.Stroke or obj:FindFirstChild("RarityStroke")
	if not st then
		for _, c in ipairs(obj:GetChildren()) do
			if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
				st = c
				break
			end
		end
	end
	if not st then
		st = UIKit.stroke(obj, 2)
	end
	if not st:GetAttribute("BaseThickness") then
		st:SetAttribute("BaseThickness", st.Thickness)
	end
	st.Name = "RarityStroke"
	local g = st:FindFirstChild("RarityGradient")
	local r = tier and Rarities.ById[tier]
	if not r then
		st.Color = UIKit.Stroke
		st.Thickness = st:GetAttribute("BaseThickness")
		if g then
			rarityGrads[g] = nil
			g:Destroy()
		end
		return st
	end
	local color = r.Color
	st.Thickness = opts.Thickness or (cfg.Thickness[r.Order] or 2)
	st:SetAttribute("TierColor", color)
	if r.Order >= (cfg.AnimatedFromOrder or 6) then
		if not g then
			g = UIKit.new("UIGradient", { Name = "RarityGradient" }, st)
		end
		st.Color = UIKit.White -- the gradient carries the colors
		if r.Rainbow then
			local keys = {}
			for i = 0, 6 do
				table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6) % 1, 0.75, 1)))
			end
			g.Color = ColorSequence.new(keys)
			rarityGrads[g] = cfg.RainbowRotateSpeed or 180
		else
			local hi = color:Lerp(UIKit.White, cfg.Highlight or 0.65)
			local lo = shade(color, 0.35)
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, lo),
				ColorSequenceKeypoint.new(0.3, color),
				ColorSequenceKeypoint.new(0.5, hi),
				ColorSequenceKeypoint.new(0.7, color),
				ColorSequenceKeypoint.new(1, lo),
			})
			rarityGrads[g] = cfg.RotateSpeed or 120
		end
		g.Enabled = true
		ensureDriver()
	else
		st.Color = color
		if g then
			rarityGrads[g] = nil
			g:Destroy()
		end
	end
	return st
end

-- Temporarily override a rarity frame (e.g. selection): color = nil restores the tier look.
function UIKit.rarityFrameOverride(st, color, thickness)
	if not st then return end
	local g = st:FindFirstChild("RarityGradient")
	if color then
		if g then g.Enabled = false end
		st.Color = color
	else
		if g then
			g.Enabled = true
			st.Color = UIKit.White
		else
			st.Color = st:GetAttribute("TierColor") or st.Color
		end
	end
	if thickness then st.Thickness = thickness end
end

return UIKit
