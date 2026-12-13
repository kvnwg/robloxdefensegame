-- PolishFxController: cheap client-only juice.
--  * Enemy walk bob + sway (enemies within BOB_RADIUS): the Body is re-jointed to Root with a client
--    Weld whose C0 is animated; the other enemy parts are welded to the Body so they follow.
--  * Enemy death puff (one part + ParticleEmitter:Emit burst in the enemy's color) + 3D death sound.
--  * "+N" coin pop above the latest nearby kill when your Coins go up.
--  * Dust puff when a turret or structure is placed.
--  * Core gem slow spin + bob.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local AudioController = require(script.Parent.AudioController)

local PolishFxController = {}

local BOB_RADIUS = 150
local FX_RADIUS = 150
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local player = Players.LocalPlayer
local fxFolder
local enemies = {} -- model -> { Root, Weld, Base, Phase, Size, Color, Animated }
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

-- One invisible part with a ParticleEmitter, burst once and cleaned up.
local function puff(pos, color, count, size, speed)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.CFrame = CFrame.new(pos)
	local e = Instance.new("ParticleEmitter")
	e.Texture = SMOKE
	e.Color = ColorSequence.new(color)
	e.Enabled = false
	e.Lifetime = NumberRange.new(0.35, 0.6)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 4
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 1.8) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Parent = p
	p.Parent = getFolder()
	e:Emit(count)
	task.delay(0.8, function()
		p:Destroy()
	end)
end

local function coinPop(pos, amount)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(90, 30)
	bb.AlwaysOnTop = true
	bb.MaxDistance = FX_RADIUS
	bb.Parent = p
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(255, 214, 90)
	l.TextStrokeTransparency = 0.2
	l.TextStrokeColor3 = Color3.fromRGB(40, 30, 60)
	l.Text = "+" .. require(RS.Shared.Util.NumberFormat).Short(amount)
	l.Parent = bb
	p.Parent = getFolder()
	local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(p, info, { CFrame = p.CFrame + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(l, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(0.85, function()
		p:Destroy()
	end)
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
	local entry = { Root = root, Color = body.Color, Phase = math.random() * 6.28, Size = root.Size.X / 2 }
	enemies[model] = entry
	-- Re-joint: Body -> Root with an animatable Weld; everything else follows the Body.
	local ok = pcall(function()
		for _, wc in ipairs(body:GetChildren()) do
			if wc:IsA("WeldConstraint") then
				wc:Destroy()
			end
		end
		local w = Instance.new("Weld")
		w.Name = "BobWeld"
		w.Part0 = root
		w.Part1 = body
		w.C0 = root.CFrame:ToObjectSpace(body.CFrame)
		w.Parent = body
		entry.Weld = w
		entry.Base = w.C0
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("WeldConstraint") and d.Part0 == root and d.Part1 ~= body then
				d.Part0 = body
			end
		end
	end)
	if not ok then
		entry.Weld = nil
	end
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
	puff(pos, entry.Color, 14, 1.4 * math.max(entry.Size, 0.6), 10)
	AudioController.PlayAt("EnemyDeath", pos)
	lastKill = { Pos = pos, Time = os.clock() }
end

local acc = 0
local function animate(dt)
	acc += dt
	if acc < 1 / 30 then
		return
	end
	acc = 0
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local t = os.clock()
	for _, e in pairs(enemies) do
		local w = e.Weld
		if w and w.Parent then
			if (e.Root.Position - camPos).Magnitude <= BOB_RADIUS then
				local a = t * 9 + e.Phase
				local s = math.max(e.Size, 0.5)
				w.C0 = e.Base * CFrame.new(0, math.abs(math.sin(a)) * 0.35 * s, 0) * CFrame.Angles(0, 0, math.sin(a) * 0.08)
				e.Animated = true
			elseif e.Animated then
				w.C0 = e.Base
				e.Animated = false
			end
		end
	end
end

------------------------------------------------------------------ core gem
local gem, gemBase
local function findGem()
	local map = workspace:FindFirstChild("Map")
	local core = map and map:FindFirstChild("Core")
	local g = core and core:FindFirstChild("Gem")
	if g and g:IsA("BasePart") then
		if g ~= gem then
			gem, gemBase = g, g.CFrame
		end
	else
		gem = nil
	end
end

function PolishFxController:Start()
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

	-- Coin pop above the latest nearby kill
	local lastCoins = player:GetAttribute("Coins") or 0
	player:GetAttributeChangedSignal("Coins"):Connect(function()
		local c = player:GetAttribute("Coins") or 0
		local gain = c - lastCoins
		lastCoins = c
		if gain > 0 and lastKill and os.clock() - lastKill.Time < 0.4 then
			coinPop(lastKill.Pos, gain)
			lastKill = nil
		end
	end)

	-- Placement dust
	task.spawn(function()
		local placed = workspace:WaitForChild("Placed", 60)
		if not placed then
			return
		end
		placed.ChildAdded:Connect(function(m)
			task.wait()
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

	-- Core gem spin + bob
	local gemAcc = 2
	RunService.Heartbeat:Connect(function(dt)
		animate(dt)
		gemAcc += dt
		if gemAcc >= 2 then
			gemAcc = 0
			if not gem or not gem.Parent then
				findGem()
			end
		end
		if gem and gem.Parent and near(gem.Position, 300) then
			local t = os.clock()
			-- spin about the world Y axis, keeping the gem's own tilt
			gem.CFrame = CFrame.new(gemBase.Position + Vector3.new(0, math.sin(t * 1.5) * 0.3, 0))
				* CFrame.Angles(0, (t * 0.6) % (math.pi * 2), 0) * gemBase.Rotation
		end
	end)
end

return PolishFxController
