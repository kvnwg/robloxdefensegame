-- LavaRivers (Volcano): glowing lava strips across the land between the build area and the edge.
-- They move to new places at the start of every wave. Standing on one burns players and placed things.
local Players = game:GetService("Players")
local RunState = game:GetService("ReplicatedStorage"):WaitForChild("RunState")
local Impacts = require(script.Parent.Impacts)
local LavaRivers = {}
local cfg, conn
local strips = {} -- { {A, B, Parts} }

local function clear()
	for _, s in ipairs(strips) do for _, p in ipairs(s.Parts) do p:Destroy() end end
	table.clear(strips)
end

local function build()
	clear()
	local rng = Random.new()
	for _ = 1, cfg.Count do
		-- a chord through the ring 160..420 studs from the Core
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(180, 380)
		local mid = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local dir = Vector3.new(-math.sin(a), 0, math.cos(a))
		local len = rng:NextNumber(120, 220)
		local A, B = mid - dir * len / 2, mid + dir * len / 2
		local parts = {}
		local steps = math.ceil(len / 12)
		for i = 0, steps - 1 do
			local p0 = A:Lerp(B, i / steps)
			local p1 = A:Lerp(B, (i + 1) / steps)
			local g0, g1 = Impacts.GroundAt(p0.X, p0.Z), Impacts.GroundAt(p1.X, p1.Z)
			local part = Instance.new("Part")
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.Material = Enum.Material.Neon
			part.Color = Color3.fromRGB(255, 90, 20)
			part.Size = Vector3.new(cfg.Width, 0.6, (g1 - g0).Magnitude + 1)
			part.CFrame = CFrame.lookAt((g0 + g1) / 2 + Vector3.new(0, 0.3, 0), g1 + Vector3.new(0, 0.3, 0))
			part.Parent = Impacts.Folder()
			table.insert(parts, part)
		end
		table.insert(strips, { A = A, B = B, Parts = parts })
	end
end

local function onLava(pos)
	for _, s in ipairs(strips) do
		local ab = s.B - s.A
		local flat = Vector3.new(pos.X, 0, pos.Z)
		local t = math.clamp((flat - s.A):Dot(ab) / ab:Dot(ab), 0, 1)
		if (s.A + ab * t - flat).Magnitude <= cfg.Width / 2 then return true end
	end
	return false
end
LavaRivers.OnLava = onLava

function LavaRivers.Start(c)
	cfg = c
	build()
	conn = RunState:GetAttributeChangedSignal("Wave"):Connect(function() if cfg then build() end end)
end

function LavaRivers.Stop()
	cfg = nil
	if conn then conn:Disconnect() conn = nil end
	clear()
end

function LavaRivers.Tick(dt)
	if not cfg then return end
	local weather = require(script.Parent.Parent.WeatherService)
	for _, p in ipairs(Players:GetPlayers()) do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root and onLava(root.Position) then weather:HurtPlayer(p, cfg.PlayerDamagePerSecond * dt) end
	end
	local PlacementService = require(script.Parent.Parent.PlacementService)
	for _, obj in pairs(PlacementService:GetAll()) do
		if obj.Host == nil and onLava(obj.CFrame.Position) then
			PlacementService:Damage(obj, obj.MaxHealth * cfg.StructureDamagePerSecond * dt)
		end
	end
end

return LavaRivers
