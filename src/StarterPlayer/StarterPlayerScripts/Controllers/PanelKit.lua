-- Shared builders for the Phase 6 panels (Dice, Upgrades, Index): centered window with close X,
-- header line, scrolling body and row helper. No Start needed.
local UIKit = require(script.Parent.UIKit)

local PanelKit = {}

-- Returns frame, header (TextLabel), body (ScrollingFrame).
function PanelKit.make(gui, title)
	local frame = UIKit.panel(gui, {
		Name = title,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.85),
		Visible = false,
	})
	UIKit.new("UISizeConstraint", { MaxSize = Vector2.new(640, 480) }, frame)

	UIKit.label(frame, {
		Position = UDim2.fromScale(0.04, 0.01),
		Size = UDim2.fromScale(0.75, 0.1),
		Text = title,
		TextColor3 = UIKit.Yellow,
		TextXAlignment = Enum.TextXAlignment.Left,
		Max = 30,
	})

	local close = UIKit.button(frame, {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(40, 40),
		Text = "X",
		BackgroundColor3 = UIKit.Red,
		Max = 26,
	})
	close.Activated:Connect(function()
		frame.Visible = false
	end)

	local header = UIKit.label(frame, {
		Name = "Header",
		Position = UDim2.fromScale(0.04, 0.115),
		Size = UDim2.fromScale(0.92, 0.07),
		TextXAlignment = Enum.TextXAlignment.Left,
		Max = 20,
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
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, frame)
	return frame, header, body
end

-- Vertical list layout for rows.
function PanelKit.list(body)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	UIKit.new("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 2) }, body)
end

function PanelKit.row(body, height, order)
	local r = UIKit.new("Frame", {
		BackgroundColor3 = UIKit.Dark,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = order or 0,
	}, body)
	UIKit.corner(r, 10)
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
	})
end

-- Style an action button: green / yellow / grey.
function PanelKit.setButton(btn, text, color)
	btn.Text = text
	btn.BackgroundColor3 = color
end

-- Show a temporary message in the header, then restore via restoreFn.
local tokens = setmetatable({}, { __mode = "k" })
function PanelKit.flash(header, msg, ok, restoreFn)
	local t = (tokens[header] or 0) + 1
	tokens[header] = t
	header.Text = tostring(msg)
	header.TextColor3 = ok and UIKit.Green or UIKit.Red
	task.delay(2.2, function()
		if tokens[header] == t then
			header.TextColor3 = UIKit.White
			restoreFn()
		end
	end)
end

return PanelKit
