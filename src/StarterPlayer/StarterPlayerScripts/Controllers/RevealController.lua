local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIKit = require(script.Parent.UIKit)
local AudioController = require(script.Parent.AudioController)
local CameraShake = require(script.Parent.CameraShakeController)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local Fx = require(ReplicatedStorage.Shared.Data.Fx)
local RP = require(ReplicatedStorage.Shared.Data.RollPresentation)

-- RevealController: the roll reveal (Luxury pass 1 "roll presentation").
--   Item results: optional build-up (dim, tier-ladder orb, heartbeats, riser, roll-bar glow, near-miss
--   teases) -> burst (white + tier flash, tier particles, tier banner, Infinite reality tear) -> card.
--   Multiplier / Auto Roll results: a quick card. All timings and looks: Data.RollPresentation.
-- The build functions below are module-level (scene + AddAnim in, no Start state) so they can be
-- exercised in Edit: PlayTierFx, Particles, Banner, Flash, InfiniteTear, PlanBuildup, BuildupScene.
local RevealController = {}

local rng = Random.new()
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
	ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 220, 80)),
	ColorSequenceKeypoint.new(0.4, Color3.fromRGB(90, 255, 120)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(80, 220, 255)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(190, 110, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 80, 80)),
})

local function tween(obj, t, props, style, dir, delay)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
	tw:Play()
	return tw
end

local function frame(props, parent)
	if props.BorderSizePixel == nil then
		props.BorderSizePixel = 0
	end
	return UIKit.new("Frame", props, parent)
end

local function round(f)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
	return f
end

local function nseq(points)
	local kps = {}
	for _, p in ipairs(points) do
		table.insert(kps, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(kps)
end

local FADED_ENDS = nseq({ { 0, 1 }, { 0.42, 0.2 }, { 0.58, 0.2 }, { 1, 1 } })

local function gradientSeq(colors)
	if not colors or #colors == 0 then
		return ColorSequence.new(WHITE)
	elseif #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local kps = {}
	for i, c in ipairs(colors) do
		table.insert(kps, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c))
	end
	return ColorSequence.new(kps)
end

local function fontOf(name)
	local ok, f = pcall(function()
		return Enum.Font[name]
	end)
	return ok and f or UIKit.Font
end

local function tierStyle(tierId)
	return RP.Tiers[tostring(tierId)] or RP.Tiers.Common
end

local function tierOrder(tierId)
	local t = Rarities.ById[tostring(tierId)]
	return t and t.Order or 1
end

local function tierByOrder(o)
	return Rarities.List[math.clamp(o, 1, #Rarities.List)]
end

local function noop() end

---------------------------------------------------------------- roll skins (Luxury pass 5)
-- Cosmetic reveal skins from Data.RollSkins, equipped via the LocalPlayer attribute "RollSkin".
-- They only add a layer (aura + motes around the build-up orb, extra burst particles); the tier colors
-- of the banner, card, rays and orb never change.
local RollSkins = require(ReplicatedStorage.Shared.Data.RollSkins)

-- The equipped skin, or nil for the default look.
function RevealController.SkinOf()
	local p = Players.LocalPlayer
	local skin = p and RollSkins.ById[tostring(p:GetAttribute("RollSkin") or "")]
	if skin and skin.Colors and #skin.Colors > 0 then
		return skin
	end
	return nil
end

-- Aura around the build-up orb: a turning ring in the skin colors and orbiting, pulsing motes.
function RevealController.SkinAura(holder, center, orbSize, s, addAnim, skin)
	local cs = skin.Colors
	local kps = {}
	for i, c in ipairs(cs) do
		table.insert(kps, ColorSequenceKeypoint.new((i - 1) / #cs, c))
	end
	table.insert(kps, ColorSequenceKeypoint.new(1, cs[1]))
	local ring = round(frame({
		Name = "SkinRing", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(orbSize * 1.45, orbSize * 1.45),
		BackgroundTransparency = 1, ZIndex = 1,
	}, holder))
	local st = UIKit.new("UIStroke", { Thickness = 5 * s, Color = WHITE, Transparency = 0.15 }, ring)
	local grad = UIKit.new("UIGradient", { Color = ColorSequence.new(kps) }, st)
	local motes = {}
	local n = math.clamp(math.floor(skin.Motes or 8), 0, 24)
	for i = 1, n do
		local m = round(frame({
			Name = "Mote", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12 * s, 12 * s),
			BackgroundColor3 = cs[(i - 1) % #cs + 1], BackgroundTransparency = 0.1, ZIndex = 1,
		}, holder))
		motes[i] = m
	end
	local radius = orbSize * 0.88
	addAnim(function(t)
		if not ring.Parent then return end
		grad.Rotation = (t * 120) % 360
		for i, m in ipairs(motes) do
			local a = t * 1.6 + (i - 1) / n * math.pi * 2
			local r = radius * (1 + 0.08 * math.sin(t * 3 + i))
			m.Position = center + UDim2.fromOffset(math.cos(a) * r, math.sin(a) * r)
			local sz = (9 + 5 * (0.5 + 0.5 * math.sin(t * 6 + i * 1.7))) * s
			m.Size = UDim2.fromOffset(sz, sz)
		end
	end)
end

-- Burst: the skin's particle style in its colors, on top of the tier particles.
function RevealController.SkinBurst(scene, center, s, addAnim, boost, skin)
	local cs = skin.Colors
	local count = (skin.Count or 10) * (boost or 1)
	for i = 1, math.min(2, #cs) do
		RevealController.Particles(skin.Particle or "Sparkles", scene, center, cs[i], {
			Count = math.max(1, count / 2), Scale = s, ZIndex = 4, AddAnim = addAnim,
		})
	end
end

---------------------------------------------------------------- tier fx (Quality pass 6)
-- Rarity-colored effects behind a reveal card: glow rings, radial burst rays and sparkles,
-- stronger for rarer tiers (strength = (tier Order - 1) / 9) and for bigger reveal modes.
--   tierId: Data.Rarities Id; scene: GuiObject to draw into (cleared with the reveal);
--   center: UDim2; opts = { Scale = number, Mode = "pop" | "glow" | "cutscene", AddAnim = fn(t) -> () }
function RevealController.PlayTierFx(tierId, scene, center, opts)
	opts = opts or {}
	local tier = Rarities.ById[tierId]
	if not tier or not scene then
		return
	end
	local cfg = Fx.Reveal
	local mode = opts.Mode or "pop"
	local s = opts.Scale or 1
	local k = math.clamp((tier.Order - 1) / 9, 0, 1)
	local boost = mode == "cutscene" and 1.5 or (mode == "glow" and 1.15 or 0.7)
	local color = tier.Color
	local rainbow = tier.Rainbow == true
	local addAnim = opts.AddAnim or noop
	local z = opts.ZIndex or 0
	local colored = {}

	local function circle(size, transp)
		local f = round(frame({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = color, BackgroundTransparency = transp, ZIndex = z,
		}, scene))
		table.insert(colored, f)
		return f
	end

	if tier.Order >= cfg.GlowFromOrder or mode ~= "pop" then
		local rings = mode == "pop" and 1 or cfg.GlowRings
		for i = 1, rings do
			local size = (220 + 120 * i) * (0.6 + k * 0.6) * boost * s
			local f = circle(size, 0.82 + i * 0.04)
			local sc = Instance.new("UIScale")
			sc.Scale = 0.3
			sc.Parent = f
			tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
			local phase = i * 0.7
			addAnim(function(t)
				if sc.Parent and t then
					local m = 1 + 0.06 * math.sin(t * 4 + phase)
					f.Size = UDim2.fromOffset(size * m, size * m)
				end
			end)
		end
	end

	if tier.Order >= cfg.RaysFromOrder and mode ~= "pop" then
		local count = math.floor(cfg.RaysMin + (cfg.RaysMax - cfg.RaysMin) * k + 0.5)
		local len = (420 + 700 * k) * boost * s
		local holder = frame({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(len, len),
			BackgroundTransparency = 1, ZIndex = z,
		}, scene)
		local hs = Instance.new("UIScale")
		hs.Scale = 0.1
		hs.Parent = holder
		for i = 0, count - 1 do
			local r = frame({
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(0, (i % 2 == 0 and 16 or 8) * (0.8 + k), 1, 0), Rotation = i * 180 / count,
				BackgroundColor3 = color, BackgroundTransparency = 0.35, ZIndex = z,
			}, holder)
			UIKit.new("UIGradient", { Rotation = 90, Transparency = FADED_ENDS }, r)
			table.insert(colored, r)
		end
		tween(hs, 0.45, { Scale = 1 })
		local speed = 25 + 50 * k
		local t0 = os.clock()
		addAnim(function(t)
			if t then
				holder.Rotation = (t - t0) * speed
			end
		end)
	end

	local nSpark = math.floor((cfg.SparklesMin + (cfg.SparklesMax - cfg.SparklesMin) * k) * boost + 0.5)
	for _ = 1, nSpark do
		local size = (6 + math.random() * 10) * s * (0.8 + k * 0.6)
		local d = frame({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(size, size), Rotation = 45,
			BackgroundColor3 = math.random() < 0.35 and WHITE or color:Lerp(WHITE, 0.3), ZIndex = z,
		}, scene)
		local ang = math.random() * math.pi * 2
		local dist = (140 + math.random() * 260) * (0.7 + k * 0.6) * boost * s
		local dur = 0.6 + math.random() * 0.7
		tween(d, dur, { Position = center + UDim2.fromOffset(math.cos(ang) * dist, math.sin(ang) * dist), Rotation = 45 + math.random(-180, 180) }, Enum.EasingStyle.Quart)
		tween(d, dur * 0.5, { BackgroundTransparency = 1, Size = UDim2.fromOffset(size * 0.3, size * 0.3) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, dur * 0.5)
	end

	if rainbow then
		addAnim(function(t)
			if t then
				for i, f in ipairs(colored) do
					f.BackgroundColor3 = Color3.fromHSV((t * 0.6 + i * 0.07) % 1, 0.65, 1)
				end
			end
		end)
	end
end

---------------------------------------------------------------- tier particles
-- UI particle styles (Data.RollPresentation.Tiers[tier].Particle). ctx = { scene, center, color, s, n, z,
-- rainbow, pick() -> Color3, addAnim }.
local PARTICLES = {}

local function later(scene, delay, fn)
	task.delay(delay, function()
		if scene.Parent then
			fn()
		end
	end)
end

local function destroyLater(obj, t)
	task.delay(t, function()
		if obj.Parent then
			obj:Destroy()
		end
	end)
end

-- a 4-point (bars = 2) or 8-point (bars = 4) star made of rounded bars + a white core
local function starShape(ctx, size, color, bars)
	local h = frame({
		AnchorPoint = Vector2.new(0.5, 0.5), Position = ctx.center, Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1, ZIndex = ctx.z, Rotation = rng:NextInteger(0, 90),
	}, ctx.scene)
	local parts = {}
	for i = 0, bars - 1 do
		local b = round(frame({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 0, i % 2 == 0 and 0.22 or 0.14, 0), Rotation = i * 180 / bars,
			BackgroundColor3 = color, ZIndex = ctx.z,
		}, h))
		table.insert(parts, b)
	end
	table.insert(parts, round(frame({
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.3, 0.3),
		BackgroundColor3 = WHITE, ZIndex = ctx.z,
	}, h)))
	return h, parts
end

local function burstStar(ctx, bars, minSize, maxSize, minDist, maxDist, spin)
	for _ = 1, ctx.n do
		local size = rng:NextNumber(minSize, maxSize) * ctx.s
		local h, parts = starShape(ctx, size, ctx.pick(), bars)
		local ang = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(minDist, maxDist) * ctx.s
		local dur = rng:NextNumber(0.6, 1.2)
		tween(h, dur, {
			Position = ctx.center + UDim2.fromOffset(math.cos(ang) * dist, math.sin(ang) * dist),
			Rotation = h.Rotation + rng:NextNumber(-spin, spin),
		}, Enum.EasingStyle.Quart)
		for _, p in ipairs(parts) do
			tween(p, dur * 0.45, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, dur * 0.55)
		end
		destroyLater(h, dur + 0.1)
	end
end

function PARTICLES.Dots(ctx)
	for _ = 1, ctx.n do
		local size = rng:NextNumber(5, 12) * ctx.s
		local f = round(frame({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = ctx.center, Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = ctx.pick(), ZIndex = ctx.z,
		}, ctx.scene))
		local ang = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(90, 220) * ctx.s
		local dur = rng:NextNumber(0.5, 0.9)
		tween(f, dur, { Position = ctx.center + UDim2.fromOffset(math.cos(ang) * dist, math.sin(ang) * dist) }, Enum.EasingStyle.Quart)
		tween(f, dur * 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, dur * 0.5)
		destroyLater(f, dur + 0.1)
	end
end

function PARTICLES.Sparkles(ctx)
	burstStar(ctx, 2, 12, 24, 110, 280, 90)
end

function PARTICLES.Stars(ctx)
	burstStar(ctx, 4, 18, 34, 130, 320, 220)
end

function PARTICLES.Flames(ctx)
	for _ = 1, ctx.n do
		later(ctx.scene, rng:NextNumber(0, 0.7), function()
			local size = rng:NextNumber(14, 30) * ctx.s
			local start = ctx.center + UDim2.fromOffset(rng:NextNumber(-170, 170) * ctx.s, rng:NextNumber(40, 110) * ctx.s)
			local f = round(frame({
				AnchorPoint = Vector2.new(0.5, 0.5), Position = start, Size = UDim2.fromOffset(size, size),
				BackgroundColor3 = Color3.fromRGB(255, 244, 180), BackgroundTransparency = 0.1, ZIndex = ctx.z,
			}, ctx.scene))
			local dur = rng:NextNumber(0.7, 1.2)
			tween(f, dur * 0.35, { BackgroundColor3 = ctx.pick() }, Enum.EasingStyle.Linear)
			tween(f, dur * 0.55, { BackgroundColor3 = Color3.fromRGB(200, 40, 20) }, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, dur * 0.4)
			tween(f, dur, {
				Position = start + UDim2.fromOffset(rng:NextNumber(-30, 30) * ctx.s, -rng:NextNumber(140, 260) * ctx.s),
				Size = UDim2.fromOffset(size * 0.25, size * 0.25), BackgroundTransparency = 1,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			destroyLater(f, dur + 0.1)
		end)
	end
end

function PARTICLES.Glitter(ctx)
	local palette = { ctx.color, WHITE, Color3.fromRGB(255, 215, 90), Color3.fromRGB(255, 140, 200), ctx.color:Lerp(WHITE, 0.5) }
	for i = 1, ctx.n do
		later(ctx.scene, rng:NextNumber(0, 0.9), function()
			local size = rng:NextNumber(4, 8) * ctx.s
			local x = rng:NextNumber(0.15, 0.85)
			local f = frame({
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, 0, -0.02, 0), Size = UDim2.fromOffset(size, size),
				Rotation = rng:NextInteger(0, 90), ZIndex = ctx.z,
				BackgroundColor3 = ctx.rainbow and ctx.pick() or palette[rng:NextInteger(1, #palette)],
			}, ctx.scene)
			local dur = rng:NextNumber(1.4, 2.4)
			tween(f, dur, {
				Position = UDim2.new(x + rng:NextNumber(-0.08, 0.08), 0, rng:NextNumber(0.6, 1), 0),
				Rotation = f.Rotation + rng:NextInteger(-360, 360),
			}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			tween(f, 0.4, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, dur - 0.4)
			ctx.addAnim(function(t)
				if f.Parent then
					local m = math.sin(t * 18 + i) > 0.55 and 1.6 or 1
					f.Size = UDim2.fromOffset(size * m, size * m)
				end
			end)
			destroyLater(f, dur + 0.1)
		end)
	end
end

function PARTICLES.Snow(ctx)
	for _ = 1, ctx.n do
		later(ctx.scene, rng:NextNumber(0, 1.4), function()
			local size = rng:NextNumber(6, 14) * ctx.s
			local x = rng:NextNumber(0.05, 0.95)
			local f = round(frame({
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, 0, -0.03, 0), Size = UDim2.fromOffset(size, size),
				BackgroundColor3 = WHITE:Lerp(ctx.pick(), 0.35), BackgroundTransparency = rng:NextNumber(0, 0.35), ZIndex = ctx.z,
			}, ctx.scene))
			local dur = rng:NextNumber(2.4, 3.8)
			tween(f, dur, { Position = UDim2.new(x + rng:NextNumber(-0.12, 0.12), 0, 1.05, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			tween(f, 0.6, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, dur - 0.6)
			destroyLater(f, dur + 0.1)
		end)
	end
end

function PARTICLES.Comets(ctx)
	for _ = 1, ctx.n do
		later(ctx.scene, rng:NextNumber(0, 1.3), function()
			local len = rng:NextNumber(70, 150) * ctx.s
			local thick = rng:NextNumber(2, 4) * ctx.s
			local ang = math.rad(rng:NextNumber(22, 42))
			local fx, fy = rng:NextNumber(-0.15, 0.75), rng:NextNumber(-0.15, 0.35)
			local f = frame({
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(fx, 0, fy, 0), Size = UDim2.fromOffset(len, thick),
				Rotation = math.deg(ang), BackgroundColor3 = ctx.pick(), ZIndex = ctx.z,
			}, ctx.scene)
			UIKit.new("UIGradient", { Transparency = nseq({ { 0, 1 }, { 1, 0 } }) }, f)
			round(frame({
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(thick * 2.6, thick * 2.6),
				BackgroundColor3 = WHITE, ZIndex = ctx.z,
			}, f))
			local dist = rng:NextNumber(500, 900) * ctx.s
			local dur = rng:NextNumber(0.5, 0.9)
			tween(f, dur, { Position = UDim2.new(fx, math.cos(ang) * dist, fy, math.sin(ang) * dist) }, Enum.EasingStyle.Linear)
			destroyLater(f, dur + 0.05)
		end)
	end
end

function PARTICLES.CosmicDust(ctx)
	local palette = { ctx.color, Color3.fromRGB(190, 90, 255), Color3.fromRGB(255, 110, 210), Color3.fromRGB(90, 200, 255), WHITE }
	local dust = {}
	local now = os.clock()
	for _ = 1, ctx.n do
		local size = rng:NextNumber(2, 6) * ctx.s
		local f = round(frame({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = ctx.center, Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = ctx.rainbow and ctx.pick() or palette[rng:NextInteger(1, #palette)], ZIndex = ctx.z,
		}, ctx.scene))
		local life = rng:NextNumber(1.6, 2.6)
		tween(f, life * 0.4, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, life * 0.6)
		destroyLater(f, life + 0.1)
		table.insert(dust, {
			f = f, r0 = rng:NextNumber(20, 90) * ctx.s, a0 = rng:NextNumber(0, math.pi * 2),
			w = rng:NextNumber(1.2, 3) * (rng:NextNumber() < 0.5 and -1 or 1), grow = rng:NextNumber(60, 170) * ctx.s,
		})
	end
	ctx.addAnim(function(t)
		local dt = t - now
		for _, d in ipairs(dust) do
			if d.f.Parent then
				local r = d.r0 + d.grow * dt
				local a = d.a0 + d.w * dt
				d.f.Position = ctx.center + UDim2.fromOffset(math.cos(a) * r, math.sin(a) * r * 0.75)
			end
		end
	end)
end

function PARTICLES.Glitch(ctx)
	local colors = {
		Color3.fromRGB(255, 40, 70), Color3.fromRGB(40, 240, 255), Color3.fromRGB(120, 255, 90),
		WHITE, BLACK, Color3.fromRGB(255, 60, 255),
	}
	local bars = {}
	for _ = 1, ctx.n do
		table.insert(bars, frame({
			Size = UDim2.fromOffset(rng:NextNumber(20, 220) * ctx.s, rng:NextNumber(3, 22) * ctx.s),
			BackgroundColor3 = colors[rng:NextInteger(1, #colors)], BackgroundTransparency = rng:NextNumber(0, 0.4),
			ZIndex = ctx.z, Visible = false,
		}, ctx.scene))
	end
	local steps, gap = 18, 0.06
	for k = 0, steps - 1 do
		later(ctx.scene, k * gap + rng:NextNumber(0, 0.03), function()
			for _, f in ipairs(bars) do
				if f.Parent then
					local on = rng:NextNumber() < 0.45
					f.Visible = on
					if on then
						f.Position = UDim2.fromScale(rng:NextNumber(), rng:NextNumber())
						f.Size = UDim2.fromOffset(rng:NextNumber(20, 240) * ctx.s, rng:NextNumber(3, 22) * ctx.s)
					end
				end
			end
		end)
	end
	for _, f in ipairs(bars) do
		destroyLater(f, steps * gap + 0.12)
	end
end

-- Spawns a tier particle style. opts = { Count, Scale, ZIndex, AddAnim, Rainbow }
function RevealController.Particles(style, scene, center, color, opts)
	opts = opts or {}
	local fn = PARTICLES[style] or PARTICLES.Sparkles
	local rainbow = opts.Rainbow == true
	local ctx = {
		scene = scene, center = center, color = color, s = opts.Scale or 1,
		n = math.max(1, math.floor(opts.Count or 12)), z = opts.ZIndex or 0,
		rainbow = rainbow, addAnim = opts.AddAnim or noop,
	}
	ctx.pick = function()
		if rainbow then
			return Color3.fromHSV(rng:NextNumber(), 0.7, 1)
		end
		return color:Lerp(WHITE, rng:NextNumber(0, 0.35))
	end
	fn(ctx)
end

---------------------------------------------------------------- tier banner
-- Big tier-name banner: ribbon + gradient text + stroke; shine sweep, flowing gradient (Mythic+),
-- RGB split (Infinite). Slams in from 2.2x. opts = { Scale, AddAnim, ZIndex }
function RevealController.Banner(scene, tierId, pos, opts)
	opts = opts or {}
	tierId = tostring(tierId)
	local st = tierStyle(tierId)
	local tier = Rarities.ById[tierId]
	local color = tier and tier.Color or WHITE
	local s = opts.Scale or 1
	local addAnim = opts.AddAnim or noop
	local z = opts.ZIndex or 3
	local size = st.BannerSize or 36
	local holder = frame({
		Name = "TierBanner", AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(560, size * 1.35),
		BackgroundTransparency = 1, ZIndex = z,
	}, scene)
	local sc = UIKit.new("UIScale", { Scale = s * 2.2 }, holder)

	local ribbon = frame({
		Name = "Ribbon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.86, 0, 0.8, 0),
		BackgroundColor3 = color, BackgroundTransparency = 0.2, ZIndex = z,
	}, holder)
	UIKit.corner(ribbon, 12)
	local ribbonStroke = UIKit.new("UIStroke", { Thickness = st.Stroke or 2, Color = color:Lerp(WHITE, 0.5), Transparency = 0.1 }, ribbon)
	local ribbonGrad = UIKit.new("UIGradient", {
		Color = ColorSequence.new(color:Lerp(BLACK, 0.6), color:Lerp(BLACK, 0.15)),
		Transparency = nseq({ { 0, 0.7 }, { 0.5, 0 }, { 1, 0.7 } }),
	}, ribbon)

	local text = string.upper(tierId)
	local font = fontOf(st.Font or "FredokaOne")
	local function mkText(c, zz, ox, oy)
		local l = UIKit.new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, ox or 0, 0.5, oy or 0), Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1, Text = text, Font = font, TextScaled = true, TextColor3 = c, ZIndex = zz,
		}, holder)
		UIKit.new("UITextSizeConstraint", { MaxTextSize = size, MinTextSize = 8 }, l)
		return l
	end

	local splits = {}
	local off = RP.Infinite.RGBOffset or 4
	if st.Tear then
		splits[1] = mkText(Color3.fromRGB(255, 40, 60), z + 1, -off, 0)
		splits[2] = mkText(Color3.fromRGB(40, 230, 255), z + 1, off, 0)
		for _, l in ipairs(splits) do
			l.TextTransparency = 0.3
		end
	end
	local main = mkText(WHITE, z + 2)
	UIKit.new("UIStroke", { Thickness = st.Stroke or 2, Color = UIKit.Stroke }, main)
	local grad = UIKit.new("UIGradient", { Color = st.Rainbow and RAINBOW or gradientSeq(st.Gradient or { color }) }, main)

	if st.Animated or st.Rainbow then
		addAnim(function(t)
			if grad.Parent then
				grad.Offset = Vector2.new(math.sin(t * 1.6) * 0.35, 0)
				grad.Rotation = math.sin(t * 0.9) * 15
				ribbonGrad.Offset = Vector2.new(math.sin(t * 2.1) * 0.2, 0)
			end
		end)
	end
	if st.Rainbow then
		addAnim(function(t)
			if ribbon.Parent then
				ribbon.BackgroundColor3 = UIKit.hue(t, 0.7)
				ribbonStroke.Color = UIKit.hue(t + 0.4, 0.7)
			end
		end)
	end
	if #splits > 0 then
		addAnim(function(t)
			local j = (math.floor(t * 20) % 3 == 0) and 1 or 0.3
			for i, l in ipairs(splits) do
				if l.Parent then
					local dir = i == 1 and -1 or 1
					l.Position = UDim2.new(0.5, dir * (off + rng:NextNumber(0, 5) * j), 0.5, rng:NextNumber(-2, 2) * j)
				end
			end
		end)
	end
	if st.Shine then
		local shine = mkText(WHITE, z + 3)
		local sg = UIKit.new("UIGradient", {
			Rotation = 20, Offset = Vector2.new(-1, 0),
			Transparency = nseq({ { 0, 1 }, { 0.42, 1 }, { 0.5, 0.1 }, { 0.58, 1 }, { 1, 1 } }),
		}, shine)
		TweenService:Create(sg, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 0.7), { Offset = Vector2.new(1, 0) }):Play()
	end
	tween(sc, 0.3, { Scale = s }, Enum.EasingStyle.Back)
	return holder
end

---------------------------------------------------------------- flashes / Infinite tear
-- Full-screen flash: starts at transparency `from`, fades to 1 over `fade` (after `delay`), then removed.
function RevealController.Flash(scene, color, from, fade, z, delay)
	local f = frame({
		Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BackgroundTransparency = from or 0, ZIndex = z or 9,
	}, scene)
	tween(f, fade or 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, delay or 0)
	destroyLater(f, (delay or 0) + (fade or 0.35) + 0.05)
	return f
end

-- Infinite: rainbow void behind the card, crack lines tearing across the screen, black/white
-- "inverted" flashes, glitch jolts of the whole reveal. opts = { Scale, AddAnim, ZIndex, Hold, NoShake }
function RevealController.InfiniteTear(scene, center, opts)
	opts = opts or {}
	local I = RP.Infinite
	local s = opts.Scale or 1
	local addAnim = opts.AddAnim or noop
	local zBack = opts.ZIndex or 0
	local zFront = zBack + 9
	local hold = opts.Hold or 2

	local vs = (I.VoidSize or 760) * s
	local void = round(frame({
		Name = "Void", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(vs, vs),
		BackgroundColor3 = WHITE, ZIndex = zBack,
	}, scene))
	local vg = UIKit.new("UIGradient", { Color = RAINBOW }, void)
	local core = round(frame({
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8),
		BackgroundColor3 = Color3.fromRGB(8, 0, 20), BackgroundTransparency = 0.05, ZIndex = zBack,
	}, void))
	UIKit.new("UIStroke", { Thickness = 10 * s, Color = BLACK, Transparency = 0.3 }, core)
	local vsc = UIKit.new("UIScale", { Scale = 0.05 }, void)
	tween(vsc, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	addAnim(function(t)
		if vg.Parent then
			vg.Rotation = (t * 120) % 360
			local m = 0.8 + 0.03 * math.sin(t * 7)
			core.Size = UDim2.fromScale(m, m)
		end
	end)

	local abs = scene.AbsoluteSize
	if abs.X < 10 then
		abs = Vector2.new(1280, 720)
	end
	local reach = abs.Magnitude * 0.6
	local cracks = frame({
		Name = "Cracks", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1, ZIndex = zFront,
	}, scene)
	local lines = I.TearLines or 9
	local segs = I.TearSegments or 5
	for i = 1, lines do
		later(scene, (i - 1) * (I.TearStagger or 0.05), function()
			if not cracks.Parent then
				return
			end
			local ang = (i / lines) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
			local p = Vector2.new(math.cos(ang), math.sin(ang)) * rng:NextNumber(30, 70) * s
			local segLen = reach / segs
			for k = 1, segs do
				ang += rng:NextNumber(-0.45, 0.45)
				local q = p + Vector2.new(math.cos(ang), math.sin(ang)) * segLen * rng:NextNumber(0.7, 1.2)
				local mid = (p + q) / 2
				local len = (q - p).Magnitude
				local w = math.max(1, (I.TearWidth or 3) * s * 1.6 * (1 - (k - 1) / (segs + 1)))
				local seg = frame({
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(mid.X, mid.Y), Size = UDim2.fromOffset(0, w),
					Rotation = math.deg(math.atan2(q.Y - p.Y, q.X - p.X)), BackgroundColor3 = WHITE, ZIndex = zFront,
				}, cracks)
				UIKit.new("UIStroke", { Thickness = math.max(1, w * 0.6), Color = Color3.fromHSV(rng:NextNumber(), 0.8, 1), Transparency = 0.2 }, seg)
				tween(seg, 0.06, { Size = UDim2.fromOffset(len + 2, w) }, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, (k - 1) * 0.04)
				p = q
			end
		end)
	end
	later(scene, hold * 0.7, function()
		for _, d in ipairs(cracks:GetDescendants()) do
			if d:IsA("Frame") then
				tween(d, 0.4, { BackgroundTransparency = 1 })
			elseif d:IsA("UIStroke") then
				tween(d, 0.4, { Transparency = 1 })
			end
		end
	end)

	local flash = frame({
		Name = "Invert", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 1, ZIndex = zFront + 1,
	}, scene)
	local n = (I.InvertFlashes or 3) * 2
	local gap = I.InvertGap or 0.06
	for k = 0, n - 1 do
		later(scene, k * gap, function()
			if flash.Parent then
				local dark = k % 2 == 0
				flash.BackgroundColor3 = dark and BLACK or WHITE
				flash.BackgroundTransparency = dark and 0.05 or 0.1
			end
		end)
	end
	later(scene, n * gap, function()
		if flash.Parent then
			tween(flash, 0.25, { BackgroundTransparency = 1 })
		end
	end)

	local jolts = I.GlitchShakes or 8
	for k = 1, jolts do
		later(scene, k * (I.GlitchGap or 0.07), function()
			local o = (I.GlitchOffset or 14) * s
			scene.Position = k == jolts and UDim2.new() or UDim2.fromOffset(rng:NextNumber(-o, o), rng:NextNumber(-o * 0.5, o * 0.5))
		end)
	end
	if not opts.NoShake then
		CameraShake.Shake(I.CameraShake or 1.8, 0.8)
	end
end

---------------------------------------------------------------- build-up
-- Plans a reveal's build-up from how rare the pull was for the player (odds = N / Luck).
--   mode: "pop" | "glow" | "cutscene"; order: tier Order (1..10)
--   ctx = { RevealSeconds, BaseSeconds, Auto, Random }
-- Returns { Seconds, HasBuild, K (0..1 strength), Dim, Riser, BeatSpeed, Beats = { t }, Steps = { { At, Order, Tease } },
--   TeaseSteps }. Seconds = 0 means burst at once.
function RevealController.PlanBuildup(odds, mode, order, ctx)
	ctx = ctx or {}
	local B, T = RP.Buildup, RP.Tease
	local r = ctx.Random or rng
	local rs = ctx.RevealSeconds or 1.2
	local base = ctx.BaseSeconds or 1.2
	local auto = ctx.Auto == true
	local plan = { Seconds = 0, HasBuild = false, K = 0, Dim = 0, Riser = false, BeatSpeed = 1, Beats = {}, Steps = {}, TeaseSteps = 0 }
	local from = B.From or 1e3
	local speed = math.clamp(rs / math.max(base, 0.05), B.SpeedFloor or 0.45, 1)

	if mode ~= "pop" and odds >= from then
		local lo, hi = math.log10(from), math.log10(math.max(B.MaxAt or 1e9, from * 10))
		local k = math.clamp((math.log10(odds) - lo) / (hi - lo), 0, 1)
		plan.HasBuild = true
		plan.K = k
		plan.Seconds = (B.MinSeconds + (B.MaxSeconds - B.MinSeconds) * k) * speed
		plan.Dim = B.DimMin + (B.DimMax - B.DimMin) * k
		plan.Riser = odds >= (B.RiserFrom or 1e5)
		plan.BeatSpeed = B.BeatSpeedMin + (B.BeatSpeedMax - B.BeatSpeedMin) * k
	end

	-- near-miss tease (visual only)
	local maxOrder = #Rarities.List
	local canTease = order < maxOrder
	if mode == "pop" then
		canTease = canTease and not auto and rs >= (T.PopMinRevealSeconds or 0.8)
	end
	if canTease and r:NextNumber() < ((T.Chance or {})[mode] or 0) then
		plan.TeaseSteps = math.min(r:NextInteger(T.MinSteps or 1, T.MaxSteps or 3), maxOrder - order)
	end
	local flick, back = T.FlickerSeconds or 0.12, T.BackSeconds or 0.08
	local per = flick + back

	if auto then
		if plan.HasBuild then
			plan.Seconds = math.min(plan.Seconds, rs * (B.AutoMaxFraction or 0.45), B.AutoMaxSeconds or 0.6)
		end
		plan.TeaseSteps = math.min(plan.TeaseSteps, math.floor(plan.Seconds * 0.6 / per))
	else
		local teaseTime = plan.TeaseSteps * per
		if plan.HasBuild then
			plan.Seconds = math.max(plan.Seconds, teaseTime + 0.35)
		elseif teaseTime > 0 then
			plan.Seconds = teaseTime + 0.1
		end
	end
	local teaseTime = plan.TeaseSteps * per

	-- tier ladder: the centre label climbs to the real tier, then flickers through rarer ones
	local startOrder = plan.HasBuild and math.max(1, order - (B.LadderSteps or 3)) or order
	local climbEnd = math.max(plan.Seconds - teaseTime - 0.05, 0)
	table.insert(plan.Steps, { At = 0, Order = startOrder })
	local n = order - startOrder
	for i = 1, n do
		table.insert(plan.Steps, { At = climbEnd * i / n, Order = startOrder + i })
	end
	local t = climbEnd
	for i = 1, plan.TeaseSteps do
		table.insert(plan.Steps, { At = t, Order = order + i, Tease = true })
		t += flick
		table.insert(plan.Steps, { At = t, Order = order })
		t += back
	end

	-- heartbeats, accelerating toward the burst
	if plan.HasBuild then
		local nb = math.floor(B.MinBeats + (B.MaxBeats - B.MinBeats) * plan.K + 0.5)
		local t0 = plan.Seconds * (B.FirstBeatAt or 0.1)
		local span = plan.Seconds - (B.LastBeatBefore or 0.12) - t0
		while nb > 1 and span / (nb - 1) < 0.14 do
			nb -= 1
		end
		local a = B.BeatAccel or 0.72
		if nb <= 1 or span <= 0 then
			table.insert(plan.Beats, math.max(0, t0))
		else
			local sum = math.abs(1 - a) < 1e-3 and (nb - 1) or (1 - a ^ (nb - 1)) / (1 - a)
			local g = span / sum
			local tt = t0
			for i = 1, nb do
				table.insert(plan.Beats, tt)
				tt += g * a ^ (i - 1)
			end
		end
	end
	return plan
end

-- Draws a planned build-up into `scene`: dim overlay, rotating rays, a pulsing "?" orb whose color and
-- label follow plan.Steps (tier ladder + near-miss flickers), heartbeats (sound, orb punch, dim pulse,
-- shake), music duck + riser, roll-bar glow (RollUI attributes).
-- opts = { Scale, AddAnim, Alive() -> bool, RollGui, NoSound, NoShake }. Returns { Finish(), Dim }.
function RevealController.BuildupScene(scene, plan, tierId, center, opts)
	opts = opts or {}
	local B = RP.Buildup
	local s = opts.Scale or 1
	local addAnim = opts.AddAnim or noop
	local alive = opts.Alive or function()
		return scene.Parent ~= nil
	end
	local rollGui = opts.RollGui
	local sound = not opts.NoSound
	local k = plan.K or 0
	local handle = {}

	local dim
	if (plan.Dim or 0) > 0 then
		dim = frame({ Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 1, ZIndex = 0 }, scene)
		tween(dim, B.DimFadeIn or 0.25, { BackgroundTransparency = 1 - plan.Dim })
	end
	local holder = frame({ Name = "Buildup", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, scene)

	local startOrder = plan.Steps[1] and plan.Steps[1].Order or tierOrder(tierId)
	local c0 = tierByOrder(startOrder).Color

	local raysHolder = frame({
		Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(520 * s, 520 * s),
		BackgroundTransparency = 1, ZIndex = 1,
	}, holder)
	local rays = {}
	for i = 0, 7 do
		local r = frame({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, (i % 2 == 0 and 18 or 9) * s, 1, 0), Rotation = i * 22.5,
			BackgroundColor3 = c0, BackgroundTransparency = 0.55, ZIndex = 1,
		}, raysHolder)
		UIKit.new("UIGradient", { Rotation = 90, Transparency = FADED_ENDS }, r)
		table.insert(rays, r)
	end
	local raysScale = UIKit.new("UIScale", { Scale = 0.3 }, raysHolder)
	tween(raysScale, math.max(plan.Seconds, 0.1), { Scale = 1 + 0.4 * k }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
	addAnim(function(t)
		if raysHolder.Parent then
			raysHolder.Rotation = (t * (60 + 120 * k)) % 360
		end
	end)

	local orbSize = (B.OrbSize or 150) * s
	local orb = round(frame({
		Name = "Orb", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.fromOffset(orbSize, orbSize),
		BackgroundColor3 = c0, BackgroundTransparency = 0.15, ZIndex = 2,
	}, holder))
	local orbStroke = UIKit.new("UIStroke", { Thickness = 5 * s, Color = WHITE, Transparency = 0.2 }, orb)
	UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(150, 150, 170)) }, orb)
	local orbScale = UIKit.new("UIScale", { Scale = 0 }, orb)
	tween(orbScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	local skin = RevealController.SkinOf()
	if skin then
		local okSkin, errSkin = pcall(RevealController.SkinAura, holder, center, orbSize, s, addAnim, skin)
		if not okSkin then warn("[RevealController] skin aura: " .. tostring(errSkin)) end
	end
	local q = UIKit.label(orb, {
		Name = "Q", Text = "?", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.8), Max = math.floor(90 * s), ZIndex = 3,
	})
	local nameLabel = UIKit.label(holder, {
		Name = "TierName", Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = center + UDim2.fromOffset(0, orbSize * 0.5 + 14 * s),
		Size = UDim2.fromOffset(420 * s, 44 * s), Max = math.floor(36 * s), TextColor3 = c0, ZIndex = 3,
	})
	local rainbowNow = false
	addAnim(function(t)
		if orb.Parent then
			q.Rotation = math.sin(t * 6) * 8 * (0.3 + k)
			if rainbowNow then
				local c = UIKit.hue(t, 0.9)
				orb.BackgroundColor3 = c
				nameLabel.TextColor3 = c
			end
		end
	end)

	local function punch(amount)
		orbScale.Scale = 1 + amount
		tween(orbScale, 0.22, { Scale = 1 })
	end

	local function show(order, tease)
		local tier = tierByOrder(order)
		local c = tier.Color
		rainbowNow = tier.Rainbow == true
		orb.BackgroundColor3 = c
		nameLabel.TextColor3 = c
		for _, r in ipairs(rays) do
			r.BackgroundColor3 = c
		end
		nameLabel.Text = string.upper(tier.Id) .. (tease and "?!" or "...")
		orbStroke.Color = tease and WHITE or c:Lerp(WHITE, 0.5)
		if rollGui then
			rollGui:SetAttribute("BuildupColor", c)
			rollGui:SetAttribute("BuildupRainbow", tier.Rainbow == true)
		end
	end
	show(startOrder, false)

	for i, step in ipairs(plan.Steps) do
		if i > 1 then
			task.delay(step.At, function()
				if not alive() or not holder.Parent then
					return
				end
				show(step.Order, step.Tease)
				punch(step.Tease and 0.18 or 0.1)
				if step.Tease and sound then
					AudioController.Play("TeaseTick", { Speed = 1.2 + 0.08 * i })
				end
			end)
		end
	end

	for _, beat in ipairs(plan.Beats) do
		task.delay(beat, function()
			if not alive() or not holder.Parent then
				return
			end
			punch(0.22)
			if sound then
				AudioController.PlayHeartbeat(plan.BeatSpeed or 1, 0.8 + 0.4 * k)
			end
			if dim then
				dim.BackgroundTransparency = math.max(0, 1 - plan.Dim - (B.BeatDimPulse or 0.12))
				tween(dim, 0.3, { BackgroundTransparency = 1 - plan.Dim })
			end
			if rollGui then
				rollGui:SetAttribute("BuildupBeat", os.clock())
			end
			local mag = (B.ShakePerBeat or 0) * k
			if not opts.NoShake and mag > 0.02 then
				CameraShake.Shake(mag, 0.18)
			end
		end)
	end

	if plan.HasBuild then
		if sound then
			AudioController.Duck(B.DuckAmount or 0.85, plan.Seconds + 0.4)
			if plan.Riser then
				AudioController.PlayBuildUp(plan.Seconds)
			end
		end
		if rollGui then
			local now = os.clock()
			rollGui:SetAttribute("BuildupStart", now)
			rollGui:SetAttribute("BuildupUntil", now + plan.Seconds)
		end
	end

	function handle.Finish()
		if holder.Parent then
			holder:Destroy()
		end
		if dim and dim.Parent then
			tween(dim, 0.45, { BackgroundTransparency = 1 })
		end
	end
	handle.Dim = dim
	return handle
end

---------------------------------------------------------------- runtime
function RevealController:Start()
	local player = Players.LocalPlayer
	local rollResult = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RollResult")
	local gui = UIKit.gui("RevealUI")
	gui.IgnoreGuiInset = true -- dim / flashes cover the whole screen
	local cfg = GameConfig.Reveal or {}
	local glowAt = cfg.GlowAt or 1e3
	local cutsceneAt = cfg.CutsceneAt or 1e6
	local RANK = { pop = 1, glow = 2, cutscene = 3 }

	-- tier sounds land on the burst (RevealController calls AudioController.PlayReveal itself)
	AudioController.SetRevealDriven(true)

	local function rollGui()
		local pg = player:FindFirstChild("PlayerGui")
		return pg and pg:FindFirstChild("RollUI")
	end

	-- Feed of skipped pulls (right side).
	local feed = UIKit.new("Frame", {
		Name = "Feed", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0.42, 0),
		Size = UDim2.new(0, 250, 0.3, 0), BackgroundTransparency = 1,
	}, gui)
	UIKit.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4),
		HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom,
	}, feed)
	local feedCount = 0

	local function feedToast(text, color)
		feedCount += 1
		local order = feedCount
		local t = UIKit.new("Frame", {
			Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = UIKit.Panel, LayoutOrder = order,
		}, feed)
		UIKit.corner(t, 10)
		local st = UIKit.stroke(t, 2, color)
		local l = UIKit.label(t, {
			Text = text, TextColor3 = color, Size = UDim2.new(1, -10, 1, -6), Position = UDim2.new(0, 5, 0, 3), Max = 16,
		})
		for _, c in ipairs(feed:GetChildren()) do
			if c:IsA("Frame") and c.LayoutOrder < order - 4 then
				c:Destroy()
			end
		end
		task.delay(2.2, function()
			if not t.Parent then return end
			local info = TweenInfo.new(0.4)
			TweenService:Create(t, info, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(st, info, { Transparency = 1 }):Play()
			TweenService:Create(l, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			task.wait(0.45)
			t:Destroy()
		end)
	end

	-- Animated-per-frame callbacks for the active reveal.
	local anims = {}
	local function addAnim(fn)
		table.insert(anims, fn)
	end
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, fn in ipairs(anims) do
			fn(t)
		end
	end)

	local active = nil

	local function clear()
		if active then
			if active.building then
				AudioController.StopBuildUp()
			end
			active.scene:Destroy()
			table.clear(anims)
			pcall(function()
				RunService:UnbindFromRenderStep("RevealShake")
			end)
			active = nil
		end
		gui:SetAttribute("RevealUntil", 0)
		local rg = rollGui()
		if rg and (tonumber(rg:GetAttribute("BuildupUntil")) or 0) > os.clock() then
			rg:SetAttribute("BuildupUntil", os.clock())
		end
	end

	local function baseScale()
		local v = workspace.CurrentCamera.ViewportSize
		return math.clamp(math.min(v.X / 900, v.Y / 560), 0.55, 1.3)
	end

	local function shake(dur, mag)
		CameraShake.Shake(mag, dur)
	end

	local function tierFx(result, scene, center, scale, mode, z)
		local ok, err = pcall(RevealController.PlayTierFx, result.Rarity, scene, center, {
			Scale = scale, Mode = mode, ZIndex = z, AddAnim = addAnim,
		})
		if not ok then
			warn("[RevealController] tier fx: " .. tostring(err))
		end
	end

	local function ring(scene, center, color, rainbow, size)
		local disc = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.new(0, size - 30, 0, size - 30),
			BackgroundColor3 = color, BackgroundTransparency = 0.78, BorderSizePixel = 0,
		}, scene)
		UIKit.corner(disc, size)
		local r = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.new(0, size, 0, size),
			BackgroundTransparency = 1,
		}, scene)
		UIKit.corner(r, size)
		local st = UIKit.new("UIStroke", { Thickness = 9, Color = WHITE }, r)
		local grad = UIKit.new("UIGradient", {}, st)
		if rainbow then
			grad.Color = RAINBOW
		else
			grad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, color),
				ColorSequenceKeypoint.new(0.5, color:Lerp(WHITE, 0.7)),
				ColorSequenceKeypoint.new(1, color),
			})
		end
		addAnim(function(t)
			grad.Rotation = (t * 160) % 360
		end)
		return disc, r
	end

	local function makeCard(scene, result, center)
		local tierColor = UIKit.tierColor(result.Rarity)
		local rainbow = UIKit.isRainbow(result.Rarity)
		local style = tierStyle(result.Rarity)
		local card = UIKit.new("Frame", {
			Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.new(0, 320, 0, 200),
			BackgroundColor3 = UIKit.Panel, ZIndex = 1,
		}, scene)
		UIKit.corner(card, 16)
		local st = UIKit.stroke(card, style.CardStroke or 5, tierColor)
		local ui = UIKit.new("UIScale", { Scale = 0 }, card)
		-- Mythic+: flowing gradient border
		if style.Animated or style.Rainbow then
			st.Color = WHITE
			local sg = UIKit.new("UIGradient", { Color = style.Rainbow and RAINBOW or gradientSeq(style.Gradient or { tierColor }) }, st)
			addAnim(function(t)
				if sg.Parent then
					sg.Rotation = (t * 140) % 360
				end
			end)
		end

		UIKit.label(card, {
			Text = string.upper(tostring(result.Rarity or "")), TextColor3 = tierColor,
			Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 0, 24), Max = 20,
		})
		local splits = {}
		if style.Tear then
			for i, c in ipairs({ Color3.fromRGB(255, 40, 60), Color3.fromRGB(40, 230, 255) }) do
				local l = UIKit.label(card, {
					Text = tostring(result.Name or "?"), TextColor3 = c, TextTransparency = 0.35, NoStroke = true,
					Position = UDim2.new(0, 10 + (i == 1 and -3 or 3), 0, 32), Size = UDim2.new(1, -20, 0, 52), Max = 42,
				})
				splits[i] = l
			end
		end
		local nameLabel = UIKit.label(card, {
			Text = tostring(result.Name or "?"), TextColor3 = tierColor,
			Position = UDim2.new(0, 10, 0, 32), Size = UDim2.new(1, -20, 0, 52), Max = 42,
		})
		if #splits > 0 then
			addAnim(function(t)
				local j = (math.floor(t * 18) % 4 == 0) and 1 or 0.3
				for i, l in ipairs(splits) do
					if l.Parent then
						local dir = i == 1 and -1 or 1
						l.Position = UDim2.new(0, 10 + dir * (3 + rng:NextNumber(0, 4) * j), 0, 32 + rng:NextNumber(-2, 2) * j)
					end
				end
			end)
		end
		UIKit.label(card, {
			Text = tostring(result.Category or ""), Position = UDim2.new(0, 10, 0, 86), Size = UDim2.new(1, -20, 0, 22), Max = 18,
			TextColor3 = Color3.fromRGB(215, 205, 240),
		})

		local mutText, mutColor, mutData = UIKit.mutationInfo(result.Mutation)
		local traitText = UIKit.traitName(result.Trait)
		local mutLabel
		if mutText then
			mutLabel = UIKit.label(card, {
				Text = mutText, TextColor3 = mutColor, Position = UDim2.new(0, 10, 0, 112), Size = UDim2.new(0.5, -14, 0, 30), Max = 22,
			})
		end
		if traitText then
			UIKit.label(card, {
				Text = traitText, TextColor3 = UIKit.Yellow,
				Position = mutText and UDim2.new(0.5, 4, 0, 112) or UDim2.new(0, 10, 0, 112),
				Size = mutText and UDim2.new(0.5, -14, 0, 30) or UDim2.new(1, -20, 0, 30), Max = 22,
			})
		end
		UIKit.label(card, {
			Text = NumberFormat.Odds(result.EffectiveOdds or result.Chance or 1), TextColor3 = UIKit.Yellow,
			Position = UDim2.new(0, 10, 0, 150), Size = UDim2.new(1, -20, 0, 40), Max = 32,
		})

		if rainbow then
			addAnim(function(t)
				nameLabel.TextColor3 = UIKit.hue(t)
			end)
		end
		if mutLabel and mutData and mutData.Name == "Rainbow" then
			addAnim(function(t)
				mutLabel.TextColor3 = UIKit.hue(t, 0.9)
			end)
		end
		return card, ui
	end

	local function makeSimpleCard(scene, center, color, title, sub, rainbow)
		local card = UIKit.new("Frame", {
			Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.new(0, 300, 0, 130),
			BackgroundColor3 = UIKit.Panel,
		}, scene)
		UIKit.corner(card, 16)
		local st = UIKit.stroke(card, 5, color)
		local ui = UIKit.new("UIScale", { Scale = 0 }, card)
		local t1 = UIKit.label(card, {
			Text = title, TextColor3 = color, Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 0, 70), Max = 60,
		})
		UIKit.label(card, {
			Text = sub, TextColor3 = UIKit.White, Position = UDim2.new(0, 10, 0, 84), Size = UDim2.new(1, -20, 0, 36), Max = 28,
		})
		if rainbow then
			addAnim(function(t)
				local c = UIKit.hue(t, 0.8)
				t1.TextColor3 = c
				st.Color = c
			end)
		end
		return card, ui
	end

	local function rays(scene, center, color, hold)
		local holder = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = center, Size = UDim2.new(0, 900, 0, 900), BackgroundTransparency = 1,
		}, scene)
		local sc = UIKit.new("UIScale", { Scale = 0.2 }, holder)
		for i = 0, 6 do
			UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 14, 0, 900),
				Rotation = i * 180 / 7, BackgroundColor3 = color, BackgroundTransparency = 0.6, BorderSizePixel = 0,
			}, holder)
		end
		tween(sc, 0.5, { Scale = 1.6 * baseScale() })
		tween(holder, hold or 2.5, { Rotation = 80 }, Enum.EasingStyle.Linear)
	end

	local function popIn(ui, target, hold, token)
		tween(ui, 0.25, { Scale = target }, Enum.EasingStyle.Back)
		task.delay(math.max(0.25, hold - 0.2), function()
			if active and active.token == token then
				tween(ui, 0.2, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end)
	end

	local tokenCounter = 0

	-- duration: until the scene is removed; block: until the ROLL button works again; rank: reveal size
	local function begin(duration, block, rank)
		clear()
		tokenCounter += 1
		local scene = UIKit.new("Frame", { Name = "Scene", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 }, gui)
		active = { scene = scene, token = tokenCounter, rank = rank or 1, protectUntil = 0 }
		gui:SetAttribute("RevealUntil", os.clock() + (block or duration))
		local my = tokenCounter
		task.delay(duration, function()
			if active and active.token == my then
				clear()
			end
		end)
		return scene, my
	end

	-- a big reveal still on screen keeps smaller results in the feed for RP.Burst.Protect seconds
	local function isProtected(rank)
		return active ~= nil and os.clock() < (active.protectUntil or 0) and rank < (active.rank or 0)
	end

	local function revealSeconds()
		return math.clamp(tonumber(player:GetAttribute("RevealSeconds")) or cfg.BaseSeconds or 1.2, 0.3, 2.5)
	end

	local function burst(scene, token, result, mode, hold, s, center, plan)
		local tierId = tostring(result.Rarity or "Common")
		local order = tierOrder(tierId)
		local style = tierStyle(tierId)
		local tierColor = UIKit.tierColor(tierId)
		local rainbow = UIKit.isRainbow(tierId)
		local BC = RP.Burst
		local odds = result.EffectiveOdds or result.Chance or 1

		AudioController.PlayReveal(result)
		if plan.HasBuild then
			AudioController.PlayBurst(tierId, mode == "cutscene")
		end
		if plan.HasBuild or order >= 5 then
			RevealController.Flash(scene, WHITE, plan.HasBuild and 0 or 0.55, BC.FlashOut or 0.35, 9)
			RevealController.Flash(scene, tierColor, BC.TintFrom or 0.35, BC.TintOut or 0.7, 8, (BC.FlashOut or 0.35) * 0.5)
		end

		local cardScale
		if mode == "pop" then
			cardScale = 1
			tierFx(result, scene, center, s, "pop")
			local _, ui = makeCard(scene, result, center)
			popIn(ui, s, hold, token)
		elseif mode == "glow" then
			cardScale = 1.2
			tierFx(result, scene, center, s, "glow")
			local disc, r = ring(scene, center, tierColor, rainbow, 420)
			local _, ui = makeCard(scene, result, center)
			local rs = UIKit.new("UIScale", { Scale = 0 }, r)
			local ds = UIKit.new("UIScale", { Scale = 0 }, disc)
			for _, u in ipairs({ rs, ds }) do
				popIn(u, s * 1.1, hold, token)
			end
			popIn(ui, s * 1.2, hold, token)
		else
			cardScale = 1.6
			local overlay = UIKit.new("TextButton", {
				Name = "Overlay", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = BLACK, ZIndex = 0,
				BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0,
			}, scene)
			tween(overlay, 0.25, { BackgroundTransparency = 0.3 })
			rays(scene, center, tierColor, hold)
			tierFx(result, scene, center, s, "cutscene", 1)
			local disc, r = ring(scene, center, tierColor, rainbow, 460)
			local _, ui = makeCard(scene, result, center)
			local title = UIKit.label(scene, {
				Text = odds >= (cfg.GlobalAnnounceAt or 1e9) and "GODLY PULL!" or "INCREDIBLE PULL!",
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.9, 0, 0, 70), Max = 64,
				TextColor3 = UIKit.Yellow, TextTransparency = 1, TextStrokeTransparency = 1, ZIndex = 5,
			})
			local ts = UIKit.new("UIScale", {}, title)
			title.Position = center + UDim2.fromOffset(0, -(100 * cardScale + 90) * s)
			ts.Scale = s
			tween(title, 0.3, { TextTransparency = 0, TextStrokeTransparency = 0.2 })
			if rainbow then
				addAnim(function(t)
					title.TextColor3 = UIKit.hue(t, 0.9)
				end)
			end
			local rs = UIKit.new("UIScale", { Scale = 0 }, r)
			local ds = UIKit.new("UIScale", { Scale = 0 }, disc)
			for _, u in ipairs({ rs, ds }) do
				popIn(u, s * 1.5, hold, token)
			end
			popIn(ui, s * 1.6, hold, token)
			overlay.Activated:Connect(function()
				if active and active.token == token then
					clear()
				end
			end)
		end

		if style.Tear then
			RevealController.InfiniteTear(scene, center, { Scale = s, AddAnim = addAnim, Hold = hold })
		end

		local boost = mode == "cutscene" and 1.4 or (mode == "glow" and 1 or 0.55)
		RevealController.Particles(style.Particle, scene, center, tierColor, {
			Count = (style.Count or 12) * boost, Scale = s, ZIndex = style.Front and 4 or 0, AddAnim = addAnim, Rainbow = rainbow,
		})
		local skin = RevealController.SkinOf()
		if skin then
			local okSkin, errSkin = pcall(RevealController.SkinBurst, scene, center, s, addAnim, boost, skin)
			if not okSkin then warn("[RevealController] skin burst: " .. tostring(errSkin)) end
		end

		if mode ~= "pop" or order >= (BC.BannerFromOrder or 3) then
			RevealController.Banner(scene, tierId, center + UDim2.fromOffset(0, -(100 * cardScale + 30) * s), {
				Scale = s * (mode == "pop" and 0.8 or 1), AddAnim = addAnim, ZIndex = 5,
			})
		end

		local sh = (BC.Shake or {})[mode]
		if sh and sh > 0 then
			shake(BC.ShakeTime or 0.6, sh)
		end
	end

	local function showItem(result)
		local odds = result.EffectiveOdds or result.Chance or 1
		local skipBelow = tonumber(player:GetAttribute("SkipRevealBelow")) or 0
		local tierColor = UIKit.tierColor(result.Rarity)
		local mode = odds >= cutsceneAt and "cutscene" or (odds >= glowAt and "glow" or "pop")

		if odds < skipBelow or (result.Auto and mode == "pop") or isProtected(RANK[mode]) then
			feedToast(tostring(result.Name) .. "  (" .. NumberFormat.Odds(odds) .. ")", tierColor)
			AudioController.PlayReveal(result, { Skipped = true })
			return
		end

		local rs = revealSeconds()
		local plan = RevealController.PlanBuildup(odds, mode, tierOrder(result.Rarity), {
			RevealSeconds = rs, BaseSeconds = cfg.BaseSeconds or 1.2, Auto = result.Auto == true,
		})
		local BC = RP.Burst
		local hold = mode == "pop" and rs or ((BC.Hold or {})[mode] or 2)
		local block = mode == "pop" and (plan.Seconds + rs) or math.max(rs, plan.Seconds + rs * (BC.UnblockFraction or 0.6))
		local scene, token = begin(plan.Seconds + hold, block, RANK[mode])
		active.protectUntil = os.clock() + plan.Seconds + ((BC.Protect or {})[mode] or 0)
		local s = baseScale()
		local center = mode == "cutscene" and UDim2.new(0.5, 0, 0.5, 0) or UDim2.new(0.5, 0, 0.4, 0)

		if plan.Seconds > 0 then
			active.building = true
			local handle = RevealController.BuildupScene(scene, plan, result.Rarity, center, {
				Scale = s, AddAnim = addAnim, RollGui = rollGui(),
				Alive = function()
					return active ~= nil and active.token == token
				end,
			})
			task.delay(plan.Seconds, function()
				if not (active and active.token == token) then
					return
				end
				active.building = false
				handle.Finish()
				local ok, err = pcall(burst, scene, token, result, mode, hold, s, center, plan)
				if not ok then
					warn("[RevealController] burst: " .. tostring(err))
				end
			end)
		else
			burst(scene, token, result, mode, hold, s, center, plan)
		end
	end

	local function showMultiplier(result)
		local chainText = "Chain x" .. NumberFormat.Short(result.ChainAfter or result.Multiplier or 1)
		if isProtected(1) then
			feedToast("x" .. NumberFormat.Short(result.Multiplier or 1) .. " LUCK!  " .. chainText, UIKit.Yellow)
			return
		end
		local dur = math.clamp(revealSeconds(), 0.8, 1.6)
		local scene, token = begin(dur, nil, 1)
		local _, ui = makeSimpleCard(
			scene, UDim2.new(0.5, 0, 0.4, 0), UIKit.Yellow,
			"x" .. NumberFormat.Short(result.Multiplier or 1) .. " LUCK!", chainText, false
		)
		popIn(ui, baseScale() * 1.1, dur, token)
		-- the ChainStep sound (pitched up per step) is played by RollController's chain display
	end

	local function showAuto(result)
		if isProtected(1) then
			feedToast("AUTO ROLL!  " .. NumberFormat.Commas(result.Seconds or 0) .. "s", UIKit.Green)
			AudioController.Play("PowerUp")
			return
		end
		local dur = math.clamp(revealSeconds(), 0.9, 1.8)
		local scene, token = begin(dur, nil, 1)
		local _, ui = makeSimpleCard(
			scene, UDim2.new(0.5, 0, 0.4, 0), UIKit.White,
			"AUTO ROLL!", NumberFormat.Commas(result.Seconds or 0) .. "s", true
		)
		popIn(ui, baseScale() * 1.1, dur, token)
		AudioController.Play("PowerUp")
	end

	rollResult.OnClientEvent:Connect(function(result)
		if type(result) ~= "table" then
			return
		end
		local ok, err = pcall(function()
			if result.Kind == "Multiplier" then
				showMultiplier(result)
			elseif result.Kind == "AutoRoll" then
				showAuto(result)
			else
				showItem(result)
			end
		end)
		if not ok then
			warn("[RevealController] " .. tostring(err))
			clear()
		end
	end)
end

return RevealController
