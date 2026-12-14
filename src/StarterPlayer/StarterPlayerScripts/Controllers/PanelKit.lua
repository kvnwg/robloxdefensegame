-- PanelKit: shared window builder for the menu panels (Dice, Upgrades, Index, Spin, Shop, Rebirth,
-- Settings, Base Shop): centered themed window with a title bar (icon + title), close X, header
-- line, scrolling body, drop shadow and open/close tweens. No Start needed.
local UIKit = require(script.Parent.UIKit)

local PanelKit = {}

-- Title -> Data.Icons key for the title bar icon.
local TITLE_ICONS = {
	["DICE SHOP"] = "Dice",
	["UPGRADES"] = "Upgrades",
	["ITEM INDEX"] = "Index",
	["Lucky Spin"] = "Spin",
	["SHOP"] = "Shop",
	["REBIRTH"] = "Rebirth",
	["BASE SHOP"] = "Shop",
	["RUN UPGRADES"] = "Upgrades",
	["SETTINGS"] = "Settings",
}

-- Hide a PanelKit window with the quick close tween.
function PanelKit.close(frame)
	UIKit.popOut(frame, function()
		frame.Visible = false
	end)
end

-- Returns frame, header (TextLabel), body (ScrollingFrame).
function PanelKit.make(gui, title, iconKey)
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

	-- title bar (design reset): flat, icon on a raised well, title in Text colour, 1 px divider under it
	local T = UIKit.T
	local bar = UIKit.new("Frame", {
		Name = "TitleBar", BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 56), ZIndex = 2,
	}, frame)
	UIKit.new("Frame", {
		Name = "Divider", BackgroundColor3 = T.Color.Line, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, T.Space.M, 1, 0), Size = UDim2.new(1, -T.Space.M * 2, 0, 1), ZIndex = 2,
	}, bar)
	local well = UIKit.new("Frame", {
		Name = "IconWell", BackgroundColor3 = T.Color.Raised, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, T.Space.M, 0.5, 0), Size = UDim2.fromOffset(36, 36), ZIndex = 3,
	}, bar)
	UIKit.corner(well, T.Radius.S)
	local icon = UIKit.icon(well, iconKey or TITLE_ICONS[title] or "Star", {
		Name = "TitleIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.78, 0.78), ZIndex = 4,
	})
	icon.ZIndex = 4
	local titleLabel = UIKit.label(bar, {
		Name = "Title",
		Position = UDim2.new(0, T.Space.M + 36 + T.Space.S + 4, 0, 14),
		Size = UDim2.new(1, -(T.Space.M + 36 + T.Space.S + 4) - 64, 0, 28),
		Text = string.upper(title),
		TextColor3 = T.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Max = 24,
		NoStroke = true,
		ZIndex = 3,
	})

	local close = UIKit.new("TextButton", {
		Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -T.Space.S - 2, 0, 28),
		Size = UDim2.fromOffset(T.Touch, T.Touch), BackgroundColor3 = T.Color.Raised, BackgroundTransparency = 1,
		Text = "X", FontFace = UIKit.Fonts.Display, TextSize = 20, TextColor3 = T.Color.TextDim,
		AutoButtonColor = false, ZIndex = 4,
	}, frame)
	UIKit.corner(close, T.Radius.M)
	close.MouseEnter:Connect(function() close.BackgroundTransparency = 0; close.TextColor3 = T.Color.Red end)
	close.MouseLeave:Connect(function() close.BackgroundTransparency = 1; close.TextColor3 = T.Color.TextDim end)
	UIKit.pressFx(close)
	UIKit.tooltip(close, "Close")
	close.Activated:Connect(function()
		PanelKit.close(frame)
	end)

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

	UIKit.shadow(frame, 6, 14)
	UIKit.autoPop(frame)
	UIKit.trackMenu(frame)
	return frame, header, body
end

-- Layout constants (px): title bar height, top of a tab strip, top of the body under tabs.
PanelKit.TitleH = 56
PanelKit.TabsY = 56 + 8
PanelKit.TabsH = 40
PanelKit.BodyBelowTabs = 56 + 8 + 40 + 8

-- Tab button look: active = raised slot in Text colour with a gold underline, inactive = flat, dim.
function PanelKit.tabStyle(btn, active)
	local T = UIKit.T
	btn.BackgroundColor3 = T.Color.Raised
	btn.BackgroundTransparency = active and 0 or 1
	btn.TextColor3 = active and T.Color.Text or T.Color.TextDim
	local st = btn:FindFirstChildOfClass("UIStroke")
	if st then st.Color = active and T.Color.Line or T.Color.Ink; st.Transparency = active and 0 or 1 end
	local lip = btn:FindFirstChild("Lip")
	if lip then lip.Enabled = false end
	local u = btn:FindFirstChild("Underline")
	if not u then
		u = UIKit.new("Frame", {
			Name = "Underline", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(0.6, 0, 0, 3),
			BackgroundColor3 = T.Color.Gold, BorderSizePixel = 0, ZIndex = btn.ZIndex + 1,
		}, btn)
		UIKit.corner(u, 2)
	end
	u.Visible = active
	for _, d in ipairs(btn:GetDescendants()) do
		if d:IsA("ImageLabel") then d.ImageTransparency = active and 0 or 0.35 end
	end
end

-- Vertical list layout for rows.
function PanelKit.list(body)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, UIKit.T.Space.S), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	UIKit.new("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4) }, body)
end

function PanelKit.row(body, height, order)
	local r = UIKit.new("Frame", {
		BackgroundColor3 = UIKit.T.Color.Raised,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = order or 0,
		ZIndex = 2,
	}, body)
	UIKit.corner(r, UIKit.T.Radius.M)
	UIKit.new("UIStroke", {
		Thickness = 1, Color = UIKit.T.Color.Line, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, r)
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
