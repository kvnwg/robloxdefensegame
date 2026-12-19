-- PullWorldFx: the CATACLYSM in the world (D18, docs/design-review/roll-cutscene/). Local parts only.
--   * Pillar(pos, color): three rings of light on the ground around the player, a light column into the sky, beat
--     pulses, the implosion, the dome shockwave and the linger. The rings and the shocks are the FxImages ring texture
--     on unlit SurfaceGuis (user 2026-12-19, "the circle around it looked cheap": they were 108 neon dashes). The roller's own cutscene drives it
--     (Controllers.PullCutscene); everyone else draws it from Announce "PullPillar" on the server's clock.
--   * Giant(item, mutation, pos, color): a 3x copy of the real item that builds itself in mid-air above the player.
--   * Frozen monsters (model attribute Frozen, EnemyService:Freeze) get a pale Highlight: the nearest MaxHighlights
--     (Roblox draws at most 31 Highlights at once).
-- Tuning: Data.RollPresentation.Cataclysm.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local RP = require(Data:WaitForChild("RollPresentation"))
local Rarities = require(Data:WaitForChild("Rarities"))
local Util = RS.Shared:WaitForChild("Util")
local PullMoment = require(Util:WaitForChild("PullMoment"))
local ItemModels = require(Util:WaitForChild("ItemModels"))

local PullWorldFx = {}
PullWorldFx.MaxHighlights = 24

local C = RP.Cataclysm
local FX = RP.FxImages or {}
local WHITE = Color3.new(1, 1, 1)
local player = Players.LocalPlayer

local function folder()
	local f = workspace:FindFirstChild("PullFx")
	if not f then
		f = Instance.new("Folder")
		f.Name = "PullFx"
		f.Parent = workspace
	end
	return f
end

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function tw(obj, t, props, style, dir)
	local x = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

local function groundY(pos)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { folder() }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(ex, p.Character)
		end
	end
	local enemies = workspace:FindFirstChild("Enemies")
	if enemies then
		table.insert(ex, enemies)
	end
	params.FilterDescendantsInstances = ex
	local hit = workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -60, 0), params)
	return hit and hit.Position.Y or (pos.Y - 3)
end

local function lowFx()
	return player:GetAttribute("LowFx") == true
end

-- a flat ring of light on the ground: FxImages.Ring on an unlit SurfaceGui on the top of a thin invisible part, the
-- rim `radius` studs out. Returns the part, the image, the gui and the part's width at full size.
local function groundRing(radius, color, parent, pps)
	local d = radius * 2 / (FX.RingRim or 0.88)
	local p = part({ Name = "Ring", Size = Vector3.new(d, 0.05, d), Transparency = 1, Material = Enum.Material.SmoothPlastic }, parent)
	local g = Instance.new("SurfaceGui")
	g.Name = "RingGui"
	g.Face = Enum.NormalId.Top
	g.LightInfluence = 0
	g.Brightness = 2
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = pps or 14
	g.Parent = p
	local img = Instance.new("ImageLabel")
	img.Name = "Ring"
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = FX.Ring or ""
	img.ImageColor3 = color
	img.ImageTransparency = 1
	img.Parent = g
	return p, img, g, d
end

---------------------------------------------------------------- the pillar and its rings
-- Returns an object; every method is safe to call after Destroy.
function PullWorldFx.Pillar(pos, color, opts)
	opts = opts or {}
	local R, P = C.Rings, C.Pillar
	local root = Instance.new("Model")
	root.Name = "Pillar"
	root.Parent = folder()
	local base = Vector3.new(pos.X, groundY(pos) + 0.15, pos.Z)
	local o = { Color = color, Alive = true }
	local conns = {}

	-- rings: three rings of light that open one after another, each turning its own way (the streaks in the texture
	-- show the turn)
	local rings = {}
	for i, r in ipairs(R.Radii) do
		local p, img, g, d = groundRing(r, color, root)
		rings[i] = { Radius = r, K = 1, Spin = (R.Spin or {})[i] or 10, Angle = math.random() * 360, Part = p, Image = img,
			Gui = g, D = d }
	end

	-- the column: a white-hot core in a tier-coloured glow (no glow with Performance on)
	local core = part({ Name = "Core", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, P.Width, P.Width),
		Color = color:Lerp(WHITE, 0.7), Transparency = 0.02 }, root)
	local glow = (not lowFx() and not P.LowFx) and part({ Name = "Glow", Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.1, P.Glow, P.Glow), Color = color, Transparency = 0.62 }, root) or nil
	local lightPart = part({ Name = "Light", Size = Vector3.new(1, 1, 1), Transparency = 1 }, root)
	lightPart.CFrame = CFrame.new(base + Vector3.new(0, 4, 0))
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 32
	light.Brightness = 0
	light.Shadows = false
	light.Parent = lightPart

	local height, width = 0, 1 -- column height (studs) and width factor
	local function place()
		local h = math.max(height, 0.1)
		local cf = CFrame.new(base + Vector3.new(0, h * 0.5, 0)) * CFrame.Angles(0, 0, math.pi * 0.5)
		core.Size = Vector3.new(h, P.Width * width, P.Width * width)
		core.CFrame = cf
		if glow then
			glow.Size = Vector3.new(h, P.Glow * width, P.Glow * width)
			glow.CFrame = cf
		end
	end
	place()

	local parts, cfs = {}, {}
	table.insert(conns, RunService.RenderStepped:Connect(function(dt)
		table.clear(parts)
		table.clear(cfs)
		for _, ring in ipairs(rings) do
			ring.Angle += ring.Spin * dt
			if ring.Part.Parent then
				local w = ring.D * math.max(ring.K, 0.01)
				if math.abs(ring.Part.Size.X - w) > 0.01 then
					ring.Part.Size = Vector3.new(w, 0.05, w)
				end
				table.insert(parts, ring.Part)
				table.insert(cfs, CFrame.new(base) * CFrame.Angles(0, math.rad(ring.Angle), 0))
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end))

	local function numberTween(from, to, t, set, style, dir)
		local v = Instance.new("NumberValue")
		v.Value = from
		v.Changed:Connect(set)
		set(from)
		local x = tw(v, t, { Value = to }, style, dir)
		x.Completed:Connect(function()
			v:Destroy()
		end)
		return x
	end

	-- one width tween at a time (the next beat takes over from the last)
	local widthTw
	local function widthTo(from, to, t, style, dir)
		if widthTw then
			widthTw:Cancel()
		end
		widthTw = numberTween(from, to, t, function(v)
			width = v
			place()
		end, style, dir)
	end

	function o:SetColor(c)
		if not o.Alive then return end
		o.Color = c
		for _, ring in ipairs(rings) do
			ring.Image.ImageColor3 = c
		end
		core.Color = c:Lerp(WHITE, 0.7)
		if glow then glow.Color = c end
		light.Color = c
	end

	-- draws the rings (one after another) and raises the column
	function o:Rise()
		if not o.Alive then return end
		for i, ring in ipairs(rings) do
			-- each ring opens out from 0.6 of its size and lights up, one after another
			task.delay((i - 1) * R.DrawTime, function()
				if not (o.Alive and ring.Part.Parent) then return end
				ring.Image.ImageTransparency = 0.6
				tw(ring.Image, R.DrawTime * 1.4, { ImageTransparency = 0 })
				numberTween(0.6, 1, R.DrawTime * 1.4, function(v) ring.K = v end, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			end)
		end
		numberTween(0, P.Height, 0.55, function(v)
			height = v
			place()
		end, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
		tw(light, 0.5, { Brightness = 2.5 })
	end

	-- a heartbeat: the column flares, the rings flash and a flat shock runs out over the ground
	function o:Beat(strength)
		if not o.Alive then return end
		strength = strength or 1
		widthTo(1 + (P.FlareWidth - 1) * strength, 1, 0.35)
		for _, ring in ipairs(rings) do
			if ring.Image.ImageTransparency < 0.9 then
				ring.Gui.Brightness = 2 + 4 * strength
				tw(ring.Gui, 0.35, { Brightness = 2 })
			end
		end
		-- a shock of light runs out over the ground
		local far = (R.Radii[#R.Radii] or 20) * 1.3
		local sp, simg, _, sd = groundRing(far, o.Color:Lerp(WHITE, 0.25), root, 6)
		sp.CFrame = CFrame.new(base + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
		sp.Size = Vector3.new(4, 0.05, 4)
		simg.ImageTransparency = 0.1
		tw(sp, 0.5, { Size = Vector3.new(sd, 0.05, sd) }, Enum.EasingStyle.Quart)
		tw(simg, 0.5, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.55, function() sp:Destroy() end)
		light.Brightness = 6
		tw(light, 0.4, { Brightness = 2.5 })
	end

	-- the column sucks to a thread and the rings collapse into the player
	function o:Implode(t)
		if not o.Alive then return end
		widthTo(width, 0.05, t, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, ring in ipairs(rings) do
			local x = Instance.new("NumberValue")
			x.Value = 1
			x.Changed:Connect(function(v) ring.K = v end)
			tw(x, t, { Value = 0.02 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		tw(light, t, { Brightness = 1 })
	end

	-- the column bursts into a dome that races across the map, then stands again, thinner, fading
	function o:Shatter()
		if not o.Alive then return end
		local S = C.Shatter
		local dome = part({ Name = "Dome", Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), Color = o.Color,
			Material = Enum.Material.ForceField, Transparency = 0, CFrame = CFrame.new(base) }, root)
		tw(dome, S.DomeTime, { Size = Vector3.new(S.Dome * 2, S.Dome * 2, S.Dome * 2), Transparency = 1 }, Enum.EasingStyle.Quart)
		local wave, wimg, _, wd = groundRing(S.Dome, o.Color:Lerp(WHITE, 0.3), root, 2)
		wave.CFrame = CFrame.new(base + Vector3.new(0, 0.2, 0))
		wave.Size = Vector3.new(6, 0.05, 6)
		wimg.ImageTransparency = 0
		tw(wave, S.DomeTime * 0.8, { Size = Vector3.new(wd, 0.05, wd) }, Enum.EasingStyle.Quart)
		tw(wimg, S.DomeTime * 0.8, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(S.DomeTime + 0.1, function()
			dome:Destroy()
			wave:Destroy()
		end)
		for _, ring in ipairs(rings) do
			tw(ring.Image, 0.25, { ImageTransparency = 1 })
		end
		widthTo(4, 0.6, 0.6)
		core.Transparency = 0.25
		if glow then glow.Transparency = 0.8 end
		light.Brightness = 14
		tw(light, 1.2, { Brightness = 3 })
	end

	-- the column thins to `w` (x its width) over `t`; `alpha` = the core's transparency after (default 0.25)
	function o:Thin(w, t, alpha)
		if not o.Alive then return end
		widthTo(width, w, t)
		tw(core, t, { Transparency = alpha or 0.25 })
		if glow then tw(glow, t, { Transparency = 1 }) end
	end

	-- stays `seconds`, then fades out and is gone. Its light dims at once to a faint glow: at full brightness it
	-- flooded the plaza in the tier colour for the whole linger (2026-12-19 review)
	function o:Linger(seconds)
		if not o.Alive then return end
		tw(light, 0.6, { Brightness = math.min(light.Brightness, 0.5) })
		task.delay(seconds or 4, function()
			if not o.Alive then return end
			tw(core, 0.8, { Transparency = 1 })
			if glow then tw(glow, 0.8, { Transparency = 1 }) end
			tw(light, 0.8, { Brightness = 0 })
			task.delay(0.85, function() o:Destroy() end)
		end)
	end

	function o:Base()
		return base
	end

	function o:Destroy()
		if not o.Alive then return end
		o.Alive = false
		for _, c in ipairs(conns) do
			c:Disconnect()
		end
		root:Destroy()
	end
	return o
end

---------------------------------------------------------------- the giant item
-- A copy of the real model at Coronation.Scale, built in mid-air above `pos`: its parts fly in from a ring on the
-- ground and lock into place, then it turns slowly with a halo and orbiting sparkles.
function PullWorldFx.Giant(item, mutationId, pos, color)
	local G = C.Coronation
	local ok, model = pcall(ItemModels.Build, item, mutationId)
	if not ok or not model then
		if not ok then warn("[PullWorldFx] model: " .. tostring(model)) end
		return nil
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("ProximityPrompt")
			or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Constraint") then
			d:Destroy()
		end
	end
	pcall(function() model:ScaleTo(G.Scale) end)
	local o = { Alive = true, Model = model }
	local cf, size = model:GetBoundingBox()
	local base = Vector3.new(pos.X, groundY(pos), pos.Z)
	local center = base + Vector3.new(0, G.Height + size.Y * 0.5, 0)
	-- face the camera
	local cam = workspace.CurrentCamera
	local look = cam and (cam.CFrame.Position - center) * Vector3.new(1, 0, 1)
	local yaw = (look and look.Magnitude > 0.1) and math.atan2(-look.X, -look.Z) or 0
	model:PivotTo(CFrame.new(center) * CFrame.Angles(0, yaw + math.pi, 0) * (cf:Inverse() * model:GetPivot()))
	local finals = {}
	local parts = {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			finals[p] = { CFrame = p.CFrame, Transparency = p.Transparency }
			table.insert(parts, p)
		end
	end
	o.Center, o.Size = center, size
	local ringR = math.max(size.X, size.Z) * 1.4 + 20

	-- halo and sparkles (parts of their own, turned every frame)
	local deco = Instance.new("Model")
	deco.Name = "GiantDeco"
	-- the halo: a ring of light flat under the item, turning (FxImages.Ring; it was a ring of neon dashes until the
	-- user's 2026-12-19 "the circle around it looked cheap"); the sparkles are four-point glints (FxImages.Glint)
	local haloR = math.max(size.X, size.Z) * 0.62 + 2
	local haloPart, haloImg = groundRing(haloR, color, deco, 10)
	local halo = { haloPart }
	local glints = {}
	local sparks = {}
	for i = 1, (lowFx() and math.ceil(G.Sparkles / 2) or G.Sparkles) do
		local sp = part({ Name = "Spark", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }, deco)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(2.6, 2.6)
		bb.LightInfluence = 0
		bb.Brightness = 2
		bb.Parent = sp
		local gl = Instance.new("ImageLabel")
		gl.BackgroundTransparency = 1
		gl.Size = UDim2.fromScale(1, 1)
		gl.Image = FX.Glint or ""
		gl.ImageColor3 = color:Lerp(WHITE, 0.5)
		gl.ImageTransparency = 1
		gl.Rotation = math.random() * 40 - 20
		gl.Parent = bb
		glints[i] = gl
		sparks[i] = { P = sp, R = haloR * (0.8 + math.random() * 0.6),
			H = (math.random() - 0.5) * size.Y, S = 40 + math.random() * 60, A = math.random() * 360 }
	end
	local lp = part({ Name = "Light", Size = Vector3.new(1, 1, 1), Transparency = 1, CFrame = CFrame.new(center) }, deco)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 30 + size.Magnitude
	light.Brightness = 3
	light.Parent = lp

	-- into the world only once it is all built: parented first, an error above would leave the giant item hanging in
	-- the sky with nothing to remove it (the cutscene only gets o back from this return; 2026-12-19 sky-turret check)
	model.Parent = folder()
	deco.Parent = folder()

	local angle, turning, t0 = 0, false, os.clock()
	local conn = RunService.RenderStepped:Connect(function(dt)
		if turning then
			angle += G.Turn * dt
			model:PivotTo(CFrame.new(center) * CFrame.Angles(0, math.rad(G.Turn * dt), 0) * (CFrame.new(center):Inverse() * model:GetPivot()))
		end
		local t = os.clock() - t0
		local hp, hc = {}, {}
		for _, h in ipairs(halo) do
			table.insert(hp, h)
			table.insert(hc, CFrame.new(center - Vector3.new(0, size.Y * 0.5 + 1, 0)) * CFrame.Angles(0, math.rad(angle * 1.5), 0))
		end
		for _, s in ipairs(sparks) do
			local a = math.rad(s.A + t * s.S)
			table.insert(hp, s.P)
			table.insert(hc, CFrame.new(center + Vector3.new(math.cos(a) * s.R, s.H + math.sin(t * 2 + s.A) * 1.5, math.sin(a) * s.R)))
		end
		if #hp > 0 then
			workspace:BulkMoveTo(hp, hc, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)

	-- the pieces fly in from the ring and lock into place over `t` seconds
	function o:Build(t)
		local n = #parts
		for i, p in ipairs(parts) do
			local f = finals[p]
			local a = math.random() * math.pi * 2
			local from = Vector3.new(base.X + math.cos(a) * ringR, base.Y + 1, base.Z + math.sin(a) * ringR)
			p.CFrame = CFrame.new(from) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
			p.Transparency = 1
			local delay = (i - 1) / math.max(n, 1) * t * 0.45
			task.delay(delay, function()
				if not o.Alive or not p.Parent then return end
				tw(p, t * 0.55, { CFrame = f.CFrame }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				tw(p, t * 0.25, { Transparency = f.Transparency })
			end)
		end
		task.delay(t, function()
			if not o.Alive then return end
			turning = true
			tw(haloImg, 0.3, { ImageTransparency = 0 })
			for _, gl in ipairs(glints) do
				tw(gl, 0.3, { ImageTransparency = 0 })
			end
			light.Brightness = 10
			tw(light, 0.6, { Brightness = 3 })
		end)
	end

	-- shrinks into its centre over `t` seconds, then is gone; returns the centre (where the star starts)
	function o:Collapse(t)
		turning = false
		for _, p in ipairs(parts) do
			tw(p, t, { CFrame = CFrame.new(center) * (p.CFrame - p.CFrame.Position), Size = p.Size * 0.05, Transparency = 1 },
				Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		tw(haloImg, t, { ImageTransparency = 1 })
		for _, gl in ipairs(glints) do tw(gl, t, { ImageTransparency = 1 }) end
		task.delay(t + 0.05, function() o:Destroy() end)
		return center
	end

	function o:Destroy()
		if not o.Alive then return end
		o.Alive = false
		conn:Disconnect()
		model:Destroy()
		deco:Destroy()
	end
	return o
end

---------------------------------------------------------------- frozen monsters
local frozen = {} -- model -> true
local pool = {} -- Highlights
local function startHighlights()
	local enemies = workspace:WaitForChild("Enemies", 60)
	if not enemies then return end
	local function watch(m)
		if not m:IsA("Model") then return end
		local function upd()
			frozen[m] = m:GetAttribute("Frozen") == true or nil
		end
		m:GetAttributeChangedSignal("Frozen"):Connect(upd)
		upd()
	end
	for _, m in ipairs(enemies:GetChildren()) do watch(m) end
	enemies.ChildAdded:Connect(watch)
	enemies.ChildRemoved:Connect(function(m) frozen[m] = nil end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then return end
		acc = 0
		if not next(frozen) and #pool == 0 then return end
		local cam = workspace.CurrentCamera
		local cp = cam and cam.CFrame.Position or Vector3.zero
		local list = {}
		for m in pairs(frozen) do
			if m.Parent and m.PrimaryPart then
				table.insert(list, { m = m, d = (m.PrimaryPart.Position - cp).Magnitude })
			else
				frozen[m] = nil
			end
		end
		table.sort(list, function(a, b) return a.d < b.d end)
		for i = 1, math.max(#list, #pool) do
			local e = list[i]
			local h = pool[i]
			if e and i <= PullWorldFx.MaxHighlights then
				if not h then
					h = Instance.new("Highlight")
					h.Name = "Frozen"
					h.FillColor = Color3.fromRGB(214, 224, 238)
					h.OutlineColor = WHITE
					h.OutlineTransparency = 0.15
					h.DepthMode = Enum.HighlightDepthMode.Occluded
					h.Parent = folder()
					pool[i] = h
				end
				if h.Adornee ~= e.m then
					h.Adornee = e.m
					h.FillTransparency = 0 -- a white flash as time stops, settling to a pale tint
					tw(h, 0.4, { FillTransparency = 0.42 })
				end
				h.Enabled = true
			elseif h then
				h.Enabled = false
				h.Adornee = nil
			end
		end
		if not next(frozen) then
			for _, h in ipairs(pool) do h:Destroy() end
			table.clear(pool)
		end
	end)
end

---------------------------------------------------------------- other players' pillars
local function tierColor(tierId)
	local r = Rarities.ById and Rarities.ById[tierId]
	return r and r.Color or WHITE
end

local function otherPillar(payload)
	if type(payload) ~= "table" or payload.UserId == player.UserId then
		return -- the roller's own cutscene draws theirs
	end
	local plan = PullMoment.Plan(payload.Odds)
	if not plan or plan.Kind ~= "Cataclysm" then return end
	local who = Players:GetPlayerByUserId(payload.UserId or 0)
	local function spot()
		local hrp = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		return hrp and hrp.Position or payload.Position
	end
	local t0 = tonumber(payload.At) or workspace:GetServerTimeNow()
	local function at(sec, fn)
		task.delay(math.max(0, t0 + sec - workspace:GetServerTimeNow()), fn)
	end
	local fx
	at(plan.RitualAt, function()
		local pos = spot()
		if not pos then return end
		fx = PullWorldFx.Pillar(pos, tierColor(payload.Rarity))
		fx:Rise()
	end)
	for i, b in ipairs(plan.Beats) do
		at(b, function() if fx then fx:Beat(0.6 + 0.4 * i / #plan.Beats) end end)
	end
	at(plan.ImplodeAt, function() if fx then fx:Implode(0.45) end end)
	at(plan.ShatterAt, function() if fx then fx:Shatter() end end)
	at(plan.Length, function() if fx then fx:Linger((require(Data.GameConfig).Reveal.Moment or {}).PillarLinger or 4) end end)
	at(plan.Length + 10, function() if fx then fx:Destroy() end end)
end

function PullWorldFx:Start()
	task.spawn(startHighlights)
	local announce = RS:WaitForChild("Remotes"):WaitForChild("Announce")
	announce.OnClientEvent:Connect(function(kind, payload)
		if kind == "PullPillar" then
			local ok, err = pcall(otherPillar, payload)
			if not ok then warn("[PullWorldFx] " .. tostring(err)) end
		end
	end)
end

return PullWorldFx
