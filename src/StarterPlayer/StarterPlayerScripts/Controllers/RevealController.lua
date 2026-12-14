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
local Mutations = require(ReplicatedStorage.Shared.Data.Mutations)
local RollMultipliers = require(ReplicatedStorage.Shared.Data.RollMultipliers)
local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local ItemModels = require(ReplicatedStorage.Shared.Util.ItemModels)
local RarityText = require(script.Parent.RarityText)
local GuiService = game:GetService("GuiService")

-- RevealController: the roll presentation (Luxury pass 1, Reference pass).
--   Every result shows in a compact slot at the top-centre (RevealUI.RollSlot): the item's live 3D model
--   (ItemModels.Build) in front of a faceted tier-colour gem, a tilted "1 in N" (effective odds = N / Luck)
--   above and the name (mutation prefix tinted) below. Snappy pop 0.7 -> 1.15 -> 1, hold, linger, fade;
--   the next result replaces it at once. Rarer tiers add rays, sparkles, rings, an edge tint, shake.
--   Rare pulls (1 in GameConfig.Reveal.CutsceneAt+ for the player) zoom the slot to the centre with the
--   build-up (dim, tier-ladder orb, heartbeats, riser, roll-bar glow, near-miss teases) -> burst (flash,
--   tier particles, tier banner, Infinite reality tear), then settle back.
--   Luck multipliers (D2) pop as a big four-lobed badge with a badge burst, then slide into a row left of
--   the slot (the chain display, rebuilt from the LuckChain attribute); an item uses them up (they fly into
--   it). FOCUS mode (RollUI attribute Focus, set by RollController): dim, slot ~2x in the centre, wings.
--   Attributes written: RevealUI / RollUI RevealUntil (ROLL button blocked until), RollUI Buildup*.
--   All timings and looks: Data.RollPresentation (Slot, Badges, Focus, Buildup, Burst, Tease, Tiers).
-- PUBLIC: SkinOf / SkinAura / SkinBurst, PlayTierFx, Particles, Banner, Flash, InfiniteTear, PlanBuildup,
--   BuildupScene, Hexagon, Gem, Clover, RichName.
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

-- Every reveal font maps to the design-system display face (the old per-tier font names in Data.RollPresentation are ignored).
local function fontOf(_name)
	return UIKit.Fonts.Display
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
	local font = fontOf(st.Font or "Display")
	local function mkText(c, zz, ox, oy)
		local l = UIKit.new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, ox or 0, 0.5, oy or 0), Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1, Text = text, FontFace = font, TextScaled = true, TextColor3 = c, ZIndex = zz,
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
	-- the tier's own ramp, halo, stars, embers and smoke on the banner word (Data.UI.RarityText)
	RarityText.Apply(main, tierId, { Full = true, NoGlitch = st.Tear })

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

---------------------------------------------------------------- shapes (Reference pass)
-- Pointy-top regular hexagon: the union of three bars (sqrt(3)R x R) rotated 0 / 60 / 120 is exact.
-- The holder is square (scale `size` of its parent); returns holder, { bars }.
function RevealController.Hexagon(parent, color, size, z, props)
	local h = frame({
		Name = "Hex", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(size or 1, size or 1), BackgroundTransparency = 1, ZIndex = z or 1,
	}, parent)
	UIKit.new("UIAspectRatioConstraint", { AspectRatio = 1 }, h)
	local bars = {}
	for i = 0, 2 do
		bars[i + 1] = frame({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.866, 0.5),
			Rotation = i * 60, BackgroundColor3 = color or WHITE, ZIndex = z or 1,
		}, h)
	end
	for k, v in pairs(props or {}) do
		h[k] = v
	end
	return h, bars
end

local function paint(bars, color)
	for _, b in ipairs(bars) do
		b.BackgroundColor3 = color
	end
end

-- Faceted, slightly transparent crystal: lighter rim, tier body, lighter table facet, facet lines.
-- Returns { Group = CanvasGroup, SetColor = fn(Color3) }.
function RevealController.Gem(parent, color)
	local S = RP.Slot
	local g = UIKit.new("CanvasGroup", {
		Name = "Gem", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, GroupTransparency = S.GemTransparency or 0.18, ZIndex = 2,
	}, parent)
	local _, rim = RevealController.Hexagon(g, WHITE, 1, 1)
	local _, body = RevealController.Hexagon(g, WHITE, S.GemBody or 0.86, 2)
	local _, tableBars = RevealController.Hexagon(g, WHITE, S.GemTable or 0.5, 3)
	local r = (S.GemBody or 0.86) * 0.5
	for i = 0, 5 do
		local th = math.rad(i * 60)
		frame({
			Name = "Facet", AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + math.sin(th) * r * 0.5, 0.5 - math.cos(th) * r * 0.5),
			Size = UDim2.new(0, 2, r, 0), Rotation = i * 60, BackgroundColor3 = WHITE,
			BackgroundTransparency = S.FacetTransparency or 0.6, ZIndex = 4,
		}, g)
	end
	UIKit.new("UIGradient", {
		Rotation = 35,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(225, 225, 238)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 140, 168)),
		}),
	}, g)
	local gem = { Group = g }
	function gem.SetColor(c)
		paint(rim, c:Lerp(WHITE, S.RimLighten or 0.55))
		paint(body, c)
		paint(tableBars, c:Lerp(WHITE, S.TableLighten or 0.3))
	end
	gem.SetColor(color or WHITE)
	return gem
end

-- Four-lobed Luck badge with a thick dark outline, an inner gradient and "X2" text.
-- simple = true: lobes only (burst particles). Returns holder, setColor(c) (+ lobe list when simple).
function RevealController.Clover(parent, color, text, size, simple)
	local BD = RP.Badges
	local h = frame({
		Name = "LuckBadge", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1,
	}, parent)
	local function lobes(par, col, grow, z)
		local list = {}
		local d = 0.56 + grow
		for i = 0, 3 do
			local a = math.rad(45 + i * 90)
			table.insert(list, round(frame({
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.cos(a) * 0.21, 0.5 + math.sin(a) * 0.21),
				Size = UDim2.fromScale(d, d), BackgroundColor3 = col, ZIndex = z,
			}, par)))
		end
		table.insert(list, round(frame({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62 + grow, 0.62 + grow),
			BackgroundColor3 = col, ZIndex = z,
		}, par)))
		return list
	end
	local _ = lobes
	if simple then
		-- burst particle: a small diamond
		local d = frame({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5),
			Rotation = 45, BackgroundColor3 = color, ZIndex = 1,
		}, h)
		UIKit.new("UICorner", { CornerRadius = UDim.new(0.18, 0) }, d)
		local list = { d }
		return h, function(c) paint(list, c) end, list
	end
	-- design reset: a dark rounded chip (UIKit Panel) with a coloured rim, a faint colour wash and "x2" in colour
	local chip = frame({
		Name = "Chip", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.92, 0.72),
		BackgroundColor3 = UIKit.T.Color.Panel, ZIndex = 1,
	}, h)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.22, 0) }, chip)
	local rim = UIKit.new("UIStroke", { Thickness = 3, Color = color, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, chip)
	local wash = frame({
		Name = "Wash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BackgroundTransparency = 0.82, ZIndex = 2,
	}, chip)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.22, 0) }, wash)
	UIKit.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 0.8) }, wash)
	local l = UIKit.new("TextLabel", {
		Name = "Value", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.4),
		BackgroundTransparency = 1, Text = string.lower(text or ""), FontFace = UIKit.Fonts.Display, TextScaled = true,
		TextColor3 = color, ZIndex = 4,
	}, h)
	UIKit.new("UITextSizeConstraint", { MaxTextSize = BD.TextSize or 34, MinTextSize = 6 }, l)
	local ls = UIKit.new("UIStroke", { Thickness = 1.5, Color = UIKit.T.Color.Ink, LineJoinMode = Enum.LineJoinMode.Round }, l)
	local function setColor(c)
		rim.Color = c
		wash.BackgroundColor3 = c
		l.TextColor3 = c:Lerp(WHITE, 0.15)
	end
	setColor(color)
	h:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		rim.Thickness = math.clamp(h.AbsoluteSize.X / 30, 2, 4)
		ls.Thickness = math.clamp(h.AbsoluteSize.X / 60, 1, 2)
	end)
	return h, setColor
end

local function hexOf(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function esc(s)
	return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- Display name with the tinted mutation prefix (RichText).
function RevealController.RichName(name, mutationId)
	local m = mutationId and Mutations.ById[mutationId]
	local text = esc(name or "?")
	if m then
		text = ('<font color="%s">%s</font> %s'):format(hexOf(m.Color or UIKit.Yellow), esc(m.Name or mutationId), text)
	end
	return text
end
---------------------------------------------------------------- runtime (Reference pass: top-centre roll slot)
function RevealController:Start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local rollResult = remotes:WaitForChild("RollResult")
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local gui = UIKit.gui("RevealUI")
	local guiOrder = gui.DisplayOrder
	gui.IgnoreGuiInset = true -- dim / flashes cover the whole screen
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local cfg = GameConfig.Reveal or {}
	local glowAt = cfg.GlowAt or 1e3
	local cutsceneAt = cfg.CutsceneAt or 1e6
	local S, BD, FO, BC = RP.Slot, RP.Badges, RP.Focus, RP.Burst
	local RANK = { pop = 1, glow = 2, cutscene = 3 }

	-- tier sounds land on the reveal (RevealController calls AudioController.PlayReveal itself)
	AudioController.SetRevealDriven(true)

	local rollUI = UIKit.gui("RollUI")

	local function revealSeconds()
		return math.clamp(tonumber(player:GetAttribute("RevealSeconds")) or cfg.BaseSeconds or 1.2, 0.3, 2.5)
	end
	local function speedK()
		return math.clamp(revealSeconds() / (cfg.BaseSeconds or 1.2), S.MinSpeed or 0.35, 1.6)
	end
	local function slotScale()
		local v = workspace.CurrentCamera.ViewportSize
		return math.clamp(math.min(v.X / S.ScaleRef.X, v.Y / S.ScaleRef.Y), S.ScaleMin, S.ScaleMax)
	end

	---------------------------------------------------------------- per-frame callbacks
	local anims = {} -- current reveal (cleared with it)
	local persistent = {}
	local function addAnim(fn)
		table.insert(anims, fn)
	end
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, fn in ipairs(anims) do
			fn(t)
		end
		for _, fn in ipairs(persistent) do
			fn(t)
		end
	end)

	---------------------------------------------------------------- layers
	local focusDim = frame({
		Name = "FocusDim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 1, ZIndex = 1,
		Visible = false,
	}, gui)
	local edgeHolder = frame({ Name = "EdgeTint", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, gui)
	local edges = {}
	do
		local w = S.EdgeTintWidth or 0.16
		local defs = {
			{ AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromScale(0, 0), Size = UDim2.fromScale(w, 1), Rotation = 0 },
			{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(w, 1), Rotation = 180 },
			{ AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromScale(0, 0), Size = UDim2.fromScale(1, w * 1.6), Rotation = 90 },
			{ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, w * 1.6), Rotation = 270 },
		}
		for _, d in ipairs(defs) do
			local f = frame({
				AnchorPoint = d.AnchorPoint, Position = d.Position, Size = d.Size, BackgroundColor3 = WHITE,
				BackgroundTransparency = 1, ZIndex = 3,
			}, edgeHolder)
			UIKit.new("UIGradient", { Rotation = d.Rotation, Transparency = nseq({ { 0, 0 }, { 1, 1 } }) }, f)
			table.insert(edges, f)
		end
	end
	local function edgeTint(color, strength)
		for _, f in ipairs(edges) do
			f.BackgroundColor3 = color
			f.BackgroundTransparency = 1 - (S.EdgeTint or 0.55) * (strength or 1)
			tween(f, S.EdgeTintTime or 0.6, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end
	local burstLayer = frame({ Name = "Burst", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6 }, gui)

	-- The slot: everything is positioned around the gem centre (anchor).
	local anchor = frame({
		Name = "RollSlot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.fromOffset(S.Size, S.Size), BackgroundTransparency = 1, ZIndex = 5, Visible = false,
	}, gui)
	local anchorScale = UIKit.new("UIScale", {}, anchor)
	local fx = frame({ Name = "Fx", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, anchor)

	-- focus wings: white streaks left / right of the gem
	local wings = {}
	for i, dir in ipairs({ -1, 1 }) do
		local w = round(frame({
			Name = "Wing" .. i, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + dir * (FO.WingOffset or 0.95), 0.52),
			Size = UDim2.new(FO.WingLength or 1.15, 0, 0, FO.WingThickness or 5), BackgroundColor3 = WHITE, ZIndex = 1, Visible = false,
		}, anchor))
		UIKit.new("UIGradient", {
			Rotation = dir > 0 and 0 or 180,
			Transparency = nseq({ { 0, 0.85 }, { 0.25, 0 }, { 0.7, 0.1 }, { 1, 1 } }),
		}, w)
		wings[i] = { f = w, dir = dir }
	end

	-- the stand every result drops onto (user request: "roll downwards and land on a thing"): a white
	-- streak across the lower gem with a soft tier-coloured glow pool under it (RP.Slot.Stand)
	local ST = S.Stand or {}
	local stand = frame({
		Name = "Stand", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, ST.Y or 0.84),
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1, Visible = false,
	}, anchor)
	-- soft glow pool: three stacked pills (taller = fainter) so the edge has no hard line
	local glowLayers = {}
	for i, k in ipairs({ 1, 0.62, 0.3 }) do
		local g = frame({
			Name = "Glow" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new((ST.GlowWidth or 1.5) * (0.7 + 0.3 * k), 0, (ST.GlowHeight or 0.34) * k, 0), BackgroundColor3 = WHITE,
			BackgroundTransparency = 1, ZIndex = 1,
		}, stand)
		UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, g)
		UIKit.new("UIGradient", { Transparency = nseq({ { 0, 1 }, { 0.3, 0.3 }, { 0.5, 0 }, { 0.7, 0.3 }, { 1, 1 } }) }, g)
		glowLayers[i] = g
	end
	local function glowAlpha(mult)
		local base = ST.GlowTransparency or 0.5
		for i, g in ipairs(glowLayers) do
			-- outer layer faintest; together they reach about (1 - base) opacity in the middle
			g.BackgroundTransparency = 1 - (1 - base) * (i == 1 and 0.35 or i == 2 and 0.45 or 0.6) * (mult or 1)
		end
	end
	glowAlpha(1)
	local standGlow = glowLayers[1]
	local standBar = round(frame({
		Name = "Bar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(ST.Width or 2.6, 0, 0, ST.Thickness or 5), BackgroundColor3 = WHITE,
		BackgroundTransparency = ST.Transparency or 0.15, ZIndex = 1,
	}, stand))
	UIKit.new("UIGradient", {
		Transparency = nseq({ { 0, 1 }, { 0.12, 0.6 }, { 0.32, 0 }, { 0.5, 0.35 }, { 0.68, 0 }, { 0.88, 0.6 }, { 1, 1 } }),
	}, standBar)
	local function standColor(color)
		for _, g in ipairs(glowLayers) do
			g.BackgroundColor3 = color
		end
	end
	local function standLand(color)
		stand.Visible = true
		standBar.BackgroundTransparency = 0
		standBar.Size = UDim2.new((ST.Width or 2.6) * (ST.LandStretch or 1.18), 0, 0, (ST.Thickness or 5) * 1.6)
		tween(standBar, ST.FlashTime or 0.3, {
			BackgroundTransparency = ST.Transparency or 0.15, Size = UDim2.new(ST.Width or 2.6, 0, 0, ST.Thickness or 5),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		glowAlpha(1.6)
		task.delay((ST.FlashTime or 0.3) * 1.2, function() glowAlpha(1) end)
		-- dust: small motes skid out along the stand both ways
		for i = 1, ST.Dust or 8 do
			local dir = i % 2 == 0 and 1 or -1
			local d = UIKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + dir * 0.08, ST.Y or 0.84),
				Size = UDim2.fromOffset(6, 6), BackgroundColor3 = i % 3 == 0 and color or WHITE, BackgroundTransparency = 0.1,
				Rotation = 45, ZIndex = 2, BorderSizePixel = 0,
			}, fx)
			local far = 0.35 + math.random() * 0.75
			tween(d, ST.DustTime or 0.45, {
				Position = UDim2.fromScale(0.5 + dir * far, (ST.Y or 0.84) - math.random() * 0.22),
				Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, Rotation = 45 + dir * 180,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			task.delay(ST.DustTime or 0.45, function() d:Destroy() end)
		end
	end

	local content = frame({ Name = "Content", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Visible = false }, anchor)
	local popScale = UIKit.new("UIScale", { Scale = 1 }, content)
	local floatHolder = frame({ Name = "Float", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, content)
	local raysHolder = frame({
		Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(S.RaysSize or 2.3, S.RaysSize or 2.3), BackgroundTransparency = 1, ZIndex = 1, Visible = false,
	}, floatHolder)
	local rayFrames = {}
	for i = 0, 15 do
		local r = frame({
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, i % 2 == 0 and 12 or 7, 1, 0),
			BackgroundColor3 = WHITE, BackgroundTransparency = S.RaysTransparency or 0.45, ZIndex = 1, Visible = false,
		}, raysHolder)
		UIKit.new("UIGradient", { Rotation = 90, Transparency = FADED_ENDS }, r)
		rayFrames[i + 1] = r
	end
	-- soft dark disc behind the gem so the pale crystal reads on a bright sky (design reset)
	local backing = frame({
		Name = "Backing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.22, 1.22),
		BackgroundColor3 = UIKit.T.Color.Ink, BackgroundTransparency = 0, ZIndex = 1,
	}, floatHolder)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, backing)
	UIKit.new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.55, 0.55), NumberSequenceKeypoint.new(1, 1),
		}),
	}, backing)
	local gem = RevealController.Gem(floatHolder, WHITE)
	local vp = UIKit.new("ViewportFrame", {
		Name = "Model", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(S.ModelSize or 0.92, S.ModelSize or 0.92), BackgroundTransparency = 1, ZIndex = 3,
		Ambient = S.Ambient, LightColor = S.LightColor, LightDirection = Vector3.new(-0.6, -1, -0.8),
	}, floatHolder)
	local cam = Instance.new("Camera")
	cam.FieldOfView = S.CameraFov or 30
	cam.Parent = vp
	vp.CurrentCamera = cam
	local bigIcon = UIKit.icon(floatHolder, "Auto", {
		Name = "BigIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6),
		ZIndex = 3, Visible = false,
	})
	local flashGroup = UIKit.new("CanvasGroup", {
		Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 5,
	}, floatHolder)
	RevealController.Hexagon(flashGroup, WHITE, 1, 1)

	local oddsLabel = UIKit.new("TextLabel", {
		Name = "Odds", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, S.OddsOffset or -6),
		Size = UDim2.new(1.7, 0, 0, S.OddsHeight or 30), Rotation = S.OddsRotation or -10, BackgroundTransparency = 1,
		FontFace = fontOf(S.OddsFont or "Display"), TextScaled = true, Text = "", TextColor3 = WHITE, ZIndex = 6,
	}, content)
	UIKit.new("UITextSizeConstraint", { MaxTextSize = S.OddsTextSize or 30, MinTextSize = 8 }, oddsLabel)
	UIKit.new("UIStroke", { Thickness = S.OddsStroke or 3, Color = S.TextStrokeColor, LineJoinMode = Enum.LineJoinMode.Round }, oddsLabel)
	local nameLabel = UIKit.new("TextLabel", {
		Name = "ItemName", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, S.NameOffset or 2),
		Size = UDim2.new(2.4, 0, 0, S.NameHeight or 26), BackgroundTransparency = 1, RichText = true,
		FontFace = fontOf(S.NameFont or "Display"), TextScaled = true, Text = "", TextColor3 = WHITE, ZIndex = 6,
	}, content)
	UIKit.new("UITextSizeConstraint", { MaxTextSize = S.NameTextSize or 24, MinTextSize = 8 }, nameLabel)
	UIKit.new("UIStroke", { Thickness = S.NameStroke or 2.5, Color = S.TextStrokeColor, LineJoinMode = Enum.LineJoinMode.Round }, nameLabel)
	-- tier name under the item name, in the tier's colour ramp (user request 2026-12-14: rarity shown everywhere)
	local tierLine = UIKit.new("TextLabel", {
		Name = "TierLine", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, (S.NameOffset or 2) + (S.NameHeight or 26) - 2),
		Size = UDim2.new(2, 0, 0, 16), BackgroundTransparency = 1, FontFace = fontOf(S.NameFont or "Display"), TextScaled = true,
		Text = "", TextColor3 = WHITE, ZIndex = 6,
	}, content)
	UIKit.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 7 }, tierLine)
	UIKit.new("UIStroke", { Thickness = 2, Color = S.TextStrokeColor, LineJoinMode = Enum.LineJoinMode.Round }, tierLine)

	---------------------------------------------------------------- 3D model in the gem
	local cache, cacheOrder = {}, {}
	local function template(itemId, mutationId)
		local key = tostring(itemId) .. "|" .. tostring(mutationId or "")
		if cache[key] then
			return cache[key]
		end
		local item = ItemCatalog.ById[itemId]
		if not item then
			return nil
		end
		local ok, built = pcall(ItemModels.Build, item, mutationId)
		if not ok or not built then
			if not ok then
				warn("[RevealController] model: " .. tostring(built))
			end
			return nil
		end
		for _, d in ipairs(built:GetDescendants()) do
			if d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Sound") or d:IsA("LuaSourceContainer")
				or d:IsA("Beam") or d:IsA("Trail") or d:IsA("BillboardGui") then
				d:Destroy()
			end
		end
		cache[key] = built
		table.insert(cacheOrder, key)
		if #cacheOrder > (S.ModelCache or 30) then
			local old = table.remove(cacheOrder, 1)
			if cache[old] then
				cache[old]:Destroy()
				cache[old] = nil
			end
		end
		return built
	end
	local shown -- { model, center, radius }
	local function setModel(itemId, mutationId)
		if shown then
			shown.model:Destroy()
			shown = nil
		end
		local t = itemId and template(itemId, mutationId)
		if not t then
			return false
		end
		local m = t:Clone()
		local cf, size = m:GetBoundingBox()
		m.Parent = vp
		shown = { model = m, center = cf.Position, radius = math.max(size.Magnitude * 0.5, 0.5) }
		return true
	end
	local contentRainbow = false
	table.insert(persistent, function(t)
		if not content.Visible then
			return
		end
		floatHolder.Position = UDim2.fromOffset(0, math.sin(t * (S.FloatSpeed or 2.2)) * (S.FloatPx or 3))
		if shown then
			local yaw = math.rad((S.CameraYaw or 28) + math.sin(t * (S.SwaySpeed or 1.1)) * (S.SwayDeg or 14))
			local pitch = math.rad((S.CameraPitch or 18) + math.sin(t * (S.BobSpeed or 1.7)) * (S.BobDeg or 4))
			local dist = shown.radius / math.tan(math.rad(cam.FieldOfView / 2)) * (S.CameraPad or 1.05)
			local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch))
			cam.CFrame = CFrame.lookAt(shown.center + dir * dist, shown.center)
		end
		if contentRainbow then
			gem.SetColor(UIKit.hue(t, 0.8)) -- the odds text cycles on its own (RarityText)
		end
	end)

	---------------------------------------------------------------- slot placement (top-centre / focus / zoomed)
	local focusOn = false
	local zoomed = false
	local moveUntil = 0
	local function hudBottom()
		local pg = player:FindFirstChild("PlayerGui")
		local hud = pg and pg:FindFirstChild("HUD")
		if not (hud and hud:IsA("ScreenGui") and hud.Enabled) then
			return nil
		end
		-- AbsolutePosition is measured below the top bar even in IgnoreGuiInset guis; the slot lives in a
		-- full-screen gui, so always add the inset back
		local inset = GuiService:GetGuiInset().Y
		for _, name in ipairs(S.HudAnchors or { "TopStack" }) do
			local a = hud:FindFirstChild(name, true)
			if a and a:IsA("GuiObject") and a.Visible and a.AbsoluteSize.Y > 4 then
				return a.AbsolutePosition.Y + a.AbsoluteSize.Y + inset
			end
		end
		return nil
	end
	local function homeTarget()
		local vs = workspace.CurrentCamera.ViewportSize
		local s = slotScale()
		if zoomed then
			return UDim2.fromScale(0.5, S.CutsceneY or 0.44), s * (S.CutsceneScale or 2.3)
		end
		if focusOn then
			return UDim2.fromScale(0.5, FO.Y or 0.42), s * (FO.Scale or 2)
		end
		local top = hudBottom() or vs.Y * (S.DefaultTopFrac or 0.11)
		top = math.clamp(top + (S.TopGap or 8), vs.Y * (S.MinTopFrac or 0.08), vs.Y * (S.MaxTopFrac or 0.26))
		local y = top + (S.Size * 0.5 + (S.OddsHeight or 30) * 0.7) * s
		return UDim2.new(0.5, 0, 0, y), s
	end
	local function applyHome(t)
		local pos, sc = homeTarget()
		if t and t > 0 then
			moveUntil = os.clock() + t
			tween(anchor, t, { Position = pos }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			tween(anchorScale, t, { Scale = sc }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		else
			anchor.Position = pos
			anchorScale.Scale = sc
		end
	end
	applyHome(0)

	---------------------------------------------------------------- slot content
	---------------------------------------------------------------- reel (user request 2026-12-13)
	-- "roll past other items of higher rarity and land on the one it was supposed to land on": a short
	-- vertical strip of rarer items scrolls down through the slot, slows, and the real result lands on
	-- the stand last. Purely visual: the server already decided the result. Tuning: RP.Slot.Reel.
	local RL = S.Reel or {}
	local reelAbove, reelBelow = RL.Above or 1.6, RL.Below or 0.45
	local reelTotal = 1 + reelAbove + reelBelow
	local reelWin = frame({
		Name = "Reel", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, -reelAbove),
		Size = UDim2.fromScale(RL.WinWidth or 2.2, reelTotal), BackgroundTransparency = 1, ZIndex = 2, Visible = false,
		ClipsDescendants = true,
	}, anchor)
	local strip = frame({ Name = "Strip", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, reelWin)
	local reelCards = {}
	local cardW, cardH = 1 / (RL.WinWidth or 2.2), 1 / reelTotal
	local homeY = (reelAbove + 0.5) / reelTotal -- final card centre (the gem centre)
	for i = 1, (RL.Count or 7) + 1 do
		local c = frame({
			Name = "Card" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(cardW, cardH),
			BackgroundTransparency = 1, ZIndex = 2,
		}, strip)
		local _, rim = RevealController.Hexagon(c, WHITE, 1, 2)
		local _, body = RevealController.Hexagon(c, WHITE, S.GemBody or 0.86, 3)
		local cvp = UIKit.new("ViewportFrame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(S.ModelSize or 0.92, S.ModelSize or 0.92), BackgroundTransparency = 1, ZIndex = 4,
			Ambient = S.Ambient, LightColor = S.LightColor, LightDirection = Vector3.new(-0.6, -1, -0.8),
		}, c)
		local ccam = Instance.new("Camera")
		ccam.FieldOfView = S.CameraFov or 30
		ccam.Parent = cvp
		cvp.CurrentCamera = ccam
		-- rarity of the item rolling past: tilted "1 in N" above, tier name below (user request)
		local odds = UIKit.new("TextLabel", {
			Name = "Odds", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -2),
			Size = UDim2.new(1.6, 0, 0, (S.OddsHeight or 28) * 0.8), Rotation = S.OddsRotation or -6, BackgroundTransparency = 1,
			FontFace = fontOf("Odds"), TextScaled = true, Text = "", TextColor3 = WHITE, ZIndex = 6,
		}, c)
		UIKit.new("UITextSizeConstraint", { MaxTextSize = (S.OddsTextSize or 26) * 0.8, MinTextSize = 8 }, odds)
		local oddsStroke = UIKit.new("UIStroke", { Thickness = S.OddsStroke or 2, Color = S.TextStrokeColor }, odds)
		local tier = UIKit.new("TextLabel", {
			Name = "Tier", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2),
			Size = UDim2.new(1.6, 0, 0, (S.NameHeight or 24) * 0.75), BackgroundTransparency = 1,
			FontFace = fontOf("Name"), TextScaled = true, Text = "", TextColor3 = WHITE, ZIndex = 6,
		}, c)
		UIKit.new("UITextSizeConstraint", { MaxTextSize = (S.NameTextSize or 20) * 0.8, MinTextSize = 7 }, tier)
		local tierStroke = UIKit.new("UIStroke", { Thickness = S.NameStroke or 1.5, Color = S.TextStrokeColor }, tier)
		local luckIcon = UIKit.icon(c, "Luck", {
			Name = "LuckIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.62, 0.62), ZIndex = 5, Visible = false,
		})
		reelCards[i] = {
			f = c, rim = rim, body = body, vp = cvp, cam = ccam, odds = odds, tier = tier, luck = luckIcon,
			oddsStroke = oddsStroke, tierStroke = tierStroke,
		}
	end
	-- cards fade in at the top of the window and out under the stand (alpha from the card's position)
	local function setCardAlpha(card, a)
		local t = 1 - a
		for _, b in ipairs(card.rim) do
			b.BackgroundTransparency = 1 - a * (1 - (RL.RimTransparency or 0.1))
		end
		for _, b in ipairs(card.body) do
			b.BackgroundTransparency = 1 - a * (1 - (RL.BodyTransparency or 0.3))
		end
		card.vp.ImageTransparency = t
		if card.luck:IsA("ImageLabel") then card.luck.ImageTransparency = t end
		card.odds.TextTransparency, card.oddsStroke.Transparency = t, t
		card.tier.TextTransparency, card.tierStroke.Transparency = t, t
	end
	local reelActive = false
	table.insert(persistent, function()
		if not reelActive then
			return
		end
		local so = strip.Position.Y.Scale
		local fadeTop, fadeBot = reelAbove * 0.7 / reelTotal, (reelAbove + 1) / reelTotal
		for i, card in ipairs(reelCards) do
			if card.f.Visible then
				local y = card.f.Position.Y.Scale + so -- centre, as a fraction of the window
				local a
				if y < fadeTop then
					a = math.clamp((y - cardH * 0.2) / math.max(fadeTop - cardH * 0.2, 0.01), 0, 1)
				elseif y > homeY + 0.01 then
					a = math.clamp(1 - (y - homeY) / math.max(fadeBot - homeY + cardH * 0.5, 0.01), 0, 1)
				else
					a = 1
				end
				setCardAlpha(card, i == 1 and math.max(a, y >= homeY - 0.02 and 1 or a) or a)
			end
		end
	end)
	local function fillCard(card, itemId, mutationId, color, oddsN, tierId)
		paint(card.rim, color:Lerp(WHITE, S.RimLighten or 0.55))
		paint(card.body, color)
		card.odds.TextColor3 = color
		card.odds.Text = oddsN and NumberFormat.Odds(oddsN) or ""
		card.tier.TextColor3 = color
		card.luck.Visible = false
		card.tier.Text = tierId and string.upper(tierStyle(tierId) and tierStyle(tierId).Name or tierId) or ""
		-- each tier's own colour ramp (and its shine / drift / rainbow) on the cards rolling past
		RarityText.Apply(card.odds, tierId)
		RarityText.Apply(card.tier, tierId)
		for _, m in ipairs(card.vp:GetChildren()) do
			if m:IsA("Model") then
				m:Destroy()
			end
		end
		local t = itemId and template(itemId, mutationId)
		if not t then
			return
		end
		local m = t:Clone()
		local cf, size = m:GetBoundingBox()
		m.Parent = card.vp
		local radius = math.max(size.Magnitude * 0.5, 0.5)
		local yaw, pitch = math.rad(S.CameraYaw or 28), math.rad(S.CameraPitch or 18)
		local dist = radius / math.tan(math.rad(card.cam.FieldOfView / 2)) * (S.CameraPad or 1.05)
		local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch))
		card.cam.CFrame = CFrame.lookAt(cf.Position + dir * dist, cf.Position)
	end
	-- rarer items to scroll past: a few tiers above the result, rarest last (the near miss)
	local function teasers(result, n)
		local chance = tonumber(result.Chance) or 2
		local order = tierOrder(tostring(result.Rarity or "Common"))
		local near, any = {}, {}
		for _, it in ipairs(ItemCatalog.All) do
			if it.World == nil and (it.Category == "Turret" or it.Category == "Structure") and (it.Chance or 0) > chance then
				table.insert(any, it)
				local o = tierOrder(tostring(it.Rarity or "Common"))
				if o > order and o <= order + (RL.TierSpread or 3) then
					table.insert(near, it)
				end
			end
		end
		local src = #near >= n and near or (#any > 0 and any or ItemCatalog.All)
		local picked, used = {}, {}
		for _ = 1, n do
			local it
			for _ = 1, 8 do
				it = src[math.random(1, #src)]
				if not used[it.Id] then
					break
				end
			end
			used[it.Id] = true
			table.insert(picked, it)
		end
		table.sort(picked, function(a, b) return (a.Chance or 0) < (b.Chance or 0) end)
		return picked -- picked[n] is the rarest: it passes right before the result lands
	end
	local reelResult -- the result the next pop() reels to (set by fillItem)

	local popToken, hideToken = 0, 0
	local gemColor = WHITE -- tier colour of the shown result (stand glow, landing dust)
	local function pop(instant)
		popToken += 1
		local my = popToken
		hideToken += 1
		content.Visible = true
		if instant then
			popScale.Scale = 1
			content.Position = UDim2.fromOffset(0, 0)
			stand.Visible = true
			return
		end
		-- reel: rarer items scroll down past the slot, the strip slows, the result lands on the stand
		local D = S.Drop or {}
		stand.Visible = true
		content.Position = UDim2.fromOffset(0, 0)
		local function land()
			if my ~= popToken then
				return
			end
			-- casino landing: the reel stops with a ding; a Luck multiplier pays out with a jackpot ping (pitched up
			-- for bigger ones), bells and, for the biggest, the full jackpot jingle (RP.Slot.Reel tuning)
			if reelWin.Visible and reelResult then
				AudioController.Play("ReelStop")
				local v = tonumber(reelResult.Multiplier)
				if v then
					local up = math.min(1 + (RL.LuckPitchPerDouble or 0.05) * math.log(math.max(v, 1), 2), RL.LuckMaxPitch or 1.35)
					AudioController.Play("LuckLand", { Speed = up })
					if v >= (RL.BellsAt or 5) then AudioController.Play("LuckBells") end
					if v >= (RL.JackpotAt or 10) then AudioController.Play("LuckJackpot") end
				end
			end
			reelWin.Visible = false
			content.Visible = true
			standLand(gemColor or WHITE)
			popScale.Scale = D.ImpactScale or 1.12
			tween(popScale, D.Settle or 0.22, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			local hop = D.HopPx or 6
			tween(content, (D.Settle or 0.22) * 0.45, { Position = UDim2.fromOffset(0, -hop) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			task.delay((D.Settle or 0.22) * 0.45, function()
				if my == popToken then
					tween(content, (D.Settle or 0.22) * 0.55, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end
			end)
		end
		local result = reelResult
		if not result or RL.Enabled == false then
			land()
			return
		end
		local n = RL.Count or 7
		local list = teasers(result, n)
		local spacing = (RL.Spacing or 1.25) / reelTotal
		local luck = math.max(tonumber(result.LuckUsed) or tonumber(player:GetAttribute("Luck")) or 1, 1)
		-- the result (card 1) sits on top; the cards under it pass the stand first
		fillCard(reelCards[1], result.ItemId, result.Mutation, gemColor or WHITE, nil, nil)
		if result.LuckLabel then
			-- a Luck multiplier rolls in like an item: its card carries the "xN LUCK" text
			reelCards[1].odds.Text = result.LuckLabel
			reelCards[1].odds.TextColor3 = WHITE
			reelCards[1].luck.Visible = true
		end
		reelCards[1].f.Position = UDim2.fromScale(0.5, homeY)
		for k = 1, #reelCards - 1 do
			local card = reelCards[k + 1]
			local it = list[n + 1 - k] -- k = 1 (right under the result) is the rarest: the near miss
			card.f.Visible = it ~= nil
			if it then
				local tid = tostring(it.Rarity or "Common")
				fillCard(card, it.Id, nil, UIKit.tierColor(tid), (it.Chance or 2) / luck, tid)
				card.f.Position = UDim2.fromScale(0.5, homeY + k * spacing)
			end
		end
		for _, card in ipairs(reelCards) do
			setCardAlpha(card, 0)
		end
		content.Visible = false
		reelWin.Visible = true
		reelActive = true
		local travel = (n + 1) * spacing + (RL.StartGap or 0.25) / reelTotal
		strip.Position = UDim2.fromScale(0, -travel)
		-- reel length follows the roll speed (Roll Speed upgrades / Quick Roll make it faster)
		local dur = math.clamp(revealSeconds() * (RL.TimeFrac or 0.62), RL.MinTime or 0.45, RL.MaxTime or 2)
		tween(strip, dur, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
		-- a tick as each card crosses the stand (Quart out: progress p = 1 - (1 - t)^4)
		for k = n, 1, -1 do
			local p = ((n + 1 - k) * spacing + (RL.StartGap or 0.25) / reelTotal) / travel
			local tt = 1 - (1 - math.clamp(p, 0, 0.999)) ^ (1 / 3)
			task.delay(dur * tt, function()
				if my == popToken and RL.TickSound ~= false then
					AudioController.Play("ReelTick", { Speed = 1 + (RL.TickRise or 0.03) * (n - k) })
				end
			end)
		end
		-- land once the strip is visually home (the cubic tail is only a pixel or two of motion)
		task.delay(dur * (RL.LandAt or 0.82), function()
			if my ~= popToken then
				return
			end
			strip.Position = UDim2.fromScale(0, 0)
			reelActive = false
			land()
		end)
	end
	local function clearFx()
		for _, c in ipairs(fx:GetChildren()) do
			c:Destroy()
		end
		raysHolder.Visible = false
	end
	local function hideContent(t)
		hideToken += 1
		popToken += 1
		local my = hideToken
		if not content.Visible then
			return
		end
		if not t or t <= 0 then
			content.Visible = false
			stand.Visible = false
			return
		end
		tween(popScale, t, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.delay(t, function()
			if my == hideToken then
				content.Visible = false
				stand.Visible = false
				reelWin.Visible = false
				clearFx()
			end
		end)
	end
	local function scheduleHide(after)
		hideToken += 1
		local my = hideToken
		task.delay(after, function()
			if my ~= hideToken then
				return
			end
			if focusOn or zoomed then
				return -- focus mode keeps the last result
			end
			hideContent(S.FadeOut or 0.25)
		end)
	end
	local function flashGem()
		flashGroup.GroupTransparency = 0.05
		tween(flashGroup, BD.FlashTime or 0.35, { GroupTransparency = 1 })
		UIKit.punch(floatHolder, 1.18, 0.3)
	end

	local function fillItem(result)
		local tierId = tostring(result.Rarity or "Common")
		local color = UIKit.tierColor(tierId)
		contentRainbow = UIKit.isRainbow(tierId)
		gem.SetColor(color)
		gemColor = color
		standColor(color)
		reelResult = result
		oddsLabel.Text = NumberFormat.Odds(result.EffectiveOdds or result.Chance or 1)
		RarityText.Apply(oddsLabel, tierId, { Full = true })
		nameLabel.Text = RevealController.RichName(result.Name, result.Mutation)
		local tr = UIKit.rarity(tierId)
		tierLine.Text = string.upper((tr and (tr.Name or tr.Id)) or tierId)
		tierLine.Visible = true
		RarityText.Apply(tierLine, tierId)
		local ok = setModel(result.ItemId, result.Mutation)
		vp.Visible = ok
		bigIcon.Visible = not ok
		if not ok and bigIcon:IsA("ImageLabel") then
			bigIcon.Image = UIKit.iconImage(result.Category == "Structure" and "Structure" or "Turret")
		end
	end
	-- Tier eye candy around the slot (rays, sparkles, rings, edge tint, shake), stronger for rarer tiers.
	local function slotFx(tierId, mode)
		local order = tierOrder(tierId)
		local st = tierStyle(tierId)
		local color = UIKit.tierColor(tierId)
		local rainbow = UIKit.isRainbow(tierId)
		local center = UDim2.fromScale(0.5, 0.5)
		local boost = mode == "glow" and (S.GlowModeBoost or 1.5) or 1
		if order >= (S.RaysFromOrder or 3) or mode ~= "pop" then
			local n = math.clamp((S.RaysMin or 6) + (order - 1) * (S.RaysPerOrder or 1), 4, #rayFrames)
			for i, r in ipairs(rayFrames) do
				r.Visible = i <= n
				r.Rotation = (i - 1) * 180 / n
				r.BackgroundColor3 = color
			end
			raysHolder.Visible = true
			local speed = (S.RaysSpeed or 30) + (S.RaysSpeedPerOrder or 9) * order
			local sc = raysHolder:FindFirstChild("Scale") or UIKit.new("UIScale", { Name = "Scale" }, raysHolder)
			sc.Scale = 0.3
			tween(sc, 0.35, { Scale = 0.8 + 0.05 * order * boost }, Enum.EasingStyle.Back)
			addAnim(function(t)
				raysHolder.Rotation = (t * speed) % 360
				if rainbow then
					for i, r in ipairs(rayFrames) do
						r.BackgroundColor3 = Color3.fromHSV((t * 0.6 + i * 0.06) % 1, 0.65, 1)
					end
				end
			end)
		end
		if order >= (S.SparklesFromOrder or 2) or mode ~= "pop" then
			RevealController.Particles(st.Particle, fx, center, color, {
				Count = (st.Count or 12) * (S.SparkleCountMult or 0.55) * boost, Scale = S.FxScale or 0.4, ZIndex = 1,
				AddAnim = addAnim, Rainbow = rainbow,
			})
		end
		if order >= (S.GlowRingFromOrder or 4) or mode ~= "pop" then
			local ok, err = pcall(RevealController.PlayTierFx, tierId, fx, center, {
				Scale = (S.FxScale or 0.4) * boost, Mode = mode == "pop" and "pop" or "glow", AddAnim = addAnim, ZIndex = 0,
			})
			if not ok then
				warn("[RevealController] tier fx: " .. tostring(err))
			end
		end
		if order >= (S.EdgeTintFromOrder or 4) or mode ~= "pop" then
			edgeTint(color, math.clamp(0.5 + order / 12, 0.5, 1))
		end
		if order >= (S.ShakeFromOrder or 5) then
			CameraShake.Shake((S.ShakeBase or 0.25) + (S.ShakePerOrder or 0.12) * (order - 5), S.ShakeTime or 0.45)
		end
		local skin = RevealController.SkinOf()
		if skin then
			local okSkin, errSkin = pcall(RevealController.SkinBurst, fx, center, S.FxScale or 0.4, addAnim, 0.6 * boost, skin)
			if not okSkin then
				warn("[RevealController] skin burst: " .. tostring(errSkin))
			end
		end
	end

	---------------------------------------------------------------- Luck badges (D2)
	local row = {} -- oldest first: { frame, value, scale, setColor, rainbow }
	local pendingBadge = nil
	local chainSteps = 0
	local lastResultAt = 0
	local rowScale = (BD.RowSize or 58) / (BD.PopSize or 112)

	local function badgeStyle(v)
		local pick = BD.Colors[1]
		for _, e in ipairs(BD.Colors) do
			if v >= e.At then
				pick = e
			end
		end
		return pick
	end
	local function makeBadge(v)
		local st = badgeStyle(v)
		local h, setColor = RevealController.Clover(anchor, st.Color, "X" .. NumberFormat.Short(v), BD.PopSize or 112)
		h.ZIndex = 4
		local sc = UIKit.new("UIScale", { Scale = 0 }, h)
		return { frame = h, value = v, scale = sc, setColor = setColor, rainbow = st.Rainbow == true }
	end
	table.insert(persistent, function(t)
		for i, b in ipairs(row) do
			if b.rainbow then
				b.setColor(Color3.fromHSV((t * 0.5 + i * 0.1) % 1, 0.6, 1))
			end
		end
		if pendingBadge and pendingBadge.rainbow then
			pendingBadge.setColor(Color3.fromHSV((t * 0.5) % 1, 0.6, 1))
		end
	end)
	local function rowPos(i, n)
		local spacing = ((BD.RowSize or 58) + (BD.RowGap or 6))
		local x = -(BD.RowGapToSlot or 16) - (n - i) * spacing - (BD.RowSize or 58) / 2
		return UDim2.new(0, x, 0.5, BD.RowYOffset or 0)
	end
	local function rowProduct()
		local p = 1
		for _, b in ipairs(row) do
			p *= b.value
		end
		return math.min(p, RollMultipliers.MaxChainMultiplier or math.huge)
	end
	local function layoutRow(t, bumpAll)
		local n = #row
		for i, b in ipairs(row) do
			local pos = rowPos(i, n)
			if t and t > 0 then
				tween(b.frame, t, { Position = pos }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				if bumpAll and b.scale.Scale > 0 then
					b.scale.Scale = rowScale * (BD.BumpScale or 1.15)
				end
				tween(b.scale, t, { Scale = rowScale }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			else
				b.frame.Position = pos
				b.scale.Scale = rowScale
			end
		end
	end
	local function mergeRow()
		while #row > (BD.RowMax or 6) do
			local a, b = table.remove(row, 1), table.remove(row, 1)
			local merged = makeBadge(math.min(a.value * b.value, RollMultipliers.MaxChainMultiplier or math.huge))
			merged.frame.Position = a.frame.Position
			merged.scale.Scale = rowScale
			a.frame:Destroy()
			b.frame:Destroy()
			table.insert(row, 1, merged)
		end
	end
	local function setPitch()
		local C = RP.Chain
		if chainSteps > 0 then
			AudioController.SetMusicPitch(math.min(1 + (C.PitchPerStep or 0.035) * chainSteps, C.MaxPitch or 1.25), C.PitchUpSeconds or 0.4)
		else
			AudioController.SetMusicPitch(1, C.PitchBackSeconds or 1.2)
		end
	end
	local function slideIn(b, t)
		if pendingBadge == b then
			pendingBadge = nil
		end
		table.insert(row, b)
		mergeRow()
		layoutRow(t, true)
	end
	local function finishPending()
		if pendingBadge then
			slideIn(pendingBadge, 0.12)
		end
	end
	local function badgeBurst(color, rainbow)
		local abs = anchor.AbsolutePosition + anchor.AbsoluteSize / 2
		local vs = workspace.CurrentCamera.ViewportSize
		local k = math.clamp(math.min(vs.X / 1100, vs.Y / 620), 0.6, 1.3)
		for _ = 1, BD.BurstCount or 12 do
			local size = (BD.BurstSize or 26) * rng:NextNumber(0.55, 1.15) * k
			local c = rainbow and Color3.fromHSV(rng:NextNumber(), 0.6, 1) or color:Lerp(WHITE, rng:NextNumber(0, 0.25))
			local h, _, lobeList = RevealController.Clover(burstLayer, c, nil, size, true)
			h.Position = UDim2.fromOffset(abs.X, abs.Y)
			h.Rotation = rng:NextInteger(0, 90)
			local ang = rng:NextNumber(0, math.pi * 2)
			local dist = (BD.BurstDistance or 420) * rng:NextNumber(0.35, 1) * k
			local dur = (BD.BurstTime or 0.9) * rng:NextNumber(0.75, 1.2)
			tween(h, dur, {
				Position = UDim2.fromOffset(abs.X + math.cos(ang) * dist, abs.Y + math.sin(ang) * dist * 0.75),
				Rotation = h.Rotation + rng:NextNumber(-200, 200),
			}, Enum.EasingStyle.Quart)
			for _, l in ipairs(lobeList) do
				tween(l, dur * 0.4, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, dur * 0.6)
			end
			destroyLater(h, dur + 0.05)
		end
	end
	-- A multiplier landed: big badge in the slot + burst, then it slides into the row.
	local function pushBadge(v, big)
		finishPending()
		chainSteps += 1
		local C = RP.Chain
		AudioController.Play("ChainStep", { Speed = math.min(1 + (C.StepSoundSpeed or 0.08) * (chainSteps - 1), 1.8) })
		setPitch()
		local b = makeBadge(v)
		if not big then
			b.frame.Position = rowPos(#row + 1, #row + 1)
			slideIn(b, 0.25)
			return
		end
		pendingBadge = b
		b.frame.Position = UDim2.fromScale(0.5, 0.5)
		local pt = BD.PopTime or 0.22
		tween(b.scale, pt * 0.6, { Scale = BD.PopOvershoot or 1.18 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		task.delay(pt * 0.6, function()
			if pendingBadge == b then
				tween(b.scale, pt * 0.4, { Scale = 1 })
			end
		end)
		local st = badgeStyle(v)
		badgeBurst(st.Color, st.Rainbow == true)
		task.delay(pt + (BD.PopHold or 0.32) * speedK(), function()
			if pendingBadge == b then
				slideIn(b, BD.SlideTime or 0.28)
			end
		end)
	end
	-- An item used the chain: the badges fly into it, it flashes, the row clears.
	local function consumeRow()
		finishPending()
		if chainSteps > 0 or #row > 0 then
			chainSteps = 0
			setPitch()
		end
		if #row == 0 then
			return false
		end
		local list = row
		row = {}
		local n = #list
		for i = n, 1, -1 do
			local b = list[i]
			local delay = (n - i) * (BD.FlyStagger or 0.05)
			task.delay(delay, function()
				tween(b.frame, BD.FlyTime or 0.26, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				tween(b.scale, BD.FlyTime or 0.26, { Scale = rowScale * 0.25 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
			destroyLater(b.frame, delay + (BD.FlyTime or 0.26) + 0.03)
		end
		task.delay((n - 1) * (BD.FlyStagger or 0.05) + (BD.FlyTime or 0.26), function()
			flashGem()
			AudioController.Play("ChainShatter")
		end)
		return true
	end
	-- Rebuild the row from the LuckChain attribute (respawn, rejoin, missed events).
	local function rebuildRow(chain)
		pendingBadge = nil
		for _, b in ipairs(row) do
			b.frame:Destroy()
		end
		row = {}
		local values = {}
		local c = math.floor(chain + 0.5)
		if c > 1 then
			for _, m in ipairs(RollMultipliers.List) do
				local v = m.Multiplier
				while v > 1 and c >= v and c % v == 0 do
					table.insert(values, 1, v)
					c = c // v
				end
			end
			if c > 1 then
				table.insert(values, 1, c)
			end
		end
		for _, v in ipairs(values) do
			table.insert(row, makeBadge(v))
		end
		mergeRow()
		layoutRow(0)
		chainSteps = #row
		setPitch()
	end

	---------------------------------------------------------------- reveal state
	local active = nil -- { token, rank, scene, building, cutscene, protectUntil }
	local tokenCounter = 0
	local pendingItem = nil
	local showItem -- forward

	local function setRevealUntil(t)
		gui:SetAttribute("RevealUntil", t)
		rollUI:SetAttribute("RevealUntil", t)
	end

	local function clear()
		if active then
			if active.building then
				AudioController.StopBuildUp()
			end
			if active.scene then
				active.scene:Destroy()
			end
			if active.cutscene and zoomed then
				zoomed = false
				applyHome(S.SettleTime or 0.4)
			end
			active = nil
		end
		table.clear(anims)
		clearFx()
		setRevealUntil(0)
		if (tonumber(rollUI:GetAttribute("BuildupUntil")) or 0) > os.clock() then
			rollUI:SetAttribute("BuildupUntil", os.clock())
		end
	end

	local function begin(block, rank)
		clear()
		tokenCounter += 1
		active = { token = tokenCounter, rank = rank or 1, protectUntil = 0 }
		setRevealUntil(os.clock() + block)
		return tokenCounter
	end

	local function protected()
		return active ~= nil and active.cutscene == true and os.clock() < (active.protectUntil or 0)
	end

	-- Rare pull (1 in CutsceneAt+ for the player): zoom the slot to the centre, build-up, burst, settle back.
	local function cutscene(result, odds, quiet)
		local tierId = tostring(result.Rarity or "Common")
		local order = tierOrder(tierId)
		local style = tierStyle(tierId)
		local tierColor = UIKit.tierColor(tierId)
		local rainbow = UIKit.isRainbow(tierId)
		local rs = revealSeconds()
		local plan = RevealController.PlanBuildup(odds, "cutscene", order, {
			RevealSeconds = rs, BaseSeconds = cfg.BaseSeconds or 1.2, Auto = result.Auto == true,
		})
		local hold = (BC.Hold or {}).cutscene or 2.6
		local block = math.max(rs, plan.Seconds + rs * (BC.UnblockFraction or 0.6))
		local token = begin(block, 3)
		local scene = frame({ Name = "Scene", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, gui)
		active.scene = scene
		-- the big moment plays above any open menu (ProgressUI and the bag sit above the roll slot)
		gui.DisplayOrder = math.max(guiOrder, 30)
		scene.Destroying:Connect(function() gui.DisplayOrder = guiOrder end)
		active.cutscene = true
		active.protectUntil = os.clock() + plan.Seconds + ((BC.Protect or {}).cutscene or 1.6)
		local s = slotScale()
		local center = UDim2.fromScale(0.5, S.CutsceneY or 0.44)
		local function alive()
			return active ~= nil and active.token == token
		end

		hideContent(0)
		zoomed = true
		applyHome(S.ZoomTime or 0.35)

		local settled = false
		local function settle()
			if settled or not alive() then
				return
			end
			settled = true
			zoomed = false
			applyHome(S.SettleTime or 0.4)
			for _, d in ipairs(scene:GetDescendants()) do
				if d:IsA("GuiObject") then
					tween(d, 0.3, { BackgroundTransparency = 1 })
				end
				if d:IsA("TextLabel") then
					tween(d, 0.3, { TextTransparency = 1, TextStrokeTransparency = 1 })
				end
			end
			destroyLater(scene, 0.35)
			active.scene = nil
			active.cutscene = false
			scheduleHide(S.Linger or 1.8)
			local p = pendingItem
			pendingItem = nil
			if p then
				task.delay(S.SettleTime or 0.4, function()
					if active == nil or not active.cutscene then
						showItem(p)
					end
				end)
			end
		end

		local function burst()
			if not alive() then
				return
			end
			local cs = (S.CutsceneScale or 2.3) * s
			local cardTop = (S.Size * 0.5 + (S.OddsHeight or 30)) * cs
			local cardBottom = (S.Size * 0.5 + (S.NameHeight or 26) + 8) * cs
			AudioController.PlayReveal(result, quiet and { Skipped = true } or nil)
			if plan.HasBuild then
				AudioController.PlayBurst(tierId, true)
			end
			local overlay = UIKit.new("TextButton", {
				Name = "Overlay", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, ZIndex = 0,
				BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0,
			}, scene)
			tween(overlay, 0.25, { BackgroundTransparency = 1 - (S.CutsceneDim or 0.35) })
			overlay.Activated:Connect(settle)
			RevealController.Flash(scene, WHITE, plan.HasBuild and 0 or 0.4, BC.FlashOut or 0.35, 9)
			RevealController.Flash(scene, tierColor, BC.TintFrom or 0.35, BC.TintOut or 0.7, 8, (BC.FlashOut or 0.35) * 0.5)
			fillItem(result)
			pop(false)
			consumeRow()
			local ok, err = pcall(RevealController.PlayTierFx, tierId, scene, center, {
				Scale = s, Mode = "cutscene", AddAnim = addAnim, ZIndex = 1,
			})
			if not ok then
				warn("[RevealController] tier fx: " .. tostring(err))
			end
			slotFx(tierId, "glow")
			if style.Tear then
				RevealController.InfiniteTear(scene, center, { Scale = s, AddAnim = addAnim, Hold = hold })
			end
			RevealController.Particles(style.Particle, scene, center, tierColor, {
				Count = (style.Count or 12) * 1.4, Scale = s, ZIndex = style.Front and 4 or 1, AddAnim = addAnim, Rainbow = rainbow,
			})
			local skin = RevealController.SkinOf()
			if skin then
				local okSkin, errSkin = pcall(RevealController.SkinBurst, scene, center, s, addAnim, 1.4, skin)
				if not okSkin then
					warn("[RevealController] skin burst: " .. tostring(errSkin))
				end
			end
			RevealController.Banner(scene, tierId, center + UDim2.fromOffset(0, cardBottom + 34 * s), {
				Scale = s, AddAnim = addAnim, ZIndex = 5,
			})
			local title = UIKit.label(scene, {
				Text = odds >= (cfg.GlobalAnnounceAt or 1e9) and "GODLY PULL!" or "INCREDIBLE PULL!",
				AnchorPoint = Vector2.new(0.5, 1), Position = center - UDim2.fromOffset(0, cardTop + 10 * s),
				Size = UDim2.new(0.9, 0, 0, 52 * s), Max = math.floor(44 * s), TextColor3 = UIKit.T.Color.Gold, TextTransparency = 1, ZIndex = 5,
			})
			tween(title, 0.3, { TextTransparency = 0 })
			if rainbow then
				addAnim(function(t)
					if title.Parent then
						title.TextColor3 = UIKit.hue(t, 0.9)
					end
				end)
			end
			local sh = (BC.Shake or {}).cutscene
			if sh and sh > 0 then
				CameraShake.Shake(sh, BC.ShakeTime or 0.6)
			end
			task.delay(hold, settle)
		end

		if plan.Seconds > 0 then
			active.building = true
			local handle = RevealController.BuildupScene(scene, plan, tierId, center, {
				Scale = s, AddAnim = addAnim, RollGui = rollUI, Alive = alive,
			})
			task.delay(plan.Seconds, function()
				if not alive() then
					return
				end
				active.building = false
				handle.Finish()
				local ok, err = pcall(burst)
				if not ok then
					warn("[RevealController] burst: " .. tostring(err))
				end
			end)
		else
			burst()
		end
	end

	showItem = function(result)
		lastResultAt = os.clock()
		local odds = result.EffectiveOdds or result.Chance or 1
		local skipBelow = tonumber(player:GetAttribute("SkipRevealBelow")) or 0
		local mode = odds >= cutsceneAt and "cutscene" or (odds >= glowAt and "glow" or "pop")
		local quiet = odds < skipBelow

		if protected() and RANK[mode] < 3 then
			-- a big reveal is still showing: the badges go into it, this result shows after it settles
			consumeRow()
			pendingItem = result
			AudioController.PlayReveal(result, { Skipped = true })
			return
		end
		if mode == "cutscene" and not quiet then
			cutscene(result, odds, quiet)
			return
		end
		begin(revealSeconds(), RANK[mode])
		fillItem(result)
		pop(quiet)
		consumeRow()
		if not quiet then
			slotFx(tostring(result.Rarity or "Common"), mode)
		end
		AudioController.PlayReveal(result, (quiet or (result.Auto and mode == "pop")) and { Skipped = true } or nil)
		scheduleHide((S.Hold or 0.5) * speedK() + (S.Linger or 1.8))
	end

	-- Luck multipliers roll into the slot like items (user request 2026-12-13): the reel lands on a
	-- Luck card in the multiplier's colour, then the badge joins the row beside the slot.
	local function showMultiplier(result)
		lastResultAt = os.clock()
		local v = result.Multiplier or 2
		if protected() then
			pushBadge(v, false)
			return
		end
		begin(revealSeconds(), 1)
		local def
		for _, m in ipairs(RollMultipliers.List) do
			if m.Multiplier == v then def = m break end
		end
		local color = def and def.Color or UIKit.Green
		contentRainbow = false
		gem.SetColor(color)
		gemColor = color
		standColor(color)
		local label = "x" .. NumberFormat.Short(v) .. " LUCK"
		reelResult = { LuckLabel = label, Chance = def and def.Chance or 2, Rarity = "Common", Multiplier = v }
		RarityText.Apply(oddsLabel, nil)
		oddsLabel.TextColor3 = color
		oddsLabel.Text = def and NumberFormat.Odds(def.Chance) or ""
		nameLabel.Text = label
		tierLine.Visible = false
		vp.Visible = false
		bigIcon.Visible = true
		if bigIcon:IsA("ImageLabel") then
			bigIcon.Image = UIKit.iconImage("Luck")
		end
		pop(false)
		local RL = S.Reel or {}
		local landAfter = math.clamp(revealSeconds() * (RL.TimeFrac or 0.62), RL.MinTime or 0.45, RL.MaxTime or 2) * (RL.LandAt or 0.82)
		task.delay(landAfter + 0.35 * speedK(), function()
			pushBadge(v, false)
		end)
		scheduleHide((S.Hold or 0.5) * speedK() + (S.Linger or 1.8))
	end

	rollResult.OnClientEvent:Connect(function(result)
		if type(result) ~= "table" then
			return
		end
		local ok, err = pcall(function()
			if result.Kind == "Multiplier" then
				showMultiplier(result)
			else
				showItem(result)
			end
		end)
		if not ok then
			warn("[RevealController] " .. tostring(err))
			clear()
		end
	end)

	---------------------------------------------------------------- focus mode (RollUI attribute Focus)
	local function applyFocus()
		local on = rollUI:GetAttribute("Focus") == true
		if on == focusOn then
			return
		end
		focusOn = on
		focusDim.Visible = true
		tween(focusDim, FO.MoveTime or 0.35, { BackgroundTransparency = on and (1 - (FO.Dim or 0.45)) or 1 })
		for _, w in ipairs(wings) do
			w.f.Visible = false -- the stand replaces the old focus wings
		end
		if not zoomed then
			applyHome(FO.MoveTime or 0.35)
		end
		if not on and content.Visible and not zoomed then
			scheduleHide(S.Linger or 1.8)
		end
	end
	rollUI:GetAttributeChangedSignal("Focus"):Connect(applyFocus)
	table.insert(persistent, function(t)
		if focusOn then
			for i, w in ipairs(wings) do
				local o = math.sin(t * 3 + i) * (FO.WingShimmer or 0.06)
				w.f.Position = UDim2.fromScale(0.5 + w.dir * ((FO.WingOffset or 0.95) + o), 0.52)
			end
		end
	end)

	---------------------------------------------------------------- upkeep: visibility, home, chain sync
	local mismatchSince = nil
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		local state = runState:GetAttribute("State")
		local inRun = (state == "Intermission" or state == "Wave") and runState:GetAttribute("Mode") ~= "Lobby"
		anchor.Visible = inRun
		-- keep the home position in step with the HUD / screen size
		if not zoomed and os.clock() > moveUntil then
			local pos, sc = homeTarget()
			local ap = anchor.Position
			if math.abs(ap.Y.Offset - pos.Y.Offset) > 2 or math.abs(ap.Y.Scale - pos.Y.Scale) > 0.005
				or math.abs(ap.X.Scale - pos.X.Scale) > 0.005 or math.abs(anchorScale.Scale - sc) > 0.01 then
				applyHome(0.15)
			end
		end
		-- the badge row follows the server chain (after a respawn / rejoin / missed event)
		local want = tonumber(player:GetAttribute("LuckChain")) or 1
		if pendingBadge or os.clock() - lastResultAt < (BD.ReconcileAfter or 1) then
			mismatchSince = nil
		elseif math.abs(want - rowProduct()) > 0.5 then
			mismatchSince = mismatchSince or os.clock()
			if os.clock() - mismatchSince >= (BD.ReconcileAfter or 1) * 0.5 then
				mismatchSince = nil
				rebuildRow(want)
			end
		else
			mismatchSince = nil
		end
	end)
	rebuildRow(tonumber(player:GetAttribute("LuckChain")) or 1)
	applyFocus()
end

return RevealController
