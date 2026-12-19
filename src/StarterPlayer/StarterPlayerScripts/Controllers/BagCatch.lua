-- BagCatch: the last beat of a rare-pull cutscene (D18). The item flies into its bag button (TURRETS / STRUCTURES)
-- and the button catches it.
-- User 2026-12-18: "there is like a splash animation in either the turret or structures at the bottom, and it's
-- literally like just a freeze frame of a bunch of lines". The old landing was a star with 16 random shards, all
-- tweens of the cutscene; the cutscene ended 0.12 s after the star landed and its cleanup cancelled every tween, so
-- the shards stood still on the button for a second (in the CATACLYSM the star froze in mid-air).
-- User 2026-12-19: "the splash on the button was awful" (a white face flash that turned the button pale, a rounded
-- outline ring, small drawn stars, a white streak across the HUD, a tier pill over the chip row). Redone with the
-- effect images (RP.FxImages, tools/vfx/texgen.py).
-- This module owns its ScreenGui (BagCatchUI) and its tweens, so a cutscene ending never cuts it short:
--   flight  the SURGE's own item picture (its drawn ViewportFrame, handed over as spec.View) shrinks and flies in an
--           arc into the button, in a soft glow of its tier colour, shedding glints; with no picture (the CATACLYSM's
--           giant is in the world) a star of light does (glow, white core, a turning four-point glint). The path lifts
--           off softly and speeds up into the button, homing on its live position (the roll bar slides back in).
--   catch   the button dips and springs back past full size, a band of light sweeps across its face, its 3D icon
--           spins, a light burst in the tier colour and a four-point shine swell behind it, one shockwave of light
--           opens out, glints pop out round it and fall, its count badge pops and "+1" rises over it in the tier's
--           colours.
-- Tuning: Data.RollPresentation.BagCatch. Studio: set the LocalPlayer attribute BagCatchTest to "Turret|Legendary"
-- (category|tier) to fly one in from the screen centre; CutsceneTimeScale slows it like the cutscene (screenshots).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local RP = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("RollPresentation"))

local UIKit = require(script.Parent.UIKit)
local RarityText = require(script.Parent.RarityText)
local AudioController = require(script.Parent.AudioController)
local Haptic = require(script.Parent.HapticController)

local BagCatch = {}

local player = Players.LocalPlayer
local CFG = RP.BagCatch or {}
local CT = CFG.Catch or {}
local FX = RP.FxImages or {}
local WHITE = Color3.new(1, 1, 1)
local INK = UIKit.T.Color.Ink
local Quad, Quart, Back, Sine = Enum.EasingStyle.Quad, Enum.EasingStyle.Quart, Enum.EasingStyle.Back, Enum.EasingStyle.Sine
local Out, In = Enum.EasingDirection.Out, Enum.EasingDirection.In

---------------------------------------------------------------- helpers
local layerGui, layer
local function getLayer()
	if layer and layer.Parent and layerGui and layerGui.Parent then
		return layer
	end
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	layerGui = Instance.new("ScreenGui")
	layerGui.Name = "BagCatchUI"
	layerGui.ResetOnSpawn = false
	layerGui.IgnoreGuiInset = true
	layerGui.ScreenInsets = Enum.ScreenInsets.None
	layerGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	layerGui.DisplayOrder = CFG.DisplayOrder or 45
	layer = Instance.new("Frame")
	layer.Name = "Layer"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.Parent = layerGui
	layerGui.Parent = pg
	return layer
end

local function new(class, props, parent)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function round(f, r)
	new("UICorner", { CornerRadius = r or UDim.new(0.5, 0) }, f)
	return f
end

local function img(props, parent)
	local o = new("ImageLabel", props, parent)
	o.BackgroundTransparency = 1
	return o
end

-- tweens and timers at the Studio slow-motion scale `ts` (1 in a live game)
local function tw(ts, obj, t, props, style, dir, delay)
	if not obj or not obj.Parent then return nil end
	local x = TweenService:Create(obj, TweenInfo.new(math.max(t, 0) / ts, style or Quad, dir or Out, 0, false, (delay or 0) / ts), props)
	x:Play()
	return x
end

local function later(ts, t, fn)
	task.delay(t / ts, fn)
end

local function timeScale(spec)
	if spec and tonumber(spec.TimeScale) and spec.TimeScale > 0 then
		return spec.TimeScale
	end
	if RunService:IsStudio() then
		local v = tonumber(player:GetAttribute("CutsceneTimeScale"))
		if v and v > 0 then return v end
	end
	return 1
end

-- a bell curve of transparency (1 at the ends, 1 - peak in the middle)
local function bellSeq(peak)
	local kps = {}
	for i = 0, 16 do
		local x = i / 16
		local d = (x - 0.5) * 2
		table.insert(kps, NumberSequenceKeypoint.new(x, 1 - math.exp(-(d * 2.15) ^ 2) * peak))
	end
	return NumberSequence.new(kps)
end

-- is it drawn? (every GuiObject up to its ScreenGui visible, the gui on)
local function shown(obj)
	local o = obj
	while o and not o:IsA("ScreenGui") do
		if o:IsA("GuiObject") and not o.Visible then return false end
		o = o.Parent
	end
	return o ~= nil and o.Enabled
end

local function findButton(category)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local rollUI = pg and pg:FindFirstChild("RollUI")
	if not rollUI then return nil end
	local b = rollUI:FindFirstChild(category == "Structure" and "StructuresButton" or "TurretsButton", true)
	if b and b:IsA("GuiObject") and b.AbsoluteSize.X > 4 then
		return b
	end
	return nil
end

local function onScreen(p, margin)
	local cam = workspace.CurrentCamera
	local vs = cam and cam.ViewportSize or Vector2.new(1920, 1080)
	return p.X > -margin and p.X < vs.X + margin and p.Y > -margin - 60 and p.Y < vs.Y + margin
end

local function tierName(tier)
	return string.upper(tostring(tier or ""))
end

---------------------------------------------------------------- the catch
local function catch(button, tier, color, rainbow, low, ts)
	local band = button.Parent
	if not band then return end
	local bs = button.Size
	local bw, bh = bs.X.Offset, bs.Y.Offset
	if bw < 4 or bh < 4 then -- a scale-sized button: work in its drawn size instead
		local ab = button.AbsoluteSize
		bw, bh = ab.X, ab.Y
	end
	local z = button.ZIndex
	local glowColor = rainbow and WHITE or color:Lerp(WHITE, 0.25)
	local lit = rainbow and WHITE or color:Lerp(WHITE, 0.35)

	AudioController.Play(CT.Sound or "BagCatch")
	pcall(Haptic.Play, CT.Haptic or "Light")

	-- the button dips and springs back (on its own press scale: UIKit.pressFx reads the first UIScale it finds, so a
	-- second one would break presses)
	local sc = button:FindFirstChild("PressScale")
	if not sc and not button:FindFirstChildOfClass("UIScale") then
		sc = new("UIScale", { Name = "PressScale" }, button)
		UIKit.growFx(button, sc)
	end
	if sc and sc:IsA("UIScale") then
		local dip, pop = CT.DipTime or 0.05, CT.PopTime or 0.09
		tw(ts, sc, dip, { Scale = CT.Dip or 0.86 }, Quad, Out)
		later(ts, dip, function()
			tw(ts, sc, pop, { Scale = CT.Pop or 1.1 }, Quad, Out)
			later(ts, pop, function()
				tw(ts, sc, CT.SettleTime or 0.32, { Scale = 1 }, Back, Out)
			end)
		end)
	end

	-- a band of light sweeps across its face (a CanvasGroup in the button's shape clips it; over the bevel, under the
	-- icon and the label). Until 2026-12-19 the whole face flashed white and the button looked pale.
	local shineT = CT.ShineTime or 0.38
	local shine = round(new("CanvasGroup", {
		Name = "CatchShine", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z + 1,
	}, button), UDim.new(0, UIKit.T.Radius.M))
	local sweep = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.45, 0.5), Size = UDim2.fromScale(CT.ShineWidth or 0.5, 2),
		Rotation = 24, BackgroundColor3 = WHITE, ZIndex = z + 1,
	}, shine)
	new("UIGradient", { Transparency = bellSeq(CT.Shine or 0.8) }, sweep)
	tw(ts, sweep, shineT, { Position = UDim2.fromScale(1.45, 0.5) }, Quad, Out)
	later(ts, shineT + 0.05, function() shine:Destroy() end)

	-- its 3D icon spins
	local icon = button:FindFirstChild("BlockIcon")
	if icon then
		pcall(UIKit.spinModelIcon, icon)
	end

	-- behind it: a light burst in the tier colour (FxImages.Glow) and a four-point shine that opens and turns
	-- (FxImages.Glint)
	local long = math.max(bw, bh)
	local under = math.max(1, z - 1)
	local glowT = CT.GlowTime or 0.6
	local bloom = img({
		Name = "CatchBloom", Image = FX.Glow, ImageColor3 = glowColor, AnchorPoint = Vector2.new(0.5, 0.5), Position = button.Position,
		Size = UDim2.fromOffset(long, long), ZIndex = under,
	}, band)
	tw(ts, bloom, glowT, { Size = UDim2.fromOffset(long * (CT.Glow or 2.6), long * (CT.Glow or 2.6)) }, Quart, Out)
	tw(ts, bloom, glowT, { ImageTransparency = 1 }, Quad, In)
	later(ts, glowT + 0.05, function() bloom:Destroy() end)
	local starT = CT.StarTime or 0.5
	local star = img({
		Name = "CatchStar", Image = FX.Glint, ImageColor3 = lit, AnchorPoint = Vector2.new(0.5, 0.5), Position = button.Position,
		Size = UDim2.fromOffset(long * 0.5, long * 0.5), ZIndex = under,
	}, band)
	tw(ts, star, starT, { Size = UDim2.fromOffset(long * (CT.Star or 2.8), long * (CT.Star or 2.8)), Rotation = 40 }, Quart, Out)
	tw(ts, star, starT, { ImageTransparency = 1 }, Quad, In)
	later(ts, starT + 0.05, function() star:Destroy() end)

	-- the impact: a white four-point flash over the button that opens and is gone
	local flashT = CT.FlashTime or 0.24
	local flash = img({
		Name = "CatchFlash", Image = FX.Glint, ImageColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = button.Position,
		Size = UDim2.fromOffset(long * 0.4, long * 0.4), Rotation = 12, ZIndex = z + 4,
	}, band)
	tw(ts, flash, flashT, { Size = UDim2.fromOffset(long * (CT.Flash or 1.7), long * (CT.Flash or 1.7)), Rotation = 30 }, Quart, Out)
	tw(ts, flash, flashT, { ImageTransparency = 1 }, Quad, In)
	later(ts, flashT + 0.05, function() flash:Destroy() end)

	-- one shockwave of light opens out from it (FxImages.Ring; a rounded outline until 2026-12-19)
	local ringPx, ringT = CT.Ring or 44, CT.RingTime or 0.45
	local k = 1 / (FX.RingRim or 0.88)
	local ring = img({
		Name = "CatchRing", Image = FX.Ring, ImageColor3 = lit, AnchorPoint = Vector2.new(0.5, 0.5), Position = button.Position,
		Size = UDim2.fromOffset(long * 0.9 * k, long * 0.9 * k), Rotation = math.random() * 360, ZIndex = under,
	}, band)
	local r1 = (long + ringPx * 2) * k
	tw(ts, ring, ringT, { Size = UDim2.fromOffset(r1, r1), Rotation = ring.Rotation + 30 }, Quart, Out)
	tw(ts, ring, ringT, { ImageTransparency = 1 }, Quad, In)
	later(ts, ringT + 0.05, function() ring:Destroy() end)

	-- glints pop out round it, twinkle and fall a little (FxImages.Glint)
	local n = math.max(0, math.floor((CT.Sparks or 7) * (low and 0.5 or 1)))
	local base = math.random() * math.pi * 2
	local sparkT, reach, size = CT.SparkTime or 0.55, CT.SparkReach or 40, CT.SparkSize or 26
	for i = 1, n do
		local a = base + (i - 1) * (math.pi * 2 / n) + (math.random() - 0.5) * 0.5
		local dir = Vector2.new(math.cos(a), math.sin(a))
		local ex, ey = dir.X * bw * 0.45, dir.Y * bh * 0.45
		local sz = size * (i % 2 == 0 and 0.7 or 1) * (0.85 + math.random() * 0.3)
		local p0 = button.Position + UDim2.fromOffset(ex, ey)
		local sp = img({
			Name = "CatchGlint", Image = FX.Glint, ImageColor3 = rainbow and UIKit.hue(i / n, 1) or (i % 2 == 0 and WHITE or lit),
			AnchorPoint = Vector2.new(0.5, 0.5), Position = p0, Size = UDim2.fromOffset(sz * 0.3, sz * 0.3), Rotation = math.random(0, 30),
			ZIndex = z + 5,
		}, band)
		local d = reach * (0.75 + math.random() * 0.5)
		local out = p0 + UDim2.fromOffset(dir.X * d, dir.Y * d)
		local half = sparkT * 0.45
		tw(ts, sp, half, { Position = out, Size = UDim2.fromOffset(sz, sz), Rotation = sp.Rotation + 45 }, Quart, Out)
		later(ts, half, function()
			if sp.Parent then
				tw(ts, sp, sparkT - half, { Position = out + UDim2.fromOffset(0, CT.SparkFall or 16), Size = UDim2.fromOffset(sz * 0.2, sz * 0.2),
					ImageTransparency = 0.6, Rotation = sp.Rotation + 45 }, Quad, In)
			end
		end)
		later(ts, sparkT + 0.05, function() sp:Destroy() end)
	end

	-- its count badge pops
	local badge = button:FindFirstChild("Count")
	if badge and badge:IsA("GuiObject") and badge.Visible then
		later(ts, 0.03, function()
			UIKit.punch(badge, CT.Badge or 1.45, (CT.BadgeTime or 0.35) / ts)
		end)
	end

	-- "+1" rises over it in the tier's colours (the tier's name in a pill until 2026-12-19: it sat over the chip row,
	-- and the cutscene has just shown the tier big)
	local TG = CT.Tag or {}
	if TG.On ~= false and tier then
		local h = TG.Height or 30
		local plus = UIKit.label(band, {
			Name = "CatchPlus", Text = TG.Text or "+1", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(h * 2.2, h),
			Position = button.Position + UDim2.fromOffset(-bw * (TG.Left or 0.12), -bh * (TG.From or 0.1) + h * 0.5), ZIndex = z + 7, Max = h,
		})
		pcall(RarityText.Apply, plus, tier)
		local psc = new("UIScale", { Scale = 0.4 }, plus)
		plus.TextTransparency = 1
		local rise, tin, hold, fade = TG.Rise or 40, TG.In or 0.2, TG.Hold or 0.3, TG.Fade or 0.22
		local p0 = plus.Position
		later(ts, 0.05, function()
			plus.TextTransparency = 0
			tw(ts, psc, tin, { Scale = 1 }, Back, Out)
			tw(ts, plus, tin + hold, { Position = p0 + UDim2.fromOffset(0, -rise) }, Enum.EasingStyle.Quint, Out)
			later(ts, tin + hold, function()
				tw(ts, plus, fade, { TextTransparency = 1, Position = p0 + UDim2.fromOffset(0, -rise - 10) }, Quad, In)
				for _, d in ipairs(plus:GetDescendants()) do
					if d:IsA("UIStroke") then tw(ts, d, fade, { Transparency = 1 }, Quad, In) end
				end
				later(ts, fade + 0.05, function() plus:Destroy() end)
			end)
		end)
	end
end

---------------------------------------------------------------- the flight
-- spec: From (Vector2 in gui AbsolutePosition space, e.g. a frame's AbsolutePosition + offset), Category
-- ("Turret" / "Structure"), Tier (tier id), View (optional: the item's drawn ViewportFrame; it is moved into this
-- module's gui, which keeps its drawing, and flies in), Seconds, Low (Performance on: fewer glints), Sound (the whoosh,
-- or false), TimeScale (the cutscene's Studio slow motion)
function BagCatch.Fly(spec)
	spec = spec or {}
	local root = getLayer()
	if not root then return end
	local ts = timeScale(spec)
	local tier = spec.Tier or "Common"
	local color = UIKit.tierColor(tier)
	local rainbow = UIKit.isRainbow(tier)
	local low = spec.Low == true or player:GetAttribute("LowFx") == true
	local s = UIKit.hudScale()
	local seconds = spec.Seconds or CFG.Seconds or 0.5
	local ease = CFG.Ease or 2.2
	local TR = CFG.Trail or {}

	local rootAbs = root.AbsolutePosition
	local size = root.AbsoluteSize
	local from = (spec.From or (rootAbs + size * 0.5)) - rootAbs
	local button = findButton(spec.Category)
	local fallback = Vector2.new(size.X * 0.5, size.Y * 0.94)
	local to = fallback
	-- follows the button while it is drawn and near the screen (the bar slides back in from below as it starts)
	local function track(margin)
		if button and button.Parent and shown(button) then
			local c = button.AbsolutePosition + button.AbsoluteSize * 0.5
			if onScreen(c, margin or 220) then
				to = c - root.AbsolutePosition
				return true
			end
		end
		return false
	end
	track()
	local landSize = button and math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * (CFG.LandSize or 0.6) or 40 * s

	-- the head: the item's own picture, or a star of light
	local headColor = rainbow and WHITE or color:Lerp(WHITE, 0.2)
	local view = spec.View
	local viewFrom
	if view and view.Parent and view:IsA("ViewportFrame") then
		local abs = view.AbsoluteSize
		local c = view.AbsolutePosition + abs * 0.5 - rootAbs
		from = c
		viewFrom = math.max(abs.X, abs.Y)
		view.AnchorPoint = Vector2.new(0.5, 0.5)
		view.Position = UDim2.fromOffset(c.X, c.Y)
		view.Size = UDim2.fromOffset(abs.X, abs.Y)
		view.Rotation = 0
		view.ZIndex = 5
		view.ImageTransparency = 0
		view.Parent = root
	else
		view = nil
	end
	local haloPx = view and viewFrom * (CFG.ViewHalo or 1.25) or (CFG.Halo or 96) * s
	local halo = img({
		Name = "Halo", Image = FX.Glow, ImageColor3 = headColor, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(from.X, from.Y), Size = UDim2.fromOffset(haloPx, haloPx), ZIndex = 3,
	}, root)
	local core, glint
	if not view then
		local cp = (CFG.Core or 30) * s
		core = img({ Name = "Core", Image = FX.Glow, ImageColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(from.X, from.Y), Size = UDim2.fromOffset(cp, cp), ZIndex = 5 }, root)
		local gp = (CFG.Glint or 56) * s
		glint = img({ Name = "Glint", Image = FX.Glint, ImageColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(from.X, from.Y), Size = UDim2.fromOffset(gp, gp), ZIndex = 6 }, root)
	end
	local headScale = 0.35
	if view then headScale = 1 end

	if spec.Sound ~= false then
		AudioController.Play(spec.Sound or "StarWhoosh")
	end

	-- where it is `t` seconds into the flight (the control point follows the button, so it homes on it)
	local function at(t)
		local u = math.clamp(t / seconds, 0, 1)
		local e = u ^ ease
		local d = (to - from).Magnitude
		local side = (to.X >= from.X) and -1 or 1
		local ctrl = Vector2.new((from.X + to.X) * 0.5 + side * (CFG.Swing or 0.22) * d, math.min(from.Y, to.Y) - (CFG.Lift or 0.16) * d)
		return from:Lerp(ctrl, e):Lerp(ctrl:Lerp(to, e), e)
	end

	-- the trail: small glints left behind that twinkle, drift down and fade (a white ribbon until 2026-12-19)
	local every = (TR.Every or 0.028) * (low and 2 or 1)
	local nextGlint = 0
	local function shed(p, t)
		local sz = (TR.Size or 20) * s * (0.6 + math.random() * 0.6)
		local life = TR.Life or 0.4
		local off = Vector2.new((math.random() - 0.5), (math.random() - 0.5)) * (TR.Jitter or 14) * s
		local g = img({ Name = "TrailGlint", Image = FX.Glint, ImageColor3 = (math.random() < 0.5) and WHITE or (rainbow and UIKit.hue(t, 1) or color:Lerp(WHITE, 0.4)),
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X + off.X, p.Y + off.Y), Size = UDim2.fromOffset(sz, sz),
			Rotation = math.random(0, 45), ZIndex = 2 }, root)
		tw(ts, g, life, { Size = UDim2.fromOffset(sz * 0.2, sz * 0.2), Position = g.Position + UDim2.fromOffset(0, (TR.Fall or 18) * s),
			ImageTransparency = 0.5, Rotation = g.Rotation + 60 }, Quad, In)
		later(ts, life + 0.05, function() g:Destroy() end)
	end

	local t = 0
	local landed = false
	local spin = CFG.GlintSpin or 220
	local conn
	local function finish()
		if conn then conn:Disconnect() conn = nil end
		for _, o in ipairs({ halo, core, glint }) do
			if o and o.Parent then o:Destroy() end
		end
		if view and view.Parent == root then view:Destroy() end
	end
	conn = RunService.RenderStepped:Connect(function(dt)
		if not root.Parent then finish() return end
		t += math.min(dt, 0.1) * ts
		track()
		local p = at(t)
		if not landed then
			local u = math.clamp(t / seconds, 0, 1)
			local pos = UDim2.fromOffset(p.X, p.Y)
			halo.Position = pos
			if view then
				-- it lifts a little, then shrinks towards the button's size as it speeds up
				local lift = 1 + 0.1 * math.sin(math.min(u / 0.3, 1) * math.pi)
				local w = (viewFrom + (landSize - viewFrom) * u ^ 1.4) * lift
				view.Position = pos
				view.Size = UDim2.fromOffset(w, w)
				view.Rotation = math.sin(u * math.pi) * (CFG.ViewTilt or -14)
				halo.Size = UDim2.fromOffset(w * (CFG.ViewHalo or 1.25), w * (CFG.ViewHalo or 1.25))
			else
				headScale = math.min(1, headScale + dt * ts / 0.14 * 0.65)
				local k = headScale
				halo.Size = UDim2.fromOffset(haloPx * k, haloPx * k)
				core.Position, glint.Position = pos, pos
				glint.Rotation = (t * spin) % 360
				local gp = (CFG.Glint or 56) * s * k * (1 + 0.12 * math.sin(t * 30))
				glint.Size = UDim2.fromOffset(gp, gp)
			end
			if rainbow then
				halo.ImageColor3 = UIKit.hue(os.clock(), 1)
			end
			if t >= nextGlint then
				nextGlint = t + every
				shed(p, t)
			end
		end
		if not landed and t >= seconds then
			landed = true
			-- the picture drops into the button
			if view then
				tw(ts, view, 0.08, { Size = UDim2.fromOffset(landSize * 0.3, landSize * 0.3), ImageTransparency = 1 }, Quad, In)
				later(ts, 0.1, function() if view.Parent then view:Destroy() end end)
			end
			for _, o in ipairs({ halo, core, glint }) do
				if o and o.Parent then o:Destroy() end
			end
			if track(0) and button and button.Parent then
				local ok, err = pcall(catch, button, tier, color, rainbow, low, ts)
				if not ok then warn("[BagCatch] " .. tostring(err)) end
			else
				-- no button to land in (a menu is open, the bar is away): the light just goes out where it is
				local puff = img({ Image = FX.Glow, ImageColor3 = headColor, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(to.X, to.Y), Size = UDim2.fromOffset(40 * s, 40 * s), ZIndex = 4 }, root)
				tw(ts, puff, 0.3, { Size = UDim2.fromOffset(110 * s, 110 * s), ImageTransparency = 1 }, Quart, Out)
				later(ts, 0.35, function() puff:Destroy() end)
			end
			if conn then conn:Disconnect() conn = nil end
		end
	end)
	-- a watchdog: nothing outlives a few seconds
	task.delay((seconds + 2) / ts, finish)
end

---------------------------------------------------------------- Studio test
if RunService:IsStudio() then
	player:GetAttributeChangedSignal("BagCatchTest"):Connect(function()
		local v = player:GetAttribute("BagCatchTest")
		if type(v) ~= "string" or v == "" then return end
		player:SetAttribute("BagCatchTest", nil)
		local category, tier = string.match(v, "^(%a+)|(%a+)$")
		local root = getLayer()
		if not root then return end
		BagCatch.Fly({
			From = root.AbsolutePosition + root.AbsoluteSize * Vector2.new(0.5, 0.36),
			Category = category or "Turret", Tier = tier or "Legendary",
		})
	end)
end

return BagCatch
