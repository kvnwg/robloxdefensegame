-- PullCutscene: the two rare-pull cutscenes (D18; brief, plan and review in docs/design-review/roll-cutscene/).
--   SURGE      1 in CutsceneAt .. MegaAt for the player: Jam, Lift-off, Climb, Held Breath, Break, Showcase, Return.
--   CATACLYSM  1 in MegaAt+: the SURGE's first 2.6 s (the Lie), then Fracture, Blackout, Ritual (camera in the world,
--              ground rings and a light column), Implosion, SHATTER, Coronation (a giant copy of the item in the world),
--              Return.
-- RevealController hands a result over with Play(result, ctx) (ctx: the roll slot's hooks, see RevealController).
-- Every time, size, count, sound and haptic is in Data.RollPresentation.Surge / Cataclysm / Banners; the beat times
-- come from Shared.Util.PullMoment, which the server uses too (shield, freeze, knockback, pillar, Auto Roll pause).
-- One cleanup runs on every way out (finish, skip, death, the run ending, the character going, a watchdog) and puts
-- back the camera, FOV, colour, sound, HUD, held ScreenGuis, controls and world parts.
-- Studio only: LocalPlayer attributes CutsceneTimeScale (0.1 = 10x slower) and CutsceneHoldAt (seconds: stop there);
-- setting CutsceneSkip does what a tap does (for tests: the MCP mouse tool takes over the play camera)
-- for screenshots.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local RP = require(Data:WaitForChild("RollPresentation"))
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Rarities = require(Data:WaitForChild("Rarities"))
local Mutations = require(Data:WaitForChild("Mutations"))
local Traits = require(Data:WaitForChild("Traits"))
local Util = RS.Shared:WaitForChild("Util")
local PullMoment = require(Util:WaitForChild("PullMoment"))
local NumberFormat = require(Util:WaitForChild("NumberFormat"))
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local ItemModels = require(Util:WaitForChild("ItemModels"))

local UIKit = require(script.Parent.UIKit)
local RarityText = require(script.Parent.RarityText)
local AudioController = require(script.Parent.AudioController)
local CameraShake = require(script.Parent.CameraShakeController)
local Haptic = require(script.Parent.HapticController)
local PullWorldFx = require(script.Parent.PullWorldFx)
local BagCatch = require(script.Parent.BagCatch)

local PullCutscene = {}

local SU, CA = RP.Surge, RP.Cataclysm
-- the effect images (rings, glows, glints, glass, the cracks; RP.FxImages, drawn by tools/vfx/texgen.py): every ring,
-- crack, spark and glass piece is one of them since the user's 2026-12-19 "it looked super cheap the way the cracks inn
-- the screen looked, and the circle around it looked cheap" (they were drawn with frames and UIStroke outlines)
local FX = RP.FxImages or {}
local player = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local INK = UIKit.T.Color.Ink
local GOLD = UIKit.T.Color.Gold
local DISPLAY = UIKit.Fonts.Display
local RED_SPLIT = Color3.fromRGB(255, 40, 70)
local CYAN_SPLIT = Color3.fromRGB(40, 230, 255)
-- ScreenGuis that stay on while a cutscene plays (every other one is held off, as focus mode does)
local KEEP = {
	TouchGui = true, Freecam = true, BubbleChat = true, DebugPanel = true, LoadingScreen = true, GameOverScreen = true,
	AugmentUI = true, CeremonyUI = true, PhotoUI = true, Controls = true, TooltipUI = false, PullCutsceneProbe = true,
	BagCatchUI = true, -- a pull still flying into its bag button when the next cutscene starts
}

local current = nil -- the running director

---------------------------------------------------------------- small helpers
-- a gui with no safe-area insets, to measure the whole screen in gui coordinates (phones keep guis out of the
-- notch and the rounded corners; the cutscene's dim and letterbox should still reach the screen's edges)
local probe
local function screenRect()
	if not (probe and probe.Parent) then
		local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not pg then return nil end
		probe = Instance.new("ScreenGui")
		probe.Name = "PullCutsceneProbe"
		probe.IgnoreGuiInset = true
		probe.ScreenInsets = Enum.ScreenInsets.None
		probe.ResetOnSpawn = false
		probe.Parent = pg
	end
	local size = probe.AbsoluteSize
	if size.X < 10 or size.Y < 10 then return nil end
	return probe.AbsolutePosition, size
end
task.defer(screenRect)
local clipSaved = {} -- gui -> its ClipToDeviceSafeArea before the first cutscene changed it

local function frame(props, parent)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = WHITE
	for k, v in pairs(props) do
		f[k] = v
	end
	f.Parent = parent
	return f
end

local function image(props, parent)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.BorderSizePixel = 0
	for k, v in pairs(props) do
		i[k] = v
	end
	i.Parent = parent
	return i
end

-- one glass piece of the FxImages.Shards sheet (cells x cells pieces)
local function glassPiece(props, parent)
	local cells = FX.ShardsCells or 2
	local cell = math.random(0, cells * cells - 1)
	props.Image = FX.Shards
	props.ImageRectSize = Vector2.new(256, 256)
	props.ImageRectOffset = Vector2.new(cell % cells, cell // cells) * 256
	return image(props, parent)
end

local function circle(f)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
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

-- An edge-free round glow with no image: a CanvasGroup with a horizontal bell gradient holding a frame with a vertical
-- one; the two multiply into a round falloff (the loading screen's technique).
local function softGlow(parent, color, peak, z)
	local g = Instance.new("CanvasGroup")
	g.Name = "Glow"
	g.BackgroundTransparency = 1
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.Position = UDim2.fromScale(0.5, 0.5)
	g.Size = UDim2.fromScale(1, 1)
	g.ZIndex = z or 1
	local gh = Instance.new("UIGradient")
	gh.Transparency = bellSeq(1)
	gh.Parent = g
	local f = frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BackgroundTransparency = 0, ZIndex = z or 1 }, g)
	local gv = Instance.new("UIGradient")
	gv.Rotation = 90
	gv.Transparency = bellSeq(peak or 0.8)
	gv.Parent = f
	g.Parent = parent
	return g, f
end

local function label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = DISPLAY
	l.TextColor3 = WHITE
	l.TextScaled = true
	l.Text = ""
	for k, v in pairs(props) do
		if k ~= "Stroke" and k ~= "StrokeColor" then
			l[k] = v
		end
	end
	if props.Stroke then
		local st = Instance.new("UIStroke")
		st.Thickness = props.Stroke
		st.Color = props.StrokeColor or INK
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.Parent = l
	end
	l.Parent = parent
	return l
end

local function tierOrder(tierId)
	local t = Rarities.ById[tostring(tierId)]
	return t and t.Order or 1
end

local function tierByOrder(o)
	return Rarities.List[math.clamp(o, 1, #Rarities.List)]
end

local function tierColorOf(o)
	return UIKit.tierColor(tierByOrder(o).Id)
end

local function isStudio()
	return RunService:IsStudio()
end

local function rootOf()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function getControls()
	local ok, controls = pcall(function()
		local ps = player:FindFirstChild("PlayerScripts")
		local pm = ps and ps:FindFirstChild("PlayerModule")
		return pm and require(pm):GetControls()
	end)
	return ok and controls or nil
end

---------------------------------------------------------------- the director
local D = {}
D.__index = D

function D.new(result, ctx, plan)
	local self = setmetatable({}, D)
	self.result, self.ctx, self.plan = result, ctx, plan
	self.kind = plan.Kind
	self.odds = plan.Odds
	self.tierId = tostring(result.Rarity or "Common")
	self.order = tierOrder(self.tierId)
	self.color = UIKit.tierColor(self.tierId)
	self.rainbow = UIKit.isRainbow(self.tierId)
	self.item = ItemCatalog.ById[result.ItemId]
	self.s = ctx.Scale or 1
	self.low = player:GetAttribute("LowFx") == true
	self.shakeOn = player:GetAttribute("CameraShakeOn") ~= false
	self.t = 0
	self.events, self.every, self.tweens, self.parts = {}, {}, {}, {}
	self.heldGuis = {}
	self.faded = {}
	self.conns = {}
	self.cam = workspace.CurrentCamera
	self.saved = {
		Type = self.cam.CameraType, Subject = self.cam.CameraSubject, CFrame = self.cam.CFrame, Fov = self.cam.FieldOfView,
		Hud = player:GetAttribute("HudHidden"),
	}
	self.fov = Instance.new("NumberValue")
	self.fov.Value = self.cam.FieldOfView
	self.sceneUntil = 0 -- os.clock() when the scene's last tween ends (a finished cutscene lets them play out)
	return self
end

-- seconds of cutscene per real second (Studio: CutsceneTimeScale)
function D:scale()
	if isStudio() then
		local v = tonumber(player:GetAttribute("CutsceneTimeScale"))
		if v and v > 0 then
			return v
		end
	end
	return 1
end

function D:At(t, fn)
	table.insert(self.events, { At = t, Fn = fn })
end

function D:After(dt, fn)
	self:At(self.t + dt, fn)
end

function D:Every(fn)
	table.insert(self.every, fn)
	return fn
end

function D:Tw(obj, t, props, style, dir, delay)
	if not obj or not obj.Parent and not obj:IsA("NumberValue") then
		return nil
	end
	local sc = self:scale()
	local x = TweenService:Create(obj, TweenInfo.new(math.max(t, 0) / sc, style or Enum.EasingStyle.Quad,
		dir or Enum.EasingDirection.Out, 0, false, (delay or 0) / sc), props)
	x:Play()
	table.insert(self.tweens, x)
	if self.scene and obj:IsDescendantOf(self.scene) then
		self.sceneUntil = math.max(self.sceneUntil or 0, os.clock() + (math.max(t, 0) + (delay or 0)) / sc)
	end
	if #self.tweens > 400 then
		local keep = {}
		for _, y in ipairs(self.tweens) do
			if y.PlaybackState == Enum.PlaybackState.Playing or y.PlaybackState == Enum.PlaybackState.Paused
				or y.PlaybackState == Enum.PlaybackState.Delayed then
				table.insert(keep, y)
			end
		end
		self.tweens = keep
	end
	return x
end

function D:fire()
	for _ = 1, 6 do
		local due = {}
		for _, e in ipairs(self.events) do
			if not e.Done and e.At <= self.t then
				table.insert(due, e)
			end
		end
		if #due == 0 then
			return
		end
		table.sort(due, function(a, b) return a.At < b.At end)
		for _, e in ipairs(due) do
			if self.dead then
				return
			end
			e.Done = true
			local ok, err = pcall(e.Fn)
			if not ok then
				warn("[PullCutscene] " .. tostring(err))
			end
		end
	end
end

function D:Step(dt)
	if self.dead then
		return
	end
	local hold = isStudio() and tonumber(player:GetAttribute("CutsceneHoldAt")) or nil
	local nt = self.t + dt * self:scale()
	if hold and nt >= hold and self.t <= hold + 0.05 then
		nt = math.max(self.t, hold)
		if not self.held then
			self.held = true
			for _, x in ipairs(self.tweens) do
				if x.PlaybackState == Enum.PlaybackState.Playing or x.PlaybackState == Enum.PlaybackState.Delayed then
					x:Pause() -- a tween still waiting on its delay would otherwise run on during the hold
				end
			end
		end
	elseif self.held then
		self.held = false
		for _, x in ipairs(self.tweens) do
			if x.PlaybackState == Enum.PlaybackState.Paused then
				x:Play()
			end
		end
	end
	local d = self.held and 0 or (nt - self.t)
	self.t = nt
	self:fire()
	for _, fn in ipairs(self.every) do
		local ok, err = pcall(fn, self.t, d)
		if not ok then
			warn("[PullCutscene] frame: " .. tostring(err))
			table.remove(self.every, table.find(self.every, fn))
			break
		end
	end
	if self.camStep then
		local ok, err = pcall(self.camStep, self.t, d)
		if not ok then
			warn("[PullCutscene] camera: " .. tostring(err))
			self.camStep = nil
		end
	end
	if not self.dead and self.fovOn then
		self.cam.FieldOfView = self.fov.Value
	end
end

-- jumps to `to` (a skip): events before it never run
function D:Jump(to)
	for _, e in ipairs(self.events) do
		if e.At < to and not e.Keep then
			e.Done = true
		end
	end
	self.t = math.max(self.t, to)
end

function D:Sound(name, opts)
	AudioController.Play(name, opts)
end

function D:Haptic(name)
	if name then
		pcall(Haptic.Play, name)
	end
end

function D:Shake(mag, t)
	if self.shakeOn and mag and mag > 0 then
		CameraShake.Shake(mag, t or 0.3)
	end
end

-- FOV: absolute target (relative to the saved FOV), tweened; kicks only with Camera shake on
function D:Fov(delta, t, style, dir)
	self.fovOn = true
	self:Tw(self.fov, t, { Value = self.saved.Fov + delta }, style or Enum.EasingStyle.Sine, dir)
end

function D:FovKick(delta, back, rest)
	if not self.shakeOn then
		return
	end
	self.fovOn = true
	self.fov.Value = self.saved.Fov + delta
	self:Fov(rest or 0, back or 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end

---------------------------------------------------------------- layers
function D:Build()
	local gui = self.ctx.Gui
	local s = self.s
	self.scene = frame({ Name = "PullCutscene", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, gui)
	local pos, size = screenRect()
	if pos and gui:IsA("ScreenGui") then
		local off = pos - gui.AbsolutePosition
		if off.Magnitude > 0.5 or (size - gui.AbsoluteSize).Magnitude > 0.5 then
			if clipSaved[gui] == nil then
				clipSaved[gui] = gui.ClipToDeviceSafeArea
			end
			gui.ClipToDeviceSafeArea = false
			self.scene.Position = UDim2.fromOffset(off.X, off.Y)
			self.scene.Size = UDim2.fromOffset(size.X, size.Y)
		end
	end
	self.dim = frame({ Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 1, ZIndex = 1 }, self.scene)
	self.back = frame({ Name = "Back", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, self.scene)
	-- vignette: dark edges from two soft edge gradients (left/right and top/bottom)
	self.vig = {}
	for i, rot in ipairs({ 0, 90 }) do
		local v = frame({ Name = "Vignette" .. i, Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 1, ZIndex = 3 }, self.scene)
		local g = Instance.new("UIGradient")
		g.Rotation = rot
		g.Transparency = nseq({ { 0, 0 }, { 0.22, 0.75 }, { 0.38, 1 }, { 0.62, 1 }, { 0.78, 0.75 }, { 1, 0 } })
		g.Parent = v
		self.vig[i] = v
	end
	self.stage = frame({ Name = "Stage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, self.scene)
	self.text = frame({ Name = "Text", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 7 }, self.scene)
	self.fx = frame({ Name = "Fx", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8 }, self.scene)
	self.flash = frame({ Name = "Flashes", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 9 }, self.scene)
	local h = SU.Letterbox
	self.boxTop = frame({ Name = "LetterTop", Size = UDim2.fromScale(1, h), Position = UDim2.fromScale(0, -h), BackgroundColor3 = BLACK, ZIndex = 10 }, self.scene)
	self.boxBottom = frame({ Name = "LetterBottom", AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromScale(1, h),
		Position = UDim2.fromScale(0, 1 + h), BackgroundColor3 = BLACK, ZIndex = 10 }, self.scene)
	self.cc = Instance.new("ColorCorrectionEffect")
	self.cc.Name = "PullCutsceneCC"
	self.cc.Parent = self.cam
	self.center = UDim2.fromScale(0.5, SU.LiftY)
	local abs = self.scene.AbsoluteSize
	self.vp = (abs.X > 10 and abs.Y > 10) and abs or self.cam.ViewportSize
	self.cpx = Vector2.new(self.vp.X * 0.5, self.vp.Y * SU.LiftY)
	_ = s
end

-- under = true: behind the stage, rings and shards (a tint), else over everything (a white pop)
function D:Flash(color, from, fade, delay, under)
	local f = frame({ Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BackgroundTransparency = from or 0, ZIndex = 1 },
		under and self.back or self.flash)
	self:Tw(f, fade or 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, delay)
	self:After((delay or 0) + (fade or 0.35) + 0.05, function() f:Destroy() end)
	return f
end

-- a shockwave at `pos` (offset px in the scene): FxImages.Ring, a bright rim with a streaked trail inside it, its rim
-- growing from `from` to `to` px across, turning a little and fading. (A UIStroke outline until 2026-12-19, "the circle
-- around it looked cheap"; `thick` is unused since: the rim's width grows with the ring.)
function D:Ring(parent, pos, color, from, to, t, thick, z)
	local k = 1 / (FX.RingRim or 0.88)
	local rot = math.random() * 360
	local r = image({ Name = "Ring", Image = FX.Ring, ImageColor3 = color, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(pos.X, pos.Y), Size = UDim2.fromOffset(from * k, from * k), Rotation = rot, ZIndex = z or 3 }, parent)
	self:Tw(r, t, { Size = UDim2.fromOffset(to * k, to * k), Rotation = rot + 30 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	self:Tw(r, t, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	self:After(t + 0.05, function() r:Destroy() end)
	_ = thick
	return r
end

---------------------------------------------------------------- HUD, other guis, controls
function D:HideHud()
	player:SetAttribute("CutsceneUp", true)
	player:SetAttribute("HudHidden", true)
	pcall(function() UIKit.hideTooltip() end)
end

function D:HoldGuis()
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then return end
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled and g ~= self.ctx.Gui and not KEEP[g.Name] then
			g.Enabled = false
			self.heldGuis[g] = true
		end
	end
end

-- the HUD comes back, the roll bar first, then the rest staggered
function D:ReleaseHud(stagger)
	stagger = stagger or 0.05
	local first, rest = {}, {}
	for g in pairs(self.heldGuis) do
		if g.Parent then
			local now = g.Name == "RollUI" or g.Name == "TouchGui" or g.Name == "Controls" -- with movement, not after
			table.insert(now and first or rest, g)
		end
	end
	table.clear(self.heldGuis)
	for _, g in ipairs(first) do g.Enabled = true end
	if self.controlsOff then -- movement comes back with the HUD
		local c = self.controlsOff
		self.controlsOff = nil
		pcall(function() c:Enable() end)
	end
	player:SetAttribute("CutsceneUp", nil)
	if stagger <= 0 then
		player:SetAttribute("HudHidden", self.saved.Hud)
	else
		task.delay(stagger, function()
			player:SetAttribute("HudHidden", self.saved.Hud)
		end)
	end
	for i, g in ipairs(rest) do
		task.delay(stagger * (i + 1), function()
			if g.Parent then g.Enabled = true end
		end)
	end
end

---------------------------------------------------------------- the orb (the Lie's climb)
function D:MakeOrb()
	local s = self.s
	local size = SU.OrbSize * s
	local holder = frame({ Name = "Orb", AnchorPoint = Vector2.new(0.5, 0.5), Position = self.center,
		Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 5 }, self.stage)
	local sc = Instance.new("UIScale")
	sc.Scale = 0.55
	sc.Parent = holder
	local glowHolder = frame({ Name = "GlowHolder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(2.6, 2.6), BackgroundTransparency = 1, ZIndex = 1 }, holder)
	local _, glowFill = softGlow(glowHolder, self.color, 0.95, 1)
	local outline = circle(frame({ Name = "Outline", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 10 * s, 1, 10 * s), BackgroundColor3 = INK, ZIndex = 2 }, holder))
	local body = circle(frame({ Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 3 }, holder))
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Parent = body
	local rim = Instance.new("UIStroke")
	rim.Thickness = 3 * s
	rim.Color = WHITE
	rim.Transparency = 0.35
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = body
	local gloss = circle(frame({ Name = "Gloss", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.36, 0.24),
		Size = UDim2.fromScale(0.42, 0.22), Rotation = -28, BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, ZIndex = 4 }, holder))
	local q = label(holder, { Name = "Q", Text = "?", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53),
		Size = UDim2.fromScale(0.62, 0.62), ZIndex = 5, Stroke = 3.5 * s })
	local orb = { Holder = holder, Scale = sc, Body = body, Q = q, Glow = glowFill, GlowHolder = glowHolder,
		Outline = outline, Gloss = gloss, Size = size }
	function orb.SetColor(c)
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c:Lerp(WHITE, 0.45)),
			ColorSequenceKeypoint.new(0.55, c),
			ColorSequenceKeypoint.new(1, c:Lerp(BLACK, 0.4)),
		})
		glowFill.BackgroundColor3 = c
		orb.Color = c
	end
	orb.SetColor(self.color)
	return orb
end

-- the colour of each beat: the Lie's 4 climb beats, then (CATACLYSM) the ritual beats, ending on the real tier
function D:Ladder()
	local n = #SU.Beats + (self.kind == "Cataclysm" and #self.plan.Beats or 0)
	local start = math.max(1, self.order - (self.kind == "Cataclysm" and 6 or 3))
	local list = {}
	for i = 1, n do
		list[i] = math.floor(start + (self.order - start) * i / n + 0.5)
	end
	return list
end

---------------------------------------------------------------- 0.00 The Jam
function D:Jam()
	local J = SU.Jam
	local ctx, s = self.ctx, self.s
	if ctx.JamCard then ctx.JamCard() end
	if ctx.FlashRim then ctx.FlashRim(0.02, 0.4) end
	self:Sound(J.Sound)
	self:Haptic(J.Haptic)
	self:Shake(0.35, 0.15)
	AudioController.Moment({ Muffle = J.Muffle, Music = J.MusicVolume, Seconds = 0.25 })
	self:Tw(self.cc, J.DrainTime, { Saturation = J.Saturation, Brightness = J.Brightness })
	-- the card stops dead and judders
	local content = ctx.Content
	local untilT = self.t + J.JudderTime
	if content then
		local home = content.Position
		local fn
		fn = self:Every(function(t)
			if t < untilT then
				local a = J.Judder * (1 - (t - (untilT - J.JudderTime)) / J.JudderTime)
				content.Position = home + UDim2.fromOffset(math.random(-100, 100) / 100 * a, math.random(-100, 100) / 100 * a)
			else
				if content.Position.X.Offset > -1000 then content.Position = home end
				table.remove(self.every, table.find(self.every, fn))
			end
		end)
	end
	-- red and cyan copies of the gem and name shiver apart
	local anchor = ctx.Anchor
	if anchor and self.ctx.RC then
		local copies = {}
		for i, c in ipairs({ RED_SPLIT, CYAN_SPLIT }) do
			local dir = i == 1 and -1 or 1
			local hex = self.ctx.RC.Hexagon(anchor, c, 0.98, 8)
			hex.Position = UDim2.new(0.5, dir * J.SplitPx * 1.5, 0.5, 0)
			for _, b in ipairs(hex:GetChildren()) do
				if b:IsA("Frame") then b.BackgroundTransparency = 0.72 end
			end
			table.insert(copies, hex)
			local nl = ctx.NameLabel
			if nl and nl.Text ~= "" then
				local cl = nl:Clone()
				cl.TextColor3 = c
				cl.TextTransparency = 0.3
				cl.ZIndex = 9
				cl.Position = nl.Position + UDim2.fromOffset(dir * J.SplitPx * 1.5, 0)
				for _, d in ipairs(cl:GetChildren()) do
					if d:IsA("UIStroke") or d:IsA("UIGradient") then d:Destroy() end
				end
				cl.Parent = nl.Parent
				table.insert(copies, cl)
			end
		end
		self:After(J.SplitTime, function()
			for _, c in ipairs(copies) do c:Destroy() end
		end)
	end
	_ = s
end

---------------------------------------------------------------- 0.35 Lift-off
function D:Lift()
	local ctx = self.ctx
	if ctx.Zoom then ctx.Zoom(SU.LiftTime, SU.LiftScale, SU.LiftY) end
	self:HideHud()
	self:Sound(SU.LiftSound)
	local h = SU.Letterbox
	self:Tw(self.boxTop, SU.LiftTime, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Quart)
	self:Tw(self.boxBottom, SU.LiftTime, { Position = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Quart)
	for _, v in ipairs(self.vig) do
		self:Tw(v, SU.LiftTime + 0.2, { BackgroundTransparency = 1 - SU.Vignette })
	end
	self:Tw(self.dim, SU.LiftTime, { BackgroundTransparency = 0.8 })
	self:Fov(SU.Fov, SU.FovTime)
	self:After(SU.LiftTime, function() self:HoldGuis() end)
	_ = h
end

---------------------------------------------------------------- 0.70 The Climb (4 heartbeats)
function D:Climb()
	local ctx, s = self.ctx, self.s
	if ctx.HideSlot then ctx.HideSlot(0.12) end
	self.climb = frame({ Name = "Climb", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, self.stage)
	local orb = self:MakeOrb()
	orb.Holder.Parent = self.climb
	self.orb = orb
	self.ladder = self:Ladder()
	orb.SetColor(tierColorOf(math.max(1, self.ladder[1] - 1)))
	self:Tw(orb.Scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	local biggest = 1 + SU.OrbGrow * (#SU.Beats - 1)
	self.counter = label(self.climb, { Name = "Counter", Text = "", AnchorPoint = Vector2.new(0.5, 0),
		Position = self.center + UDim2.fromOffset(0, orb.Size * 0.5 * biggest * (1 + SU.OrbPunch) + 16 * s), Size = UDim2.fromOffset(420 * s, 40 * s),
		ZIndex = 6, Stroke = 3 * s })
	self:Charge()
	self.counterScale = Instance.new("UIScale")
	self.counterScale.Parent = self.counter
	self:Tw(self.dim, 0.4, { BackgroundTransparency = 1 - SU.ClimbDim })
	AudioController.Moment({ World = SU.WorldVolume, Seconds = 0.4 })
	local riser = GameConfig and (require(Data:WaitForChild("Audio")).Sfx[SU.Riser] or {}) or {}
	local endAt = self.kind == "Cataclysm" and CA.FractureAt or SU.HoldAt
	self:Sound(SU.Riser, { StartAt = math.max(0, (riser.Length or 4) - (endAt - SU.ClimbAt)) })
	-- the orb bobs and its "?" rocks
	self:Every(function(t)
		if orb.Holder.Parent then
			orb.Q.Rotation = math.sin(t * 7) * 8
			orb.GlowHolder.Rotation = t * 20
		end
	end)
	-- the last counter step scrambles: random odds between that step and the item's own (never above them)
	self.counterPlan = self:CounterPlan()
	self:Every(function()
		if self.scramble and self.counter and self.counter.Parent then
			local cp = self.counterPlan
			if cp then
				local lo = cp.Last
				local hi = math.max(lo, math.min(cp.N, lo * 2))
				self.counter.Text = NumberFormat.Odds(lo + (hi - lo) * math.random()) .. "+"
			else
				self.counter.Text = "1 in " .. NumberFormat.Commas(1000 + math.random(0, 999)) .. "+"
			end
		end
	end)
	for i, at in ipairs(SU.Beats) do
		self:At(at, function() self:ClimbBeat(i) end)
	end
end

function D:OrbCenter()
	local orb = self.orb
	return orb.Holder.AbsolutePosition + orb.Holder.AbsoluteSize * 0.5 - self.scene.AbsolutePosition
end

function D:Beat(i, color, strength)
	local orb, s = self.orb, self.s
	if not orb or not orb.Holder.Parent then return end
	strength = strength or 1
	self.beatN = i
	orb.SetColor(color)
	local rest = self.orbRest or 1
	orb.Scale.Scale = rest * (1 + SU.OrbPunch * math.min(1 + 0.25 * (i - 1), 2) * strength)
	self:Tw(orb.Scale, 0.24, { Scale = rest }, Enum.EasingStyle.Quad)
	local pos = self:OrbCenter()
	self:Ring(self.stage, pos, color, orb.Size * rest, orb.Size * rest * SU.RingSize * (0.8 + 0.2 * strength), SU.RingTime, 7 * s, 4)
	local dimRest = self.dimRest or self.dim.BackgroundTransparency
	self.dim.BackgroundTransparency = math.max(0, dimRest - SU.BeatDim)
	self:Tw(self.dim, 0.3, { BackgroundTransparency = dimRest })
	self:FovKick((self.fovRest or SU.Fov) - SU.BeatFovKick * strength, 0.3, self.fovRest or SU.Fov)
end

-- sparks streaming into the orb, faster each beat (the charge-up)
function D:Charge()
	local C = SU.Charge
	local acc = 0
	self.charging = true
	self:Every(function(_, d)
		local orb = self.orb
		if not self.charging or not orb or not orb.Holder.Parent or (self.beatN or 0) < 1 then return end
		acc += d * (C.Rate[math.min(self.beatN, #C.Rate)] or 10) * (self.low and SU.LowFx or 1)
		while acc >= 1 do
			acc -= 1
			local c = self:OrbCenter()
			local r = orb.Size * (self.orbRest or 1) * 0.5 * C.Radius * (0.8 + math.random() * 0.5)
			local a = math.random() * math.pi * 2
			local size = C.Size * self.s * (0.7 + math.random() * 0.7)
			-- a soft spark (FxImages.Glow: a hot core in a bloom, so it is drawn 2.6x the spark's size)
			size *= 2.6
			local f = image({ Name = "Charge", Image = FX.Glow, ImageColor3 = orb.Color:Lerp(WHITE, 0.55), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(c.X + math.cos(a) * r, c.Y + math.sin(a) * r), Size = UDim2.fromOffset(size, size),
				ZIndex = 4 }, self.climb or self.stage)
			local t = C.Time * (0.8 + math.random() * 0.4)
			self:Tw(f, t, { Position = UDim2.fromOffset(c.X, c.Y), Size = UDim2.fromOffset(size * 0.3, size * 0.3) },
				Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			self:After(t, function() f:Destroy() end)
		end
	end)
end

-- The build-up's odds counter counts up to the item's own odds at no Luck, never Luck-adjusted (user request
-- 2026-12-16, "always puit what it would be when u have 0 luck"). The steps climb on a log scale from 1 in 2 to the
-- round number (1, 2 or 5 x 10^k) at or below the item's odds: a SURGE's last step is that number ("1 in 500K+" for a
-- 1 in 700K pull), a CATACLYSM's climb stops a tenth of the way and its roll carries the counter on up to it. The
-- stamp then shows the exact odds. Without a Chance it falls back to the fixed texts in RollPresentation.
local function niceFloor(x)
	if x < 1 then return 1 end
	local e = 10 ^ math.floor(math.log10(x))
	local m = x / e
	return (m >= 5 - 1e-9 and 5 or m >= 2 - 1e-9 and 2 or 1) * e
end

local function twoDigits(x)
	if x < 100 then return math.max(2, math.floor(x + 0.5)) end
	local e = 10 ^ (math.floor(math.log10(x)) - 1)
	return math.floor(x / e + 0.5) * e
end

function D:CounterPlan()
	local n = tonumber(self.result and self.result.Chance)
	if not n or n ~= n or n == math.huge or n < 2 then return nil end
	local top = niceFloor(n)
	local last = self.kind == "Cataclysm" and math.max(2, niceFloor(top / 10)) or top
	local steps = {}
	local weights = SU.CounterSteps or { 0, 0.48, 0.81, 1 }
	for i = 1, #SU.Beats do
		local f = weights[i] or 1
		steps[i] = (i == #SU.Beats) and last or math.min(last, twoDigits(2 * (last / 2) ^ f))
	end
	return { Steps = steps, Last = last, Top = top, N = n }
end

function D:ClimbBeat(i)
	local color = tierColorOf(self.ladder[i])
	self.orbRest = 1 + SU.OrbGrow * (i - 1)
	self.dimRest = 1 - (SU.ClimbDim + SU.BeatDimStep * (i - 1))
	if self.orb then
		local g = 2.6 + SU.GlowGrow * i
		self:Tw(self.orb.GlowHolder, 0.3, { Size = UDim2.fromScale(g, g) })
	end
	self:Beat(i, color, 1)
	local cp = self.counterPlan
	self.counter.Text = cp and (NumberFormat.Odds(cp.Steps[i]) .. (i == #SU.Beats and "+" or "")) or SU.Counter[i]
	self.counter.TextColor3 = WHITE
	self.counterScale.Scale = 1.35
	self:Tw(self.counterScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	self.scramble = i == #SU.Beats
	self:Sound(SU.HeartSound, { Volume = SU.HeartVolumes[i] or 1 })
	self:Sound("CsTick", { Speed = 1.2 + 0.12 * i })
	self:Haptic("Heartbeat")
end

---------------------------------------------------------------- SURGE: 2.60 Held Breath, 2.90 Break
function D:Hold()
	local orb, s = self.orb, self.s
	self.scramble = false
	self.charging = false
	AudioController.Moment({ Music = 0, World = 0, Seconds = 0.06 })
	AudioController.StopSound(SU.Riser)
	if orb then
		local pos = orb.Holder.AbsolutePosition + orb.Holder.AbsoluteSize * 0.5 - self.scene.AbsolutePosition
		-- three rings of light (FxImages.Ring) collapse into the orb
		for i = 1, 3 do
			local d = orb.Size * (2 + i * 0.6) / (FX.RingRim or 0.88)
			local r = image({ Name = "Ring", Image = FX.Ring, ImageColor3 = orb.Color:Lerp(WHITE, 0.25), ImageTransparency = 0.3,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(pos.X, pos.Y), Size = UDim2.fromOffset(d, d),
				Rotation = math.random() * 360, ZIndex = 4 }, self.stage)
			self:Tw(r, 0.22, { Size = UDim2.fromOffset(4, 4), ImageTransparency = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, (i - 1) * 0.03)
			self:After(0.3, function() r:Destroy() end)
		end
		_ = s
		orb.SetColor(WHITE)
		self:Tw(orb.Scale, 0.26, { Scale = 6 / orb.Size }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		self:Tw(orb.Q, 0.12, { TextTransparency = 1 })
		self:Tw(orb.Gloss, 0.12, { BackgroundTransparency = 1 })
		self:Tw(orb.Outline, 0.2, { BackgroundTransparency = 1 })
	end
	if self.counter then
		self:Tw(self.counter, 0.12, { TextTransparency = 1 })
		local st = self.counter:FindFirstChildOfClass("UIStroke")
		if st then self:Tw(st, 0.12, { Transparency = 1 }) end
	end
	self:Tw(self.dim, 0.15, { BackgroundTransparency = 1 - SU.HoldDim })
end

-- glass pieces, glints and a few big soft glows flying past the camera, from `c` (px) (FxImages Shards, Glint, Glow;
-- flat frames until 2026-12-19)
function D:Burst(c, count, big, color, distance)
	local s = self.s
	local vp = self.vp
	local reach = math.max(vp.X, vp.Y) * (distance or SU.Break.Distance)
	local B = SU.Break
	for i = 1, count do
		local a = math.random() * math.pi * 2
		local spark = i % 3 == 0
		local size, f
		local rot = math.random() * 360
		if spark then
			size = (18 + math.random() * 16) * s
			f = image({ Name = "Spark", Image = FX.Glint, ImageColor3 = color:Lerp(WHITE, 0.6), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(c.X, c.Y), Size = UDim2.fromOffset(size, size), Rotation = rot % 45, ZIndex = 2 }, self.fx)
		else
			size = (16 + math.random() ^ 1.5 * 36) * s
			f = glassPiece({ Name = "Shard", ImageColor3 = (i % 4 == 0) and WHITE or color:Lerp(WHITE, 0.35 + math.random() * 0.4),
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c.X, c.Y), Size = UDim2.fromOffset(size, size),
				Rotation = rot, ZIndex = 2 }, self.fx)
		end
		local d = reach * (0.35 + math.random() * 0.65)
		local t = B.Time * (0.6 + math.random() * 0.5)
		local grow = spark and 0.6 or 1.5
		self:Tw(f, t, { Position = UDim2.fromOffset(c.X + math.cos(a) * d, c.Y + math.sin(a) * d), Size = UDim2.fromOffset(size * grow, size * grow),
			Rotation = rot + (spark and 0 or (math.random() - 0.5) * 540) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		self:Tw(f, t * 0.6, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, t * 0.4)
		self:After(t + 0.05, function() f:Destroy() end)
	end
	for _ = 1, big do
		local a = math.random() * math.pi * 2
		local size = (110 + math.random() * 120) * s
		local g = image({ Name = "Blob", Image = FX.Glow, ImageColor3 = color:Lerp(WHITE, 0.3), ImageTransparency = 0.15,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c.X, c.Y), Size = UDim2.fromOffset(size * 0.3, size * 0.3),
			ZIndex = 3 }, self.fx)
		local d = reach * 1.3
		local t = 0.45 + math.random() * 0.2
		self:Tw(g, t, { Position = UDim2.fromOffset(c.X + math.cos(a) * d, c.Y + math.sin(a) * d), Size = UDim2.fromOffset(size * 2.4, size * 2.4),
			ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		self:After(t + 0.05, function() g:Destroy() end)
	end
end

-- god rays turning behind the centre
function D:Rays(color)
	local s = self.s
	local B = SU.Break
	local diag = self.vp.Magnitude * 1.1
	local holder = frame({ Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = self.center,
		Size = UDim2.fromOffset(diag, diag), BackgroundTransparency = 1, ZIndex = 1 }, self.back)
	local sc = Instance.new("UIScale")
	sc.Scale = 0.2
	sc.Parent = holder
	local rays = {}
	local n = math.floor(B.Rays / 2)
	for i = 0, n - 1 do
		local r = frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, (i % 2 == 0 and 70 or 38) * s, 1, 0), Rotation = i * 180 / n,
			BackgroundColor3 = color, BackgroundTransparency = 0.74, ZIndex = 1 }, holder)
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = nseq({ { 0, 1 }, { 0.3, 0.55 }, { 0.47, 0.1 }, { 0.5, 0.05 }, { 0.53, 0.1 }, { 0.7, 0.55 }, { 1, 1 } })
		g.Parent = r
		table.insert(rays, r)
	end
	self:Tw(sc, 0.5, { Scale = 1 }, Enum.EasingStyle.Quart)
	self:Every(function(t)
		if holder.Parent then
			holder.Rotation = (t * B.RaySpeed) % 360
			if self.rainbow then
				for _, r in ipairs(rays) do r.BackgroundColor3 = UIKit.hue(os.clock(), 0.5) end
			end
		end
	end)
	self.rays = holder
	return holder
end

function D:Break()
	local B, s = SU.Break, self.s
	if self.climb then
		self.climb:Destroy()
		self.climb = nil
	end
	self.orb = nil
	self:Flash(WHITE, 0, 0.12)
	self:Flash(self.color, B.Tint or 0.5, 0.6, 0.06, true)
	local c = self.cpx
	self:Ring(self.fx, c, self.color, 40 * s, self.vp.Magnitude * 1.3, B.RingTime, 26 * s, 4)
	self:Burst(c, math.floor(B.Shards * (self.low and SU.LowFx or 1)), self.low and 2 or B.BigShards, self.color)
	self:Rays(self.color)
	self:Shake(B.Shake, B.ShakeTime)
	self:FovKick(B.FovKick, B.FovBack, 0)
	self.cc.Saturation = B.Saturation
	self.cc.Brightness = 0.05
	self:Tw(self.cc, B.SatTime, { Saturation = 0, Brightness = 0 })
	self:Tw(self.dim, 0.35, { BackgroundTransparency = 1 - (B.ShowDim or 0.55) })
	for _, v in ipairs(self.vig) do
		self:Tw(v, 0.35, { BackgroundTransparency = 1 - math.min(1, SU.Vignette * 1.35) })
	end
	for _, name in ipairs(B.Sounds) do
		self:Sound(name)
	end
	AudioController.Moment({ World = 1, Seconds = 0.3 })
	AudioController.PlayReveal(self.result)
	self:Haptic(B.Haptic)
	if self.tierId == "Infinite" and self.ctx.RC then
		pcall(self.ctx.RC.InfiniteTear, self.back, self.center, { Scale = s, AddAnim = function(fn) self:Every(function() fn(os.clock()) end) end, Hold = 1.4, NoShake = not self.shakeOn })
	end
end

---------------------------------------------------------------- the showcase card (SURGE) / the text (CATACLYSM)
-- live 3D model in one ViewportFrame (the only one drawing while the cutscene holds the other guis off, so it turns
-- smoothly; see the ViewportFrame note in CLAUDE.md)
function D:Model(parent, size, pos)
	local item = self.item
	if not item then return nil end
	local ok, model = pcall(ItemModels.Build, item, self.result.Mutation)
	if not ok or not model then return nil end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter")
			or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") then
			d:Destroy()
		end
	end
	local vpf = Instance.new("ViewportFrame")
	vpf.Name = "Model"
	vpf.BackgroundTransparency = 1
	vpf.AnchorPoint = Vector2.new(0.5, 0.5)
	vpf.Position = pos
	vpf.Size = UDim2.fromOffset(size, size)
	vpf.ZIndex = 4
	vpf.ImageTransparency = 1
	vpf.Ambient = Color3.fromRGB(150, 145, 160)
	vpf.LightColor = Color3.fromRGB(255, 244, 228)
	vpf.LightDirection = Vector3.new(-0.6, -1, -0.5)
	local wm = Instance.new("WorldModel")
	wm.Parent = vpf
	local cf, box = model:GetBoundingBox()
	local pivotOffset = cf:Inverse() * model:GetPivot()
	model:PivotTo(CFrame.new() * pivotOffset)
	model.Parent = wm
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local radius = box.Magnitude * 0.5
	local dist = radius / math.tan(math.rad(15)) * 1.08
	camera.CFrame = CFrame.lookAt(Vector3.new(0, radius * 0.32, dist), Vector3.new(0, -radius * 0.05, 0))
	camera.Parent = vpf
	vpf.CurrentCamera = camera
	vpf.Parent = parent
	return { Frame = vpf, Model = model, Offset = pivotOffset,
		Turn = function(yaw) model:PivotTo(CFrame.Angles(0, yaw, 0) * pivotOffset) end }
end

-- the name, stamped in letter by letter; returns the holder
function D:Letters(parent, text, pos, size, maxW, gap, drop, z)
	local s = self.s
	local fontSize = math.floor(size)
	local widths = {}
	local total = 0
	local chars = {}
	for _, cp in utf8.codes(text) do
		table.insert(chars, utf8.char(cp))
	end
	local function measure(sz)
		total = 0
		for i, ch in ipairs(chars) do
			local w
			local ok, v = pcall(function()
				local p = Instance.new("GetTextBoundsParams")
				p.Text = ch == " " and "a" or ch
				p.Font = DISPLAY
				p.Size = sz
				p.Width = 10000
				return TextService:GetTextBoundsAsync(p)
			end)
			w = ok and v.X or sz * 0.62
			if ch == " " then w = sz * 0.3 end
			widths[i] = w
			total += w
		end
	end
	measure(fontSize)
	if total > maxW then
		fontSize = math.max(12, math.floor(fontSize * maxW / total))
		measure(fontSize)
	end
	local holder = frame({ Name = "Letters", AnchorPoint = Vector2.new(0.5, 0.5), Position = pos,
		Size = UDim2.fromOffset(total, fontSize * 1.25), BackgroundTransparency = 1, ZIndex = z or 6 }, parent)
	local x = 0
	for i, ch in ipairs(chars) do
		local w = widths[i]
		if ch ~= " " then
			local l = label(holder, { Text = ch, TextScaled = false, TextSize = fontSize, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, x + w * 0.5, 0.5, -drop * s), Size = UDim2.fromOffset(w + 6, fontSize * 1.3),
				TextTransparency = 1, ZIndex = z or 6, Stroke = math.max(2, fontSize * 0.085) })
			local st = l:FindFirstChildOfClass("UIStroke")
			st.Transparency = 1
			local at = (i - 1) * gap
			local cx = x + w * 0.5
			self:After(at, function()
				self:Tw(l, SU.Show.LetterTime, { Position = UDim2.new(0, cx, 0.5, 0), TextTransparency = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				self:Tw(st, SU.Show.LetterTime * 0.5, { Transparency = 0 })
				self:After(SU.Show.LetterTime * 0.7, function()
					self:Puff(holder, Vector2.new(cx, fontSize * 1.1), fontSize)
					self:Sound(SU.Show.ThudSound, { Volume = 0.8 })
				end)
			end)
		end
		x += w
	end
	return holder, fontSize, total
end

-- a small dust puff where a letter lands
function D:Puff(parent, p, size)
	if self.low then return end
	for k = -1, 1, 2 do
		local d = circle(frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y),
			Size = UDim2.fromOffset(size * 0.18, size * 0.18), BackgroundColor3 = Color3.fromRGB(235, 230, 220),
			BackgroundTransparency = 0.35, ZIndex = 1 }, parent))
		self:Tw(d, 0.3, { Position = UDim2.fromOffset(p.X + k * size * 0.32, p.Y - size * 0.06), Size = UDim2.fromOffset(size * 0.32, size * 0.32),
			BackgroundTransparency = 1 })
		self:After(0.32, function() d:Destroy() end)
	end
end

-- the ribbon over the item: gold, ink outline, a shine sweeping across, slamming in
function D:Ribbon(parent, text, pos, height)
	local s = self.s
	local h = height
	local holder = frame({ Name = "Ribbon", AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(h * 7.2, h),
		BackgroundTransparency = 1, Rotation = -3, ZIndex = 6 }, parent)
	local sc = Instance.new("UIScale")
	sc.Scale = 2.4
	sc.Parent = holder
	local shadow = frame({ Name = "Shadow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6 * s),
		Size = UDim2.new(1, 8 * s, 1, 8 * s), BackgroundColor3 = BLACK, BackgroundTransparency = 0.55, ZIndex = 1 }, holder)
	local outline = frame({ Name = "Outline", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 8 * s, 1, 8 * s), BackgroundColor3 = INK, ZIndex = 2 }, holder)
	local cg = Instance.new("CanvasGroup")
	cg.Name = "Face"
	cg.AnchorPoint = Vector2.new(0.5, 0.5)
	cg.Position = UDim2.fromScale(0.5, 0.5)
	cg.Size = UDim2.fromScale(1, 1)
	cg.BackgroundColor3 = GOLD
	cg.BorderSizePixel = 0
	cg.ZIndex = 3
	cg.Parent = holder
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 140)),
		ColorSequenceKeypoint.new(0.5, GOLD),
		ColorSequenceKeypoint.new(1, UIKit.T.Color.GoldDeep),
	})
	g.Parent = cg
	-- lower lip, darker (the chunky button look)
	frame({ Name = "Lip", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.16),
		BackgroundColor3 = BLACK, BackgroundTransparency = 0.72, ZIndex = 2 }, cg)
	local shine = frame({ Name = "Shine", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.3, 0.5),
		Size = UDim2.new(0, h * 0.9, 2.5, 0), Rotation = 20, BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, ZIndex = 4 }, cg)
	local sg = Instance.new("UIGradient")
	sg.Transparency = nseq({ { 0, 1 }, { 0.5, 0 }, { 1, 1 } })
	sg.Parent = shine
	label(holder, { Name = "Text", Text = text, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromScale(0.92, 0.82), ZIndex = 5, Stroke = 4 * s })
	-- the box fits its text
	local ok, b = pcall(function()
		local p = Instance.new("GetTextBoundsParams")
		p.Text = text
		p.Font = DISPLAY
		p.Size = h * 0.78
		p.Width = 10000
		return TextService:GetTextBoundsAsync(p)
	end)
	if ok then
		holder.Size = UDim2.fromOffset(b.X + h * 1.1, h)
	end
	self:Tw(sc, 0.2, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	self:After(0.18, function()
		self:Shake(0.5, 0.15)
		self:Sound(SU.Show.StampSound, { Volume = 0.7 })
		self:Tw(shine, 0.55, { Position = UDim2.fromScale(1.3, 0.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	end)
	_ = shadow
	_ = outline
	return holder
end

-- the "1 in N" stamp, tilted, slamming in with a flash of light (a four-point glint over a bloom; until 2026-12-19 a
-- ring, which caught mid-growth read as a see-through bubble behind the text: "the circle around it looked cheap")
function D:OddsStamp(parent, pos, size, rotation)
	local s = self.s
	-- the item's own odds at no Luck (user request 2026-12-16); self.odds (for the player's Luck) only plans the moment
	local text = NumberFormat.Odds(tonumber(self.result and self.result.Chance) or self.odds)
	local l = label(parent, { Name = "Odds", Text = text, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos,
		Size = UDim2.fromOffset(size * 6.5, size), Rotation = rotation or SU.Show.OddsRotation, ZIndex = 7, Stroke = math.max(3, size * 0.1) })
	RarityText.Apply(l, self.tierId)
	local sc = Instance.new("UIScale")
	sc.Scale = 2.6
	sc.Parent = l
	l.TextTransparency = 1
	self:Tw(l, 0.1, { TextTransparency = 0 })
	self:Tw(sc, 0.16, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	self:After(0.14, function()
		self:Sound(SU.Show.StampSound)
		self:Haptic("Light")
		self:Shake(0.6, 0.15)
		local p = l.AbsolutePosition + l.AbsoluteSize * 0.5 - self.scene.AbsolutePosition
		-- where the stamp's text ends on the right, the flash sits: a glint catching the light, not a circle
		local tb = l.TextBounds
		local fp = p + Vector2.new(tb.X * 0.42, -tb.Y * 0.18)
		local bloom = image({ Name = "StampBloom", Image = FX.Glow, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(fp.X, fp.Y),
			Size = UDim2.fromOffset(size * 1.2, size * 1.2), ImageColor3 = self.color:Lerp(WHITE, 0.5), ImageTransparency = 0.2, ZIndex = 4 }, self.fx)
		self:Tw(bloom, 0.4, { Size = UDim2.fromOffset(size * 3.4, size * 3.4), ImageTransparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		local star = image({ Name = "StampGlint", Image = FX.Glint, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(fp.X, fp.Y),
			Size = UDim2.fromOffset(size * 0.6, size * 0.6), Rotation = 10, ImageColor3 = WHITE, ZIndex = 8 }, self.fx)
		self:Tw(star, 0.16, { Size = UDim2.fromOffset(size * 2.8, size * 2.8), Rotation = 30 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		self:Tw(star, 0.3, { Size = UDim2.fromOffset(size * 0.4, size * 0.4), Rotation = 55, ImageTransparency = 1 },
			Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.16)
		self:After(0.5, function() bloom:Destroy(); star:Destroy() end)
	end)
	return l
end

function D:Chip(parent, text, color, pos, h)
	local s = self.s
	local chip = frame({ Name = "Chip", AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(h * 4, h),
		BackgroundColor3 = color, ZIndex = 7 }, parent)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, UIKit.T.Radius.M * s)
	c.Parent = chip
	local st = Instance.new("UIStroke")
	st.Thickness = 2.5 * s
	st.Color = INK
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = chip
	local l = label(chip, { Text = text, Position = UDim2.fromScale(0.08, 0.12), Size = UDim2.fromScale(0.84, 0.76), ZIndex = 8, Stroke = 2 * s })
	local ok, b = pcall(function()
		local p = Instance.new("GetTextBoundsParams")
		p.Text = text
		p.Font = DISPLAY
		p.Size = h * 0.7
		p.Width = 10000
		return TextService:GetTextBoundsAsync(p)
	end)
	if ok then chip.Size = UDim2.fromOffset(b.X + h * 0.9, h) end
	local sc = Instance.new("UIScale")
	sc.Scale = 0
	sc.Parent = chip
	self:Tw(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	_ = l
	return chip
end

function D:Chips(parent, y, h)
	local list = {}
	local m = self.result.Mutation and Mutations.ById[self.result.Mutation]
	if m then
		table.insert(list, { string.upper(m.Name) .. "  x" .. tostring(m.Multiplier), m.Color })
	end
	local tr = self.result.Trait and Traits.ById[self.result.Trait]
	if tr then
		table.insert(list, { string.upper(tr.Name), UIKit.T.Color.Panel })
	end
	local gap = 10 * self.s
	local chips = {}
	for i, c in ipairs(list) do
		self:After((i - 1) * 0.08, function()
			chips[i] = self:Chip(parent, c[1], c[2], UDim2.new(0.5, 0, 0, y), h)
			-- side by side, centred
			local total = 0
			for _, ch in pairs(chips) do total += ch.AbsoluteSize.X + gap end
			local x = -total * 0.5
			for k = 1, #list do
				local ch = chips[k]
				if ch then
					ch.Position = UDim2.new(0.5, x + ch.AbsoluteSize.X * 0.5, 0, y)
					x += ch.AbsoluteSize.X + gap
				end
			end
		end)
	end
end

-- sparkles drifting up from the light (or down after the Return)
function D:Sparkles(parent, c, w, h, count, up)
	local s = self.s
	for _ = 1, count do
		local size = (12 + math.random() * 16) * s
		local rot = math.random() * 45
		local f = image({ Name = "Sparkle", Image = FX.Glint, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(c.X + (math.random() - 0.5) * w, c.Y + (math.random() - 0.5) * h),
			Size = UDim2.fromOffset(size * 0.4, size * 0.4), Rotation = rot, ImageColor3 = self.color:Lerp(WHITE, 0.4 + math.random() * 0.6),
			ImageTransparency = 1, ZIndex = 2 }, parent)
		local delay = math.random() * 0.8
		local t = 0.9 + math.random() * 0.8
		local dy = (up and -1 or 1) * (40 + math.random() * 90) * s
		-- it opens, twinkles as it drifts, and closes
		self:Tw(f, 0.2, { ImageTransparency = 0, Size = UDim2.fromOffset(size, size) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, delay)
		self:Tw(f, t, { Position = f.Position + UDim2.fromOffset((math.random() - 0.5) * 30 * s, dy), Rotation = rot + 50 },
			Enum.EasingStyle.Sine, Enum.EasingDirection.Out, delay)
		self:Tw(f, 0.35, { ImageTransparency = 1, Size = UDim2.fromOffset(size * 0.3, size * 0.3) }, nil, nil, delay + t - 0.35)
		self:After(delay + t + 0.05, function() f:Destroy() end)
	end
end

function D:Showcase(k)
	k = k or 1
	local W = SU.Show
	local s, vp = self.s, self.vp
	local card = frame({ Name = "Card", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, self.stage)
	local textHolder = frame({ Name = "CardText", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, self.text)
	self.card, self.cardText = card, textHolder
	local mh = vp.Y * W.ModelHeight
	local cy = vp.Y * SU.LiftY - mh * 0.04
	-- the tier gem the item stands on, and its light
	local glowH = frame({ Name = "Light", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(vp.X * 0.5, cy),
		Size = UDim2.fromOffset(mh * 2.2, mh * 2.2), BackgroundTransparency = 1, ZIndex = 1 }, card)
	local glow = softGlow(glowH, self.color, 0.7, 1)
	glow.GroupTransparency = 1
	self:Tw(glow, 0.3, { GroupTransparency = 0 })
	local gemHolder = frame({ Name = "GemHolder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(vp.X * 0.5, cy + mh * 0.06),
		Size = UDim2.fromOffset(mh * 0.98, mh * 0.98), BackgroundTransparency = 1, ZIndex = 2 }, card)
	local gemSc = Instance.new("UIScale")
	gemSc.Scale = 0.3
	gemSc.Parent = gemHolder
	if self.ctx.RC then
		local gem = self.ctx.RC.Gem(gemHolder, self.color)
		gem.Group.GroupTransparency = 0.25
	end
	self:Tw(gemSc, 0.3 * k, { Scale = 1 }, Enum.EasingStyle.Back)
	-- the item
	local m = self:Model(card, mh, UDim2.fromOffset(vp.X * 0.5, cy + 30 * s))
	if m then
		self:Tw(m.Frame, W.RiseTime * k, { ImageTransparency = 0, Position = UDim2.fromOffset(vp.X * 0.5, cy) }, Enum.EasingStyle.Back)
		local t0 = self.t
		local spin = W.SpinTime * k
		self:Every(function(t)
			if not m.Frame.Parent or m.Flown then return end
			local u = t - t0
			local yaw
			if u < spin then
				local e = 1 - (1 - u / spin) ^ 3
				yaw = -math.pi * 2 * e
			else
				yaw = -math.pi * 2 - math.rad(W.TurnSpeed) * (u - spin)
			end
			m.Turn(yaw + math.rad(20))
		end)
		self.showModel = m
	end
	if self.ctx.RC then
		local style = RP.Tiers[self.tierId] or RP.Tiers.Common
		pcall(self.ctx.RC.Particles, style.Particle, card, UDim2.fromOffset(vp.X * 0.5, cy), self.color, {
			Count = math.floor((style.Count or 12) * (self.low and 0.6 or 1.2)), Scale = s, ZIndex = 3, Rainbow = self.rainbow,
			AddAnim = function(fn) self:Every(function() fn(os.clock()) end) end,
		})
	end
	self:Sparkles(card, Vector2.new(vp.X * 0.5, cy + mh * 0.2), mh * 0.9, mh * 0.5, self.low and 8 or 18, true)
	-- the text: ribbon above, the name, tier, chips below; the odds stamp at the item's top right
	local top = cy - mh * 0.5
	local bottom = cy + mh * 0.5
	local rh = W.RibbonSize * s
	self:After(W.RibbonAt * k, function()
		self:Ribbon(textHolder, self.plan.Banner, UDim2.fromOffset(vp.X * 0.5, math.max(vp.Y * SU.Letterbox + rh * 0.7, top - rh * 0.55)), rh)
	end)
	local nameSize = W.NameSize * s
	local nameY = bottom + nameSize * 0.55
	self:After(W.NameAt * k, function()
		self:Letters(textHolder, self.item and self.item.Name or tostring(self.result.Name), UDim2.fromOffset(vp.X * 0.5, nameY),
			nameSize, vp.X * 0.86, W.LetterGap * k, W.LetterDrop, 6)
	end)
	local tierSize = W.TierSize * s
	local tierY = nameY + nameSize * 0.62 + tierSize * 0.55
	self:After(W.TierAt * k, function()
		local tr = Rarities.ById[self.tierId]
		local l = label(textHolder, { Name = "Tier", Text = string.upper(tr and tr.Id or self.tierId), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(vp.X * 0.5, tierY), Size = UDim2.fromOffset(tierSize * 10, tierSize), ZIndex = 6, Stroke = 2.5 * s })
		RarityText.Apply(l, self.tierId, { Full = true })
		l.TextTransparency = 1
		self:Tw(l, 0.2, { TextTransparency = 0 })
	end)
	local oddsSize = W.OddsSize * s
	self:After(W.OddsAt * k, function()
		local x = math.min(vp.X * 0.5 + mh * 0.62, vp.X - oddsSize * 3.4)
		self:OddsStamp(textHolder, UDim2.fromOffset(x, top + mh * 0.16), oddsSize)
	end)
	local chipH = 26 * s
	self:After(W.ChipsAt * k, function()
		self:Chips(textHolder, tierY + tierSize * 0.5 + chipH * 0.75, chipH)
	end)
end

---------------------------------------------------------------- the Return (both)
-- the card's light flies into its bag button (TURRETS / STRUCTURES), which catches it (Controllers.BagCatch, tuning
-- RollPresentation.BagCatch). BagCatch owns that flight and its tweens: until 2026-12-18 a star and 16 random shards
-- here were the cutscene's own tweens, and the cleanup 0.12 s after the landing cancelled them, so the shards stood
-- frozen on the button for a second ("literally like just a freeze frame of a bunch of lines").
function D:FlyToBag(from, view)
	local ok, err = pcall(BagCatch.Fly, {
		From = self.scene.AbsolutePosition + from, Category = self.result.Category, Tier = self.tierId, View = view,
		Low = self.low, Sound = SU.StarSound, TimeScale = self:scale(),
	})
	if not ok then
		warn("[PullCutscene] bag catch: " .. tostring(err))
	end
end

function D:ReturnCommon(seconds)
	-- the choir's long tail ends with the moment instead of singing on over the game
	AudioController.FadeSound("ChoirSwell", (seconds or 0.6) + 0.4)
	self:Tw(self.boxTop, seconds, { Position = UDim2.fromScale(0, -SU.Letterbox) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	self:Tw(self.boxBottom, seconds, { Position = UDim2.fromScale(0, 1 + SU.Letterbox) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, v in ipairs(self.vig) do
		self:Tw(v, seconds, { BackgroundTransparency = 1 })
	end
	self:Tw(self.dim, seconds, { BackgroundTransparency = 1 })
	if self.rays then
		for _, r in ipairs(self.rays:GetChildren()) do
			if r:IsA("Frame") then self:Tw(r, seconds * 0.8, { BackgroundTransparency = 1 }) end
		end
	end
	self:Tw(self.cc, seconds, { Saturation = 0, Brightness = 0, Contrast = 0 })
	self:Fov(0, seconds)
	self:ReleaseHud(SU.HudStagger)
	if self.ctx.Settle then self.ctx.Settle() end
	self:Sparkles(self.fx, Vector2.new(self.vp.X * 0.5, self.vp.Y * 0.35), self.vp.X * 0.6, self.vp.Y * 0.3, self.low and 8 or 16, false)
end

function D:SurgeReturn()
	local s = self.s
	local from = self.cpx
	-- the item's own picture flies into its bag button (BagCatch takes its drawn ViewportFrame; 2026-12-19, "the splash
	-- on the button was awful"); the rest of the card fades
	local m = self.showModel
	local view = m and m.Frame and m.Frame.Parent and m.Frame or nil
	if m and view then m.Flown = true end
	for _, holder in ipairs({ self.card, self.cardText }) do
		if holder then
			for _, d in ipairs(holder:GetDescendants()) do
				if d == view or (view and d:IsDescendantOf(view)) then
					continue
				elseif d:IsA("TextLabel") then
					self:Tw(d, 0.12, { TextTransparency = 1 })
				elseif d:IsA("ViewportFrame") then
					self:Tw(d, 0.12, { ImageTransparency = 1, Size = UDim2.fromOffset(10, 10) })
				elseif d:IsA("CanvasGroup") then
					self:Tw(d, 0.12, { GroupTransparency = 1 })
				elseif d:IsA("Frame") then
					self:Tw(d, 0.12, { BackgroundTransparency = 1 })
				elseif d:IsA("UIStroke") then
					self:Tw(d, 0.12, { Transparency = 1 })
				end
			end
		end
	end
	self:After(0.13, function()
		if self.card then self.card:Destroy() end
		if self.cardText then self.cardText:Destroy() end
	end)
	self:Flash(WHITE, 0.6, 0.2)
	self:FlyToBag(from, view)
	AudioController.MomentReset(0.8)
	self:ReturnCommon(SU.ReturnTime)
	_ = s
end

---------------------------------------------------------------- CATACLYSM
-- The cracks in the screen (CATACLYSM): FxImages Fissure (a white-hot core) over FissureGlow (its glow in the tier
-- colour), centred on the orb, turned at random and sized to reach the far corners. They snap through their three
-- growth stages (CA.CrackStages), each with a punch, a flare and a knock. Until 2026-12-19 they were chains of thin
-- frames: "it looked super cheap the way the cracks inn the screen looked".
function D:Cracks(c)
	local vp = self.vp
	local far = Vector2.new(math.max(c.X, vp.X - c.X), math.max(c.Y, vp.Y - c.Y)).Magnitude
	local size = far * 2 * 1.04
	local holder = frame({ Name = "Cracks", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c.X, c.Y),
		Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 4 }, self.fx)
	local sc = Instance.new("UIScale")
	sc.Parent = holder
	local rot = math.random() * 360
	local cr = { Holder = holder, Scale = sc, Glow = {}, Core = {}, Stage = 0,
		Rest = { CA.CrackGlow or 0.15, CA.CrackCore or 0 } }
	cr.Now = { cr.Rest[1], cr.Rest[2] }
	for k = 1, 3 do
		cr.Glow[k] = image({ Name = "Glow" .. k, Image = FX.FissureGlow[k], ImageColor3 = self.color, ImageTransparency = 1,
			Size = UDim2.fromScale(1, 1), Rotation = rot, ZIndex = 1 }, holder)
		cr.Core[k] = image({ Name = "Core" .. k, Image = FX.Fissure[k], ImageColor3 = self.color:Lerp(WHITE, 0.8), ImageTransparency = 1,
			Size = UDim2.fromScale(1, 1), Rotation = rot, ZIndex = 2 }, holder)
	end
	for k, at in ipairs(CA.CrackStages or { 0, 0.07, 0.15 }) do
		self:After(at, function()
			if not holder.Parent then return end
			cr.Stage = k
			-- the last stage's glow tween is stopped first: left running, it lit the older stages again under the new
			-- one, and three glows stacked (the heavy violet of 2026-12-19 round 3)
			if cr.GlowTw then cr.GlowTw:Cancel() end
			for j = 1, 3 do
				cr.Glow[j].ImageTransparency = j == k and (CA.CrackSnapGlow or 0.4) or 1
				cr.Core[j].ImageTransparency = j == k and cr.Now[2] or 1
			end
			cr.GlowTw = self:Tw(cr.Glow[k], 0.3, { ImageTransparency = cr.Now[1] })
			sc.Scale = CA.CrackPunch or 1.06
			self:Tw(sc, 0.18, { Scale = 1 }, Enum.EasingStyle.Quad)
			if k > 1 then
				self:Sound("GlassCrack", { Volume = 0.55, Speed = 1 + 0.1 * k })
				self:Shake(0.45, 0.1)
			end
		end)
	end
	self.crack = cr
	return cr
end

-- the cracks fade to (glow, core) transparency over `t` (each from its rest value up by `add`)
function D:CrackFade(addGlow, addCore, t)
	local cr = self.crack
	if not cr or not cr.Holder.Parent then return end
	cr.Now = { math.min(1, cr.Rest[1] + addGlow), math.min(1, cr.Rest[2] + addCore) }
	local k = math.max(cr.Stage, 1)
	self:Tw(cr.Glow[k], t, { ImageTransparency = cr.Now[1] })
	self:Tw(cr.Core[k], t, { ImageTransparency = cr.Now[2] })
end

-- a ritual beat: the cracks' glow flares with the heartbeat
function D:Crawl()
	local cr = self.crack
	if not cr or not cr.Holder.Parent or cr.Stage < 1 then return end
	local g = cr.Glow[cr.Stage]
	g.ImageTransparency = math.max(0, cr.Now[1] - (CA.CrackFlare or 0.35))
	self:Tw(g, 0.35, { ImageTransparency = cr.Now[1] })
end

function D:Fracture()
	local s = self.s
	local orb = self.orb
	self.scramble = false
	AudioController.StopSound(SU.Riser)
	self:Sound("GlassCrack")
	self:Haptic("Knock")
	self:After(CA.Knocks[2] or 0.12, function() self:Haptic("Knock") end)
	self:Shake(0.9, CA.FreezeTime)
	-- the music tape-stops, then goes silent
	AudioController.Moment({ Tape = 0.05, Seconds = CA.TapeStop })
	self:After(CA.TapeStop, function() AudioController.Moment({ Music = 0, Seconds = 0.08 }) end)
	local controls = getControls()
	if controls then
		controls:Disable()
		self.controlsOff = controls
	end
	-- the touch thumbstick, jump and sprint buttons go too: they do nothing until the Return
	local pg = player:FindFirstChild("PlayerGui")
	if pg then
		for _, n in ipairs({ "TouchGui", "Controls" }) do
			local g = pg:FindFirstChild(n)
			if g and g:IsA("ScreenGui") and g.Enabled then
				g.Enabled = false
				self.heldGuis[g] = true
			end
		end
	end
	if orb then
		orb.Scale.Scale = 1.28
		self:Tw(orb.Scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Quad)
		orb.Glow.BackgroundColor3 = WHITE
		self:Tw(orb.Glow, 0.4, { BackgroundColor3 = orb.Color })
		-- the cracks (D:Cracks) start at the orb's centre and run over it
	end
	local c = orb and (orb.Holder.AbsolutePosition + orb.Holder.AbsoluteSize * 0.5 - self.scene.AbsolutePosition) or self.cpx
	self:Cracks(c)
	self:Flash(WHITE, 0.55, 0.18)
	-- the counter rolls on from the climb's last step to the round number at or below the item's own odds (1,000 to
	-- 10,000+ for a 1 in 10K pull), turning to the tier colour and glitching
	local counter = self.counter
	local cp = self.counterPlan
	if counter then
		local t0 = self.t + CA.FreezeTime
		local copies = {}
		for i, col in ipairs({ RED_SPLIT, CYAN_SPLIT }) do
			local cl = counter:Clone()
			cl.TextColor3 = col
			cl.TextTransparency = 0.45
			for _, d in ipairs(cl:GetChildren()) do
				if not d:IsA("UIScale") then d:Destroy() end
			end
			cl.ZIndex = 5
			cl.Parent = counter.Parent
			copies[i] = cl
		end
		local fn
		fn = self:Every(function(t)
			if not counter.Parent then return end
			local u = math.clamp((t - t0) / 0.4, 0, 1)
			local text
			if cp then
				local n = cp.Last * (cp.Top / cp.Last) ^ (u ^ 0.7)
				text = NumberFormat.Odds(u >= 1 and cp.Top or n) .. "+"
			else
				local n = math.floor(1000 + 9000 * u ^ 0.7)
				text = u >= 1 and CA.Counter or ("1 in " .. NumberFormat.Commas(n) .. "+")
			end
			if u < 1 and math.random() < 0.3 then
				text = text:gsub("%d", function(d) return math.random() < 0.3 and string.char(math.random(33, 47)) or d end)
			end
			counter.Text = text
			counter.TextColor3 = WHITE:Lerp(self.color, u)
			for i, cl in ipairs(copies) do
				cl.Text = text
				cl.Position = counter.Position + UDim2.fromOffset((i == 1 and -1 or 1) * (u < 1 and math.random(2, 5) or 2) * s, 0)
			end
			if u >= 1 then
				table.remove(self.every, table.find(self.every, fn))
				self:After(0.25, function() for _, cl in ipairs(copies) do cl:Destroy() end end)
			end
		end)
	end
end

function D:Blackout()
	self:Tw(self.dim, 0.3, { BackgroundTransparency = 1 - CA.BlackoutDim })
	AudioController.Moment({ World = 0.08, Seconds = 0.3 })
	self:Sound("SubDrone")
	-- the cracks stay lit over the black, a little softer
	self:CrackFade(0.2, 0.15, 0.4)
	if self.counter then
		self:Tw(self.counter, 0.3, { TextTransparency = 0.4 })
	end
end

-- the ritual camera: high three-quarter view above the player, orbiting; kept out of terrain, roofs faded locally
function D:RitualCamera()
	local Cm = CA.Camera
	local cam = self.cam
	local root = rootOf()
	if not root then return end
	cam.CameraType = Enum.CameraType.Scriptable
	local P0 = root.Position
	local rel = self.saved.CFrame.Position - P0
	local yaw0 = math.atan2(rel.X, rel.Z)
	local start = cam.CFrame
	local t0 = self.t
	self.camKick = 1
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local function exclude()
		local ex = { player.Character, workspace:FindFirstChild("PullFx") }
		local enemies = workspace:FindFirstChild("Enemies")
		if enemies then table.insert(ex, enemies) end
		params.FilterDescendantsInstances = ex
	end
	exclude()
	local nextFade = 0
	self.camStep = function(t)
		local r = rootOf()
		local P = r and r.Position or P0
		local u = t - t0
		local yaw = yaw0 + math.rad(Cm.Orbit) * u
		local back = Cm.Back * self.camKick
		local up = Cm.Up * self.camKick
		local focus = P + Vector3.new(0, 2, 0)
		local want = P + Vector3.new(math.sin(yaw) * back, up, math.cos(yaw) * back)
		local hit = workspace:Raycast(focus, want - focus, params)
		if hit and hit.Instance and hit.Instance:IsA("Terrain") then
			want = hit.Position + (focus - want).Unit * 1.5
		end
		local look = CFrame.lookAt(want, focus)
		local w = math.clamp(u / Cm.WhipTime, 0, 1)
		local e = w < 1 and (1 - (1 - w) ^ 3) or 1
		cam.CFrame = e < 1 and start:Lerp(look, e) or look
		-- roofs between the camera and the player fade for this client only
		if t >= nextFade then
			nextFade = t + 0.1
			local from = cam.CFrame.Position
			local ex = {}
			for _ = 1, 4 do
				local p2 = RaycastParams.new()
				p2.FilterType = Enum.RaycastFilterType.Exclude
				local list = { player.Character, workspace:FindFirstChild("PullFx"), workspace:FindFirstChild("Enemies") }
				for _, x in ipairs(ex) do table.insert(list, x) end
				p2.FilterDescendantsInstances = list
				local h = workspace:Raycast(from, focus - from, p2)
				if not h or not h.Instance or h.Instance:IsA("Terrain") then break end
				local model = h.Instance:FindFirstAncestorOfClass("Model") or h.Instance
				table.insert(ex, model)
				for _, d in ipairs(model:IsA("BasePart") and { model } or model:GetDescendants()) do
					if d:IsA("BasePart") and not self.faded[d] then
						self.faded[d] = d.LocalTransparencyModifier
						d.LocalTransparencyModifier = 0.8
					end
				end
			end
		end
	end
end

function D:Ritual()
	local s = self.s
	local orb = self.orb
	self:RitualCamera()
	self.dimRest = 1 - CA.DimRitual
	self:Tw(self.dim, 0.45, { BackgroundTransparency = self.dimRest })
	self:Tw(self.cc, 0.5, { Saturation = CA.RitualSaturation or 0, Brightness = 0 })
	local orbScale = CA.RitualOrbScale or 0.72
	self.orbRest = orbScale
	self.fovRest = CA.Camera.Fov - self.saved.Fov
	if orb then
		self:Tw(orb.Holder, 0.5, { Position = UDim2.fromScale(0.5, 0.24) }, Enum.EasingStyle.Quart)
		self:Tw(orb.Scale, 0.5, { Scale = orbScale }, Enum.EasingStyle.Quart)
		self:Tw(orb.GlowHolder, 0.5, { Size = UDim2.fromScale(3.6, 3.6) })
		self:Fov(self.fovRest, 0.45)
	end
	if self.counter then
		local below = SU.OrbSize * s * orbScale * 0.5 * (1 + SU.OrbPunch * 2) + 12 * s
		local target = UDim2.new(0.5, 0, 0.24, below)
		self:Tw(self.counter, 0.4, { Position = target, TextTransparency = 0 }, Enum.EasingStyle.Quart)
		local b = self.counter.TextBounds
		local pill = frame({ Name = "CounterPill", AnchorPoint = Vector2.new(0.5, 0), Position = self.counter.Position,
			Size = UDim2.fromOffset(b.X + 28 * s, self.counter.AbsoluteSize.Y + 6 * s), BackgroundColor3 = INK, BackgroundTransparency = 1,
			ZIndex = 5 }, self.counter.Parent)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = pill
		pill.Position = self.counter.Position - UDim2.fromOffset(0, 3 * s)
		self:Tw(pill, 0.4, { Position = target - UDim2.fromOffset(0, 3 * s), BackgroundTransparency = 0.3 }, Enum.EasingStyle.Quart)
		self.counterPill = pill
	end
	self:CrackFade(CA.RitualCracks or 0.6, CA.RitualCracks or 0.6, 0.4)
	local root = rootOf()
	if root then
		local startColor = tierColorOf(self.ladder[#SU.Beats] or self.order)
		self.pillar = PullWorldFx.Pillar(root.Position, startColor)
		self.pillar:Rise()
	end
	-- the riser's hard stop lands on the implosion; the choir builds under it
	local riser = require(Data:WaitForChild("Audio")).Sfx[SU.Riser] or {}
	self:Sound(SU.Riser, { StartAt = math.max(0, (riser.Length or 4) - (self.plan.ImplodeAt - self.plan.RitualAt)) })
	self:After(self.plan.RitualSeconds * 0.35, function() self:Sound("ChoirSwell", { Volume = 0.45 }) end)
	-- beats (a tease flickers the colour above the real tier and back)
	local nb = #self.plan.Beats
	local teaseAt = {}
	local slots = {}
	for i = 2, nb - 1 do table.insert(slots, i) end
	for _ = 1, math.min(self.plan.Teases, #slots) do
		local k = table.remove(slots, math.random(1, #slots))
		teaseAt[k] = true
	end
	local maxOrder = #Rarities.List
	for i, at in ipairs(self.plan.Beats) do
		self:At(at, function()
			local strength = 0.75 + 0.5 * i / nb
			local o = self.ladder[#SU.Beats + i] or self.order
			local col = tierColorOf(o)
			self:Beat(#SU.Beats + i, col, strength)
			if self.pillar then
				self.pillar:SetColor(col)
				self.pillar:Beat(strength)
			end
			self:Crawl()
			self.camKick = 1 - CA.Camera.KickCloser * i
			self:Sound(SU.HeartSound, { Volume = 0.9 + 0.5 * i / nb })
			self:Haptic(i >= nb - 1 and "BeatStrong" or "Heartbeat")
			if teaseAt[i] and self.order < maxOrder and self.orb then
				local up = tierColorOf(math.min(maxOrder, self.order + math.random(1, 2)))
				self:After(0.07, function()
					if self.orb then self.orb.SetColor(up) end
					if self.pillar then self.pillar:SetColor(up) end
					self.orb.Q.Text = "?!"
					self:Sound("TeaseTick", { Speed = 1.5 })
				end)
				self:After(0.2, function()
					if self.orb then
						self.orb.SetColor(col)
						self.orb.Q.Text = "?"
					end
					if self.pillar then self.pillar:SetColor(col) end
				end)
			end
		end)
	end
end

function D:Implode()
	local orb = self.orb
	self.charging = false
	AudioController.StopSound("SubDrone")
	AudioController.StopSound("ChoirSwell")
	AudioController.StopSound(SU.Riser)
	AudioController.Moment({ World = 0, Seconds = 0.05 })
	self:Sound("Ringing")
	if self.pillar then
		self.pillar:SetColor(self.color)
		self.pillar:Implode(0.42)
	end
	if orb then
		orb.SetColor(WHITE)
		self:Tw(orb.Scale, 0.4, { Scale = 6 / orb.Size }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		self:Tw(orb.Q, 0.15, { TextTransparency = 1 })
		self:Tw(orb.Gloss, 0.15, { BackgroundTransparency = 1 })
		self:Tw(orb.Outline, 0.3, { BackgroundTransparency = 1 })
	end
	if self.counter then
		self:Tw(self.counter, 0.2, { TextTransparency = 1 })
		local st = self.counter:FindFirstChildOfClass("UIStroke")
		if st then self:Tw(st, 0.2, { Transparency = 1 }) end
	end
	if self.counterPill then
		self:Tw(self.counterPill, 0.2, { BackgroundTransparency = 1 })
	end
	-- the cracks light up full again as the screen goes black: the glass is about to go
	self:CrackFade(0, 0, 0.35)
	self:Tw(self.dim, 0.35, { BackgroundTransparency = 0.03 })
	self.camKick = 0.8
end

-- The SHATTER: the cracks blow out and the glass flies at the camera and falls (FxImages Shards; until 2026-12-19 the
-- dark screen came apart in flat panes, "the shatter after them" in the user's cracks line). The pieces start along the
-- cracks, fly out from the orb's spot, spin, grow as they come at the camera, fall and fade.
function D:Glass()
	local S, s, vp = CA.Shatter, self.s, self.vp
	local n = math.floor((S.Glass or 34) * (self.low and SU.LowFx or 1))
	local reach = vp.Magnitude * 0.5
	local sz, sp = S.GlassSize or { 46, 150 }, S.Speed or { 420, 1250 }
	local pieces = {}
	for i = 1, n do
		local a = math.random() * math.pi * 2
		local r0 = reach * 0.85 * math.random() ^ 0.8
		local p = self.cpx + Vector2.new(math.cos(a), math.sin(a)) * r0
		local size = (sz[1] + (sz[2] - sz[1]) * math.random() ^ 1.7) * s
		local f = glassPiece({ Name = "Glass", ImageColor3 = self.color:Lerp(WHITE, 0.4 + math.random() * 0.45),
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(size, size),
			Rotation = math.random() * 360, ZIndex = (i % 3 == 0) and 3 or 1 }, self.fx)
		local v = Vector2.new(math.cos(a), math.sin(a)) * (sp[1] + (sp[2] - sp[1]) * math.random()) * s
			+ Vector2.new(0, -(S.Lift or 220) * s * math.random())
		table.insert(pieces, { F = f, P = p, V = v, R = (math.random() - 0.5) * 520, Rot = f.Rotation, W = size,
			G = (S.Grow or 0.9) * (0.5 + math.random()) })
	end
	local t0 = self.t
	local life = S.Life or 0.95
	local fn
	fn = self:Every(function(t, dt)
		local u = t - t0
		for _, pc in ipairs(pieces) do
			if pc.F.Parent then
				pc.V += Vector2.new(0, (S.Gravity or 1500) * s) * dt
				pc.P += pc.V * dt
				pc.Rot += pc.R * dt
				local w = pc.W * (1 + pc.G * u)
				pc.F.Position = UDim2.fromOffset(pc.P.X, pc.P.Y)
				pc.F.Rotation = pc.Rot
				pc.F.Size = UDim2.fromOffset(w, w)
				pc.F.ImageTransparency = math.clamp((u - life * 0.45) / (life * 0.55), 0, 1)
			end
		end
		if u > life then
			for _, pc in ipairs(pieces) do pc.F:Destroy() end
			table.remove(self.every, table.find(self.every, fn))
		end
	end)
	-- the cracks blow out white and are gone: only the crisp lines fly apart with the glass (the glow went in the same
	-- moment; blown up with them it was a blurry violet smear over the whole screen, 2026-12-19 round 3)
	local cr = self.crack
	self.crack = nil
	if cr and cr.Holder.Parent then
		local k = math.max(cr.Stage, 1)
		self:Tw(cr.Glow[k], 0.06, { ImageTransparency = 1 })
		cr.Core[k].ImageColor3 = WHITE
		cr.Core[k].ImageTransparency = 0
		local ft = S.CrackFade or 0.22
		self:Tw(cr.Scale, ft, { Scale = S.CrackBlow or 1.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		self:Tw(cr.Core[k], ft, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		self:After(ft + 0.05, function() cr.Holder:Destroy() end)
	end
end

function D:Shatter()
	local S, s = CA.Shatter, self.s
	if self.climb then
		self.climb:Destroy()
		self.climb = nil
	end
	self.orb = nil
	self.dim.BackgroundTransparency = 1
	self:Glass()
	self:Flash(WHITE, 0, 0.14)
	self:Flash(self.color, S.Tint or 0.5, 0.6, 0.09, true)
	self:Ring(self.fx, self.cpx, self.color, 40 * s, self.vp.Magnitude * 1.4, 0.6, 30 * s, 4)
	self:Burst(self.cpx, math.floor(SU.Break.Shards * (self.low and SU.LowFx or 1)), self.low and 2 or 6, self.color, 0.9)
	self:Shake(S.Shake, S.ShakeTime)
	self:FovKick(CA.Camera.Fov - self.saved.Fov + S.FovKick, 0.7, CA.Camera.Fov - self.saved.Fov)
	self.cc.Saturation = 0.4
	self.cc.Brightness = 0.08
	self:Tw(self.cc, 1.2, { Saturation = 0.12, Brightness = 0 })
	for _, v in ipairs(self.vig) do
		self:Tw(v, 0.5, { BackgroundTransparency = 1 - SU.Vignette * 0.6 })
	end
	AudioController.StopSound("Ringing")
	AudioController.Moment({ World = 1, Seconds = 0.2 })
	for _, name in ipairs(S.Sounds) do
		self:Sound(name)
	end
	AudioController.PlayReveal(self.result)
	self:Haptic(S.Haptic)
	if self.pillar then self.pillar:Shatter() end
	if self.tierId == "Infinite" and self.ctx.RC then
		pcall(self.ctx.RC.InfiniteTear, self.back, self.center, { Scale = s, AddAnim = function(fn) self:Every(function() fn(os.clock()) end) end, Hold = 2.2, NoShake = not self.shakeOn })
	end
end

function D:Coronation()
	local G, s, vp = CA.Coronation, self.s, self.vp
	if self.pillar then
		self.pillar:Thin(G.PillarWidth or 0.12, 0.4)
	end
	local root = rootOf()
	if root and self.item then
		self.giant = PullWorldFx.Giant(self.item, self.result.Mutation, root.Position, self.color)
		if self.giant then
			self.giant:Build(G.BuildTime)
			-- the camera arcs round it from low down, looking up
			local cam = self.cam
			local center, size = self.giant.Center, self.giant.Size
			local radius = math.max(size.X, size.Y, size.Z) * G.CamRadius + 16
			local from = cam.CFrame
			local rel = from.Position - center
			local yaw0 = math.atan2(rel.X, rel.Z)
			local t0 = self.t
			local dur = CA.CoronationTime
			self.camStep = function(t)
				local u = math.clamp((t - t0) / dur, 0, 1)
				local yaw = yaw0 + math.rad(G.CamArc) * (1 - (1 - u) ^ 2)
				local pos = center + Vector3.new(math.sin(yaw) * radius, size.Y * G.CamLow, math.cos(yaw) * radius)
				local look = CFrame.lookAt(pos, center + Vector3.new(0, size.Y * 0.08, 0))
				local w = math.clamp((t - t0) / 0.45, 0, 1)
				cam.CFrame = w < 1 and from:Lerp(look, 1 - (1 - w) ^ 3) or look
			end
		end
	end
	-- the text: ribbon up top, name / tier / odds / Luck along the bottom
	local textHolder = frame({ Name = "CardText", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, self.text)
	self.cardText = textHolder
	local band = frame({ Name = "Band", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1 - SU.Letterbox, 1),
		Size = UDim2.new(1, 0, G.Band or 0.4, 0), BackgroundColor3 = BLACK, BackgroundTransparency = 1, ZIndex = 1 }, textHolder)
	local bg = Instance.new("UIGradient")
	bg.Rotation = 90
	bg.Transparency = nseq({ { 0, 1 }, { 0.45, 0.45 }, { 1, 0 } })
	bg.Parent = band
	self:Tw(band, 0.4, { BackgroundTransparency = 1 - (G.BandDim or 0.55) })
	local W = SU.Show
	local rh = W.RibbonSize * s * 1.1
	self:Ribbon(textHolder, self.plan.Banner, UDim2.fromOffset(vp.X * 0.5, vp.Y * SU.Letterbox + rh * 0.9), rh)
	local bottom = vp.Y * (1 - SU.Letterbox) - 8 * s
	local luckH = 20 * s
	local oddsSize = W.OddsSize * s * 1.05
	local tierSize = W.TierSize * s
	local nameSize = W.NameSize * s * 1.3
	local luckY = bottom - luckH * 0.5
	local oddsY = luckY - luckH * 0.5 - oddsSize * 0.6
	local tierY = oddsY - oddsSize * 0.6 - tierSize * 0.55
	local nameY = tierY - tierSize * 0.55 - nameSize * 0.55
	self:After(0.12, function()
		self:Letters(textHolder, self.item and self.item.Name or tostring(self.result.Name), UDim2.fromOffset(vp.X * 0.5, nameY),
			nameSize, vp.X * 0.9, W.LetterGap * 1.2, W.LetterDrop * 1.5, 6)
	end)
	self:After(0.5, function()
		local tr = Rarities.ById[self.tierId]
		local l = label(textHolder, { Name = "Tier", Text = string.upper(tr and tr.Id or self.tierId), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(vp.X * 0.5, tierY), Size = UDim2.fromOffset(tierSize * 10, tierSize), ZIndex = 6, Stroke = 2.5 * s })
		RarityText.Apply(l, self.tierId, { Full = true })
		l.TextTransparency = 1
		self:Tw(l, 0.2, { TextTransparency = 0 })
	end)
	self:After(0.68, function()
		local st = self:OddsStamp(textHolder, UDim2.fromOffset(vp.X * 0.5, oddsY), oddsSize, -6)
		self:After(0.16, function()
			local p = st.AbsolutePosition + st.AbsoluteSize * 0.5 - self.scene.AbsolutePosition
			self:Burst(p, self.low and 10 or 22, 0, self.color, 0.22)
		end)
	end)
	self:After(0.9, function()
		local luck = tonumber(self.result.LuckUsed) or 1
		local l = label(textHolder, { Name = "Luck", Text = "with x" .. NumberFormat.Short(luck) .. " Luck", AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(vp.X * 0.5, luckY), Size = UDim2.fromOffset(luckH * 14, luckH), ZIndex = 6, Stroke = 2 * s,
			FontFace = UIKit.Fonts.Bold, TextColor3 = UIKit.T.Color.TextDim, TextTransparency = 1 })
		self:Tw(l, 0.25, { TextTransparency = 0 })
	end)
	self:Confetti(math.floor(G.Confetti * (1 + self.plan.K) * (self.low and SU.LowFx or 1)))
end

function D:Confetti(n)
	local s, vp = self.s, self.vp
	local cols = { self.color, self.color:Lerp(WHITE, 0.5), WHITE, GOLD, self.color:Lerp(BLACK, 0.25) }
	local pieces = {}
	for i = 1, n do
		local f = frame({ Name = "Confetti", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(math.random() * vp.X, -20 * s - math.random() * vp.Y * 0.5),
			Size = UDim2.fromOffset((6 + math.random() * 4) * s, (11 + math.random() * 6) * s), Rotation = math.random() * 360,
			BackgroundColor3 = self.rainbow and UIKit.hue(i * 0.13, 1) or cols[(i % #cols) + 1], ZIndex = 3 }, self.fx)
		table.insert(pieces, { F = f, X = f.Position.X.Offset, Y = f.Position.Y.Offset, V = (220 + math.random() * 220) * s,
			Sw = math.random() * 6, R = (math.random() - 0.5) * 500 })
	end
	local t0 = self.t
	local fn
	fn = self:Every(function(t, dt)
		local u = t - t0
		local alive = false
		for _, p in ipairs(pieces) do
			if p.F.Parent then
				p.Y += p.V * dt
				p.F.Position = UDim2.fromOffset(p.X + math.sin(u * 3 + p.Sw) * 18 * s, p.Y)
				p.F.Rotation += p.R * dt
				if p.Y > vp.Y + 30 then p.F:Destroy() else alive = true end
			end
		end
		if not alive or u > 4 then
			for _, p in ipairs(pieces) do p.F:Destroy() end
			table.remove(self.every, table.find(self.every, fn))
		end
	end)
end

function D:CataclysmReturn()
	local seconds = CA.ReturnTime
	local from = self.cpx
	if self.giant then
		local c = self.giant:Collapse(0.22)
		local sp, on = self.cam:WorldToViewportPoint(c)
		if on then from = Vector2.new(sp.X, sp.Y) end
		self.giant = nil
	end
	if self.cardText then
		for _, d in ipairs(self.cardText:GetDescendants()) do
			if d:IsA("TextLabel") then self:Tw(d, 0.15, { TextTransparency = 1 })
			elseif d:IsA("CanvasGroup") then self:Tw(d, 0.15, { GroupTransparency = 1 })
			elseif d:IsA("Frame") then self:Tw(d, 0.15, { BackgroundTransparency = 1 })
			elseif d:IsA("UIStroke") then self:Tw(d, 0.15, { Transparency = 1 }) end
		end
		local ct = self.cardText
		self:After(0.16, function() ct:Destroy() end)
	end
	self:After(0.2, function() self:FlyToBag(from) end)
	-- the camera glides back to where it was, then hands back to the player's camera
	local cam = self.cam
	local start = cam.CFrame
	local t0 = self.t
	self.camStep = function(t)
		local u = math.clamp((t - t0) / seconds, 0, 1)
		cam.CFrame = start:Lerp(self.saved.CFrame, 1 - (1 - u) ^ 3)
	end
	-- the music tape-starts again
	AudioController.Moment({ Music = 1, Tape = 0.2, Seconds = 0 })
	AudioController.Moment({ Tape = 1, Muffle = false, Seconds = CA.TapeStart })
	self:ReturnCommon(seconds)
	if self.pillar then
		self.pillar:Thin(0.06, 0.4, 0.6)
		self.pillar:Linger((GameConfig.Reveal.Moment or {}).PillarLinger or 4)
		self.pillar = nil
	end
end

---------------------------------------------------------------- schedule
function D:ScheduleLie()
	self:At(0, function() self:Jam() end)
	self:At(SU.LiftAt, function() self:Lift() end)
	self:At(SU.ClimbAt, function() self:Climb() end)
end

function D:ScheduleSurge()
	self:ScheduleLie()
	self:At(SU.HoldAt, function() self:Hold() end)
	self:At(SU.BreakAt, function() self:Break() end)
	self:At(SU.ShowAt, function() self:Showcase(1) end)
	self:At(SU.ReturnAt, function() self:SurgeReturn() end)
	self.length = SU.Length
	self.skipFrom = SU.SkipFrom
	self.skip = function()
		-- straight to the Break, then a short Showcase
		if self.skipped or self.t >= SU.BreakAt then return end
		self.skipped = true
		AudioController.StopSound(SU.Riser)
		local now = self.t
		self:Jump(math.max(now, SU.LiftAt + SU.LiftTime))
		-- what the Lie would have set up by now
		if not player:GetAttribute("CutsceneUp") then self:Lift() end
		for _, e in ipairs(self.events) do e.Done = true end
		self:Break()
		local base = self.t
		self:At(base + 0.22, function() self:Showcase(SU.SkipShow / (SU.ReturnAt - SU.ShowAt)) end)
		self:At(base + 0.22 + SU.SkipShow, function() self:SurgeReturn() end)
		self.length = base + 0.22 + SU.SkipShow + SU.ReturnTime
		self:At(self.length, function() self:Finish() end)
	end
end

function D:ScheduleCataclysm()
	local p = self.plan
	self:ScheduleLie()
	self:At(CA.FractureAt, function() self:Fracture() end)
	self:At(p.BlackoutAt, function() self:Blackout() end)
	self:At(p.RitualAt, function() self:Ritual() end)
	self:At(p.ImplodeAt, function() self:Implode() end)
	self:At(p.ShatterAt, function() self:Shatter() end)
	self:At(p.CoronationAt, function() self:Coronation() end)
	self:At(p.ReturnAt, function() self:CataclysmReturn() end)
	self.length = p.Length
	self.skipFrom = p.ShatterAt
	self.skip = function()
		-- only from the Shatter on: straight to the Return
		if self.skipped or self.t >= p.ReturnAt then return end
		self.skipped = true
		-- (<=: the Return scheduled at ReturnAt is run here; with < it fired again on the next step, so a skipped
		-- CATACLYSM flew the item into its bag button twice, found 2026-12-19)
		for _, e in ipairs(self.events) do
			if e.At <= p.ReturnAt then e.Done = true end
		end
		self.t = p.ReturnAt
		self:CataclysmReturn()
	end
end

---------------------------------------------------------------- finish / cleanup
function D:Finish()
	self:Cleanup(false)
end

-- puts everything back; `abrupt` = something cut the cutscene short (death, run end, watchdog)
function D:Cleanup(abrupt)
	if self.dead then return end
	self.dead = true
	for _, c in ipairs(self.conns) do
		c:Disconnect()
	end
	pcall(RunService.UnbindFromRenderStep, RunService, "PullCutsceneCam")
	-- a cutscene that ran to its end lets the tweens in its scene finish (the Return's sparkles, rings and fades) and
	-- removes the scene after the last; cancelling them froze whatever was still moving (user 2026-12-18). Tweens on
	-- anything else (FOV, colour, the world) stop now, as before.
	local sc = self.scene
	for _, x in ipairs(self.tweens) do
		local inst = x.Instance
		if abrupt or not (sc and inst and inst:IsDescendantOf(sc)) then
			pcall(function() x:Cancel() end)
		end
	end
	local cam = self.cam
	if cam.CameraType == Enum.CameraType.Scriptable and self.saved.Type ~= Enum.CameraType.Scriptable then
		cam.CameraType = self.saved.Type
		cam.CameraSubject = self.saved.Subject
		if abrupt then cam.CFrame = self.saved.CFrame end
	end
	cam.FieldOfView = self.saved.Fov
	self.fov:Destroy()
	if self.cc then self.cc:Destroy() end
	for part, ltm in pairs(self.faded) do
		if part.Parent then part.LocalTransparencyModifier = ltm end
	end
	if self.controlsOff then
		pcall(function() self.controlsOff:Enable() end)
	end
	for _, n in ipairs({ SU.Riser, "SubDrone", "Ringing", "ChoirSwell" }) do
		if abrupt then AudioController.StopSound(n) end
	end
	AudioController.MomentReset(abrupt and 0.3 or 0.8)
	if next(self.heldGuis) or player:GetAttribute("CutsceneUp") then
		self:ReleaseHud(0)
	end
	if self.giant then self.giant:Destroy() end
	if self.pillar then
		if abrupt then self.pillar:Destroy() else self.pillar:Linger(4) end
	end
	if self.scene then
		local gui = self.ctx.Gui
		local linger = abrupt and 0 or math.clamp((self.sceneUntil or 0) - os.clock() + 0.05, 0.3, 3)
		task.delay(linger, function()
			sc:Destroy() -- after its last tween
			-- give the safe-area clip back unless a newer cutscene has the gui now
			if gui and clipSaved[gui] ~= nil and not (current and current.scene and current.scene.Parent == gui) then
				gui.ClipToDeviceSafeArea = clipSaved[gui]
				clipSaved[gui] = nil
			end
		end)
	end
	if self.ctx.Done then
		pcall(self.ctx.Done, abrupt)
	end
	if current == self then
		current = nil
	end
end

---------------------------------------------------------------- public
function PullCutscene.Running()
	return current ~= nil
end

-- the plan for these odds, or nil when no cutscene plays (below CutsceneAt, or a SURGE the player skips with
-- Skip Reveals; the CATACLYSM always plays)
function PullCutscene.PlanFor(odds)
	return PullMoment.PlanFor(odds, player:GetAttribute("SkipRevealBelow"))
end

-- ctx (from RevealController): Gui, Scale, Anchor, Content, NameLabel, RC (RevealController), JamCard(), FlashRim(a, t),
-- Zoom(t, scale, y), HideSlot(t), Settle(), Done(abrupt)
function PullCutscene.Play(result, ctx, plan)
	if current then
		current:Cleanup(true)
	end
	plan = plan or PullMoment.Plan(result.EffectiveOdds or result.Chance)
	if not plan then return nil end
	local self = D.new(result, ctx, plan)
	current = self
	self:Build()
	if plan.Kind == "Cataclysm" then
		self:ScheduleCataclysm()
	else
		self:ScheduleSurge()
	end
	self:At(self.length, function() self:Finish() end)
	table.insert(self.conns, RunService.RenderStepped:Connect(function(dt)
		self:Step(math.min(dt, 0.5)) -- the timeline keeps real time (its tweens do), only a long hitch is cut
	end))
	-- tap / click anywhere to skip (where allowed); input the game used (the thumbstick) doesn't count
	if isStudio() then
		player:SetAttribute("CutsceneSkip", nil)
		table.insert(self.conns, player:GetAttributeChangedSignal("CutsceneSkip"):Connect(function()
			if player:GetAttribute("CutsceneSkip") and self.skip and self.t >= self.skipFrom then
				self.skip()
			end
		end))
	end
	table.insert(self.conns, UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if self.skip and self.t >= self.skipFrom then
				self.skip()
			end
		end
	end))
	-- every other way out
	local function abort()
		if not self.dead then self:Cleanup(true) end
	end
	table.insert(self.conns, player.CharacterRemoving:Connect(abort))
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		table.insert(self.conns, hum.Died:Connect(abort))
	end
	local runState = RS:FindFirstChild("RunState")
	if runState then
		table.insert(self.conns, runState:GetAttributeChangedSignal("State"):Connect(function()
			local st = runState:GetAttribute("State")
			if st ~= "Wave" and st ~= "Intermission" and st ~= "AugmentPick" then abort() end
		end))
	end
	task.spawn(function()
		local waited = 0
		while not self.dead do
			local dt = task.wait(0.25)
			if not self.held then -- a screenshot hold (CutsceneHoldAt) doesn't count
				waited += dt * self:scale()
			end
			if not self.held and waited > self.length + 2 then
				warn("[PullCutscene] watchdog: cleaned up a cutscene that ran too long")
				abort()
			end
		end
	end)
	return self
end

function PullCutscene.Stop()
	if current then
		current:Cleanup(true)
	end
end

return PullCutscene
