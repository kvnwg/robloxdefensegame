-- PotionDropController: the moment a monster drops a potion for you (Data.PotionDrops; server: RunBuffService;
-- user 2026-12-16: "it should flash in the user's face that that's being applied").
--   1. the bottle pops up out of the monster in a burst of light in its colour,
--   2. flies into you (MinSeconds..MaxSeconds: faster when far away),
--   3. flashes in your face: a tint over the screen and a glow at its edges, the bottle big in the middle with its
--      name and effect, a sound and a buzz,
--   4. shrinks into its slot in the buff tray (Controllers.BuffTray, bottom right), where its timer counts down.
-- Only you see your moment and it never takes input. It waits while a rare-pull cutscene (D18) or its build-up
-- plays. Drops play one after another; a second drop of a potion whose moment is on its way only adds to the timer.
-- The tray slots follow the player attributes RunBuff_<id> (when each buff ends, server time).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local PotionDrops = require(RS.Shared.Data.PotionDrops)
local Fx = require(RS.Shared.Data.Fx)
local UIKit = require(script.Parent.UIKit)
local BuffTray = require(script.Parent.BuffTray)

local M = PotionDrops.Moment
local FL = M.Flash
local WHITE = Color3.new(1, 1, 1)

local PotionDropController = {}

local player = Players.LocalPlayer
local queue = {} -- moments waiting: { Id, Def, EndsAt, Added, From, At, Fresh }
local pending = {} -- buff id -> true while a moment for it is queued or playing
local running = false
local folder -- workspace.PotionDropFx (this client only)
local flashGui

---------------------------------------------------------------- helpers
local function trayId(id)
	return "Drop_" .. id
end

local function lazy(name)
	local ok, m = pcall(require, script.Parent:FindFirstChild(name))
	return ok and m or nil
end

local function tween(obj, seconds, props, style, dir)
	local t = TweenService:Create(obj, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function backOut(t)
	local c1, c3 = 1.70158, 2.70158
	return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
end

local function hrp()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then return root end
	return nil
end

-- a rare-pull cutscene or its build-up is on: the moment waits
local function busy()
	if player:GetAttribute("CutsceneUp") then return true end
	local pc = lazy("PullCutscene")
	if pc and pc.Running and pc.Running() then return true end
	local pg = player:FindFirstChild("PlayerGui")
	local roll = pg and pg:FindFirstChild("RollUI")
	return roll ~= nil and (tonumber(roll:GetAttribute("BuildupUntil")) or 0) > os.clock()
end

-- the buff is on (RunBuff_<id> is when it ends, server time)
local function live(id)
	local e = tonumber(player:GetAttribute("RunBuff_" .. id))
	return e ~= nil and e > workspace:GetServerTimeNow()
end

local function buffSpec(id, endsAt)
	local def = PotionDrops.Buffs[id]
	return {
		Icon = def.Icon, Color = def.Color, Text = def.Badge, EndsAt = endsAt, Order = def.Order,
		Title = ("%s: %s while the timer runs (dropped by a monster; works in co-op too)"):format(def.Name, def.Effect),
	}
end

-- the tray slot follows RunBuff_<id>; a new buff waits a moment for its drop (it may arrive just after) so the slot
-- doesn't show before the bottle flies into it
local function syncSlot(id)
	local endsAt = tonumber(player:GetAttribute("RunBuff_" .. id))
	if not endsAt or endsAt <= workspace:GetServerTimeNow() then
		BuffTray.Clear(trayId(id))
		return
	end
	if BuffTray.Has(trayId(id)) or pending[id] then
		BuffTray.Set(trayId(id), buffSpec(id, endsAt))
		return
	end
	task.delay(0.3, function()
		local e = tonumber(player:GetAttribute("RunBuff_" .. id))
		if e and e > workspace:GetServerTimeNow() then
			BuffTray.Set(trayId(id), buffSpec(id, e))
		end
	end)
end

-- thin bars through the centre, faded at both ends (the HUD's ray burst)
local function rayBurst(parent, size, count, color, transparency, z)
	local holder = UIKit.new("Frame", {
		Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = size,
		BackgroundTransparency = 1, ZIndex = z, Active = false,
	}, parent)
	local mid = transparency
	for i = 1, count do
		local bar = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0.08, 0),
			Rotation = (i - 1) * 180 / count, BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z, Active = false,
		}, holder)
		UIKit.new("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, mid + (1 - mid) * 0.55),
				NumberSequenceKeypoint.new(0.5, mid), NumberSequenceKeypoint.new(0.7, mid + (1 - mid) * 0.55),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, bar)
	end
	return holder
end

-- a soft round glow with no image: a CanvasGroup with a horizontal bell gradient over a frame with a vertical one
-- (screen guis only: a CanvasGroup doesn't draw in an always-on-top billboard)
local function bell(peak)
	local kps = {}
	for i = 0, 16 do
		local x = i / 16
		local d = (x - 0.5) * 2
		table.insert(kps, NumberSequenceKeypoint.new(x, 1 - math.exp(-(d * 2.15) ^ 2) * peak))
	end
	return NumberSequence.new(kps)
end

local function softGlow(parent, color, peak, size, pos, z)
	local g = UIKit.new("CanvasGroup", {
		Name = "Glow", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = size,
		ZIndex = z, Active = false,
	}, parent)
	UIKit.new("UIGradient", { Transparency = bell(1) }, g)
	local f = UIKit.new("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z, Active = false,
	}, g)
	UIKit.new("UIGradient", { Rotation = 90, Transparency = bell(peak) }, f)
	return g
end

---------------------------------------------------------------- 1-2. the bottle in the world
local function ensureFolder()
	if folder and folder.Parent then return folder end
	folder = workspace:FindFirstChild("PotionDropFx") or Instance.new("Folder")
	folder.Name = "PotionDropFx"
	folder.Parent = workspace
	return folder
end

local function plainPart(name, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.CFrame = cf
	return p
end

-- pops the bottle out at `from` and flies it into you; yields until it arrives (returns at once when it can't fly)
local function flyBottle(m)
	local P, F = M.Pop, M.Fly
	local root = hrp()
	local from = m.From
	if not root or typeof(from) ~= "Vector3" or (from - root.Position).Magnitude > F.MaxStuds then return end
	local def = m.Def
	local light = def.Color:Lerp(WHITE, 0.45)
	ensureFolder()

	-- a short beam of light up from the spot
	local spot = plainPart("PotionSpot", CFrame.new(from))
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -2, 0)
	a0.Parent = spot
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, P.PillarHeight, 0)
	a1.Parent = spot
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Color = ColorSequence.new(light)
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Width0, beam.Width1 = 2.4, 0.5
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Transparency = NumberSequence.new(0.25, 1)
	beam.Parent = spot
	-- sparkles bursting out
	local sp = Instance.new("ParticleEmitter")
	sp.Texture = (Fx.Textures and Fx.Textures.Sparkle) or "rbxasset://textures/particles/sparkles_main.dds"
	sp.Color = ColorSequence.new(light)
	sp.LightEmission = 1
	sp.LightInfluence = 0
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	sp.Lifetime = NumberRange.new(0.45, 0.8)
	sp.Speed = NumberRange.new(6, 13)
	sp.SpreadAngle = Vector2.new(180, 180)
	sp.Drag = 4
	sp.Rate = 0
	sp.Parent = spot
	spot.Parent = folder

	-- the bottle: the potion icon on an always-on-top billboard, rays and a glow behind it, a light in its colour,
	-- a trail while it flies
	local part = plainPart("PotionBottle", CFrame.new(from))
	local pl = Instance.new("PointLight")
	pl.Color = def.Color
	pl.Range = P.LightRange
	pl.Brightness = P.LightBrightness
	pl.Parent = part
	local t0a = Instance.new("Attachment")
	t0a.Position = Vector3.new(0, 0.45, 0)
	t0a.Parent = part
	local t1a = Instance.new("Attachment")
	t1a.Position = Vector3.new(0, -0.45, 0)
	t1a.Parent = part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = t0a, t1a
	trail.Color = ColorSequence.new(light, def.Color)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Lifetime = F.TrailSeconds
	trail.FaceCamera = true
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Enabled = false
	trail.Parent = part
	local k = 1.7 -- the billboard is this much bigger than the bottle, for the rays
	local bb = Instance.new("BillboardGui")
	bb.Name = "Bottle"
	bb.Size = UDim2.new(P.Size * k, P.MinPixels * k, P.Size * k, P.MinPixels * k)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = part
	local body = UIKit.new("Frame", {
		Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, Active = false,
	}, bb)
	local pop = UIKit.new("UIScale", { Name = "Pop", Scale = 0 }, body)
	for i, g in ipairs({ { 0.92, 0.84 }, { 0.66, 0.72 }, { 0.44, 0.6 } }) do
		local c = UIKit.new("Frame", {
			Name = "Glow" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(g[1], g[1]),
			BackgroundColor3 = i == 3 and light or def.Color, BackgroundTransparency = g[2], BorderSizePixel = 0, ZIndex = 1, Active = false,
		}, body)
		UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, c)
	end
	local rays = rayBurst(body, UDim2.fromScale(1, 1), 8, light, 0.3, 2)
	UIKit.glossIcon(body, def.Icon, { Size = UDim2.fromScale(1 / k, 1 / k), ZIndex = 3 })
	bb.Parent = part
	part.Parent = folder
	local audio = lazy("AudioController")
	if audio and audio.PlayAt then
		audio.PlayAt(M.Sounds.Pop, from, { Volume = M.Sounds.PopVolume })
	end
	sp:Emit(P.Sparkles)

	local function cleanup()
		bb.Enabled = false
		trail.Enabled = false
		pl.Enabled = false
		task.delay(F.TrailSeconds + 0.1, function()
			part:Destroy()
		end)
		task.delay(1, function()
			spot:Destroy()
		end)
	end

	-- pop: up out of the monster, growing past full size and settling, then a short hover
	local top = from + Vector3.new(0, P.Rise, 0)
	local start = os.clock()
	local last = start
	while true do
		local nowT = os.clock()
		local dt = nowT - last
		last = nowT
		local t = (nowT - start) / P.Seconds
		local e = 1 - (1 - math.min(t, 1)) ^ 3
		part.CFrame = CFrame.new(from:Lerp(top, e))
		pop.Scale = backOut(math.min(t, 1))
		rays.Rotation += 90 * dt
		local fade = math.clamp((nowT - start) / P.PillarSeconds, 0, 1)
		beam.Transparency = NumberSequence.new(0.25 + 0.75 * fade, 1)
		if nowT - start >= P.Seconds + P.Hover then break end
		RunService.RenderStepped:Wait()
	end

	-- flight: an arc into you (your position is read every frame), speeding up, shrinking as it gets close
	local origin = part.Position
	local goal = (hrp() and hrp().Position or root.Position) + Vector3.new(0, F.HeadHeight, 0)
	local dist = (goal - origin).Magnitude
	local dur = math.clamp(F.MinSeconds + dist * F.PerStud, F.MinSeconds, F.MaxSeconds)
	local arc = math.clamp(dist * F.ArcShare, F.MinArc, F.MaxArc)
	trail.Enabled = true
	start = os.clock()
	while true do
		local nowT = os.clock()
		local dt = nowT - last
		last = nowT
		local t = math.min(1, (nowT - start) / dur)
		local r = hrp()
		if r then goal = r.Position + Vector3.new(0, F.HeadHeight, 0) end
		local u = 0.35 * t + 0.65 * t * t
		local ctrl = (origin + goal) / 2 + Vector3.new(0, arc, 0)
		local p = origin:Lerp(ctrl, u):Lerp(ctrl:Lerp(goal, u), u)
		part.CFrame = CFrame.new(p)
		pop.Scale = 1 - 0.6 * math.clamp((u - 0.55) / 0.45, 0, 1)
		rays.Rotation += 160 * dt
		local fade = math.clamp((nowT - start + P.Seconds + P.Hover) / P.PillarSeconds, 0, 1)
		beam.Transparency = NumberSequence.new(0.25 + 0.75 * fade, 1)
		if t >= 1 then break end
		RunService.RenderStepped:Wait()
	end
	beam.Enabled = false
	cleanup()
end

---------------------------------------------------------------- 3-4. the flash, then into the tray
local function ensureGui()
	local pg = player:WaitForChild("PlayerGui")
	if not (flashGui and flashGui.Parent) then
		flashGui = Instance.new("ScreenGui")
		flashGui.Name = "PotionFlash"
		flashGui.ResetOnSpawn = false
		flashGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		flashGui.DisplayOrder = FL.DisplayOrder
		flashGui.IgnoreGuiInset = true
		flashGui.ClipToDeviceSafeArea = false
		flashGui.Parent = pg
	end
	-- the same screen area as the HUD, so the bottle lands exactly on its tray slot
	local hud = pg:FindFirstChild("HUD")
	if hud and hud:IsA("ScreenGui") then
		if flashGui.IgnoreGuiInset ~= hud.IgnoreGuiInset then flashGui.IgnoreGuiInset = hud.IgnoreGuiInset end
		if flashGui.ScreenInsets ~= hud.ScreenInsets then flashGui.ScreenInsets = hud.ScreenInsets end
	end
	return flashGui
end

-- coloured glow along the screen edges (the top edge shallower: the roll slot is there)
local function edges(parent, color)
	local a = FL.Edge
	local seq = NumberSequence.new({
		NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.35, a + (1 - a) * 0.6), NumberSequenceKeypoint.new(1, 1),
	})
	local d = FL.EdgeDepth
	local list = {
		{ Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(1, d * (FL.TopShare or 1)), 90 },
		{ Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.fromScale(1, d), -90 },
		{ Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(d * 0.75, 1), 0 },
		{ Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.fromScale(d * 0.75, 1), 180 },
	}
	local frames = {}
	for _, e in ipairs(list) do
		local f = UIKit.new("Frame", {
			Name = "Edge", AnchorPoint = e[1], Position = e[2], Size = e[3], BackgroundColor3 = color, BorderSizePixel = 0,
			ZIndex = 2, Active = false,
		}, parent)
		UIKit.new("UIGradient", { Rotation = e[4], Transparency = seq }, f)
		table.insert(frames, f)
	end
	return frames
end

-- Screen y of the roll bar's top (its chip row), or nil when it isn't shown (lobby, menus).
local function rollBarTop(): number?
	local ui = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("RollUI")
	local bar = ui and ui:FindFirstChild("Bar")
	if not (ui and ui:IsA("ScreenGui") and ui.Enabled and bar and bar:IsA("GuiObject") and bar.Visible) then
		return nil
	end
	local y = bar.AbsolutePosition.Y
	if not ui.IgnoreGuiInset then
		y += GuiService:GetGuiInset().Y
	end
	return y
end

local function flash(m)
	local def = m.Def
	local tid = trayId(m.Id)
	local gui = ensureGui()
	local vp = gui.AbsoluteSize
	if vp.X < 10 then vp = workspace.CurrentCamera.ViewportSize end
	local s = math.clamp(math.min(vp.X / 1000, vp.Y / 640), FL.MinScale, FL.MaxScale)
	local color = def.Color
	local light = color:Lerp(WHITE, 0.4)

	local root = UIKit.new("Frame", {
		Name = "Flash_" .. m.Id, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Active = false,
	}, gui)
	local alive = true
	local conns = {}
	local function finish(punch)
		if not alive then return end
		alive = false
		for _, c in ipairs(conns) do c:Disconnect() end
		root:Destroy()
		BuffTray.Reveal(tid, punch)
	end
	-- a rare-pull cutscene starting now ends the flash at once (the slot just shows)
	table.insert(conns, player:GetAttributeChangedSignal("CutsceneUp"):Connect(function()
		if player:GetAttribute("CutsceneUp") then finish(false) end
	end))

	-- the tint over the whole screen (past its edges, in case the gui leaves the top bar out) and the edge glow
	local wash = UIKit.new("Frame", {
		Name = "Wash", Position = UDim2.fromOffset(-200, -200), Size = UDim2.new(1, 400, 1, 400), BackgroundColor3 = light,
		BackgroundTransparency = FL.Wash, BorderSizePixel = 0, ZIndex = 1, Active = false,
	}, root)
	tween(wash, FL.WashSeconds, { BackgroundTransparency = 1 })
	for _, f in ipairs(edges(root, color)) do
		tween(f, FL.EdgeSeconds, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end

	-- the card: glow, rays, ring, the bottle, its name and effect
	local iconY = FL.Icon / 2 + 8
	local titleY = FL.Icon + 22 + FL.Title / 2
	local effectY = titleY + FL.Title / 2 + 10 + FL.Effect / 2
	-- centred at CenterY, but never down on the roll bar: on a short phone screen the card's last line landed on the
	-- bar's chip row (2026-12-17), so there it moves up until it clears the bar by BarGap
	local cardH = effectY + FL.Effect / 2 + 8
	local cy = vp.Y * FL.CenterY
	local barTop = rollBarTop()
	if barTop then
		local maxBottom = barTop - (FL.BarGap or 8)
		if cy + cardH * s / 2 > maxBottom then
			cy = math.max(maxBottom - cardH * s / 2, cardH * s / 2 + 4)
		end
	end
	local card = UIKit.new("Frame", {
		Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, cy),
		Size = UDim2.fromOffset(FL.Width, cardH), BackgroundTransparency = 1, ZIndex = 3, Active = false,
	}, root)
	UIKit.new("UIScale", { Scale = s }, card)
	local glow = softGlow(card, color, FL.Glow, UDim2.fromOffset(FL.Icon * 2.4, FL.Icon * 2.4), UDim2.new(0.5, 0, 0, iconY), 3)
	glow.GroupTransparency = 1
	tween(glow, FL.In, { GroupTransparency = 0 })
	local rayHolder = UIKit.new("Frame", {
		Name = "RayHolder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, iconY),
		Size = UDim2.fromOffset(FL.Icon * 2.5, FL.Icon * 2.5), BackgroundTransparency = 1, ZIndex = 4, Active = false,
	}, card)
	local rays = rayBurst(rayHolder, UDim2.fromScale(1, 1), FL.Rays, light, FL.RayTransparency, 4)
	local rayScale = UIKit.new("UIScale", { Scale = 0.4 }, rayHolder)
	tween(rayScale, FL.In + 0.1, { Scale = 1 }, Enum.EasingStyle.Back)
	table.insert(conns, RunService.RenderStepped:Connect(function(dt)
		rays.Rotation += FL.RaySpeed * dt
	end))
	local ring = UIKit.new("Frame", {
		Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, iconY),
		Size = UDim2.fromOffset(FL.Icon * 0.6, FL.Icon * 0.6), BackgroundTransparency = 1, ZIndex = 5, Active = false,
	}, card)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
	local ringStroke = UIKit.new("UIStroke", { Thickness = 7, Color = light, Transparency = 0.05 }, ring)
	tween(ring, FL.Ring, { Size = UDim2.fromOffset(FL.Icon * 2.8, FL.Icon * 2.8) }, Enum.EasingStyle.Quart)
	tween(ringStroke, FL.Ring, { Transparency = 1, Thickness = 1 })
	local holder = UIKit.glossIcon(card, def.Icon, {
		Name = "Bottle", Size = UDim2.fromOffset(FL.Icon, FL.Icon), Position = UDim2.new(0.5, 0, 0, iconY), ZIndex = 6,
	})
	local punch = UIKit.new("UIScale", { Name = "Punch", Scale = 1.9 }, holder)
	holder.Rotation = -14
	tween(punch, FL.In, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(holder, FL.In + 0.1, { Rotation = 0 }, Enum.EasingStyle.Back)
	local title = UIKit.label(card, {
		Name = "Title", Text = def.Flash, Max = FL.Title, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, titleY),
		Size = UDim2.new(1, 0, 0, FL.Title + 8), ZIndex = 7, TextTransparency = 1,
	})
	UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, color:Lerp(WHITE, 0.55)) }, title)
	local titleScale = UIKit.new("UIScale", { Scale = 1.6 }, title)
	local added = math.floor((tonumber(m.Added) or def.Seconds) + 0.5)
	-- a drop that fills the timer to its cap says MAX (a debug drop at 4:57 used to say "+3s")
	local effectText = (added <= 0 or (m.AtCap and not m.Fresh)) and (def.Effect .. " · MAX")
		or ("%s · %s%ds"):format(def.Effect, m.Fresh and "" or "+", added)
	local effect = UIKit.label(card, {
		Name = "Effect", Text = effectText, Max = FL.Effect, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, effectY + 10), Size = UDim2.new(1, 0, 0, FL.Effect + 6), ZIndex = 7, TextTransparency = 1,
		TextColor3 = light,
	})
	task.delay(0.05, function()
		if not alive then return end
		tween(titleScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(title, 0.12, { TextTransparency = 0 })
	end)
	task.delay(0.14, function()
		if not alive then return end
		tween(effect, 0.2, { TextTransparency = 0, Position = UDim2.new(0.5, 0, 0, effectY) })
	end)
	-- sound (Power Up also buzzes on phones and gamepads, Data.Haptics) and a small shake
	local audio = lazy("AudioController")
	if audio and audio.Play then
		audio.Play(M.Sounds.Apply, { Volume = M.Sounds.ApplyVolume })
	end
	local shake = lazy("CameraShakeController")
	if shake and shake.Shake then
		shake.Shake(M.Shake.Intensity, M.Shake.Seconds)
	end

	-- hold
	local t0 = os.clock()
	while alive and os.clock() - t0 < FL.In + FL.Hold do
		task.wait()
	end
	if not alive then return end

	-- out: the rest fades while the bottle flies into its tray slot and shrinks to the slot's icon size
	local outInfo = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(title, outInfo, { TextTransparency = 1 }):Play()
	TweenService:Create(effect, outInfo, { TextTransparency = 1 }):Play()
	TweenService:Create(glow, outInfo, { GroupTransparency = 1 }):Play()
	TweenService:Create(rayScale, outInfo, { Scale = 0 }):Play()
	local abs, size = holder.AbsolutePosition, holder.AbsoluteSize
	local origin = gui.AbsolutePosition
	holder.Parent = root
	holder.Size = UDim2.fromOffset(size.X, size.Y)
	holder.Position = UDim2.fromOffset(abs.X - origin.X + size.X / 2, abs.Y - origin.Y + size.Y / 2)
	holder.ZIndex = 8
	local centre, px = BuffTray.Target(tid)
	local info = TweenInfo.new(FL.Out, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	if centre then
		TweenService:Create(holder, info, {
			Position = UDim2.fromOffset(centre.X - origin.X, centre.Y - origin.Y), Size = UDim2.fromOffset(px, px), Rotation = 8,
		}):Play()
	else
		-- no tray on screen (HUD hidden): off to the bottom-right corner, shrinking away
		local g = gui.AbsoluteSize
		TweenService:Create(holder, info, { Position = UDim2.fromOffset(g.X - 40, g.Y - 40), Rotation = 20 }):Play()
		TweenService:Create(punch, info, { Scale = 0 }):Play()
	end
	t0 = os.clock()
	while alive and os.clock() - t0 < FL.Out do
		task.wait()
	end
	finish(centre ~= nil)
end

---------------------------------------------------------------- the queue
local function play(m)
	local tid = trayId(m.Id)
	-- 1-2: only for a fresh drop, and not under a cutscene
	if os.clock() - m.At < 1 and not busy() then
		flyBottle(m)
	end
	-- 3-4: after any cutscene (or never: then the slot just shows)
	local t0 = os.clock()
	while busy() do
		if os.clock() - t0 > M.WaitMax then
			BuffTray.Reveal(tid, false)
			return
		end
		task.wait(0.1)
	end
	-- the buff may have ended meanwhile (the run is over: the server clears RunBuff_<id>); the drop message can
	-- arrive just before that attribute, so a fresh drop waits a moment for it
	while not live(m.Id) and os.clock() - m.At < 1 do
		task.wait()
	end
	if not live(m.Id) then
		BuffTray.Reveal(tid, false)
		return
	end
	flash(m)
end

local function pump()
	if running then return end
	running = true
	task.spawn(function()
		while #queue > 0 do
			local m = table.remove(queue, 1)
			local ok, err = pcall(play, m)
			if not ok then
				warn("[PotionDrop] " .. tostring(err))
				BuffTray.Reveal(trayId(m.Id), false)
			end
			pending[m.Id] = nil
		end
		running = false
	end)
end

-- Remotes.PotionDrop: { Id, EndsAt, Added, From }
local function onDrop(data)
	if type(data) ~= "table" then return end
	local def = PotionDrops.Buffs[data.Id]
	if not def then return end
	local tid = trayId(data.Id)
	if pending[data.Id] then
		-- its moment is already on the way: this drop only adds to the timer
		BuffTray.Set(tid, buffSpec(data.Id, tonumber(data.EndsAt)))
		return
	end
	local fresh = not BuffTray.Has(tid)
	if fresh then
		BuffTray.Hold(tid, M.WaitMax + 5) -- keeps its place in the tray, hidden, for the bottle to land in
	end
	BuffTray.Set(tid, buffSpec(data.Id, tonumber(data.EndsAt)))
	pending[data.Id] = true
	table.insert(queue, {
		Id = data.Id, Def = def, EndsAt = data.EndsAt, Added = data.Added, From = data.From, At = os.clock(), Fresh = fresh,
		AtCap = (tonumber(data.EndsAt) or 0) - workspace:GetServerTimeNow() >= (def.MaxSeconds or math.huge) - 1,
	})
	pump()
end

function PotionDropController:Start()
	for id in pairs(PotionDrops.Buffs) do
		player:GetAttributeChangedSignal("RunBuff_" .. id):Connect(function()
			syncSlot(id)
		end)
		syncSlot(id)
	end
	task.spawn(function()
		local pg = player:WaitForChild("PlayerGui")
		pg:WaitForChild("HUD", 20)
		ensureGui()
	end)
	local remote = RS:WaitForChild("Remotes"):WaitForChild("PotionDrop", 60)
	if not remote then
		warn("[PotionDrop] Remotes.PotionDrop is missing: is RunBuffService in the ORDER list of Main?")
		return
	end
	remote.OnClientEvent:Connect(onDrop)
end


return PotionDropController
