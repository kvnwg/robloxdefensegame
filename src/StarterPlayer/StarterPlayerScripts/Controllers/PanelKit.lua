-- PanelKit: shared window builder for the menu panels (Dice, Upgrades, Index, Spin, Shop, Rebirth,
-- Settings, Base Shop): centered themed window with a title bar (icon + title), close X, header
-- line, scrolling body, drop shadow and open/close tweens. No Start needed.
-- UI theme pass (2026-12-14, Data.UI.Theme): PanelKit.header builds the reference-style header used by every
-- window (colour bar per menu, checker, lip, glossy breakout icon, stroked white title, red square X).
-- HUD restyle (user request 2026-12-15, docs/design-review/hud-restyle/PLAN.md): the header is a banner plate wider
-- than the window (Header.Overhang) with its own near-black outline and studs, titles in Title Case.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIKit = require(script.Parent.UIKit)
local UIData = require(ReplicatedStorage.Shared.Data.UI)

local PanelKit = {}
local TH = UIData.Theme

-- Title / id -> Data.UI.Theme.Headers key (the colour of the tile that opens the window).
local TITLE_COLORS = {
	["DICE SHOP"] = "Dice", ["UPGRADES"] = "Upgrades", ["ITEM INDEX"] = "Index",
	["INDEX"] = "Index", ["Lucky Spin"] = "Spin", ["LUCKY SPIN"] = "Spin", ["SHOP"] = "Shop", ["REBIRTH"] = "Rebirth",
	["REBIRTH STATS"] = "Rebirth", ["BASE SHOP"] = "BaseShop", ["SETTINGS"] = "Settings", ["BOOSTS"] = "Boosts",
	["QUESTS"] = "Quests", ["PLAY"] = "Play", ["DAILY REWARDS"] = "Daily", ["RUN STATS"] = "RunStats",
}

-- Base colour for a header key, a title, or a Color3.
function PanelKit.headerColor(key)
	if typeof(key) == "Color3" then return key end
	local H = TH.Headers
	return H[key] or H[TITLE_COLORS[key] or ""] or H[TITLE_COLORS[string.upper(tostring(key))] or ""] or H.Default
end

local function deepOf(c) return c:Lerp(Color3.new(0, 0, 0), TH.Header.DeepShade) end

-- "RUN STATS" -> "Run Stats" (Header.KeepCaps words, e.g. VIP, stay in capitals).
function PanelKit.titleCase(s)
	local keep = TH.Header.KeepCaps or {}
	return (string.gsub(tostring(s), "(%a)([%w']*)", function(a, rest)
		local w = a .. rest
		if keep[string.upper(w)] then return string.upper(w) end
		return string.upper(a) .. string.lower(rest)
	end))
end

-- Reference-style header across the top of `win` (a Frame with rounded corners).
-- opts: Title, Icon (Data.Icons key), Color (Theme.Headers key, title or Color3), Height, Radius, ZIndex,
-- OnClose (function; the X is left out when OnClose is false). Returns bar, titleLabel, closeButton.
function PanelKit.header(win, opts)
	opts = opts or {}
	local HD, CL = TH.Header, TH.Close
	local HH = opts.Height or HD.Height
	local R = opts.Radius or TH.Window.Radius
	local base = PanelKit.headerColor(opts.Color or opts.Title)
	local top, deep = base:Lerp(Color3.new(1, 1, 1), HD.TopLight), deepOf(base)
	local Z = opts.ZIndex or (win.ZIndex + 1)
	-- a banner plate: Overhang px past the window on each side, its own outline, full rounded corners
	local over = opts.Overhang or HD.Overhang or 0
	local banner = over > 0 or HD.Outline
	if banner then R = HD.Radius or R end
	local bar = UIKit.new("Frame", {
		Name = "ThemeHeader", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
		Position = UDim2.fromOffset(-over, 0), Size = UDim2.new(1, over * 2, 0, HH),
		ZIndex = Z, Active = false,
	}, win)
	bar:SetAttribute("ThemeColor", base)
	UIKit.corner(bar, R)
	local bottom = base:Lerp(Color3.new(0, 0, 0), HD.BottomShade or 0)
	UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(0.5, base), ColorSequenceKeypoint.new(1, bottom),
	}) }, bar)
	if banner then
		UIKit.new("UIStroke", { Name = "Outline", Thickness = HD.Outline or 3, Color = HD.OutlineColor or UIKit.Stroke,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, bar)
	else
		-- square off the bottom corners (the body continues below)
		UIKit.new("Frame", {
			Name = "Square", BackgroundColor3 = bottom, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, R), ZIndex = Z,
		}, bar)
	end
	UIKit.checker(bar, { Cell = HD.CheckerCell, Color = Color3.new(1, 1, 1), Transparency = HD.Checker, Radius = R, ZIndex = Z + 1 })
	if (HD.Lip or 0) > 0 then
		UIKit.new("Frame", {
			Name = "Lip", BackgroundColor3 = deep, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, HD.Lip), ZIndex = Z + 2,
		}, bar)
	end
	local iconW = 0
	if opts.Icon ~= false then
		local isz = math.floor(HD.IconSize * HH / HD.Height)
		local hi = UIKit.glossIcon(bar, opts.Icon or "Star", {
			Name = "HeaderIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, HD.IconLeft, 0.5, HD.IconLift),
			Size = UDim2.fromOffset(isz, isz), ZIndex = Z + 3, Sparkles = false, GhostTransparency = 0.55,
		})
		if hi and HD.IconTilt then hi.Rotation = HD.IconTilt end
		iconW = HD.IconLeft + isz + 6
	else
		iconW = 16
	end
	local closeW = opts.OnClose == false and 12 or (HH - CL.Inset * 2 + 16)
	local function cased(s) return HD.TitleCase and PanelKit.titleCase(s) or s end
	local title = UIKit.label(bar, {
		Name = "Title", Text = cased(opts.Title or ""), Position = UDim2.new(0, iconW, 0, 9), Size = UDim2.new(1, -iconW - closeW, 1, -18),
		TextXAlignment = Enum.TextXAlignment.Left, Max = opts.TitleMax or HD.TitleMax, ZIndex = Z + 3,
	})
	local ts = title:FindFirstChild("TextStroke")
	if ts then ts.Color = HD.TitleStrokeColor or deep; ts.Thickness = HD.TitleStroke; ts.Transparency = 0 end
	UIKit.labelFx(title, { Group = "Header" }) -- label motion (user 2026-12-16)
	if HD.TitleCase then
		-- callers that retitle the window later (e.g. the bag's kind) get Title Case too
		title:GetPropertyChangedSignal("Text"):Connect(function()
			local c = PanelKit.titleCase(title.Text)
			if c ~= title.Text then title.Text = c end
		end)
	end
	local close
	if opts.OnClose ~= false then
		local cs = HH - CL.Inset * 2
		close = UIKit.new("TextButton", {
			Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -CL.Inset - 2, 0.5, -1), Size = UDim2.fromOffset(cs, cs),
			BackgroundColor3 = CL.Color, Text = "X", FontFace = UIKit.Fonts.Display, TextSize = CL.TextSize, TextColor3 = Color3.new(1, 1, 1),
			AutoButtonColor = false, ZIndex = Z + 4,
		}, bar)
		UIKit.corner(close, 7)
		UIKit.stroke(close, 3, CL.Stroke)
		UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.8, Color3.fromRGB(215, 215, 215)),
			ColorSequenceKeypoint.new(0.801, Color3.fromRGB(160, 160, 160)), ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 160, 160)),
		}) }, close)
		UIKit.new("UIStroke", { Name = "TextStroke", Color = CL.Stroke, Thickness = 2.5, LineJoinMode = Enum.LineJoinMode.Round,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, close)
		UIKit.pressFx(close)
		UIKit.tooltip(close, "Close")
		if type(opts.OnClose) == "function" then
			close.Activated:Connect(opts.OnClose)
		end
	end
	return bar, title, close
end

-- Title -> Data.Icons key for the title bar icon.
local TITLE_ICONS = {
	["DICE SHOP"] = "Dice",
	["UPGRADES"] = "Upgrades",
	["ITEM INDEX"] = "Index",
	["Lucky Spin"] = "Spin",
	["SHOP"] = "Shop",
	["REBIRTH"] = "Rebirth",
	["BASE SHOP"] = "Shop",
	["SETTINGS"] = "Settings",
}

-- Hide a PanelKit window with the quick close tween.
function PanelKit.close(frame)
	UIKit.popOut(frame, function()
		frame.Visible = false
	end)
end

-- Returns frame, header (TextLabel), body (ScrollingFrame).
-- opts.Page (a Frame) builds the panel as a tab page inside another window instead (user requests 2026-12-17, menus
-- as tabs): a see-through Frame filling opts.Page, with the same header line and body starting opts.Top px down (the
-- host's title bar, default TitleH), and no title bar, shadow, pop or menu tracking of its own. Its Visible means
-- "this tab is showing"; the host's tab strip sets it (ProgressMenuController groups).
function PanelKit.make(gui, title, iconKey, opts)
	if opts and opts.Page then
		local T = UIKit.T
		local top = opts.Top or PanelKit.TitleH
		local page = UIKit.new("Frame", {
			Name = "Page_" .. tostring(title), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false,
			ZIndex = 2,
		}, opts.Page)
		page:SetAttribute("PageTop", top)
		local header = UIKit.label(page, {
			Name = "Header", Position = UDim2.new(0, T.Space.M, 0, top + T.Space.S), Size = UDim2.new(1, -T.Space.M * 2, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Color.TextDim, Max = 16, Body = true, NoStroke = true, ZIndex = 2,
		})
		local body = UIKit.new("ScrollingFrame", {
			Name = "Body", BackgroundTransparency = 1, BorderSizePixel = 0,
			Position = UDim2.new(0, T.Space.M, 0, top + T.Space.S + 22 + T.Space.S),
			Size = UDim2.new(1, -T.Space.M * 2 + 8, 1, -(top + T.Space.S + 22 + T.Space.S) - T.Space.M),
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4,
			ScrollBarImageColor3 = T.Color.Line, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2,
		}, page)
		return page, header, body
	end
	local frame = UIKit.panel(gui, {
		Name = title,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.85),
		Visible = false,
		ZIndex = 2,
		Active = true,
	})
	UIKit.new("UISizeConstraint", { MaxSize = Vector2.new(640, 480) }, frame)

	-- themed header (colour of the tile that opens it), title, red square X
	local T = UIKit.T
	frame:SetAttribute("ThemeColor", PanelKit.headerColor(title))
	PanelKit.header(frame, {
		Title = string.upper(title), Icon = iconKey or TITLE_ICONS[title] or "Star", Color = title, Height = 56,
		OnClose = function() PanelKit.close(frame) end,
	})

	local header = UIKit.label(frame, {
		Name = "Header",
		Position = UDim2.new(0, T.Space.M, 0, 56 + T.Space.S),
		Size = UDim2.new(1, -T.Space.M * 2, 0, 22),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Color.TextDim,
		Max = 16,
		Body = true,
		NoStroke = true,
		ZIndex = 2,
	})

	local body = UIKit.new("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(0, T.Space.M, 0, 56 + T.Space.S + 22 + T.Space.S),
		Size = UDim2.new(1, -T.Space.M * 2 + 8, 1, -(56 + T.Space.S + 22 + T.Space.S) - T.Space.M),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = T.Color.Line,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 2,
	}, frame)

	UIKit.shadow(frame, TH.Window.ShadowOffset, TH.Window.Radius + 2)
	UIKit.autoPop(frame)
	UIKit.trackMenu(frame)
	return frame, header, body
end

-- A PanelKit window as the host of tab pages (ProgressMenuController groups): its own content (everything but the
-- title bar) moves into a see-through "Page_Main" frame so another tab can hide it. The window's code keeps its
-- references, and the frame is the same size, so nothing moves. Returns the host table groups use.
function PanelKit.host(frame)
	local main = UIKit.new("Frame", {
		Name = "Page_Main", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2,
	}, frame)
	for _, c in ipairs(frame:GetChildren()) do
		if c ~= main and c:IsA("GuiObject") and c.Name ~= "ThemeHeader" then
			c.Parent = main
		end
	end
	return {
		Pages = frame, Top = PanelKit.TitleH, Bar = frame:FindFirstChild("ThemeHeader"),
		OnTab = function(_, own) main.Visible = own end,
	}
end

-- Group tabs (user requests 2026-12-17: "boosts and spin should be in the same icon, different tabs", "same with
-- dice and upgrades", Stats and Quests in the Index). Data.UI.Theme.GroupTabs.
--   Mode "Header": the tab names take the title's place in a window's coloured title bar (left, after its icon), so the
--     bar never moves when you switch: the active one a white glossy pill with its name in the bar's deep colour, the
--     others recessed pills in that deep colour with white names.
--   Mode "Dark": the same pills on a dark backdrop (the upgrade screen's top bar): idle grey, active white with its
--     name in the tab's own colour (def.Color). opts.Width fixes every pill's width.
-- defs: { Name, Text, Tip, Color }. opts.OnSelect(name) runs on a press. Returns:
--   { Frame, Buttons = { [name] = button }, Set(name), SetDot(name, on), SetShown(name, on) }
function PanelKit.tabStrip(parent, defs, opts)
	opts = opts or {}
	local GT = TH.GroupTabs or {}
	local T = UIKit.T
	local mode = opts.Mode or "Header"
	local H = opts.Height or GT.Height or 38
	local base = parent:GetAttribute("ThemeColor") or T.Color.Gold
	local deep = base:Lerp(Color3.new(0, 0, 0), GT.DeepShade or 0.45)
	local strip = UIKit.new("Frame", {
		Name = "GroupTabs", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, H), ZIndex = (parent.ZIndex or 1) + 3,
	}, parent)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GT.Gap or 6), SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, strip)
	if mode == "Header" then
		-- in the title's place; the title stays (hidden) for code that reads it
		local title = parent:FindFirstChild("Title")
		local x = title and title.Position.X.Offset or 16
		strip.Position = UDim2.new(0, x - (GT.PadLeft or 2), 0.5, GT.Lift or -1)
		if title then title.Visible = false end
	end
	local Z = strip.ZIndex
	local api = { Frame = strip, Buttons = {}, Dots = {}, Active = nil }
	local defsByName = {}
	for i, d in ipairs(defs) do
		defsByName[d.Name] = d
		local b = UIKit.new("TextButton", {
			Name = "Tab_" .. d.Name, Text = d.Text or d.Name, FontFace = UIKit.Fonts.Display, TextSize = opts.TextSize or GT.TextSize or 19,
			AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i, ZIndex = Z,
			Size = UDim2.fromOffset(opts.Width or 0, H), AutomaticSize = opts.Width and Enum.AutomaticSize.None or Enum.AutomaticSize.X,
		}, strip)
		UIKit.corner(b, GT.Radius or 10)
		UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, GT.PadX or 16), PaddingRight = UDim.new(0, GT.PadX or 16) }, b)
		UIKit.new("UIStroke", {
			Name = "Outline", Thickness = GT.Outline or 2.5, Color = T.Color.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			LineJoinMode = Enum.LineJoinMode.Round,
		}, b)
		UIKit.new("UIStroke", {
			Name = "TextStroke", Thickness = GT.TextStroke or 1.5, Color = T.Color.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
			LineJoinMode = Enum.LineJoinMode.Round,
		}, b)
		local lip = UIKit.lip(b, GT.Lip or 0.14)
		lip.Enabled = false
		local dot = UIKit.new("TextLabel", {
			Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, GT.DotX or 13, 0, GT.DotY or 2),
			Size = UDim2.fromOffset(GT.DotSize or 17, GT.DotSize or 17), BackgroundColor3 = T.Color.Red, Text = "!",
			FontFace = UIKit.Fonts.Display, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), ZIndex = Z + 2, Visible = false,
		}, b)
		UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
		UIKit.stroke(dot, 2, Color3.new(1, 1, 1))
		UIKit.new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, dot)
		UIKit.pressFx(b)
		if d.Tip then UIKit.tooltip(b, d.Tip) end
		b.Activated:Connect(function()
			if opts.OnSelect then opts.OnSelect(d.Name) end
		end)
		api.Buttons[d.Name] = b
		api.Dots[d.Name] = dot
	end
	local function style(name)
		for n, b in pairs(api.Buttons) do
			local on = n == name
			local d = defsByName[n]
			local ts = b:FindFirstChild("TextStroke")
			local lip = b:FindFirstChild("Lip")
			if lip then lip.Enabled = on end
			b.BackgroundTransparency = 0
			if on then
				b.BackgroundColor3 = Color3.new(1, 1, 1)
				local ink = mode == "Dark" and (d.Color or T.Color.Ink):Lerp(Color3.new(0, 0, 0), GT.DarkTextShade or 0.25) or deep
				b.TextColor3 = ink
				if ts then ts.Enabled = false end
			else
				b.BackgroundColor3 = mode == "Dark" and (TH.Tab and TH.Tab.Idle or T.Color.Panel) or deep
				b.TextColor3 = mode == "Dark" and (TH.Tab and TH.Tab.IdleText or T.Color.TextDim) or Color3.new(1, 1, 1)
				b.TextTransparency = 0
				if ts then ts.Enabled = mode ~= "Dark"; ts.Transparency = GT.IdleStrokeTransparency or 0.35 end
			end
			b.TextTransparency = (not on and mode == "Header") and (GT.IdleTextTransparency or 0.06) or 0
		end
	end
	function api.Set(name)
		if api.Active ~= nil and api.Active ~= name and api.Buttons[name] then UIKit.punch(api.Buttons[name], 1.06, 0.22) end
		api.Active = name
		style(name)
	end
	function api.SetDot(name, on)
		local dot = api.Dots[name]
		if not dot then return end
		if on and not dot.Visible then UIKit.punch(dot, 1.6, 0.3) end
		dot.Visible = on == true
	end
	function api.SetShown(name, on)
		local b = api.Buttons[name]
		if b then b.Visible = on == true end
	end
	style(defs[1] and defs[1].Name)
	return api
end

-- Layout constants (px): title bar height, top of a tab strip, top of the body under tabs.
PanelKit.TitleH = 56
PanelKit.TabsY = 56 + 8
PanelKit.TabsH = 40
PanelKit.BodyBelowTabs = 56 + 8 + 40 + 8

-- Tab button look (UI theme): dark grey pills; the active one is a glossy block in its window's header colour.
function PanelKit.tabStyle(btn, active)
	local TB = TH.Tab
	local color = TB.Idle
	if active then
		local a = btn:FindFirstAncestorWhichIsA("GuiObject")
		while a and a:GetAttribute("ThemeColor") == nil do
			a = a.Parent and a.Parent:IsA("GuiObject") and a.Parent or nil
		end
		color = a and a:GetAttribute("ThemeColor") or UIKit.T.Color.Gold
	end
	btn.BackgroundColor3 = color
	btn.BackgroundTransparency = 0
	btn.TextColor3 = active and Color3.new(1, 1, 1) or TB.IdleText
	local st = btn:FindFirstChildOfClass("UIStroke")
	if st and st.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then st.Color = UIKit.T.Color.Ink; st.Transparency = 0 end
	local lip = btn:FindFirstChild("Lip")
	if lip then lip.Enabled = true end
	local u = btn:FindFirstChild("Underline")
	if u then u.Visible = false end
	for _, d in ipairs(btn:GetDescendants()) do
		if d:IsA("ImageLabel") then d.ImageTransparency = active and 0 or 0.3 end
	end
	if TB.IconBreakout and btn:FindFirstChild("BtnIcon") and btn:GetAttribute("IconBreakout") ~= TB.IconBreakout then
		btn:SetAttribute("IconBreakout", TB.IconBreakout)
		UIKit._fitIcon(btn)
	end
end

-- Vertical list layout for rows.
function PanelKit.list(body)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, UIKit.T.Space.S), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	UIKit.new("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4) }, body)
end

-- Row / card (UI theme): near-black with a faint checker and a dark outline (reference reward tiles).
function PanelKit.row(body, height, order)
	local RW = TH.Row
	local r = UIKit.new("Frame", {
		BackgroundColor3 = RW.Color,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = order or 0,
		ZIndex = 2,
	}, body)
	UIKit.corner(r, RW.Radius)
	UIKit.new("UIStroke", {
		Thickness = 2, Color = RW.Outline, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, r)
	UIKit.checker(r, { Cell = 10, Color = Color3.new(1, 1, 1), Transparency = RW.Checker, Radius = RW.Radius, ZIndex = 2 })
	return r
end

-- Small left-aligned text helper positioned with scale rects.
function PanelKit.text(parent, x, y, w, h, text, color, max, align)
	return UIKit.label(parent, {
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		Text = text or "",
		TextColor3 = color or UIKit.White,
		TextXAlignment = align or Enum.TextXAlignment.Left,
		Max = max or 18,
		ZIndex = parent.ZIndex,
	})
end

-- Style an action button: text, color and (optionally) an icon key.
function PanelKit.setButton(btn, text, color, iconKey)
	btn.Text = text
	btn.BackgroundColor3 = color
	if iconKey ~= nil then
		UIKit.setIcon(btn, iconKey or nil)
	end
end

-- Show a temporary message in the header, then restore via restoreFn.
local tokens = setmetatable({}, { __mode = "k" })
function PanelKit.flash(header, msg, ok, restoreFn)
	local t = (tokens[header] or 0) + 1
	tokens[header] = t
	UIKit.cancelNumber(header) -- stop a running number tween so it can't overwrite the message
	header.Text = tostring(msg)
	if not ok then
		-- error buzz on failed actions (Data.Audio Error has a Gap, so a matching server Notify can't double it)
		local okA, Audio = pcall(require, script.Parent.AudioController)
		if okA and Audio.Play then Audio.Play("Error") end
	end
	header.TextColor3 = ok and UIKit.Green or UIKit.Red
	task.delay(2.2, function()
		if tokens[header] == t then
			header.TextColor3 = UIKit.T.Color.TextDim
			restoreFn()
		end
	end)
end

return PanelKit
