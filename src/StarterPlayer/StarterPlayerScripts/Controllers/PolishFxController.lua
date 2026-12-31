-- PolishFxController: cheap client-only juice (tunables in Shared.Data.Fx).
--  (Enemy walk animation lives in EnemyAnimController; shot effects in FxController.)
--  * Enemy death: cartoon smoke puff in the enemy color (particles + a few swelling puff balls)
--    + 3D death sound.
--  * "+N" pop above the latest nearby kill when your Coins go up; the coins fly from the kill into the
--    Coin counter on screen (CoinFlyController, Luxury pass 3). The old 3D burst to the camera
--    (coinBurst) is only a fallback when the counter is hidden.
--  * You get hit: a red screen-edge vignette pulses, scaled by the damage (D7: enemies hunt players).
--  * Boss: ground shockwave at the boss when it spawns (Announce "BossSpawn"), camera shake on its
--    footsteps when it walks near you.
--  * Dust puff when a turret or structure is placed.
--  * Low health (Fx.LowHealth): below Threshold of your max health a persistent red screen-edge
--    pulse runs (the LowHealthAlarm heartbeat loop is in AudioController).
--  * Animations run on HitStopController's visual clock (they slow during a hit-stop).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(RS.Shared.Data.Fx)
local AudioController = require(script.Parent.AudioController)
local CameraShake = require(script.Parent.CameraShakeController)
local HitStop = require(script.Parent.HitStopController)

local PolishFxController = {}

local FX_RADIUS = Fx.Death.Radius
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FAR = CFrame.new(0, -10000, 0)
local WHITE = Color3.new(1, 1, 1)

local player = Players.LocalPlayer
local fxFolder
local enemies = {} -- model -> { Root, Color, Size, IsBoss, Last, Walked }
local lastKill -- { Pos, Time }

local function getFolder()
	if not fxFolder or not fxFolder.Parent then
		fxFolder = workspace:FindFirstChild("ClientFx")
		if not fxFolder then
			fxFolder = Instance.new("Folder")
			fxFolder.Name = "ClientFx"
			fxFolder.Parent = workspace
		end
	end
	return fxFolder
end

local function near(pos, radius)
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - pos).Magnitude <= radius
end

local function newPart(size, color, material, shape)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = size
	p.Color = color or WHITE
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.CFrame = FAR
	p.Parent = getFolder()
	return p
end

-- Per-frame animations: { T0, Dur, Step(alpha, elapsed), Done() }
local anims = {}
local function animate(dur, step, done)
	table.insert(anims, { T0 = HitStop.Clock(), Dur = dur, Step = step, Done = done })
end

-- One invisible part with a ParticleEmitter, burst once and cleaned up.
local function puff(pos, color, count, size, speed)
	local p = newPart(Vector3.new(1, 1, 1))
	p.Transparency = 1
	p.CFrame = CFrame.new(pos)
	local e = Instance.new("ParticleEmitter")
	e.Texture = SMOKE
	e.Color = ColorSequence.new(color)
	e.Enabled = false
	e.Lifetime = NumberRange.new(0.35, 0.6)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.Drag = 4
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 1.8) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Parent = p
	e:Emit(count)
	task.delay(0.8, function()
		p:Destroy()
	end)
end

------------------------------------------------------------------ death poof
local ballPool = {}
local function poof(pos, color, size)
	local c = Fx.Death
	puff(pos, color:Lerp(WHITE, 0.25), c.PuffCount, c.PuffSize * size, c.PuffSpeed)
	for _ = 1, c.PopBalls do
		local b = table.remove(ballPool) or newPart(Vector3.one, WHITE, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		b.Color = color:Lerp(WHITE, 0.15 + math.random() * 0.35)
		local off = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 2.2 * size
		local base = pos + off
		local maxS = (0.9 + math.random() * 0.8) * size * 1.6
		local rise = 1 + math.random() * 1.5
		b.Transparency = 0
		b.Size = Vector3.one * 0.2
		b.CFrame = CFrame.new(base)
		animate(c.PopTime * (0.8 + math.random() * 0.5), function(a)
			local s = maxS * math.sin(math.min(a * 1.3, 1) * math.pi * 0.5) * (1 - a * 0.4)
			b.Size = Vector3.new(s, s, s)
			b.Transparency = math.max(0, (a - 0.45) / 0.55)
			b.CFrame = CFrame.new(base + Vector3.new(0, rise * a, 0))
		end, function()
			b.CFrame = FAR
			table.insert(ballPool, b)
		end)
	end
end

------------------------------------------------------------------ coin burst
local coinPool, coinsLive = {}, 0
local function coinBurst(pos, amount)
	local c = Fx.Coins
	local n = math.clamp(math.floor(c.Min + math.log10(math.max(amount, 1)) * 1.5), c.Min, c.Max)
	for i = 1, n do
		if coinsLive >= c.Pool then
			return
		end
		coinsLive += 1
		local coin = table.remove(coinPool)
		if not coin then
			coin = newPart(c.Size, c.Color, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			coin.Reflectance = 0.25
		end
		coin.Transparency = 0
		coin.Size = c.Size
		local ang = (i / n) * math.pi * 2 + math.random() * 0.6
		local out = Vector3.new(math.cos(ang), 0, math.sin(ang)) * (c.Spread * (0.5 + math.random() * 0.5))
		local start = pos + Vector3.new(0, 1, 0)
		local apex = start + out + Vector3.new(0, c.PopHeight * (0.7 + math.random() * 0.5), 0)
		local spin = c.SpinSpeed * (0.8 + math.random() * 0.4)
		local t0 = os.clock()
		local delay = (i - 1) * 0.02
		local total = c.PopTime + c.FlyTime + delay
		animate(total, function(_, el)
			local rot = CFrame.Angles(0, (os.clock() - t0) * spin, 0) -- upright coin (cylinder axis = X) spinning about Y
			if el < c.PopTime + delay then
				local a = math.clamp((el - delay) / c.PopTime, 0, 1)
				local p = start:Lerp(apex, 1 - (1 - a) ^ 2)
				coin.CFrame = CFrame.new(p) * rot
			else
				local a = (el - c.PopTime - delay) / c.FlyTime
				local cam = workspace.CurrentCamera
				local target = cam and (cam.CFrame * CFrame.new(0, -1.5, -4)).Position or apex
				local p = apex:Lerp(target, a * a)
				local s = 1 - a * 0.7
				coin.Size = Vector3.new(c.Size.X, c.Size.Y * s, c.Size.Z * s)
				coin.Transparency = a * a
				coin.CFrame = CFrame.new(p) * rot
			end
		end, function()
			coin.CFrame = FAR
			coinsLive -= 1
			table.insert(coinPool, coin)
		end)
	end
end

local function coinPop(pos, amount)
	local p = newPart(Vector3.new(0.2, 0.2, 0.2))
	p.Transparency = 1
	p.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(90, 30)
	bb.AlwaysOnTop = true
	bb.MaxDistance = FX_RADIUS
	bb.Parent = p
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(255, 214, 90)
	l.TextStrokeTransparency = 0.2
	l.TextStrokeColor3 = Color3.fromRGB(40, 30, 60)
	l.Text = "+" .. require(RS.Shared.Util.NumberFormat).Short(amount)
	l.Parent = bb
	local sc = Instance.new("UIScale")
	sc.Scale = 0.4
	sc.Parent = l
	TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(p, info, { CFrame = p.CFrame + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.35), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(0.9, function()
		p:Destroy()
	end)
end

------------------------------------------------------------------ shockwave (boss entrance)
local function shockwave(pos)
	local c = Fx.Boss
	for i = 1, 2 do
		local ring = newPart(Vector3.new(0.6, 4, 4), c.ShockwaveColor, Enum.Material.Neon, Enum.PartType.Cylinder)
		local cf = CFrame.new(pos + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		ring.CFrame = cf
		local d = c.ShockwaveRadius * 2 * (i == 1 and 1 or 0.6)
		local dur = c.ShockwaveTime * (i == 1 and 1 or 0.75)
		animate(dur, function(a)
			local s = 4 + (d - 4) * (1 - (1 - a) ^ 3)
			ring.Size = Vector3.new(0.6 * (1 - a) + 0.1, s, s)
			ring.Transparency = 0.1 + 0.9 * a
		end, function()
			ring:Destroy()
		end)
	end
	puff(pos, Color3.fromRGB(180, 160, 130), 24, 4, 26)
end

local function onBossSpawn()
	local folder = workspace:FindFirstChild("Enemies")
	if not folder then
		return
	end
	local t0 = os.clock()
	while os.clock() - t0 < 2 do
		for _, m in ipairs(folder:GetChildren()) do
			if m:GetAttribute("IsBoss") then
				local root = m:FindFirstChild("Root")
				if root then
					local pos = root.Position - Vector3.new(0, (m:GetAttribute("RootHeight") or root.Size.Y / 2), 0)
					if near(pos, 400) then
						shockwave(pos)
					end
					return
				end
			end
		end
		task.wait(0.1)
	end
end

------------------------------------------------------------------ enemies
local function setupEnemy(model)
	if not model:IsA("Model") then
		return
	end
	local root = model:WaitForChild("Root", 3)
	local body = model:WaitForChild("Body", 3)
	if not root or not body or not model.Parent then
		return
	end
	enemies[model] = {
		Root = root, Color = body.Color, Size = root.Size.X / 2,
		IsBoss = model:GetAttribute("IsBoss") == true, Last = root.Position, Walked = 0,
	}
end

-- EnemyHitReactController (loaded on first use; false if missing): a killed monster may stand white a moment first
local hitReact
local function killPauseLeft(model)
	if hitReact == nil then
		local mod = script.Parent:FindFirstChild("EnemyHitReactController")
		local ok, m = pcall(function()
			return mod and require(mod)
		end)
		hitReact = (ok and type(m) == "table" and m.KillPauseLeft) and m or false
	end
	if not hitReact then
		return 0
	end
	local ok, left = pcall(hitReact.KillPauseLeft, model)
	return ok and type(left) == "number" and left or 0
end

local function onEnemyRemoved(model)
	local entry = enemies[model]
	enemies[model] = nil
	if not entry then
		return
	end
	local pos = entry.Root.Position
	if not near(pos, FX_RADIUS) then
		return
	end
	lastKill = { Pos = pos, Time = os.clock() }
	local function burst()
		poof(pos, entry.Color, math.clamp(entry.Size, 0.6, 4))
		AudioController.PlayAt("EnemyDeath", pos)
	end
	-- a killed monster that stands white first (Data.HitReact.Kill) gets its poof and sound as it falls
	local wait = killPauseLeft(model)
	if wait > 0.01 then
		task.delay(wait, burst)
	else
		burst()
	end
end

local stompAcc = 0
local function updateBossStomps(dt)
	stompAcc += dt
	if stompAcc < 0.1 then
		return
	end
	stompAcc = 0
	local c = Fx.Boss
	for _, e in pairs(enemies) do
		if e.IsBoss and e.Root.Parent then
			local pos = e.Root.Position
			local d = pos - e.Last
			e.Last = pos
			e.Walked += Vector3.new(d.X, 0, d.Z).Magnitude
			if e.Walked >= c.StompEvery then
				e.Walked = 0
				CameraShake.ShakeAt(pos, c.StompIntensity, c.StompDuration, c.StompRadius)
			end
		end
	end
end

local vignette -- { frames }
local function buildVignette()
	local gui = Instance.new("ScreenGui")
	gui.Name = "FxVignette"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.Parent = player:WaitForChild("PlayerGui")
	local color = Fx.PlayerHit.VignetteColor
	local frames = {}
	-- side, size, position, gradient rotation (gradient goes opaque at the screen edge)
	local sides = {
		{ UDim2.new(1, 0, 0.28, 0), UDim2.new(0, 0, 0, 0), 90 },
		{ UDim2.new(1, 0, 0.28, 0), UDim2.new(0, 0, 0.72, 0), -90 },
		{ UDim2.new(0.22, 0, 1, 0), UDim2.new(0, 0, 0, 0), 0 },
		{ UDim2.new(0.22, 0, 1, 0), UDim2.new(0.78, 0, 0, 0), 180 },
	}
	for _, s in ipairs(sides) do
		local f = Instance.new("Frame")
		f.Size, f.Position = s[1], s[2]
		f.BackgroundColor3 = color
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Active = false
		local g = Instance.new("UIGradient")
		g.Rotation = s[3]
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.75), NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = f
		f.Parent = gui
		table.insert(frames, f)
	end
	vignette = frames
end

local hitLevel = 0 -- red edge strength from your hits, decays over VignetteTime
local lastHit = 0
local function onPlayerHit(frac)
	local c = Fx.PlayerHit
	local now = os.clock()
	if now - lastHit < c.MinGap then
		return
	end
	lastHit = now
	local strength = math.clamp(c.VignetteMin + (1 - c.VignetteMin) * frac / c.VignetteFull, 0, 1)
	hitLevel = math.max(hitLevel, strength * 0.85)
end

-- Red screen edge: max of the decaying hit pulse and the persistent low-health pulse.
local lastVignette = -1
local function updateVignette(dt, frac, inRun)
	if not vignette then
		return
	end
	hitLevel = math.max(0, hitLevel - dt * 0.85 / Fx.PlayerHit.VignetteTime)
	local low = 0
	local cfg = Fx.LowHealth
	if inRun and frac > 0 and frac < cfg.Threshold then
		local beat = math.sin(os.clock() * cfg.Speed)
		beat = beat > 0 and beat ^ 3 or 0 -- sharp heartbeat-like peaks
		low = cfg.Min + (cfg.Max - cfg.Min) * beat
	end
	local s = math.max(hitLevel, low)
	if math.abs(s - lastVignette) > 0.005 then
		lastVignette = s
		for _, f in ipairs(vignette) do
			f.BackgroundTransparency = 1 - s
		end
	end
end

------------------------------------------------------------------ start
function PolishFxController:Start()
	-- Roblox's own health bar and red hurt overlay off: the wave card shows your health and the red edge below is ours
	-- (D7). Roblox's overlay doubled every hit and flashed whenever max health went down: the wave gamble's loss
	-- lowers it, so it gave the result away while the coin was still spinning.
	pcall(game:GetService("StarterGui").SetCoreGuiEnabled, game:GetService("StarterGui"), Enum.CoreGuiType.Health, false)

	-- Enemies
	task.spawn(function()
		local folder = workspace:WaitForChild("Enemies", 60)
		if not folder then
			return
		end
		for _, m in ipairs(folder:GetChildren()) do
			task.spawn(setupEnemy, m)
		end
		folder.ChildAdded:Connect(function(m)
			task.spawn(setupEnemy, m)
		end)
		folder.ChildRemoved:Connect(onEnemyRemoved)
	end)

	-- Coin burst + pop above the latest nearby kill
	local DROPS = require(RS.Shared.Data.CoinDrops).Enabled == true
	local lastCoins = player:GetAttribute("Coins") or 0
	player:GetAttributeChangedSignal("Coins"):Connect(function()
		local c = player:GetAttribute("Coins") or 0
		local gain = c - lastCoins
		lastCoins = c
		-- kills pay nothing at once when their gold drops on the ground (CoinDropController shows the pickup)
		if gain > 0 and lastKill and os.clock() - lastKill.Time < 0.4 and not DROPS then
			coinPop(lastKill.Pos, gain)
			local ok, flew = pcall(function()
				return require(script.Parent.CoinFlyController).Fly(lastKill.Pos, gain)
			end)
			if not (ok and flew) then
				coinBurst(lastKill.Pos, gain)
			end
			lastKill = nil
		end
	end)

	-- Your hits (red edge) and low health
	task.spawn(buildVignette)
	local runState = RS:WaitForChild("RunState")
	local healthFrac, inRun = 1, false
	local function refreshRunState()
		local st = runState:GetAttribute("State")
		inRun = st == "Wave" or st == "Intermission"
	end
	runState:GetAttributeChangedSignal("State"):Connect(refreshRunState)
	refreshRunState()
	local function watchHumanoid(ch)
		local hum = ch:WaitForChild("Humanoid", 10)
		if not hum then
			return
		end
		local last, lastMax = hum.Health, hum.MaxHealth
		healthFrac = hum.MaxHealth > 0 and hum.Health / hum.MaxHealth or 1
		hum.HealthChanged:Connect(function(h)
			local max = hum.MaxHealth
			if max > 0 then
				local drop = last - h
				-- a lower max health (the server sets MaxHealth first, CombatService) is a rescale, not a hit: the wave
				-- gamble's loss lowers it, and the red flash gave the result away before the coin landed
				if drop > 0 and inRun and max >= lastMax - 1e-6 then
					onPlayerHit(drop / max)
				end
				healthFrac = math.clamp(h / max, 0, 1)
			end
			last, lastMax = h, max
		end)
	end
	player.CharacterAdded:Connect(function(ch)
		healthFrac = 1
		task.spawn(watchHumanoid, ch)
	end)
	if player.Character then
		task.spawn(watchHumanoid, player.Character)
	end

	-- Boss entrance shockwave
	RS:WaitForChild("Remotes"):WaitForChild("Announce").OnClientEvent:Connect(function(kind)
		if kind == "BossSpawn" then
			task.spawn(onBossSpawn)
		end
	end)

	-- Placement dust
	task.spawn(function()
		local placed = workspace:WaitForChild("Placed", 60)
		if not placed then
			return
		end
		-- Atomic models are re-added when they stream back in: one puff per PlacedId.
		local seenPlaced = {}
		for _, m in ipairs(placed:GetChildren()) do
			seenPlaced[m:GetAttribute("PlacedId") or m] = true
		end
		placed.ChildAdded:Connect(function(m)
			local id = m:GetAttribute("PlacedId") or m
			if seenPlaced[id] then
				return
			end
			seenPlaced[id] = true
			task.wait()
			-- the dust kicks up when the assembly animation locks in (PlaceAssemblyController)
			local lockIn = require(script.Parent.PlaceAssemblyController).LockDelay(m)
			if lockIn > 0 then
				task.wait(lockIn)
			end
			if not m:IsA("Model") or not m.Parent then
				return
			end
			local cf, size = m:GetBoundingBox()
			local pos = cf.Position - Vector3.new(0, size.Y / 2, 0)
			if near(pos, FX_RADIUS) then
				puff(pos, Color3.fromRGB(190, 170, 140), 18, math.clamp(size.X / 3, 1.5, 5), 12)
			end
		end)
	end)

	-- Per-frame: boss stomps, red edge
	RunService.Heartbeat:Connect(function(dt)
		updateVignette(dt, healthFrac, inRun)
		updateBossStomps(dt)
	end)
	RunService.RenderStepped:Connect(function()
		local now = HitStop.Clock()
		local i = 1
		while i <= #anims do
			local an = anims[i]
			local el = now - an.T0
			if el >= an.Dur then
				anims[i] = anims[#anims]
				anims[#anims] = nil
				pcall(an.Step, 1, an.Dur)
				if an.Done then
					pcall(an.Done)
				end
			else
				local ok, err = pcall(an.Step, el / an.Dur, el)
				if not ok then
					warn("[PolishFxController] " .. tostring(err))
					an.T0 = -math.huge
				end
				i += 1
			end
		end
	end)
end

return PolishFxController
