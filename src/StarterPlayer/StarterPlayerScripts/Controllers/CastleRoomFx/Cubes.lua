-- CastleRoomFx Cubes: the parts that CastleRoomsController and CastleLinks draw with. Kept and used again; everything that moves in a
-- frame goes in one BulkMoveTo.
--   Cubes.Take(size, colour, glow?, clear?) -> part      Cubes.Give(part)      Cubes.Move(part, cframe)
--   Cubes.Loose(at (CFrame), size (Vector3), colour, seconds, { V, G, Spin, Glow, Clear, Swell })     one that flies by itself and is gone after that:
--       V = studs a second, G = pull down, Spin = turns a second, Swell = so many times as big at the end (smoke); else it shrinks at the
--       end (Keep: it doesn't). There is a limit for those (Data.CastleRooms Draw.Loose); Idle = only for looks (smoke, a flake): it gets
--       a share of that (Draw.Idle), so that there is room when something happens
--   Cubes.For(duty)      what is moved and thrown from now on is this room's (TurretFx.Director: one budget with the turrets' shows); nil = nobody's
--   Cubes.Step(dt)       once a frame, after everything else        Cubes.Flying() -> how many loose ones
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local DRAW = require(RS.Shared.Data.CastleRooms).Draw

local Cubes = {}

local AWAY = CFrame.new(0, 12000, 0)
local free, loose = {}, {}
local parts, to, slot = {}, {}, {}
local folder
local duty = nil

function Cubes.Folder()
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "CastleRooms"
		folder.Parent = workspace
	end
	return folder
end

-- "Desktop", "Phone" or "Low"
function Cubes.Quality(): string
	if Players.LocalPlayer:GetAttribute("LowFx") == true then return "Low" end
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled and "Phone" or "Desktop"
end

function Cubes.Take(size: Vector3, colour: Color3, glow: boolean?, clear: number?)
	local p = table.remove(free)
	if not p then
		p = Instance.new("Part")
		p.Name = "RoomCube"
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CFrame = AWAY
		p.Parent = Cubes.Folder()
	end
	p.Size, p.Color, p.Transparency = size, colour, clear or 0
	p.Material = glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.CastShadow = not glow and not clear and size.X * size.Y * size.Z > 0.3
	return p
end

function Cubes.Move(p, cf: CFrame)
	local i = slot[p]
	if not i then
		i = #parts + 1
		slot[p], parts[i] = i, p
		if duty then duty.Moved += 1 end
	end
	to[i] = cf
end

function Cubes.Hide(p)
	Cubes.Move(p, AWAY)
end

function Cubes.Give(p)
	Cubes.Move(p, AWAY)
	table.insert(free, p)
end

function Cubes.For(d)
	duty = d
end

function Cubes.Loose(at: CFrame, size: Vector3, colour: Color3, seconds: number, o)
	if #loose >= DRAW.Loose[Cubes.Quality()] * (o.Idle and DRAW.Idle or 1) or duty and not duty:Lets() then return false end
	local p = Cubes.Take(size, colour, o.Glow, o.Clear)
	p.CastShadow = false
	table.insert(loose, { P = p, At = at, Size = size, T = 0, D = seconds, V = o.V or Vector3.zero, G = o.G or 0, Spin = o.Spin or 0, Swell = o.Swell, Keep = o.Keep, K = 1, Duty = duty })
	Cubes.Move(p, at)
	return true
end

function Cubes.Flying(): number
	return #loose
end

function Cubes.Step(dt: number)
	duty = nil
	local i = 1
	while i <= #loose do
		local c = loose[i]
		c.T += dt
		if c.T >= c.D then
			Cubes.Give(c.P)
			loose[i] = loose[#loose]
			loose[#loose] = nil
			continue
		end
		if c.Duty then c.Duty.Moved += 1 end
		local u = c.T / c.D
		local k = c.Keep and 1 or c.Swell and (1 + (c.Swell - 1) * math.min(u * 1.6, 1)) * (u > 0.7 and (1 - u) / 0.3 or 1) or u > 0.65 and (1 - u) / 0.35 or 1
		if math.abs(k - c.K) > 0.1 then
			c.K = k
			c.P.Size = c.Size * math.max(k, 0.05)
		end
		local cf = CFrame.new(c.At.Position + c.V * c.T - Vector3.new(0, 0.5 * c.G * c.T * c.T, 0)) * c.At.Rotation
		if c.Spin ~= 0 then cf *= CFrame.Angles(c.T * c.Spin * 6.28, c.T * c.Spin * 4.1, 0) end
		Cubes.Move(c.P, cf)
		i += 1
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, to, Enum.BulkMoveMode.FireCFrameChanged)
		parts, to, slot = {}, {}, {}
	end
end

return Cubes
