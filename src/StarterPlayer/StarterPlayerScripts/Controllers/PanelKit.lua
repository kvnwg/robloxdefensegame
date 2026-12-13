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

	-- title bar: accent strip with icon + title
	local bar = UIKit.new("Frame", {
		Name = "TitleBar", BackgroundColor3 = UIKit.Purple, BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0.11, 6), ZIndex = 2,
	}, frame)
	UIKit.corner(bar, 14)
	UIKit.gradient(bar, Color3.fromRGB(150, 130, 200))
	local icon = UIKit.icon(bar, iconKey or TITLE_ICONS[title] or "Star", {
		Name = "TitleIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.new(1, -4, 1, -4), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 3,
	})
	icon.ZIndex = 3
	local titleLabel = UIKit.label(bar, {
		Name = "Title",
		Position = UDim2.new(0, 0, 0, 4),
		Size = UDim2.new(1, -60, 1, -8),
		Text = string.upper(title),
		TextColor3 = UIKit.Yellow,
		TextXAlignment = Enum.TextXAlignment.Left,
		Max = UIKit.Size.Title,
		ZIndex = 3,
	})
	local tpad = UIKit.new("UIPadding", {}, titleLabel)
	local function fitTitle()
		tpad.PaddingLeft = UDim.new(0, bar.AbsoluteSize.Y + 12)
	end
	bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitTitle)
	fitTitle()

	local close = UIKit.button(frame, {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, 4),
		Size = UDim2.fromOffset(44, 44),
		Text = "\u{2715}",
		BackgroundColor3 = UIKit.Red,
		Max = 24,
		ZIndex = 4,
		Tooltip = "Close",
	})
	close.Activated:Connect(function()
		PanelKit.close(frame)
	end)

	local header = UIKit.label(frame, {
		Name = "Header",
		Position = UDim2.fromScale(0.04, 0.125),
		Size = UDim2.fromScale(0.92, 0.065),
		TextXAlignment = Enum.TextXAlignment.Left,
		Max = 20,
		ZIndex = 2,
	})

	local body = UIKit.new("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.03, 0.2),
		Size = UDim2.fromScale(0.94, 0.77),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = UIKit.Yellow,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 2,
	}, frame)

	UIKit.shadow(frame, 7, 16)
	UIKit.autoPop(frame)
	return frame, header, body
end

-- Vertical list layout for rows.
function PanelKit.list(body)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	UIKit.new("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) }, body)
end

function PanelKit.row(body, height, order)
	local r = UIKit.new("Frame", {
		BackgroundColor3 = UIKit.Dark,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = order or 0,
		ZIndex = 2,
	}, body)
	UIKit.corner(r, 10)
	UIKit.new("UIStroke", {
		Thickness = 1.5, Color = Color3.fromRGB(78, 64, 140), ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, r)
	UIKit.gradient(r, Color3.fromRGB(175, 170, 200))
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
			header.TextColor3 = UIKit.White
			restoreFn()
		end
	end)
end

return PanelKit
