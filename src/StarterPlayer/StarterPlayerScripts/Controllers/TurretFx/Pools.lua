-- TurretFx Pools: the loose things of every turret show, made once and used again: props (boulders, snowballs, built with
-- Util.TurretKit), single cubes and beams of light. No Instance is made for a shot once a few are in the pool. All of them are
-- moved with the one BulkMoveTo a frame of TurretShowController. Rings, chunks and dust come from MonsterFx.Kit.
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS.Shared.Data.TurretShow)
local HOT = require(RS.Shared.Data.Combos).Hot
local TurretKit = require(RS.Shared.Util.TurretKit)
local ItemModels = require(RS.Shared.Util.ItemModels)
local ShowMath = require(RS.Shared.Util.ShowMath)
local ActPath = require(RS.Shared.Util.ActPath)
local Eye = require(script.Parent.Eye)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)

local Pools = {}
local FAR = Kit.FAR
local UP = Vector3.yAxis

-- a cap, lowered by Settings > Performance
local function cap(n: number): number
	return Kit.Low() and math.floor(n * Cfg.LowShare) or n
end

---------------------------------------------------------------- props: things made of several parts
local spare = {} -- [build function][mutation or ""] = list of free props

-- hot: it comes out of a castle's Forge
local function takeProp(build, item, mutation: string, hot: boolean?)
	local kinds = spare[build] or {}
	spare[build] = kinds
	local key = hot and mutation .. "+Hot" or mutation
	local pool = kinds[key] or {}
	kinds[key] = pool
	local prop = table.remove(pool)
	if prop then return prop end
	prop = { Pool = pool, Parts = TurretKit.Prop(build, item), Factor = 1 }
	for i, e in ipairs(prop.Parts) do
		ItemModels.TintPart(e.Part, mutation)
		if hot then
			e.Part.Color = e.Part.Color:Lerp(HOT.Colours[i % #HOT.Colours + 1], HOT.Mix)
			if i % 2 == 0 then e.Part.Material = Enum.Material.Neon end
		end
		e.Part.CFrame = FAR
		e.Part.Parent = Kit.Folder()
		e.Cut = e.Off
	end
	return prop
end

local function freeProp(prop)
	local pool = prop.Pool
	for _, e in ipairs(prop.Parts) do
		if #pool >= Cfg.SpareProps then e.Part:Destroy() else e.Part.CFrame = FAR end
	end
	if #pool < Cfg.SpareProps then table.insert(pool, prop) end
end

-- sizes are written only when they changed enough to see (a growing snowball: about 20 steps)
local function resize(prop, f: number)
	if math.abs(f - prop.Factor) < 0.04 * prop.Factor then return end
	prop.Factor = f
	for _, e in ipairs(prop.Parts) do
		e.Part.Size = e.Size * f
		e.Cut = CFrame.new(e.Off.Position * f) * e.Off.Rotation -- (where it is on it at this size)
	end
end

---------------------------------------------------------------- throws
local throws = {}

-- Sends a prop along a path (ShowMath.Path); it turns as it goes. o = {
--   At = server time its clock starts, Mutation = the turret's (its colours),
--   Radius = the prop's own radius as its build function makes it, Studs = the radius it is drawn with (Pools.Grow changes it),
--   Turn = how it lies when it leaves (a CFrame's rotation; a log: across its way). It rolls on from there,
--   Way = the corners the act sent (Util.ActPath): from the last of `points` on it rolls along them for Roll seconds, just where
--     the server has it; Slow = true: it slows down evenly to a stop, or a number: the share of its speed it loses (a log a
--     wall stops half way). OnLand(point) as it comes down on the way,
--   Upright = true: it never rolls, it stays as Turn has it (a note of music),
--   Steer = fn(now, dt) -> the point of the ground it is over, asked every frame once it is down (what a pilot steers; nil: its time is over),
--   On = a part (a monster's head), Off = where on it (a CFrame): it sits there until its time is over or the part is gone
--     (points and arcs don't matter then; a splat of paint),
--   Hops = { n, high }: small bounces on the way, n of them, the first `high` studs, each lower; OnHop(point) at each,
--   OnLeg(i, point) each time it reaches a point in between, OnEnd(point),
--   Hot = true: it glows and leaves sparks behind,
--   Duty = its stage's (TurretFx.Director) }
function Pools.Throw(build, item, points, times, arcs, o)
	if #throws >= (o.Duty.Own and Cfg.MaxThrows or Cfg.MaxThrows - Cfg.OwnThrows) then return nil end
	local studs = o.Studs or o.Radius
	if o.Way then o.Length = ActPath.Length(o.Way) end
	local w = { Prop = takeProp(build, item, o.Mutation or "", o.Hot), P = points, T = times, H = arcs, At = o.At, O = o, Leg = 2, Turn = o.Turn or CFrame.identity,
		Last = points[1], Extra = {}, Studs = studs, Want = studs, Hop = 0 }
	table.insert(throws, w)
	return w
end

-- Its radius from now on, in studs: it swells there, not at once.
function Pools.Grow(throw, studs: number)
	throw.Want = studs
end

-- What rolls hops over something: `high` studs up and down again in `seconds`.
function Pools.Hop(throw, high: number, seconds: number)
	throw.JumpAt, throw.JumpHigh, throw.JumpFor = Kit.Clock(), high, seconds
end

-- Sends a throw on to somewhere else in the middle of it, without a jump (a pilot's own client threw it at once, the server says a moment
-- later where to exactly): points, times, arcs, At and Way as for Throw.
function Pools.Redirect(throw, points, times, arcs, o)
	throw.P, throw.T, throw.H, throw.At = points, times, arcs, o.At
	throw.O.Way, throw.O.Roll, throw.O.Length = o.Way, o.Roll, ActPath.Length(o.Way)
	throw.Leg, throw.Bend = math.min(throw.Leg, #points), true
end

-- Ends a throw now, where it is (OnEnd is called).
function Pools.End(throw)
	if not throw.Done then throw.At = -math.huge end
end

-- One more prop on a thing that is flying or rolling (a goblin stuck in the snowball): off = where on it, a CFrame.
function Pools.Stick(throw, build, item, off: CFrame, size: number)
	if throw.Done then return end
	local p = takeProp(build, item, throw.O.Mutation or "")
	resize(p, size)
	table.insert(throw.Extra, { Prop = p, Off = off })
	Eye.Forget(throw)
end

local function endThrow(i: number)
	local w = throws[i]
	w.Done = true
	freeProp(w.Prop)
	for _, e in ipairs(w.Extra) do freeProp(e.Prop) end
	throws[i] = throws[#throws]
	throws[#throws] = nil
end

local function put(prop, cf: CFrame, parts, cframes)
	for _, e in ipairs(prop.Parts) do
		table.insert(parts, e.Part)
		table.insert(cframes, cf == FAR and FAR or cf * e.Cut)
	end
end

local function stepThrows(now: number, dt: number, parts, cframes)
	local i = 1
	while i <= #throws do
		local w = throws[i]
		local o = w.O
		local t = now - w.At
		local r = w.Studs + (w.Want - w.Studs) * math.min(dt * 9, 1)
		w.Studs = r
		local at, leg, k, over = ShowMath.Path(w.P, w.T, w.H, t)
		while w.Leg < leg or (over and w.Leg <= #w.P) do -- (every point it passed since the last frame, in order)
			local reached = w.Leg
			w.Leg += 1
			if o.OnLeg and reached < #w.P and t < math.huge then o.OnLeg(reached, w.P[reached]) end
			if reached == #w.P then break end
		end
		-- it leaves from its middle and touches the ground with its underside
		local up = r * ((o.Way or o.Steer) and (leg == #w.P and k or 0) or leg > 2 and 1 or k)
		if o.Steer and over and t < math.huge then
			if not w.Landed then
				w.Landed = true
				if o.OnLand then o.OnLand(at) end
			end
			local to = o.Steer(now, dt)
			at, up, over = to or w.Ground or at, r, to == nil
		end
		if o.Way and over then
			k = math.min((t - w.T[#w.T]) / math.max(o.Roll, 1e-3), 1)
			over = k >= 1
			local q = o.Slow == true and 1 or o.Slow or 0
			at = ActPath.At(o.Way, o.Length * k * (2 - q * k) / (2 - q))
			up = r
			if not w.Landed then
				w.Landed = true
				if o.OnLand and t < math.huge then o.OnLand(o.Way[1]) end
			end
			if o.Hops then
				local u = k * o.Hops[1]
				local hop = math.floor(u)
				up += o.Hops[2] / (hop + 1) ^ 1.3 * 4 * (u - hop) * (1 - u + hop)
				if hop > w.Hop and not over then
					w.Hop = hop
					if o.OnHop then o.OnHop(at) end
				end
			end
		end
		if w.JumpAt then
			local u = (Kit.Clock() - w.JumpAt) / w.JumpFor
			if u < 1 then up += w.JumpHigh * 4 * u * (1 - u) else w.JumpAt = nil end
		end
		if t == math.huge then at = w.Ground or at end -- (ended before its time)
		local root = o.On and o.On:IsDescendantOf(workspace) and o.On or nil
		if o.On and not root then over = true end
		if root then at, up = (root.CFrame * o.Off).Position, 0 end
		w.Ground = at
		if over then
			endThrow(i)
			if o.OnEnd then o.OnEnd(at) end
			continue
		end
		local f = r / o.Radius
		local was = w.Prop.Factor
		resize(w.Prop, f)
		local mid = at + UP * up
		if w.Bend then -- (sent on: from where it was drawn last it eases over to its new way)
			w.Bend, w.Shift = nil, w.Last - mid
		end
		if w.Shift then
			w.Shift *= math.exp(-9 * dt)
			mid += w.Shift
			if w.Shift.Magnitude < 0.05 then w.Shift = nil end
		end
		local move = mid - w.Last
		local flat = Vector3.new(move.X, 0, move.Z)
		if flat.Magnitude > 1e-3 and not o.Upright and not root then
			w.Turn = CFrame.fromAxisAngle(UP:Cross(flat).Unit, flat.Magnitude / r) * w.Turn
		end
		w.Last = mid
		local cf = root and root.CFrame * o.Off or CFrame.new(mid) * w.Turn
		-- (always every frame, whatever the director says: it hits where it is seen)
		local n = #parts
		if Kit.Near(mid, Cfg.ThrowFar) and Eye.Sees(mid, 2 * r + 2) then
			w.Shown = true
			if o.Hot and now >= (w.Ember or 0) and o.Duty:Lets() then
				w.Ember = now + HOT.Every
				Pools.Cube(CFrame.new(mid + Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5) * r), math.clamp(r * 0.45, 0.3, 0.8), HOT.Colours[math.random(#HOT.Colours)], 0.55,
					{ V = Vector3.new(math.random() * 3 - 1.5, 2 + math.random() * 3, math.random() * 3 - 1.5), Glow = true, Spin = 0.5 }, o.Duty)
			end
			if was ~= w.Prop.Factor then Eye.Forget(w) end
			if Eye.Moved(w, cf, r, Eye.Small(mid)) then
				put(w.Prop, cf, parts, cframes)
				for _, e in ipairs(w.Extra) do
					put(e.Prop, cf * CFrame.new(e.Off.Position * f) * e.Off.Rotation, parts, cframes)
				end
			end
		elseif w.Shown then
			w.Shown = false
			Eye.Forget(w)
			put(w.Prop, FAR, parts, cframes)
			for _, e in ipairs(w.Extra) do put(e.Prop, FAR, parts, cframes) end
		end
		o.Duty.Moved += #parts - n
		i += 1
	end
end

---------------------------------------------------------------- single cubes
local cubePool, cubes = {}, {}

-- A cube that lives `seconds`: o = { V (studs a second), G (pull down), Spin (turns a second), Glow, Shrink (default true: it
-- gets smaller over the last third), Cool (a colour it goes to over its second half: embers), Box (a Vector3: no cube, but that many times `size` along its sides), Tip (radians a second it
-- topples about the way it faces) }
local function most(duty): number return cap(duty.Own and Cfg.MaxCubes or Cfg.MaxCubes * 0.75) end
function Pools.Cube(at: CFrame, size: number, colour: Color3, seconds: number, o, duty)
	if #cubes >= most(duty) then return nil end
	local p = table.remove(cubePool) or Kit.Part(Vector3.one)
	p.Name = "ShowCube"
	local box = o and o.Box or Vector3.one
	p.Size = box * size
	p.Color = colour
	p.Material = o and o.Glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
	local c = { P = p, CF = at, Size = size, Now = size, T0 = Kit.Clock(), D = seconds, V = o and o.V or Vector3.zero, G = o and o.G or 0,
		Spin = o and o.Spin or 0, Shrink = not (o and o.Shrink == false), Duty = duty, Box = box, Tip = o and o.Tip, Cool = o and o.Cool, Hue = 0 }
	table.insert(cubes, c)
	return c
end

-- so many more cubes may be there now (for a shape that has to be whole)
function Pools.Room(duty): number return math.floor(most(duty)) - #cubes end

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
				c.P.Size = c.Box * want
			end
		end
		if c.Cool and k > 0.5 then
			local step = math.floor((k - 0.5) * 10) + 1 -- (in five steps)
			if step ~= c.Hue then
				c.Hue = step
				c.P.Color = c.P.Color:Lerp(c.Cool, 0.2 + 0.1 * step)
			end
		end
		local cf = CFrame.new(c.CF.Position + c.V * t - UP * (0.5 * c.G * t * t)) * c.CF.Rotation
		if c.Spin ~= 0 then cf *= CFrame.Angles(t * c.Spin * 6.28, t * c.Spin * 4.1, 0) end
		if c.Tip then cf *= CFrame.Angles(0, 0, t * c.Tip) end
		i += 1
		if Eye.Sees(cf.Position, c.Size) then
			if not Eye.Moved(c, cf, c.Size, Eye.Small(cf.Position)) then continue end
			table.insert(parts, c.P)
			table.insert(cframes, cf)
			c.Duty.Moved += 1
		elseif c.EyeP then
			Eye.Forget(c)
			table.insert(parts, c.P)
			table.insert(cframes, FAR)
		end
	end
end

---------------------------------------------------------------- beams of light (Beam between two points of the world)
local beamPool, beamCount = {}, 0

function Pools.Beam()
	local b = table.remove(beamPool)
	if b then return b end
	if beamCount >= Cfg.MaxBeams then return nil end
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
	b.Beam.Enabled, b.On = false, nil
	table.insert(beamPool, b)
end

---------------------------------------------------------------- every frame
function Pools.Step(now: number, dt: number, parts, cframes)
	stepThrows(now, dt, parts, cframes)
	stepCubes(parts, cframes)
end

-- every part in the air right now (TurretFx.Replay films them)
function Pools.Each(fn)
	for _, w in ipairs(throws) do
		for _, e in ipairs(w.Prop.Parts) do fn(e.Part) end
	end
end

function Pools.Counts(): (number, number)
	return #throws, #cubes
end

return Pools
