-- TurretFx Pools: the loose things of every turret show, made once and used again: props (boulders, snowballs, built with
-- Util.TurretKit), single cubes and beams of light. No Instance is made for a shot once a few are in the pool. All of them are
-- moved with the one BulkMoveTo a frame of TurretShowController. Rings, chunks and dust come from MonsterFx.Kit.
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS.Shared.Data.TurretShow)
local TurretKit = require(RS.Shared.Util.TurretKit)
local ShowMath = require(RS.Shared.Util.ShowMath)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)

local Pools = {}
local FAR = Kit.FAR
local UP = Vector3.yAxis

-- a cap, lowered by Settings > Performance
local function cap(n: number): number
	return Kit.Low() and math.floor(n * Cfg.LowShare) or n
end

---------------------------------------------------------------- props: things made of several parts
local spare = {} -- [build function] = list of free props

local function takeProp(build, item)
	local pool = spare[build]
	if not pool then
		pool = {}
		spare[build] = pool
	end
	local prop = table.remove(pool)
	if prop then return prop end
	prop = { Build = build, Parts = TurretKit.Prop(build, item), Factor = 1 }
	for _, e in ipairs(prop.Parts) do
		e.Part.CFrame = FAR
		e.Part.Parent = Kit.Folder()
	end
	return prop
end

local function freeProp(prop)
	local pool = spare[prop.Build]
	for _, e in ipairs(prop.Parts) do
		if #pool >= Cfg.SpareProps then e.Part:Destroy() else e.Part.CFrame = FAR end
	end
	if #pool < Cfg.SpareProps then table.insert(pool, prop) end
end

-- sizes are written only when they changed enough to see (a growing snowball: about 20 steps)
local function resize(prop, f: number)
	if math.abs(f - prop.Factor) < 0.04 * prop.Factor then return end
	prop.Factor = f
	for _, e in ipairs(prop.Parts) do e.Part.Size = e.Size * f end
end

---------------------------------------------------------------- throws
local throws = {}

-- Sends a prop along a path (ShowMath.Path). o = { At (server time the clock starts), Size, SizeEnd (x the prop's own size),
-- Radius (of the prop, x its size: it rolls and stands on the ground with it), Tumble (turns a second in the air), OnLeg(i,
-- point) each time it reaches a point, OnEnd(point), Stick (list of extra props' build functions, see Stage:Stick) }.
function Pools.Throw(build, item, points, times, arcs, o)
	if #throws >= cap(Cfg.MaxThrows) then return nil end
	local w = { Prop = takeProp(build, item), P = points, T = times, H = arcs, At = o.At, O = o, Leg = 2, Turn = CFrame.identity,
		Last = points[1], Extra = {} }
	table.insert(throws, w)
	return w
end

-- One more prop on a thing that is flying or rolling (a goblin stuck in the snowball): off = where on it, a CFrame.
function Pools.Stick(throw, build, item, off: CFrame, size: number)
	if throw.Done then return end
	local p = takeProp(build, item)
	resize(p, size)
	table.insert(throw.Extra, { Prop = p, Off = off })
end

local function endThrow(i: number)
	local w = throws[i]
	w.Done = true
	freeProp(w.Prop)
	for _, e in ipairs(w.Extra) do freeProp(e.Prop) end
	throws[i] = throws[#throws]
	throws[#throws] = nil
end

local function put(prop, cf: CFrame, f: number, parts, cframes)
	for _, e in ipairs(prop.Parts) do
		table.insert(parts, e.Part)
		local off = e.Off
		table.insert(cframes, cf * CFrame.new(off.Position * f) * off.Rotation)
	end
end

local function stepThrows(now: number, dt: number, parts, cframes)
	local i = 1
	while i <= #throws do
		local w = throws[i]
		local o = w.O
		local t = now - w.At
		local at, leg, k, over = ShowMath.Path(w.P, w.T, w.H, t)
		while w.Leg < leg or (over and w.Leg <= #w.P) do -- (every point it passed since the last frame, in order)
			local reached = w.Leg
			w.Leg += 1
			if o.OnLeg and reached < #w.P then o.OnLeg(reached, w.P[reached]) end
			if reached == #w.P then break end
		end
		if over then
			endThrow(i)
			if o.OnEnd then o.OnEnd(at) end
			continue
		end
		local total = w.T[#w.T] - w.T[1]
		local f = o.Size + ((o.SizeEnd or o.Size) - o.Size) * math.clamp((t - w.T[1]) / math.max(total, 1e-3), 0, 1)
		resize(w.Prop, f)
		-- it leaves from its middle and touches with its underside
		local r = (o.Radius or 0.5) * f
		local mid = at + UP * (r * (leg > 2 and 1 or k))
		local move = mid - w.Last
		local flat = Vector3.new(move.X, 0, move.Z)
		if flat.Magnitude > 1e-3 then
			w.Turn = CFrame.fromAxisAngle(UP:Cross(flat).Unit, flat.Magnitude / r) * w.Turn
		end
		w.Last = mid
		local cf = CFrame.new(mid) * w.Turn
		if Kit.Near(mid, Cfg.ThrowFar) then
			w.Shown = true
			put(w.Prop, cf, w.Prop.Factor, parts, cframes)
			for _, e in ipairs(w.Extra) do
				put(e.Prop, cf * CFrame.new(e.Off.Position * f) * e.Off.Rotation, e.Prop.Factor, parts, cframes)
			end
		elseif w.Shown then
			w.Shown = false
			put(w.Prop, FAR, 1, parts, cframes)
			for _, e in ipairs(w.Extra) do put(e.Prop, FAR, 1, parts, cframes) end
		end
		i += 1
	end
end

---------------------------------------------------------------- single cubes
local cubePool, cubes = {}, {}

-- A cube that lives `seconds`: o = { V (studs a second), G (pull down), Spin (turns a second), Glow, Shrink (default true: it
-- gets smaller over the last third) }
function Pools.Cube(at: CFrame, size: number, colour: Color3, seconds: number, o)
	if #cubes >= cap(Cfg.MaxCubes) then return nil end
	local p = table.remove(cubePool) or Kit.Part(Vector3.one)
	p.Name = "ShowCube"
	p.Size = Vector3.one * size
	p.Color = colour
	p.Material = o and o.Glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
	local c = { P = p, CF = at, Size = size, Now = size, T0 = Kit.Clock(), D = seconds, V = o and o.V or Vector3.zero, G = o and o.G or 0,
		Spin = o and o.Spin or 0, Shrink = not (o and o.Shrink == false) }
	table.insert(cubes, c)
	return c
end

local function stepCubes(parts, cframes)
	local now = Kit.Clock()
	local i = 1
	while i <= #cubes do
		local c = cubes[i]
		local t = now - c.T0
		if t >= c.D then
			c.P.CFrame = FAR
			table.insert(cubePool, c.P)
			cubes[i] = cubes[#cubes]
			cubes[#cubes] = nil
			continue
		end
		local k = t / c.D
		if c.Shrink and k > 0.65 then
			local want = c.Size * math.max(1 - (k - 0.65) / 0.35, 0.05)
			if c.Now - want > c.Size * 0.12 then
				c.Now = want
				c.P.Size = Vector3.one * want
			end
		end
		local cf = CFrame.new(c.CF.Position + c.V * t - UP * (0.5 * c.G * t * t)) * c.CF.Rotation
		if c.Spin ~= 0 then cf *= CFrame.Angles(t * c.Spin * 6.28, t * c.Spin * 4.1, 0) end
		table.insert(parts, c.P)
		table.insert(cframes, cf)
		i += 1
	end
end

---------------------------------------------------------------- beams of light (Beam between two points of the world)
local beamPool, beamCount = {}, 0

function Pools.Beam()
	local b = table.remove(beamPool)
	if b then return b end
	if beamCount >= cap(Cfg.MaxBeams) then return nil end
	beamCount += 1
	local anchor = Kit.Anchor() -- (at the world's origin: an attachment's Position is a point of the world)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Name, a1.Name = "ShowBeam0", "ShowBeam1"
	a0.Parent, a1.Parent = anchor, anchor
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.FaceCamera, beam.Segments = true, 1
	beam.LightEmission, beam.LightInfluence = 0.9, 0
	beam.Enabled = false
	beam.Parent = Kit.Folder()
	return { Beam = beam, A0 = a0, A1 = a1 }
end

function Pools.FreeBeam(b)
	b.Beam.Enabled = false
	table.insert(beamPool, b)
end

---------------------------------------------------------------- every frame
function Pools.Step(now: number, dt: number, parts, cframes)
	stepThrows(now, dt, parts, cframes)
	stepCubes(parts, cframes)
end

function Pools.Counts(): (number, number)
	return #throws, #cubes
end

return Pools
