-- UIKit: shared UI theme + helpers for every UI controller (no Start needed).
-- Design tokens (UIKit.T; UI theme pass 2026-12-14, docs/design-review/ui-theme/PLAN.md, after the reference
-- recording's menus): charcoal windows in thick near-black outlines with a colour header per menu (PanelKit.header),
-- near-black checkered rows, glossy colour buttons with a darker lip and white labels stroked in the button's dark
-- shade, Montserrat Heavy / Bold everywhere (docs/design-review/typography), saturated colour coding
-- (gold = main action / Coins, green = confirm, red = health / danger, teal = Luck, blue = selection),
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
local CastleTough = require(ReplicatedStorage.Shared.Util.CastleTough)

local UIKit = {}

---------------------------------------------------------------- theme
local MONTSERRAT = "rbxasset://fonts/families/Montserrat.json"
UIKit.Fonts = {
	Display = Font.new(MONTSERRAT, Enum.FontWeight.Heavy), -- titles, numbers, buttons
	Bold = Font.new(MONTSERRAT, Enum.FontWeight.ExtraBold), -- small emphasised labels
	-- labels, descriptions, toasts: ExtraBold since the HUD restyle (2026-12-15): the reference is heavy throughout
	Body = Font.new(MONTSERRAT, Enum.FontWeight.ExtraBold),
}
UIKit.Font = Enum.Font.MontserratBlack -- legacy Enum (prefer FontFace = UIKit.Fonts.Display)
UIKit.TitleFont = UIKit.Fonts.Display
UIKit.BodyFont = UIKit.Fonts.Body

local hex = Color3.fromHex
-- Design tokens: every screen uses only these.
UIKit.T = {
	Color = {
		-- neutral charcoal family (reference windows), no blue cast
		Ink = hex("0C0C0E"), Panel = hex("2B2B30"), Raised = hex("1C1C21"), Well = hex("141417"), Line = hex("3E3E46"),
		Text = hex("FFFFFF"), TextDim = hex("C9C9D1"), TextFaint = hex("8C8C96"),
		Gold = hex("FFC21A"), GoldDeep = hex("9C6400"),
		Green = hex("3FD154"), GreenDeep = hex("16712A"),
		Red = hex("EE3A3F"), RedDeep = hex("7E1014"),
		Blue = hex("3B8CFF"), BlueDeep = hex("173F99"),
		Teal = hex("26CDB8"), TealDeep = hex("0D6A5F"),
		Violet = hex("9B5CFF"), VioletDeep = hex("4D22A6"),
		Neutral = hex("5C5C68"), NeutralDeep = hex("26262C"), -- secondary buttons (glossy grey block)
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
		Close = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		-- menu open (feel pass, measured on the reference at 60 fps): the window starts at 55% scale and a little
		-- low, springs up past full size by ~3% in 0.2 s and settles by ~0.33 s.
		OpenFrom = 0.55, OpenOvershoot = 1.03, OpenUp = 0.2, OpenSettle = 0.13, OpenRise = 36, OpenRiseMinHeight = 200,
		CloseTo = 0.9,
		-- while any menu is open: the 3D view blurs and the camera eases in a little (FOV degrees)
		MenuBlur = 14, MenuBlurIn = 0.12, MenuBlurOut = 0.18, MenuFov = 5, MenuFovSeconds = 0.25,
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
UIKit.Grey = C.Neutral -- neutral / secondary button fill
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
		Thickness = math.min(thickness or 2, 3),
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
	st.Thickness = max >= 30 and 2.5 or max >= 18 and 2 or 1.5
	st.Transparency = math.max(0.05, l.TextTransparency)
	st.Parent = l
	l:GetPropertyChangedSignal("TextTransparency"):Connect(function()
		st.Transparency = math.max(0.05, l.TextTransparency)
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
	local isText = o:IsA("TextLabel")
	for k, v in pairs(props or {}) do
		if isText and (k == "ImageColor3" or k == "ImageTransparency" or k == "ScaleType" or k == "Image") then
			-- glyph fallback: map image props onto the text
			if k == "ImageColor3" then o.TextColor3 = v elseif k == "ImageTransparency" then o.TextTransparency = v end
		else
			o[k] = v
		end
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
		local bo = button:GetAttribute("IconBreakout")
		if bo and button.Text ~= "" then
			-- a tab (PanelKit.tabStyle): the icon is bo x the pill's height and hangs over the pill's left end
			local s2 = math.max(14, math.floor(h * bo))
			local TB = UIData.Theme and UIData.Theme.Tab or {}
			local cx = math.floor(s2 * (0.5 - (TB.IconOverhang or 0.12)))
			local padL = cx + math.floor(s2 * 0.5) + 2
			holder.Size = UDim2.fromOffset(s2, s2)
			holder.AnchorPoint = Vector2.new(0.5, 0.5)
			holder.Position = UDim2.new(0, cx - padL, 0.5, -math.floor(h * 0.06))
			pad.PaddingLeft = UDim.new(0, padL)
			pad.PaddingRight = UDim.new(0, 6)
			return
		end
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
local tipGui, tipRoot, tipFrame, tipLabel
local tipOwner = nil
-- Points are kept as Roblox measures AbsolutePosition and InputObject.Position: from below the top bar on desktop and
-- from the safe area's corner on a notch phone (the upgrades tree's rule, upgrades-screen/NOTE.md). The tip sits at
-- that point minus its layer's own corner, so it lands right on every device (until 2026-12-17 it added the top bar
-- back, and on a notch phone a long-press tip sat off by the safe area).
local function ensureTip()
	if tipGui and tipGui.Parent then return end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	tipGui = UIKit.new("ScreenGui", {
		Name = "TooltipUI", ResetOnSpawn = false, DisplayOrder = 100, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, pg)
	tipRoot = UIKit.new("Frame", {
		Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Active = false,
	}, tipGui)
	tipFrame = UIKit.new("Frame", {
		Name = "Tip", BackgroundColor3 = Color3.fromRGB(28, 28, 33), BackgroundTransparency = 0.02,
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), Visible = false,
	}, tipRoot)
	UIKit.corner(tipFrame, 8)
	UIKit.stroke(tipFrame, 2.5, UIKit.Stroke)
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

-- the mouse in AbsolutePosition space (desktop: the screen point less the top bar)
local function mousePoint()
	return UserInputService:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()
end

-- at: a point in AbsolutePosition space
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
		local vp = tipRoot.AbsoluteSize
		local sz = tipFrame.AbsoluteSize
		local p = at - tipRoot.AbsolutePosition
		local x = math.clamp(p.X + 14, 4, math.max(4, vp.X - sz.X - 4))
		local y = p.Y + 20
		if y + sz.Y > vp.Y - 4 then
			y = p.Y - sz.Y - 12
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
				-- the mouse and the owner in the same space (an IgnoreGuiInset owner too: AbsolutePosition doesn't change)
				local m = mousePoint()
				local p, s = owner.AbsolutePosition, owner.AbsoluteSize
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
				showTip(obj, text, mousePoint())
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
				showTip(obj, text, Vector2.new(p.X, p.Y - 70))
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

-- Grow from the centre (user 2026-12-16: the Day 1 tile "extends outwards from the top left corner. i want ut to
-- expand outwards from the centre instead"). A UIScale grows its object around the object's AnchorPoint (measured
-- in Studio: a (0,0)-anchored frame at 2x grows right and down; a cell of a UIGridLayout / UIListLayout grows from
-- its centre). centerPivot moves the AnchorPoint to the centre and shifts Position so nothing moves. A later
-- Position write by other code is taken as meant for the old anchor and shifted the same way, so layout code keeps
-- working. Left alone: layout cells (already centred), and objects whose drawn size isn't their Size property
-- (AutomaticSize, aspect / size constraints, a SizeConstraint other than RelativeXY).
local pivots = setmetatable({}, { __mode = "k" })
function UIKit.centerPivot(obj)
	if not obj or pivots[obj] ~= nil or not obj:IsA("GuiObject") then return end
	pivots[obj] = false
	local parent = obj.Parent
	if parent and parent:FindFirstChildWhichIsA("UIGridStyleLayout") then return end
	local ap = obj.AnchorPoint
	if math.abs(ap.X - 0.5) < 1e-3 and math.abs(ap.Y - 0.5) < 1e-3 then return end
	if obj.AutomaticSize ~= Enum.AutomaticSize.None or obj.SizeConstraint ~= Enum.SizeConstraint.RelativeXY
		or obj:FindFirstChildWhichIsA("UIAspectRatioConstraint") or obj:FindFirstChildWhichIsA("UISizeConstraint") then
		return
	end
	local d = Vector2.new(0.5, 0.5) - ap
	local st = { Logical = obj.Position }
	local function shift()
		local sz = obj.Size
		return UDim2.new(sz.X.Scale * d.X, sz.X.Offset * d.X, sz.Y.Scale * d.Y, sz.Y.Offset * d.Y)
	end
	local function apply()
		obj.Position = st.Logical + shift()
		st.Written = obj.Position -- read back: Scale is stored as float32, so compare against what was stored
	end
	pivots[obj] = st
	obj.AnchorPoint = Vector2.new(0.5, 0.5)
	apply()
	obj:GetPropertyChangedSignal("Position"):Connect(function()
		local p = obj.Position
		if p == st.Written then return end -- our own write (signals can arrive deferred)
		if st.Drawn then
			-- UIKit's own moves (popIn's rise) are in drawn terms
			st.Logical = p - shift()
			st.Written = p
			return
		end
		st.Logical = p
		apply()
	end)
	obj:GetPropertyChangedSignal("Size"):Connect(apply)
end

-- While sc grows obj past 1, obj draws over its neighbours (user 2026-12-16: a growing tile "should tuck over the
-- squares around it instead of under"): its ZIndex goes up by one (siblings with the same ZIndex draw in child
-- order, so a later neighbour used to cover it); in a Global ZIndex gui its descendants go up with it.
local raised = setmetatable({}, { __mode = "k" })
function UIKit.raiseOnGrow(obj, sc)
	if not obj or not sc or raised[sc] then return end
	raised[sc] = true
	local up = false
	local function set(on)
		if on == up or not obj.Parent then return end
		up = on
		local dz = on and 1 or -1
		obj.ZIndex += dz
		local gui = obj:FindFirstAncestorWhichIsA("ScreenGui")
		if gui and gui.ZIndexBehavior == Enum.ZIndexBehavior.Global then
			for _, x in ipairs(obj:GetDescendants()) do
				if x:IsA("GuiObject") then x.ZIndex += dz end
			end
		end
	end
	sc:GetPropertyChangedSignal("Scale"):Connect(function()
		set(sc.Scale > 1.002)
	end)
	set(sc.Scale > 1.002)
end

-- Both at once: the usual setup for anything that pulses, punches or pops.
function UIKit.growFx(obj, sc)
	UIKit.centerPivot(obj)
	UIKit.raiseOnGrow(obj, sc)
end

-- Label motion (user 2026-12-16, Data.UI.LabelMotion): labelFx(label, opts) gives a label a sheen that sweeps
-- across its words now and then, one label of opts.Group at a time (only labels on screen take a turn), and with
-- opts.Tilt a slow sway. opts: Group (default "Buttons"), Tint (Color3, the band), Tilt (true / degrees).
-- On white words the band is a gold UIGradient on the label itself (it multiplies the text colour). Coloured words
-- (the gold Coin number, a grey idle tab) and buttons with a background get a copy of the words on top instead
-- ("LabelShine", white band, hidden between sweeps), so the light brightens them.
-- Round 2: every other short label on screen (tabs, counters, captions, card names) takes a turn too: the auto
-- picker (LabelMotion.Auto) starts one sweep every Auto.Every seconds on a random one, so the screen always has a
-- glint somewhere and never more than one or two at once.
local LM = UIData.LabelMotion or {}
local LA = LM.Auto or {}
local lmGroups = {} -- name -> { List = {labels}, Turn = 0, Next = 0 }
local lmRegistered = setmetatable({}, { __mode = "k" }) -- labels in a group (the auto picker leaves them alone)
local lmTilts = setmetatable({}, { __mode = "k" }) -- label -> { Deg, Phase }
local lmConn
local GOLD_BAND = Color3.fromRGB(255, 222, 110)
local lmLast = setmetatable({}, { __mode = "k" }) -- label -> os.clock() of its last sweep (LM.MinGap)
-- inside the ScreenGui's own area (its AbsoluteSize already leaves out the top bar inset when it should)
local function onScreen(obj, gui)
	local p, sz = obj.AbsolutePosition, obj.AbsoluteSize
	if sz.X <= 1 or sz.Y <= 1 then return false end
	local area = gui.AbsoluteSize
	return p.X + sz.X > 0 and p.Y + sz.Y > 0 and p.X < area.X and p.Y < area.Y
end
local function shownOnScreen(obj)
	local o = obj
	while o and o:IsA("GuiObject") do
		if not o.Visible then return false end
		if o:IsA("CanvasGroup") and o.GroupTransparency > 0.5 then return false end -- faded out
		o = o.Parent
	end
	if not (o and o:IsA("ScreenGui")) or not o.Enabled then return false end
	return onScreen(obj, o) and obj:IsDescendantOf(Players.LocalPlayer)
end
local function rested(l, now)
	return now - (lmLast[l] or -1e9) >= (LM.MinGap or 6)
end
local function nearWhite(c)
	return c.R > 0.85 and c.G > 0.85 and c.B > 0.85
end
local function sheenSequence(tint, w)
	w = w or LM.Width or 0.14
	local white = Color3.new(1, 1, 1)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, white), ColorSequenceKeypoint.new(0.5 - w, white), ColorSequenceKeypoint.new(0.5, tint),
		ColorSequenceKeypoint.new(0.5 + w, white), ColorSequenceKeypoint.new(1, white),
	})
end
local function bandTransparency(alpha, w)
	w = w or LM.Width or 0.14
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5 - w, 1), NumberSequenceKeypoint.new(0.5, alpha),
		NumberSequenceKeypoint.new(0.5 + w, 1), NumberSequenceKeypoint.new(1, 1),
	})
end
-- Round 2: the band runs across the words only (it crossed the whole label box before, so on a wide label it was
-- over the words for a frame or two). Returns the Offset.X to start and end at and the band's half width, as
-- fractions of `box` (the label, or its LabelShine copy, which sits inside the label's padding).
local function textSpan(label, box)
	local bp, bs = box.AbsolutePosition.X, box.AbsoluteSize.X
	local lp, ls = label.AbsolutePosition.X, label.AbsoluteSize.X
	if bs < 1 or ls < 1 then
		return -1, 1, LM.Width or 0.14
	end
	local cl, cr = lp, lp + ls
	local pad = label:FindFirstChildOfClass("UIPadding")
	if pad then
		cl += pad.PaddingLeft.Scale * ls + pad.PaddingLeft.Offset
		cr -= pad.PaddingRight.Scale * ls + pad.PaddingRight.Offset
	end
	local tw = math.clamp(label.TextBounds.X, 1, math.max(1, cr - cl))
	local x0
	if label.TextXAlignment == Enum.TextXAlignment.Left then
		x0 = cl
	elseif label.TextXAlignment == Enum.TextXAlignment.Right then
		x0 = cr - tw
	else
		x0 = (cl + cr - tw) / 2
	end
	local f0, f1 = (x0 - bp) / bs, (x0 + tw - bp) / bs
	local w = math.clamp((f1 - f0) * (LM.BandOfText or 0.28), 0.02, 0.24)
	local lead = w * (LM.Lead or 1)
	return f0 - lead - 0.5, f1 + lead - 0.5, w -- the band's centre sits at 0.5 + Offset.X
end
local function sweepTween(g, from, to)
	g.Offset = Vector2.new(from, 0)
	return TweenService:Create(g, TweenInfo.new(LM.Seconds or 0.65, Enum.EasingStyle.Linear), { Offset = Vector2.new(to, 0) })
end
local SHINE_COPY = { "Text", "FontFace", "TextScaled", "TextSize", "TextWrapped", "RichText", "TextXAlignment",
	"TextYAlignment", "LineHeight", "TextTruncate", "MaxVisibleGraphemes", "TextTransparency" }
-- the overlay sweep: a copy of the words in the band colour, see-through except in the band
local function shineLabel(label, tint)
	local s = label:FindFirstChild("LabelShine")
	if s and s:GetAttribute("Busy") then return end
	if not s then
		s = Instance.new("TextLabel")
		s.Name = "LabelShine"
		s.Archivable = false -- a label cloned mid-sweep must not carry a frozen copy along
		s.BackgroundTransparency = 1
		s.Size = UDim2.fromScale(1, 1)
		s.Active = false
		s.TextStrokeTransparency = 1
		s.Visible = false
		local g = Instance.new("UIGradient")
		g.Name = "Band"
		g.Rotation = LM.Rotation or 16
		g.Parent = s
		local tsc = label:FindFirstChildOfClass("UITextSizeConstraint")
		if tsc then tsc:Clone().Parent = s end
		s.Parent = label
	end
	lmLast[label] = os.clock()
	for _, p in ipairs(SHINE_COPY) do
		s[p] = label[p]
	end
	s.ZIndex = label.ZIndex
	s.TextColor3 = tint or (nearWhite(label.TextColor3) and (LM.Tint or GOLD_BAND)) or (LM.OverlayTint or Color3.new(1, 1, 1))
	local g = s:FindFirstChild("Band")
	local from, to, w = textSpan(label, s)
	g.Transparency = bandTransparency(LM.OverlayAlpha or 0.08, w)
	s.Visible = true
	s:SetAttribute("Busy", true)
	local conn = label:GetPropertyChangedSignal("Text"):Connect(function()
		s.Text = label.Text
	end)
	local tw = sweepTween(g, from, to)
	tw.Completed:Once(function()
		conn:Disconnect()
		s.Visible = false
		s:SetAttribute("Busy", nil)
	end)
	tw:Play()
end
local function sweepLabel(label)
	local g = label:FindFirstChild("Sheen")
	if not g or not nearWhite(label.TextColor3) or (label:IsA("TextButton") and label.BackgroundTransparency < 1) then
		shineLabel(label) -- coloured words or a button's background: the overlay copy
		return
	end
	lmLast[label] = os.clock()
	local from, to, w = textSpan(label, label)
	g.Color = sheenSequence(g:GetAttribute("Tint") or LM.Tint or GOLD_BAND, w)
	g.Enabled = true
	local tw = sweepTween(g, from, to)
	tw.Completed:Once(function() g.Enabled = false end)
	tw:Play()
end

-- auto picker: every short label in PlayerGui is a candidate (found as it is added)
local autoList, autoSet = {}, setmetatable({}, { __mode = "k" })
local autoNext, autoLast = os.clock() + 2, nil
local function autoAdd(d)
	if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Name ~= "LabelShine" and not autoSet[d] then
		autoSet[d] = true
		table.insert(autoList, d)
	end
end
local function autoEligible(l)
	if lmRegistered[l] or l == autoLast or not rested(l, os.clock()) then return false end
	if l.MaxVisibleGraphemes == 0 or l.TextTransparency > 0.3 then return false end
	local n = utf8.len(l.ContentText) or 0
	if n < (LA.MinChars or 2) or n > (LA.MaxChars or 24) then return false end
	if l.TextBounds.Y < (LA.MinTextHeight or 13) or l.TextBounds.X < 12 then return false end
	if l:FindFirstChildOfClass("UIGradient") or l:FindFirstChildWhichIsA("UIGridStyleLayout") then return false end
	return shownOnScreen(l)
end
-- Whether a label's parents let it show, worked out once per parent per frame (`memo`; most of the ~1,600 labels
-- in PlayerGui sit in closed menus and share a hidden parent): 1 shown, 0 hidden in the gui, -1 outside the gui.
-- Same rule as shownOnScreen: GuiObjects up to an enabled ScreenGui under the player.
local function chainState(o, memo)
	if o == nil then return -1 end
	local v = memo[o]
	if v ~= nil then return v end
	if o:IsA("GuiObject") then
		local up = chainState(o.Parent, memo)
		if up ~= 1 then
			v = up
		elseif not o.Visible or (o:IsA("CanvasGroup") and o.GroupTransparency > 0.5) then
			v = 0
		else
			v = 1
		end
	elseif not o:IsDescendantOf(Players.LocalPlayer) then
		v = -1
	elseif o:IsA("ScreenGui") then
		v = o.Enabled and 1 or 0
	else
		v = 0 -- a Folder or BillboardGui on the way up: not counted as shown (as in shownOnScreen)
	end
	memo[o] = v
	return v
end
-- The candidates are checked a slice a frame, a full pass every LA.ScanSeconds whatever the frame rate (perf
-- 2026-12-17: ScanPerFrame 80 checked ~4,800 labels a second at 60 fps for one shine every 0.9 s, about 1 ms a
-- frame); a full pass becomes the pool the turns pick from.
local autoScan, autoBuild, autoPool = 1, {}, {}
local autoScanAt = os.clock()
local function autoScanStep()
	local n = #autoList
	local now = os.clock()
	local dt = math.min(now - autoScanAt, 0.25)
	autoScanAt = now
	if n == 0 then return end
	local budget = math.clamp(math.ceil(n * dt / (LA.ScanSeconds or 3)), 1, LA.ScanPerFrame or 80)
	local memo = {}
	for _ = 1, budget do
		if autoScan > n then
			autoPool, autoBuild, autoScan = autoBuild, {}, 1
			return
		end
		local l = autoList[autoScan]
		local state = chainState(l.Parent, memo)
		if state == -1 then
			-- gone (or parked outside the gui): drop it; DescendantAdded brings it back when it returns
			autoSet[l] = nil
			autoList[autoScan] = autoList[n]
			autoList[n] = nil
			n -= 1
		else
			if state == 1 and l.Visible and autoEligible(l) then
				table.insert(autoBuild, l)
			end
			autoScan += 1
		end
	end
	if autoScan > n then
		autoPool, autoBuild, autoScan = autoBuild, {}, 1
	end
end
local function autoStep(now)
	autoScanStep()
	if now < autoNext then return end
	autoNext = now + (LA.Every or 0.9)
	for _ = 1, 6 do
		local n = #autoPool
		if n == 0 then return end
		local i = math.random(1, n)
		local l = autoPool[i]
		autoPool[i] = autoPool[n]
		autoPool[n] = nil
		if l.Parent and autoEligible(l) then
			autoLast = l
			shineLabel(l)
			return
		end
	end
end

local function lmStep()
	local now = os.clock()
	for name, grp in pairs(lmGroups) do
		if now >= grp.Next then
			grp.Next = now + ((LM.Groups and LM.Groups[name] and LM.Groups[name].Every) or 2)
			local n = #grp.List
			for _ = 1, n do -- the next label of the group that is on screen
				grp.Turn = grp.Turn % n + 1
				local l = grp.List[grp.Turn]
				if l and l.Parent and rested(l, now) and shownOnScreen(l) then
					sweepLabel(l)
					break
				end
			end
		end
	end
	if LA.Enabled ~= false then
		autoStep(now)
	end
	local period = LM.TiltSeconds or 3.8
	for l, t in pairs(lmTilts) do
		if l.Parent and l.Visible then
			l.Rotation = t.Deg * math.sin(math.pi * 2 * now / period + t.Phase)
		end
	end
end
local function lmStart()
	if lmConn then return end
	lmConn = RunService.Heartbeat:Connect(lmStep)
end
function UIKit.labelFx(label, opts)
	if not label or not (label:IsA("TextLabel") or label:IsA("TextButton")) then return end
	opts = opts or {}
	if opts.Tilt then
		lmTilts[label] = { Deg = type(opts.Tilt) == "number" and opts.Tilt or (LM.TiltDeg or 1.6), Phase = math.random() * 6.28 }
	end
	if not lmRegistered[label] then
		lmRegistered[label] = true
		if not label:FindFirstChild("Sheen") and not label:FindFirstChildOfClass("UIGradient") and label:IsA("TextLabel") then
			local g = UIKit.new("UIGradient", {
				Name = "Sheen", Enabled = false, Rotation = LM.Rotation or 16, Offset = Vector2.new(-1, 0),
				Color = sheenSequence(opts.Tint or LM.Tint or GOLD_BAND),
			}, label)
			g:SetAttribute("Tint", opts.Tint or LM.Tint or GOLD_BAND)
		end
		local name = opts.Group or "Buttons"
		local grp = lmGroups[name]
		if not grp then
			grp = { List = {}, Turn = 0, Next = os.clock() + 1 }
			lmGroups[name] = grp
		end
		-- dead labels drop out of the turn order
		for i = #grp.List, 1, -1 do
			if not grp.List[i].Parent then table.remove(grp.List, i) end
		end
		table.insert(grp.List, label)
	end
	lmStart()
end
-- change a label's sheen colour (e.g. a world's colour)
function UIKit.labelTint(label, tint)
	local g = label and label:FindFirstChild("Sheen")
	if g then
		g:SetAttribute("Tint", tint)
		g.Color = sheenSequence(tint)
	end
end
-- start the auto picker on the client
if RunService:IsClient() and Players.LocalPlayer and LA.Enabled ~= false then
	task.spawn(function()
		local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
		for _, d in ipairs(pg:GetDescendants()) do
			autoAdd(d)
		end
		pg.DescendantAdded:Connect(autoAdd)
		lmStart()
	end)
end

-- Press feedback: squash-and-bounce on Activated, slight lift while hovered with a mouse.
-- (Skipped if the button already has its own UIScale. It shares UIKit.punch's "PunchScale": a GuiObject applies only
-- one UIScale, so a punch before the first press used to switch the press feedback off for good, 2026-12-18.)
function UIKit.pressFx(button)
	local hovering = false
	local function scale()
		local sc = button:FindFirstChildOfClass("UIScale")
		if not sc then
			sc = Instance.new("UIScale")
			sc.Name = "PressScale"
			sc.Parent = button
			UIKit.growFx(button, sc)
		elseif sc.Name ~= "PressScale" and sc.Name ~= "PunchScale" then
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
		local sc = button:FindFirstChild("PressScale") or button:FindFirstChild("PunchScale")
		if sc then
			TweenService:Create(sc, M.Hover, { Scale = 1 }):Play()
		end
	end)
end

-- Window open (feel pass): scale OpenFrom -> OpenOvershoot -> 1 and, for menu-sized windows not in a layout,
-- a short rise from OpenRise px lower.
local popTokens = setmetatable({}, { __mode = "k" })
local popBase = setmetatable({}, { __mode = "k" })
function UIKit.popIn(frame)
	local M = UIKit.T.Motion
	local sc = frame:FindFirstChild("OpenScale") or UIKit.new("UIScale", { Name = "OpenScale" }, frame)
	UIKit.centerPivot(frame)
	local token = (popTokens[frame] or 0) + 1
	popTokens[frame] = token
	sc.Scale = M.OpenFrom
	local up = TweenService:Create(sc, TweenInfo.new(M.OpenUp, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = M.OpenOvershoot })
	up.Completed:Once(function()
		if popTokens[frame] ~= token then return end
		TweenService:Create(sc, TweenInfo.new(M.OpenSettle, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Scale = 1 }):Play()
	end)
	up:Play()
	local parent = frame.Parent
	local inLayout = parent and (parent:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil)
	if not inLayout and frame.AbsoluteSize.Y >= M.OpenRiseMinHeight then
		-- mid-rise reopen: keep the original resting position as the base
		local base = (popBase[frame] and popBase[frame].Active) and popBase[frame].Pos or frame.Position
		popBase[frame] = { Pos = base, Active = true }
		local pv = pivots[frame]
		if pv then pv.Drawn = true end -- the rise is in drawn terms (centerPivot)
		frame.Position = base + UDim2.fromOffset(0, M.OpenRise)
		local tw = TweenService:Create(frame, TweenInfo.new(M.OpenUp + M.OpenSettle, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = base })
		tw.Completed:Once(function()
			if popTokens[frame] == token and popBase[frame] then popBase[frame].Active = false end
			-- the last write of the tween reaches the Position signal deferred: drop Drawn after it
			task.defer(function()
				if pv and popTokens[frame] == token then pv.Drawn = false end
			end)
		end)
		tw:Play()
	end
end

-- Window close: quick shrink, then done() (which should hide it).
function UIKit.popOut(frame, done)
	local sc = frame:FindFirstChild("OpenScale")
	if not sc or not frame.Visible then
		done()
		return
	end
	local token = (popTokens[frame] or 0) + 1
	popTokens[frame] = token
	local pb = popBase[frame]
	if pb and pb.Active then
		local pv = pivots[frame]
		if pv then pv.Drawn = true end
		frame.Position = pb.Pos
		pb.Active = false
		task.defer(function()
			if pv then pv.Drawn = false end
		end)
	end
	local tw = TweenService:Create(sc, UIKit.T.Motion.Close, { Scale = UIKit.T.Motion.CloseTo })
	tw.Completed:Once(function()
		done()
		if popTokens[frame] == token then sc.Scale = 1 end
	end)
	tw:Play()
end

---------------------------------------------------------------- menu state (feel pass)
-- Menus register with UIKit.trackMenu(frame [, screenGui]). While any of them is shown, the player attribute
-- MenuOpen is true (the HUD hides its top pills and slides the bottom bar away), the 3D view blurs and the camera
-- eases in a little. Switching straight from one menu to another keeps the blur (updates are coalesced).
local menus = setmetatable({}, { __mode = "k" })
local menuOpen = false
local menuQueued = false
local fovZoom -- { Base = fov, Target = fov } while the menu zoom is applied
local function menuShown(f, g)
	return f.Parent ~= nil and f.Visible and (not g or g.Enabled)
end
local function applyMenuFx(on)
	local M = UIKit.T.Motion
	local cam = workspace.CurrentCamera
	if not cam then return end
	local blur = cam:FindFirstChild("MenuBlur")
	if not blur then
		blur = Instance.new("BlurEffect")
		blur.Name = "MenuBlur"
		blur.Size = 0
		blur.Parent = cam
	end
	TweenService:Create(blur, TweenInfo.new(on and M.MenuBlurIn or M.MenuBlurOut, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = on and M.MenuBlur or 0,
	}):Play()
	-- camera ease-in: only on the normal follow camera, and never fight another system that changed the FOV meanwhile
	if on then
		if not fovZoom and cam.CameraType == Enum.CameraType.Custom then
			fovZoom = { Base = cam.FieldOfView, Target = cam.FieldOfView - M.MenuFov }
			TweenService:Create(cam, TweenInfo.new(M.MenuFovSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				FieldOfView = fovZoom.Target,
			}):Play()
		end
	elseif fovZoom then
		local z = fovZoom
		fovZoom = nil
		task.delay(0, function()
			if math.abs(cam.FieldOfView - z.Target) < 0.6 and cam.CameraType == Enum.CameraType.Custom then
				TweenService:Create(cam, TweenInfo.new(M.MenuFovSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					FieldOfView = z.Base,
				}):Play()
			end
		end)
	end
end
local function updateMenus()
	menuQueued = false
	local any = false
	for f, g in pairs(menus) do
		if menuShown(f, g) then
			any = true
			break
		end
	end
	if any == menuOpen then return end
	menuOpen = any
	Players.LocalPlayer:SetAttribute("MenuOpen", any)
	applyMenuFx(any)
end
local function queueMenus()
	if menuQueued then return end
	menuQueued = true
	task.defer(updateMenus)
end
-- UIKit.onMenuShown(fn): fn(frame) runs when a tracked menu comes on screen (the item panel closes itself when another
-- menu opens, so a left-rail menu never opens under it: day 2026-12-17 BRIEF Part 8)
local menuShownFns = {}
function UIKit.onMenuShown(fn)
	table.insert(menuShownFns, fn)
end
function UIKit.trackMenu(frame, screenGui)
	if menus[frame] ~= nil then return end
	menus[frame] = screenGui or false
	local was = menuShown(frame, screenGui)
	local function changed()
		queueMenus()
		local now = menuShown(frame, screenGui)
		if now and not was then
			for _, fn in ipairs(menuShownFns) do task.spawn(fn, frame) end
		end
		was = now
	end
	frame:GetPropertyChangedSignal("Visible"):Connect(changed)
	frame.AncestryChanged:Connect(changed)
	if screenGui then screenGui:GetPropertyChangedSignal("Enabled"):Connect(changed) end
	queueMenus()
end
function UIKit.menuOpen()
	return menuOpen
end
-- the tracked menus on screen now (NotifyController holds toasts that would cover one)
function UIKit.shownMenus()
	local out = {}
	for f, g in pairs(menus) do
		if menuShown(f, g) and f.AbsoluteSize.X > 0 then table.insert(out, f) end
	end
	return out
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
-- The shadow sits in the frame's parent, so a UIScale on that parent or above it (the phone scale of a window)
-- scales the shadow's offsets too: they are divided by it, or the shadow came out that much smaller and shifted
-- (seen on phones 2026-12-17: a dark strip stuck out left of every window scaled to 0.74).
function UIKit.shadow(frame, offset, radius)
	offset = offset or 6
	local parent = frame.Parent
	local s = UIKit.new("Frame", {
		Name = frame.Name .. "_Shadow", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55,
		BorderSizePixel = 0, ZIndex = frame.ZIndex - 1, Visible = frame.Visible, Active = false,
	}, parent)
	UIKit.corner(s, radius or 16)
	local function scaleAbove()
		local k, node = 1, parent
		while node and not node:IsA("LayerCollector") do
			for _, c in ipairs(node:GetChildren()) do
				if c:IsA("UIScale") and c.Scale > 0 then k *= c.Scale end
			end
			node = node.Parent
		end
		return k
	end
	local function sync()
		if not s.Parent then return end
		local k = scaleAbove()
		local pa = parent:IsA("GuiBase2d") and parent.AbsolutePosition or Vector2.zero
		local p, z = frame.AbsolutePosition, frame.AbsoluteSize
		s.Position = UDim2.fromOffset((p.X - pa.X) / k, (p.Y - pa.Y) / k + offset)
		s.Size = UDim2.fromOffset(z.X / k, z.Y / k)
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
	UIKit.centerPivot(obj)
	sc.Scale = 0.8
	task.delay(math.min((i or 0) * 0.02, 0.3), function()
		TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
end

---------------------------------------------------------------- widgets
-- Tactile lip (UI theme): a glossy top-lit face and a darker bottom lip, multiplied over the object's own colour,
-- so any BackgroundColor3 a controller sets later keeps the look.
function UIKit.lip(obj, share)
	local B = UIData.Theme and UIData.Theme.Button or {}
	share = share or B.Lip or UIKit.T.Lip
	local g = obj:FindFirstChild("Lip") or UIKit.new("UIGradient", { Name = "Lip", Rotation = 90 }, obj)
	local mid = Color3.new(1, 1, 1):Lerp(Color3.new(0, 0, 0), 1 - (B.Gloss or 0.86))
	local dark = Color3.new(B.LipShade or 0.6, B.LipShade or 0.6, B.LipShade or 0.6)
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.42, Color3.new(1, 1, 1):Lerp(mid, 0.5)),
		ColorSequenceKeypoint.new(1 - share - 0.001, mid),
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
	local icon, tip, studs = props.Icon, props.Tooltip, props.Studs
	props.Max, props.Icon, props.Tooltip, props.Studs = nil, nil, nil, nil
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
	UIKit.stroke(b, 2.5, UIKit.Stroke)
	UIKit.lip(b)
	-- reference look: white label with a stroke in the button's own dark shade (follows later colour changes)
	local ts = UIKit.new("UIStroke", {
		Name = "TextStroke", ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round,
		Thickness = max >= 20 and 2 or 1.5,
	}, b)
	local function ink()
		ts.Color = b.BackgroundColor3:Lerp(Color3.new(0, 0, 0), 0.62)
	end
	ink()
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(ink)
	b:GetPropertyChangedSignal("TextTransparency"):Connect(function()
		ts.Transparency = b.TextTransparency
	end)
	UIKit.pressFx(b)
	if icon then
		UIKit.setIcon(b, icon)
	end
	if tip then
		UIKit.tooltip(b, tip)
	end
	if studs then
		UIKit.studs(b, type(studs) == "table" and studs or nil)
	end
	return b
end

-- Studs on a big button (HUD restyle round 2: the reference's big button is covered in the header's studs, larger).
-- Children draw over their parent's text, so a button that draws its own text gets a Caption child above the studs
-- that follows its Text, colour, transparency and stroke, and its own text is hidden (MaxVisibleGraphemes 0).
-- Buttons whose text is in child labels keep them: give those labels a higher ZIndex than the button.
function UIKit.studs(button, opts)
	opts = opts or {}
	local S = (UIData.Theme and UIData.Theme.Button and UIData.Theme.Button.Studs) or {}
	local old = button:FindFirstChild("Studs")
	if old then
		return old
	end
	local z = button.ZIndex
	local s = UIKit.checker(button, { Cell = opts.Cell or S.Cell or 18, Color = Color3.new(1, 1, 1),
		Transparency = opts.Transparency or S.Transparency or 0.9, Radius = opts.Radius or UIKit.T.Radius.M, ZIndex = z })
	s.Name = "Studs"
	if button:IsA("TextButton") and button.Text ~= "" then
		local cap = UIKit.new("TextLabel", {
			Name = "Caption", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Active = false,
			FontFace = button.FontFace, TextScaled = button.TextScaled, TextSize = button.TextSize, RichText = button.RichText,
			TextWrapped = button.TextWrapped, Text = button.Text, TextColor3 = button.TextColor3,
			TextTransparency = button.TextTransparency, TextXAlignment = button.TextXAlignment,
			TextYAlignment = button.TextYAlignment,
		}, button)
		local tsc = button:FindFirstChildOfClass("UITextSizeConstraint")
		if tsc then
			tsc:Clone().Parent = cap
		end
		local ts = button:FindFirstChild("TextStroke")
		if ts then
			local cs = ts:Clone()
			cs.Parent = cap
			for _, prop in ipairs({ "Color", "Transparency", "Thickness" }) do
				ts:GetPropertyChangedSignal(prop):Connect(function()
					cs[prop] = ts[prop]
				end)
			end
		end
		for _, prop in ipairs({ "Text", "TextColor3", "TextTransparency", "FontFace", "RichText" }) do
			button:GetPropertyChangedSignal(prop):Connect(function()
				cap[prop] = button[prop]
			end)
		end
		button.MaxVisibleGraphemes = 0
		UIKit.labelFx(cap, { Group = "Buttons" }) -- label motion (user 2026-12-16)
	end
	return s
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

-- Themed window shell (UI theme): charcoal body, thick near-black outline, rounded corners.
function UIKit.panel(parent, props)
	local W = UIData.Theme and UIData.Theme.Window or {}
	local base = { BackgroundColor3 = UIKit.Panel, BorderSizePixel = 0 }
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	local p = UIKit.new("Frame", base, parent)
	UIKit.corner(p, W.Radius or UIKit.T.Radius.L)
	UIKit.stroke(p, W.OutlineThickness or 3, W.Outline or UIKit.Stroke)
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
	UIKit.stroke(back, 2.5, UIKit.Stroke)
	local fill = UIKit.new("Frame", {
		Name = "Fill", BackgroundColor3 = fillColor or UIKit.Green, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
	}, back)
	UIKit.corner(fill, UIKit.T.Radius.S)
	UIKit.lip(fill, 0.22) -- glossy top, darker bottom lip (UI theme)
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

-- item (optional): the text on that item (a structure shows its trait without the regen part, Traits.DescriptionFor)
function UIKit.traitDescription(id, item)
	local t = id and Traits.ById[id]
	return t and (CastleTough.Says(item, t) or Traits.DescriptionFor(t, item)) or nil
end

-- what a mutation does on a special room of the castle ("x2 castle toughness": Util.CastleTough); nil on everything else
function UIKit.mutationDescription(id, item)
	return CastleTough.Says(item, id and Mutations.ById[id])
end

function UIKit.mutationMult(id)
	local m = id and Mutations.ById[id]
	return m and m.Multiplier or 1
end

---------------------------------------------------------------- per-frame driver (number tweens, rarity borders)
local numStates = setmetatable({}, { __mode = "k" }) -- label -> state
local activeNums = {} -- label -> state (tweening)
local rarityGrads = setmetatable({}, { __mode = "k" }) -- UIGradient -> speed (deg/s)
local swayIcons = setmetatable({}, { __mode = "k" }) -- modelIcon holder -> state (gentle back-and-forth turn)
local driver

-- camera for a modelIcon state at a yaw offset (degrees)
local function placeIconCams(s, offset)
	local yaw, pitch = math.rad(s.Yaw + offset), math.rad(s.Pitch)
	local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
	local cf = CFrame.lookAt(s.Center + dir * s.Dist, s.Center)
	for _, cam in ipairs(s.Cams) do
		cam.CFrame = cf
	end
end

local MI = UIData.ModelIcon or {}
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
		for h, s in pairs(swayIcons) do
			if not h.Parent then
				swayIcons[h] = nil
			elseif h.Visible then
				-- a 2D tilt of the views: their cameras stay put (see UI.ModelIcon)
				local rot = s.Sway * (MI.TiltPerSway or 0.3) * math.sin(now * s.Speed + s.Phase)
				if s.KickAt then
					local dt = now - s.KickAt
					if dt > (MI.KickSeconds or 0.7) then
						s.KickAt = nil
					else
						rot += (MI.KickDeg or 16) * math.sin(dt * (MI.KickSpeed or 30)) * math.exp(-dt * (MI.KickDamp or 5))
					end
				end
				for _, vf in ipairs(s.Frames) do
					vf.Rotation = rot
				end
			end
		end
	end)
end

-- Bump a GuiObject's size briefly (UIScale named "PunchScale"; on a button with press feedback, its "PressScale":
-- a GuiObject applies only one UIScale).
function UIKit.punch(obj, scale, seconds)
	if not obj or not obj.Parent then return end
	local sc = obj:FindFirstChild("PunchScale") or obj:FindFirstChild("PressScale")
		or UIKit.new("UIScale", { Name = "PunchScale" }, obj)
	UIKit.growFx(obj, sc)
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
	-- Infinite Coins (admin panel, D32): no count-up to or from "∞" (it would pass through numbers like 5e299)
	local inf = NumberFormat.INFINITE or math.huge
	if not s or s.To == nil or (opts and opts.Instant) or to >= inf or (s.Shown or 0) >= inf then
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


---------------------------------------------------------------- reference surfaces (feel pass 2026-12-14)
-- Translucent black checker (free Creator Store decal 385956924 "Checkerboard Pattern (Transcluent)").
UIKit.CHECKER = "rbxassetid://385956923"

-- Faint checker pattern over a frame (the reference's header bars and tiles). props: Cell (px), Color,
-- Transparency (0..1, higher = fainter), Radius (match the parent's corner), ZIndex.
-- Since the HUD restyle (2026-12-15) this draws raised studs (UI.Theme.Pattern) instead of a checker: same callers,
-- one stud per Cell x CellScale px, the callers' opacity times Pattern.Strength (a stud covers its whole cell).
function UIKit.checker(parent, props)
	props = props or {}
	local P = (UIData.Theme and UIData.Theme.Pattern) or {}
	local image, cell, alpha = UIKit.CHECKER, (props.Cell or 14) * 2, props.Transparency or 0.7
	if P.Image and not props.Checker then
		image = P.Image
		cell = math.max(4, math.floor((props.Cell or 14) * (P.CellScale or 1) + 0.5))
		alpha = 1 - math.min(1, (1 - alpha) * (P.Strength or 1))
		props.Color = Color3.new(1, 1, 1) -- the stud image carries its own light and shade
	end
	local c = UIKit.new("ImageLabel", {
		Name = "Checker", BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(cell, cell), ImageColor3 = props.Color or Color3.new(0, 0, 0),
		ImageTransparency = alpha, Size = UDim2.fromScale(1, 1), Active = false,
		ZIndex = props.ZIndex or parent.ZIndex,
	}, parent)
	if props.Radius then UIKit.corner(c, props.Radius) end
	return c
end

-- Four-point twinkle star: two crossing bars with tapered (transparent) tips; twinkles gently on its own.
-- props: Position, Size (px), Color, ZIndex, Rotation, Static (no twinkle).
local sparkles = setmetatable({}, { __mode = "k" })
local sparkleConn
function UIKit.sparkle(parent, props)
	props = props or {}
	local s = props.Size or 14
	local f = UIKit.new("Frame", {
		Name = "Sparkle", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = props.Position or UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(s, s), Rotation = props.Rotation or 0, ZIndex = props.ZIndex or 5,
	}, parent)
	local taper = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.38, 0.25), NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.62, 0.25), NumberSequenceKeypoint.new(1, 1),
	})
	for _, r in ipairs({ 0, 90 }) do
		local b = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0.26, 0), Rotation = r,
			BackgroundColor3 = props.Color or Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = f.ZIndex,
		}, f)
		UIKit.corner(b, s)
		UIKit.new("UIGradient", { Transparency = taper }, b)
	end
	if not props.Static then
		local sc = UIKit.new("UIScale", { Name = "Twinkle" }, f)
		sparkles[sc] = math.random() * 6.28
		if not sparkleConn then
			sparkleConn = game:GetService("RunService").RenderStepped:Connect(function()
				local t = os.clock()
				for k, phase in pairs(sparkles) do
					if k.Parent then
						k.Scale = 0.72 + 0.38 * (0.5 + 0.5 * math.sin(t * 3.2 + phase))
					end
				end
			end)
		end
	end
	return f
end

-- Reference-style glossy icon: the icon over a dark, slightly larger copy of itself (depth), plus two sparkles.
-- props: Name, Position, Size (UDim2), AnchorPoint, ZIndex, GhostColor, GhostTransparency, Sparkles (default true).
-- Returns holder, icon.
function UIKit.glossIcon(parent, key, props)
	props = props or {}
	local holder = UIKit.new("Frame", {
		Name = props.Name or "GlossIcon", BackgroundTransparency = 1, AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
		Position = props.Position or UDim2.fromScale(0.5, 0.5), Size = props.Size or UDim2.fromOffset(48, 48), ZIndex = props.ZIndex or 4,
		SizeConstraint = props.SizeConstraint or Enum.SizeConstraint.RelativeXY,
	}, parent)
	local z = holder.ZIndex
	local O = UIData.Theme and UIData.Theme.IconOutline
	local outlined = O and props.Outline ~= false and Icons[key] ~= nil
	if outlined then
		-- HUD restyle (2026-12-15): a soft drop shadow, then a solid near-black outline (the icon drawn 8 times around
		-- itself, Px from the holder's size), like the reference's outlined cartoon icons
		UIKit.icon(holder, key, {
			Name = "Ghost", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 1, 0.5, 4), Size = UDim2.fromScale(1.04, 1.04),
			ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = O.ShadowTransparency or 0.6, ZIndex = z,
		})
	else
		UIKit.icon(holder, key, {
			Name = "Ghost", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 2, 0.54, 0), Size = UDim2.fromScale(1.16, 1.16),
			ImageColor3 = props.GhostColor or Color3.new(0, 0, 0), ImageTransparency = props.GhostTransparency or 0.5, ZIndex = z,
		})
	end
	local icon = UIKit.icon(holder, key, {
		Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z + 1,
	})
	if outlined and icon:IsA("ImageLabel") then
		local ring = {}
		for i = 0, 7 do
			local a = i * math.pi / 4
			ring[i + 1] = { UIKit.new("ImageLabel", {
				Name = "Outline", BackgroundTransparency = 1, Image = icon.Image, ScaleType = Enum.ScaleType.Fit,
				AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(1, 1), ImageColor3 = O.Color or Color3.new(0, 0, 0), ZIndex = z,
			}, holder), math.cos(a), math.sin(a) }
		end
		local function place()
			local px = math.clamp(math.min(holder.AbsoluteSize.X, holder.AbsoluteSize.Y) * (O.Share or 0.035), O.Min or 1.5, O.Max or 3.5)
			for _, r in ipairs(ring) do
				r[1].Position = UDim2.new(0.5, r[2] * px, 0.5, r[3] * px)
			end
		end
		place()
		holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
		-- the outline follows the icon's picture and fades with it
		icon:GetPropertyChangedSignal("Image"):Connect(function()
			for _, r in ipairs(ring) do r[1].Image = icon.Image end
		end)
		icon:GetPropertyChangedSignal("ImageTransparency"):Connect(function()
			for _, r in ipairs(ring) do r[1].ImageTransparency = icon.ImageTransparency end
		end)
	end
	if props.Sparkles ~= false then
		task.defer(function()
			local px = math.max(10, math.floor(holder.AbsoluteSize.X * 0.2))
			UIKit.sparkle(holder, { Position = UDim2.fromScale(0.12, 0.16), Size = px, ZIndex = z + 2 })
			UIKit.sparkle(holder, { Position = UDim2.fromScale(0.9, 0.84), Size = math.floor(px * 0.7), ZIndex = z + 2 })
		end)
	end
	return holder, icon
end


-- Live 3D icon of an item (turret, structure): its real model in a ViewportFrame, seen 3/4 from slightly above,
-- with no particles, lights, sounds or scripts. Used where the icon pack has no fitting picture (the roll bar's
-- TURRETS / STRUCTURES buttons and their panel headers).
-- item: catalog item or item id. props: Name, Position, Size, AnchorPoint, ZIndex, SizeConstraint, Mutation,
-- Yaw / Pitch (degrees, camera around the model; models face -Z), Fov, Fit (camera distance factor, lower =
-- bigger), Sway (degrees of a slow back-and-forth turn, 0 = still), SwaySpeed (rad/s), Ghost (a dark offset copy
-- behind it, like glossIcon), GhostTransparency, Fallback (Data.Icons key used when the model can't be built).
-- Returns holder (Frame) or the glossIcon fallback; holder:GetAttribute("Model") is false for a fallback.
function UIKit.modelIcon(parent, item, props)
	props = props or {}
	if type(item) == "string" then
		item = require(ReplicatedStorage.Shared.Util.ItemCatalog).ById[item]
	end
	local holder = UIKit.new("Frame", {
		Name = props.Name or "ModelIcon", BackgroundTransparency = 1, AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
		Position = props.Position or UDim2.fromScale(0.5, 0.5), Size = props.Size or UDim2.fromOffset(48, 48), ZIndex = props.ZIndex or 4,
		SizeConstraint = props.SizeConstraint or Enum.SizeConstraint.RelativeXY,
	}, parent)
	local function build()
		if not item then return nil end
		local ok, model = pcall(function()
			return require(ReplicatedStorage.Shared.Util.ItemModels).Build(item, props.Mutation)
		end)
		if not ok or not model then return nil end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BaseScript") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail")
				or d:IsA("BillboardGui") or d:IsA("Sound") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
				d:Destroy()
			end
		end
		model:PivotTo(CFrame.new())
		return model
	end
	local z = holder.ZIndex
	local layers = {}
	if props.Ghost then
		table.insert(layers, { Name = "Ghost", Pos = UDim2.new(0.5, 2, 0.54, 0), Size = UDim2.fromScale(1.1, 1.1), Z = z,
			Color = Color3.new(0, 0, 0), T = props.GhostTransparency or 0.55 })
	end
	table.insert(layers, { Name = "Model", Pos = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Z = z + 1 })
	local state = {
		Cams = {}, Frames = {}, Yaw = props.Yaw or 215, Pitch = props.Pitch or 22, Sway = props.Sway or 0,
		Speed = props.SwaySpeed or 0.7, Phase = math.random() * math.pi * 2,
	}
	for _, L in ipairs(layers) do
		local model = build()
		if not model then
			holder:Destroy()
			local fb = UIKit.glossIcon(parent, props.Fallback or "Star", {
				Name = props.Name, Position = props.Position, Size = props.Size, AnchorPoint = props.AnchorPoint,
				ZIndex = props.ZIndex, SizeConstraint = props.SizeConstraint, Sparkles = false, GhostTransparency = 0.55,
			})
			fb:SetAttribute("Model", false)
			return fb
		end
		local vf = UIKit.new("ViewportFrame", {
			Name = L.Name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = L.Pos, Size = L.Size,
			ZIndex = L.Z, Ambient = Color3.fromRGB(175, 175, 190), LightColor = Color3.fromRGB(255, 250, 235),
			LightDirection = Vector3.new(-1, -2, -0.6), ImageColor3 = L.Color or Color3.new(1, 1, 1), ImageTransparency = L.T or 0,
		}, holder)
		model.Parent = vf
		local cam = Instance.new("Camera")
		cam.FieldOfView = props.Fov or 34
		cam.Parent = vf
		vf.CurrentCamera = cam
		table.insert(state.Cams, cam)
		table.insert(state.Frames, vf)
		if not state.Center then
			local cf, size = model:GetBoundingBox()
			state.Center = cf.Position
			state.Dist = (size.Magnitude * 0.5) / math.sin(math.rad(cam.FieldOfView * 0.5)) * (props.Fit or 0.92)
		end
	end
	holder:SetAttribute("Model", true)
	placeIconCams(state, 0)
	if state.Sway ~= 0 then
		swayIcons[holder] = state
		ensureDriver()
	end
	return holder
end

-- A press reaction on a modelIcon: a springy wiggle (2D, so it shows at once; a turning camera would wait for
-- its turn to draw, see UI.ModelIcon). degrees is kept for callers; the wiggle size is UI.ModelIcon.KickDeg.
function UIKit.spinModelIcon(holder, degrees)
	local s = holder and swayIcons[holder]
	if s then
		s.KickAt = os.clock()
	end
end

-- Reference-style bevelled fill: saturated colour, lighter top, a darker lip along the bottom, faint checker and
-- a thick dark outline (top pills, chunky buttons). props: Lip (share of the height), Outline, Radius, Checker.
function UIKit.bevelFill(obj, color, props)
	props = props or {}
	local lip = props.Lip or 0.16
	obj.BackgroundColor3 = Color3.new(1, 1, 1)
	obj.BackgroundTransparency = 0
	local g = obj:FindFirstChild("Bevel") or UIKit.new("UIGradient", { Name = "Bevel", Rotation = 90 }, obj)
	local top, mid, dark = color:Lerp(Color3.new(1, 1, 1), 0.22), color, color:Lerp(Color3.new(0, 0, 0), 0.32)
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(0.45, mid), ColorSequenceKeypoint.new(1 - lip - 0.001, mid),
		ColorSequenceKeypoint.new(1 - lip, dark), ColorSequenceKeypoint.new(1, dark),
	})
	if props.Radius then UIKit.corner(obj, props.Radius) end
	local st = obj:FindFirstChild("BevelStroke") or UIKit.stroke(obj, 2, props.Outline or Color3.fromRGB(14, 16, 26))
	st.Name = "BevelStroke"
	st.Thickness = props.Thickness or 2.5
	if props.Checker ~= false and not obj:FindFirstChild("Checker") then
		UIKit.checker(obj, { Cell = props.Cell or 9, Color = Color3.new(1, 1, 1), Transparency = props.Checker or 0.9, Radius = props.Radius, ZIndex = obj.ZIndex })
	end
	return g
end


-- Seamless sliding rainbow for text and fills: hues shifted by `phase` (0..1, wraps), `span` = share of the hue
-- wheel shown across the object (1 = full rainbow). Set it on a UIGradient every frame to make it slide.
function UIKit.rainbowSequence(phase, span, sat, val)
	span, sat, val = span or 0.8, sat or 0.75, val or 1
	local keys = {}
	for i = 0, 6 do
		keys[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((phase + span * i / 6) % 1, sat, val))
	end
	return ColorSequence.new(keys)
end

return UIKit
