-- FxController: draws turret shots sent by the server on the TurretFx unreliable remote:
--   (fromPos, toPositions, projectile, color, splash)
-- Cheap, short-lived, client-only parts in workspace.ClientFx (max MAX_PARTS alive):
-- tracers for Bullet/Arrow/Cannonball/Rocket/Frost, fading neon lines for Laser/Beam,
-- zig-zag chains for Lightning, and an expanding sphere for splash damage and Mine blasts.

local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local MAX_PARTS = 150
local TRACER_SPEED = 260 -- studs per second (flight time is clamped to 0.12-0.25 s)

local TRACERS = {
	Bullet = { Size = Vector3.new(0.3, 0.3, 1.4), Shape = Enum.PartType.Block },
	Arrow = { Size = Vector3.new(0.2, 0.2, 2.2), Shape = Enum.PartType.Block, Material = Enum.Material.Wood },
	Cannonball = { Size = Vector3.new(1.3, 1.3, 1.3), Shape = Enum.PartType.Ball, Material = Enum.Material.Metal },
	Rocket = { Size = Vector3.new(0.55, 0.55, 1.8), Shape = Enum.PartType.Block },
	Frost = { Size = Vector3.new(0.9, 0.9, 0.9), Shape = Enum.PartType.Ball, Material = Enum.Material.Ice },
}

local FxController = {}
local folder
local live = 0

local function newPart(size: Vector3, color: Color3, material, shape)
	if live >= MAX_PARTS then
		return nil
	end
	live += 1
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Neon
	if shape then
		p.Shape = shape
	end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Destroying:Connect(function()
		live -= 1
	end)
	return p
end

local function fadeOut(p, time: number, props)
	props = props or {}
	props.Transparency = 1
	local tw = TweenService:Create(p, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw.Completed:Connect(function()
		p:Destroy()
	end)
	tw:Play()
end

local function blast(pos: Vector3, radius: number, color: Color3)
	local p = newPart(Vector3.new(1, 1, 1), color, Enum.Material.Neon, Enum.PartType.Ball)
	if not p then
		return
	end
	p.Transparency = 0.35
	p.CFrame = CFrame.new(pos)
	p.Parent = folder
	local d = math.max(radius, 1) * 2
	fadeOut(p, 0.3, { Size = Vector3.new(d, d, d) })
end

-- A straight neon bar from a to b (used for lasers, beams and lightning segments).
local function line(a: Vector3, b: Vector3, width: number, color: Color3, time: number)
	local len = (b - a).Magnitude
	if len < 0.05 then
		return
	end
	local p = newPart(Vector3.new(width, width, len), color)
	if not p then
		return
	end
	p.CFrame = CFrame.lookAt((a + b) / 2, b)
	p.Parent = folder
	fadeOut(p, time, { Size = Vector3.new(width * 0.2, width * 0.2, len) })
end

local function tracer(from: Vector3, to: Vector3, kind: string, color: Color3, splash: number)
	local style = TRACERS[kind] or TRACERS.Bullet
	local p = newPart(style.Size, color, style.Material, style.Shape)
	if not p then
		return
	end
	local dist = (to - from).Magnitude
	local time = math.clamp(dist / TRACER_SPEED, 0.12, 0.25)
	local look = dist > 0.05 and CFrame.lookAt(from, to) or CFrame.new(from)
	p.CFrame = look
	p.Parent = folder
	local tw = TweenService:Create(p, TweenInfo.new(time, Enum.EasingStyle.Linear), { CFrame = look.Rotation + to })
	tw.Completed:Connect(function()
		p:Destroy()
		if splash > 0 then
			blast(to, splash, color)
		elseif kind == "Frost" then
			blast(to, 1.5, color)
		end
	end)
	tw:Play()
end

local function lightning(from: Vector3, targets, color: Color3)
	local prev = from
	for _, to in ipairs(targets) do
		local last = prev
		for i = 1, 4 do
			local pt = prev:Lerp(to, i / 4)
			if i < 4 then
				pt += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2.4
			end
			line(last, pt, 0.3, color, 0.18)
			last = pt
		end
		prev = to
	end
end

-- Melee swing: a curved arc of short neon bars in front of the attacker, fading in ~0.15 s.
local function slash(from: Vector3, to: Vector3, color: Color3)
	local dir = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	if dir.Magnitude < 0.1 then
		return
	end
	local reach = math.clamp(dir.Magnitude, 3, 9)
	dir = dir.Unit
	local center = from + Vector3.new(0, 0.5, 0)
	local prev
	for a = -60, 60, 20 do
		local r = CFrame.Angles(0, math.rad(a), 0) * dir
		local pt = center + r * (reach * (1 - math.abs(a) / 400))
		if prev then
			line(prev, pt, 0.5, color, 0.15)
		end
		prev = pt
	end
end

-- Muzzle flash: a tiny neon ball that pops and fades in 0.08 s.
local function muzzleFlash(pos: Vector3, color: Color3)
	local p = newPart(Vector3.new(0.6, 0.6, 0.6), color:Lerp(Color3.new(1, 1, 1), 0.5), Enum.Material.Neon, Enum.PartType.Ball)
	if not p then
		return
	end
	p.CFrame = CFrame.new(pos)
	p.Parent = folder
	fadeOut(p, 0.08, { Size = Vector3.new(1.6, 1.6, 1.6) })
end

-- Recoil: nudge the firing turret's Head back along its facing and snap it home (client-only; the
-- server's next aim pivot replicates over it anyway). Heads are found near the shot origin.
local lastRecoil = setmetatable({}, { __mode = "k" })
local function recoil(from: Vector3)
	local placed = workspace:FindFirstChild("Placed")
	local cam = workspace.CurrentCamera
	if not placed or not cam or (cam.CFrame.Position - from).Magnitude > 150 then
		return
	end
	for _, m in ipairs(placed:GetChildren()) do
		local head = m:FindFirstChild("Head")
		if head and head:IsA("Model") and head.PrimaryPart then
			local muzzle = head.PrimaryPart:FindFirstChild("Muzzle")
			if muzzle and (muzzle.WorldPosition - from).Magnitude < 1.5 then
				local now = os.clock()
				if now - (lastRecoil[head] or 0) < 0.15 then
					return
				end
				lastRecoil[head] = now
				local cf = head:GetPivot()
				local back = cf * CFrame.new(0, 0, 0.35)
				head:PivotTo(back)
				task.delay(0.07, function()
					if head.Parent and head:GetPivot().Position:FuzzyEq(back.Position, 0.01) then
						head:PivotTo(cf)
					end
				end)
				return
			end
		end
	end
end

local function onFx(from, targets, projectile, color, splash)
	if typeof(from) ~= "Vector3" or type(targets) ~= "table" then
		return
	end
	color = typeof(color) == "Color3" and color or Color3.new(1, 1, 0.6)
	splash = tonumber(splash) or 0
	projectile = tostring(projectile)

	if projectile == "Slash" then
		if typeof(targets[1]) == "Vector3" then
			slash(from, targets[1], color)
		end
	elseif projectile == "Mine" then
		if typeof(targets[1]) == "Vector3" then
			blast(targets[1], splash > 0 and splash or 6, color)
		end
	elseif projectile == "Lightning" then
		lightning(from, targets, color)
	elseif projectile == "Laser" or projectile == "Beam" then
		local width = projectile == "Beam" and 0.7 or 0.25
		for _, to in ipairs(targets) do
			if typeof(to) == "Vector3" then
				line(from, to, width, color, projectile == "Beam" and 0.25 or 0.15)
				if splash > 0 then
					blast(to, splash, color)
				end
			end
		end
	else
		for _, to in ipairs(targets) do
			if typeof(to) == "Vector3" then
				tracer(from, to, projectile, color, splash)
			end
		end
	end
	if projectile ~= "Slash" and projectile ~= "Mine" then
		muzzleFlash(from, color)
		recoil(from)
	end
end

function FxController:Start()
	folder = workspace:FindFirstChild("ClientFx")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "ClientFx"
		folder.Parent = workspace
	end
	RS:WaitForChild("Remotes"):WaitForChild("TurretFx").OnClientEvent:Connect(onFx)
end

return FxController
