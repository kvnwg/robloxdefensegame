-- BuffTray: buffs that are on right now, as slots in the HUD's bottom-right tray (beside the potion timers and the
-- Luck chain; above the jump button on phones). Any controller can show one:
--   local BuffTray = require(script.Parent.BuffTray)
--   BuffTray.Set(id, {
--       Icon = "Turret",      -- a key in Data.Icons (or Image = an image id)
--       Color = Color3,       -- accent colour (the ring around the icon, the badge)
--       Title = "Manning: 1.5x fire rate, 1.5x damage", -- tooltip (hover, or long-press on phones)
--       Text = "1.5x",        -- short text: under the icon without a timer, as a badge on the icon with one
--       EndsAt = number?,     -- workspace:GetServerTimeNow() when it ends: an m:ss countdown; nil = no timer
--   })
--   BuffTray.Clear(id)
-- Set again with the same id to update its slot. A slot with EndsAt blinks in its last seconds and removes itself
-- when the time is up. Calls made before the HUD is built are kept and shown once it is (HUDController hands over
-- its tray with BuffTray.Attach). Optional extra: spec.Order (lower = nearer the corner).
-- For moments that fly an icon into the tray (PotionDropController): Hold(id) keeps a slot's place but hides it
-- until Reveal(id) pops it in; Target(id) says where its icon is; Has(id) tells if it has a slot.
-- Tuning: Data.UI.Hud.BuffTray (and Hud.Boosts for the slot size, shared with the potion timers).
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIData = require(ReplicatedStorage.Shared.Data.UI)
local UIKit = require(script.Parent.UIKit)

local BuffTray = {}

local HUD = UIData.Hud or {}
local BC = HUD.Boosts or { Icon = 44 }
local CFG = HUD.BuffTray or {}
local INK = UIKit.T.Color.Ink

local specs = {} -- id -> spec (the latest Set)
local slots = {} -- id -> slot (only while attached)
local held = {} -- id -> os.clock() deadline: the slot keeps its place but stays hidden until Reveal (or then)
local seq = 0 -- order of first Set, for slots without spec.Order
local firstSeen = {} -- id -> seq
local tray, orderBase, onChange
local loop

local function now()
	return workspace:GetServerTimeNow()
end

local function mss(s)
	s = math.max(0, math.ceil(s))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- icon fade (the icon is a TextLabel glyph when Data.Icons has no image for the key)
local function iconAlpha(slot, a)
	if slot.Icon:IsA("ImageLabel") then
		slot.Icon.ImageTransparency = a
	elseif slot.Icon:IsA("TextLabel") then
		slot.Icon.TextTransparency = a
	end
end

-- tweens the slot's Pop scale (cancels the one before, so a hold can't be undone by a grow still running)
local function popTo(slot, scale, seconds, dir)
	if slot.PopTween then
		slot.PopTween:Cancel()
		slot.PopTween = nil
	end
	if not seconds then
		slot.Pop.Scale = scale
		return nil
	end
	local tw = TweenService:Create(slot.Pop, TweenInfo.new(seconds, Enum.EasingStyle.Back, dir or Enum.EasingDirection.Out), { Scale = scale })
	slot.PopTween = tw
	tw.Completed:Connect(function()
		if slot.PopTween == tw then slot.PopTween = nil end
	end)
	tw:Play()
	return tw
end

local function changed()
	if onChange then
		task.defer(onChange)
	end
end

local function orderOf(id, spec)
	return (orderBase or 10) + (tonumber(spec.Order) or (20 + (firstSeen[id] or 0)))
end

-- the slot: [cell] > Body (UIScale "Pop", grows from its centre) > ring, icon, badge, label
local function build(id, spec)
	local icon = BC.Icon or 44
	local cell = UIKit.new("Frame", {
		Name = "Buff_" .. id, BackgroundTransparency = 1, Size = UDim2.fromOffset(icon + 16, icon + 18),
		LayoutOrder = orderOf(id, spec), Active = false,
	}, tray)
	local body = UIKit.new("Frame", {
		Name = "Body", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), Active = false,
	}, cell)
	local pop = UIKit.new("UIScale", { Name = "Pop" }, body)
	-- a dark disc in a ring of the accent colour behind the icon: a run buff, not a bought potion
	local ring = UIKit.new("Frame", {
		Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, icon / 2),
		Size = UDim2.fromOffset(icon + (CFG.RingPad or 4), icon + (CFG.RingPad or 4)), BackgroundColor3 = INK,
		BackgroundTransparency = CFG.DiscTransparency or 0.4, ZIndex = 1, Active = false,
	}, body)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
	local ringStroke = UIKit.new("UIStroke", {
		Thickness = CFG.RingThickness or 2.5, Color = spec.Color, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, ring)
	local img
	local iconProps = {
		Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.fromOffset(icon - (CFG.IconInset or 4), icon - (CFG.IconInset or 4)), ZIndex = 2,
	}
	if spec.Image then
		iconProps.BackgroundTransparency = 1
		iconProps.ScaleType = Enum.ScaleType.Fit
		iconProps.Image = spec.Image
		img = UIKit.new("ImageLabel", iconProps, body)
	else
		img = UIKit.icon(body, spec.Icon or "Star", iconProps)
	end
	img.Position = UDim2.new(0.5, 0, 0, (CFG.IconInset or 4) / 2)
	-- the short text as a badge on the icon's top-right corner (when a timer takes the line under it)
	local badge = UIKit.new("TextLabel", {
		Name = "Badge", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, -3),
		Size = UDim2.fromOffset(CFG.BadgeWidth or 28, CFG.BadgeHeight or 17), BackgroundColor3 = spec.Color, Text = "",
		FontFace = UIKit.Fonts.Display, TextColor3 = Color3.new(1, 1, 1), TextScaled = true, ZIndex = 4, Visible = false,
		TextStrokeColor3 = INK, TextStrokeTransparency = 0.2, Active = false,
	}, body)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, badge)
	UIKit.new("UIStroke", { Thickness = 1.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, badge)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3), PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 1) }, badge)
	UIKit.new("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 6 }, badge)
	local label = UIKit.label(body, {
		Name = "Label", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, 12, 0, 18),
		Max = 16, ZIndex = 3,
	})
	local st = label:FindFirstChild("TextStroke")
	if st then
		st.Color = INK
		st.Thickness = 1.5
	end
	local slot = { Id = id, Cell = cell, Body = body, Pop = pop, Ring = ring, RingStroke = ringStroke, Icon = img, Badge = badge, Label = label }
	UIKit.tooltip(cell, function()
		local s = specs[id]
		return s and s.Title or ""
	end)
	return slot
end

local function paint(slot, spec)
	slot.Cell.LayoutOrder = orderOf(slot.Id, spec)
	slot.RingStroke.Color = spec.Color
	slot.Badge.BackgroundColor3 = spec.Color
	if spec.Image and slot.Icon:IsA("ImageLabel") then
		slot.Icon.Image = spec.Image
	elseif spec.Icon and slot.Icon:IsA("ImageLabel") then
		slot.Icon.Image = UIKit.iconImage(spec.Icon)
	end
	local timed = tonumber(spec.EndsAt) ~= nil
	local text = spec.Text and tostring(spec.Text) or ""
	slot.Badge.Visible = timed and text ~= ""
	slot.Badge.Text = text
	if not timed then
		slot.Label.Text = text
		slot.Label.TextColor3 = Color3.new(1, 1, 1)
		iconAlpha(slot, 0)
	end
end

-- countdowns, blinking in the last seconds, slots whose time is up, held slots that waited too long
local function tick()
	local t = now()
	local blink = CFG.BlinkSeconds or 10
	for id, slot in pairs(slots) do
		local spec = specs[id]
		local ends = spec and tonumber(spec.EndsAt)
		if ends then
			local left = ends - t
			if left <= 0 then
				BuffTray.Clear(id)
			else
				slot.Label.Text = mss(left)
				local warn = left <= blink
				local on = warn and (math.floor(os.clock() * 4) % 2 == 0)
				slot.Label.TextColor3 = on and (CFG.WarnColor or Color3.fromRGB(255, 120, 110)) or Color3.new(1, 1, 1)
				iconAlpha(slot, on and 0.35 or 0)
			end
		end
		if held[id] and os.clock() > held[id] then
			BuffTray.Reveal(id, false)
		end
	end
end

local function ensureLoop()
	if loop then return end
	local acc = 0
	loop = RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then return end
		acc = 0
		tick()
		if next(slots) == nil then
			loop:Disconnect()
			loop = nil
		end
	end)
end

local function show(id)
	local spec = specs[id]
	if not tray or not spec then return end
	local slot = slots[id]
	if not slot then
		slot = build(id, spec)
		slots[id] = slot
		slot.Pop.Scale = 0
		if not held[id] then
			popTo(slot, 1, 0.25) -- grows in from nothing
		end
		changed()
	end
	paint(slot, spec)
	tick()
	ensureLoop()
end

---------------------------------------------------------------- the API
function BuffTray.Set(id: string, spec)
	if type(id) ~= "string" or type(spec) ~= "table" then return end
	if not firstSeen[id] then
		seq += 1
		firstSeen[id] = seq
	end
	local s = table.clone(spec)
	s.Color = typeof(s.Color) == "Color3" and s.Color or UIKit.T.Color.Gold
	s.Title = type(s.Title) == "string" and s.Title or ""
	specs[id] = s
	if tonumber(s.EndsAt) and tonumber(s.EndsAt) <= now() then
		BuffTray.Clear(id)
		return
	end
	show(id)
end

function BuffTray.Clear(id: string)
	specs[id] = nil
	held[id] = nil
	local slot = slots[id]
	if not slot then return end
	slots[id] = nil
	local tw = popTo(slot, 0, 0.15, Enum.EasingDirection.In)
	tw.Completed:Connect(function()
		slot.Cell:Destroy()
		changed()
	end)
end

-- true while this id has a slot (or is waiting for the HUD)
function BuffTray.Has(id: string): boolean
	return specs[id] ~= nil
end

-- Keep the slot's place but hide it (for up to `seconds`, default 6) until Reveal: something is flying into it.
function BuffTray.Hold(id: string, seconds: number?)
	held[id] = os.clock() + (tonumber(seconds) or 6)
	local slot = slots[id]
	if slot then
		popTo(slot, 0)
	end
end

-- Show a held slot; with punch, it pops in big and settles, with a ring bursting out of it.
function BuffTray.Reveal(id: string, punch: boolean?)
	held[id] = nil
	local slot = slots[id]
	if not slot then return end
	if punch then
		popTo(slot, CFG.LandPunch or 1.45)
		popTo(slot, 1, 0.3)
		local spec = specs[id]
		local size = slot.Ring.Size
		local burst = UIKit.new("Frame", {
			Name = "Burst", AnchorPoint = Vector2.new(0.5, 0.5), Position = slot.Ring.Position, Size = size,
			BackgroundTransparency = 1, ZIndex = 5, Active = false,
		}, slot.Body)
		UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, burst)
		local bs = UIKit.new("UIStroke", {
			Thickness = 4, Color = (spec and spec.Color or Color3.new(1, 1, 1)):Lerp(Color3.new(1, 1, 1), 0.45),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, burst)
		local info = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(burst, info, { Size = UDim2.fromOffset(size.X.Offset * 1.9, size.Y.Offset * 1.9) }):Play()
		TweenService:Create(bs, info, { Transparency = 1, Thickness = 1 }):Play()
		task.delay(0.45, function() burst:Destroy() end)
	elseif slot.Pop.Scale < 1 then
		popTo(slot, 1, 0.25)
	end
end

-- Where the slot's icon is: centre (Vector2, AbsolutePosition space), icon size in px, and the ScreenGui it is in.
-- nil when it has no slot or the tray isn't on screen.
function BuffTray.Target(id: string)
	local slot = slots[id]
	if not slot or not tray or not tray.Visible then return nil end
	local gui = tray:FindFirstAncestorOfClass("ScreenGui")
	if not gui or not gui.Enabled then return nil end
	local p, s = slot.Cell.AbsolutePosition, slot.Cell.AbsoluteSize
	if s.X < 2 then return nil end
	local icon = BC.Icon or 44
	local h = icon + 18
	local centre = Vector2.new(p.X + s.X / 2, p.Y + s.Y * (icon / 2) / h)
	return centre, s.X * icon / (icon + 16), gui
end

-- HUDController: the tray frame to fill, and opts { Order = LayoutOrder base, OnChange = called when slots come or go }.
function BuffTray.Attach(frame: Frame, opts)
	opts = opts or {}
	tray = frame
	orderBase = tonumber(opts.Order) or 10
	onChange = opts.OnChange
	table.clear(slots)
	frame.AncestryChanged:Connect(function()
		if tray == frame and not frame:IsDescendantOf(game) then
			tray = nil
			table.clear(slots)
		end
	end)
	for id in pairs(specs) do
		show(id)
	end
end

return BuffTray
