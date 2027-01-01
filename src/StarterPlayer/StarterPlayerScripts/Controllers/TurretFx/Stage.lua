-- TurretFx Stage: the `s` a turret's show (Controllers.TurretShows.<Id>) works with, one for each placed turret of its kind.
-- How to write a show: docs/design-review/castle/TURRET-BUILD.md, "Writing a model and a show".
--
--   s.Model, s.Item, s.A (= Item.Act), s.Own (your turret), s.Scale (its size, 1 = Common), s.Low (Settings > Performance)
--   s.Look       what its rarity may do (Data.TurretActRules.ShowByTier); the calls below keep to it by themselves
--   s.Big        { At = point, R = studs }: where its big thing is when that isn't at the turret (a moon, a whale). The show sets it; its
--                Step then goes on while that is in view, also when the turret isn't
--   s:Horizon(dir, half)   the way to something that stands on the horizon (a face, a piece of night; half = degrees it takes up to each
--                side): dir, or beside it where another turret's stands there already. Keeps the place until s:Horizon()
--   s.At         server time: of the message in a handler, of the frame in Step. Everything timed starts from it
--   s.State      the values the act set with t:Set
--   s.Groups.<Name>.CF   how a group of the model is posed, from its place at rest (about its pivot; lengths in studs of the
--                placed turret: multiply yours by s.Scale). The Head turns to the aim by itself; CF comes on top of that
--   s.Groups.<Name>.Size how big it is drawn (1 = as built; 0 hides it: a boulder that was just thrown)
--   s.Groups.<Name>.Long how long it is drawn along its own Y (1 = as built, nil = as Size says): arms, springs, strings that
--                stretch. Size then only says how thick it is
--   s:Reach(group, from, to, length)   lays a group from one point of the world to another: its Y runs along, and it is
--                stretched to fit (length = its own, as in the model)
--   s:Put(group, cf)      the group is there in the world from now on (a ball that flies off its arm); s:Put(group) = back in place
--   s:Home(group)         where it would be now had nobody Put it (its shoulder), a CFrame
--   s:Play(name, seconds, fn(k, s), done)   fn every frame with k from 0 to 1, then done(s). A new one with that name replaces it
--   s:Later(seconds, fn(s))
--   s:Colour(name, colour, actor, material)   every part of the model with that Name gets the colour (as its mutation tints it): a
--                chameleon. With an actor (s:Actor): that one's parts, they keep it until painted again. material: optional
--   s:Point(group, x, y, z)     a point of the model at rest (as in its TurretModels module), where it is in the world now
--   s:Ground(x, z)              the ground there; s:Floor(right, front) the ground beside / in front of the turret
--   s:Served(room)              does that special room of the castle serve it ("Forge": what it throws glows by itself, unless o.Hot = false)
--   s:Throw(prop, points, times, arcs, o)   a thing of show.Props thrown or rolled (TurretFx.Pools.Throw) -> throw, or nil when
--                (the same for the "Observatory": what Data.Combos Wide names, s:Ring, s:Spot and s:Beam come out a third bigger by themselves)
--                there are too many. What rolls gets o.Way = the corners the act sent. s:Grow(throw, studs), s:Hop(throw, high, seconds), s:End(throw),
--                s:Stick(throw, prop, off, size) = one more prop on it, s:Redirect(throw, points, times, arcs, o) = on to somewhere else from where it is
--   s:Actor(prop, size)   a thing of show.Props you pose yourself every Step (a helper, a hornet) -> a, or nil when there are too
--                many: a.CF = where it is in the world (nil: not drawn), a.Size, a.Stretch (a Vector3: a sheet pulled open), a.Groups.<Name>.CF for the k:Groups in it. s:Free(a) when it is over
--                a.Clear = { At = its middle in the prop, R = studs }: whoever is closer to it than R sees through it. For what walks or
--                lands in the lane and is bigger than a player
--   s:Rope(name, points, w0, w1, colour, glow, links)    a rope, tongue or trunk through points of the world, w0 to w1 studs thick (glow: a line
--                of light; links: a chain, one link from each point to the next); s:Rope(name) = gone
--   s:Pet(enemyId)   a boss of the game as your animal, posed every Step (TurretFx.Pets lists what you set) -> p, or nil when this
--                client hasn't got its model yet (the server's Services.BossPets sends it): ask again. s:FreePet(p) when it is over
--   s:Carry(monster, seconds, fn(k, t, h))  draws a monster the act took (t:Take) meanwhile: fn -> the CFrame of its middle, nil: hidden
--   s:Cube(at, size, colour, seconds, o)    a cube of its own (Pools.Cube)
--   s:Burst(at, colours, n, { Speed, Size, Up, Life, Ground })   cubes flying apart
--   s:Dust(at, n, colour, size), s:Spark(at, n, colour, size)    soft puffs, bright sparks
--   s:Ring(at, radius, seconds, colour, width)   a ring running out over the ground
--   s:Spot(name, at, radius, colour, transparency, hole, over)   a round of light on the ground that stays until s:Spot(name); hole = the
--                     radius of the hole in its middle (a ring); over = drawn over the feet that stand in it (what a pilot aims with)
--   s:Beam(name, from, to, width0, width1, colour, transparency)   the same for a beam of light; s:Beam(name) ends it
--   s:Sound(name, at, { Volume, Speed }), s:Shake(strength 0-1, seconds, at), s:Screen() -> may it draw over the screen
--   s:Lens(seconds, { Grey, Tint, Dark, Contrast, Bars, Tag })   the whole picture looks different for a moment (TurretFx.Lens; Infinite only)
--   s:Film() every Step: the last seconds are filmed (TurretFx.Replay; Act.Films: this turret isn't on it itself). Then
--                s:Replay(wait, window, seconds, look) = the last `window` seconds of all turrets here once more in light, in `seconds`;
--                s:Echo(monster, ago, seconds, look) = a monster as it was `ago` seconds ago runs its way again and into itself
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS.Shared.Data.TurretShow)
local Rules = require(RS.Shared.Data.TurretActRules)
local Combos = require(RS.Shared.Data.Combos)
local ItemModels = require(RS.Shared.Util.ItemModels)
local Eye = require(script.Parent.Eye)
local Director = require(script.Parent.Director)
local Pools = require(script.Parent.Pools)
local Actors = require(script.Parent.Actors)
local Held = require(script.Parent.Held)
local Lens = require(script.Parent.Lens)
local Replay = require(script.Parent.Replay)
local Pets = require(script.Parent.Pets)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)

local Stage = {}
Stage.__index = Stage

local player = Players.LocalPlayer
local STATE = "Act_"

---------------------------------------------------------------- the model's groups
-- Every group of the model with its place at rest, outer ones first. The Head and the Barrel hang on the invisible parts that
-- TurretAimController turns (YawPivot, PitchPivot); the others on their outer group or the hitbox.
local function groupsOf(model, hitbox)
	local byModel, list = {}, {}
	local function add(m, outer)
		for _, ch in ipairs(m:GetChildren()) do
			if ch:IsA("Model") and ch:GetAttribute("Group") then
				local pivot = hitbox:FindFirstChild("Pivot_" .. ch.Name)
				if pivot then
					local rest = hitbox.CFrame * pivot.CFrame
					local g = { Name = ch.Name, Model = ch, Outer = outer, Rest = rest, CF = CFrame.identity, Size = 1, Drawn = 1, DrawnLong = 1, Parts = {}, Off = {}, World = rest, Reach = 0 }
					g.Rel = (outer and outer.Rest or hitbox.CFrame):ToObjectSpace(rest)
					if (ch.Name == "Head" and not outer) or (ch.Name == "Barrel" and outer and outer.Name == "Head") then g.Pivot = ch.PrimaryPart end
					table.insert(list, g)
					byModel[ch.Name] = g
					add(ch, g)
				end
			end
		end
	end
	add(model, nil)
	for _, g in ipairs(list) do
		for _, p in ipairs(g.Model:GetChildren()) do
			if p:IsA("BasePart") and p ~= g.Pivot then
				table.insert(g.Parts, p)
				local off = g.Rest:ToObjectSpace(p.CFrame)
				table.insert(g.Off, off)
				g.Reach = math.max(g.Reach, off.Position.Magnitude + p.Size.Magnitude / 2)
			end
		end
	end
	return byModel, list
end

function Stage.new(model, item, show)
	local hitbox = model.PrimaryPart
	local s = setmetatable({
		Model = model, Item = item, A = item.Act, Show = show, Hitbox = hitbox, Own = model:GetAttribute("Owner") == player.UserId,
		Scale = item.ModelScale or 1, Look = Rules.ShowByTier[item.Rarity] or Rules.ShowByTier.Common, Low = Kit.Low(),
		At = workspace:GetServerTimeNow(), State = {}, Plays = {}, Timers = {}, Spots = {}, SpotWas = {}, Beams = {}, Actors = {}, Ropes = {}, Pets = {}, Load = {}, Acc = 0,
		Duty = Director.New(model, item),
	}, Stage)
	s:Widen()
	s.Groups, s.List = groupsOf(model, hitbox)
	s.Sphere = 0 -- (studs from the middle of the hitbox to the model's farthest corner, with some room to move)
	for _, g in ipairs(s.List) do s.Sphere = math.max(s.Sphere, 1.2 * ((g.Rest.Position - hitbox.Position).Magnitude + g.Reach) + 1) end
	local lamps = {}
	for _, p in ipairs(model:GetChildren()) do
		if p.Name == "TierLamp" then lamps[p:GetAttribute("N") or #lamps + 1] = { Part = p, On = p.Color, Off = p.Color:Lerp(Color3.new(0, 0, 0), Cfg.Lamps.Dim) } end
	end
	if #lamps > 0 then s.Lamps = lamps end
	for name, v in pairs(model:GetAttributes()) do
		if string.sub(name, 1, #STATE) == STATE then s.State[string.sub(name, #STATE + 1)] = v end
	end
	return s
end

-- Under an Observatory what comes from the sky is that much bigger.
function Stage:Widen()
	self.Wider = self:Served("Observatory") and Combos.SetOff.Observatory.Wider or 1
	for a in pairs(self.Actors) do a.Big = a.Wide and self.Wider or 1 end
end

-- An attribute of the model changed (TurretShowController listens).
function Stage:Changed(attribute: string)
	if attribute == "Rooms" then self:Widen() end
	if string.sub(attribute, 1, #STATE) ~= STATE then return end
	local name = string.sub(attribute, #STATE + 1)
	local v = self.Model:GetAttribute(attribute)
	self.State[name] = v
	local on = self.Show.OnSet and self.Show.OnSet[name]
	if on then on(self, v) end
end

---------------------------------------------------------------- time
function Stage:Play(name: string, seconds: number, fn, done)
	self.Plays[name] = { T0 = self.At, D = math.max(seconds, 1e-3), Fn = fn, Done = done }
end

function Stage:Stop(name: string)
	self.Plays[name] = nil
end

function Stage:Later(seconds: number, fn)
	table.insert(self.Timers, { At = self.At + seconds, Fn = fn })
end

---------------------------------------------------------------- places
function Stage:Put(group: string, cf: CFrame?)
	self.Groups[group].To = cf
end

function Stage:Reach(group: string, from: Vector3, to: Vector3, length: number)
	local g, d = self.Groups[group], to - from
	if d.Magnitude < 0.01 then d = Vector3.yAxis * 0.01 end
	local far = d.Magnitude
	local side = d:Cross(math.abs(d.Y) > 0.98 * far and Vector3.zAxis or Vector3.yAxis).Unit
	g.To = CFrame.fromMatrix(from, side, d / far)
	g.Long = far / (length * self.Scale)
end

function Stage:Home(group: string): CFrame
	local g = self.Groups[group]
	return (g.Outer and g.Outer.World or self.Hitbox.CFrame) * g.Rel
end

function Stage:Colour(name: string, colour: Color3, actor, material)
	local mutation = self.Model:GetAttribute("Mutation")
	if self.Paint then colour = self.Paint(colour) end -- (a copy keeps to its painter's colours)
	local function paint(p)
		p.Color = colour
		if material then p.Material = material end
		ItemModels.TintPart(p, mutation)
	end
	if actor then
		for _, e in ipairs(actor.Parts) do if e.Part.Name == name then paint(e.Part) end end
		return
	end
	for _, d in ipairs(self.Model:GetDescendants()) do
		if d.Name == name and d:IsA("BasePart") then paint(d) end
	end
end

function Stage:Point(group: string?, x: number, y: number, z: number): Vector3
	local hb = self.Hitbox
	local rest = hb.CFrame * CFrame.new(x * self.Scale, y * self.Scale - hb.Size.Y / 2, z * self.Scale)
	local g = group and self.Groups[group]
	if not g then return rest.Position end
	return (g.World * (hb.CFrame * self:RestOf(g)):ToObjectSpace(rest)).Position
end

function Stage:RestOf(g): CFrame
	return g.Outer and self:RestOf(g.Outer) * g.Rel or g.Rel
end

function Stage:Ground(x: number, z: number): Vector3
	local y0 = self.Hitbox.Position.Y
	return Vector3.new(x, Kit.GroundY(x, z, y0) or y0 - self.Hitbox.Size.Y / 2, z)
end

function Stage:Floor(right: number, front: number): Vector3
	local p = self.Hitbox.CFrame * Vector3.new(right, 0, -front)
	return self:Ground(p.X, p.Z)
end

---------------------------------------------------------------- loose things
-- how many of n more cubes its rarity allows for the next `life` seconds
function Stage:Room(n: number, life: number): number
	local now = Kit.Clock()
	local used = 0
	for i = #self.Load, 1, -1 do
		local e = self.Load[i]
		if e[1] <= now then table.remove(self.Load, i) else used += e[2] end
	end
	n = math.min(math.ceil(n * self.Duty.Cubes), math.floor(self.Look.Cubes * (self.Low and Cfg.LowShare or 1) * self.Duty.Cubes) - used)
	if n <= 0 then return 0 end
	table.insert(self.Load, { now + life, n })
	return n
end

-- a thing of show.Props (a copy's: the same in its painter's colours, with free ones of its own)
local painted = {} -- [paint][build function] = the painted one
local function propOf(self, name: string)
	local build, paint = self.Show.Props[name], self.Paint
	if not paint or not build then return build end
	local list = painted[paint] or {}
	painted[paint] = list
	list[build] = list[build] or function(k)
		k.Paint = paint
		build(k)
	end
	return list[build]
end

function Stage:Served(room: string): boolean
	local rooms = self.Model:GetAttribute("Rooms")
	return rooms ~= nil and string.find(rooms, room, 1, true) ~= nil
end

function Stage:Throw(prop: string, points, times, arcs, o)
	if self.Gone then return nil end -- (sold with a banana in the air: it splats, but leaves no peel)
	o = o or {}
	o.At = o.At or self.At
	o.Mutation = self.Model:GetAttribute("Mutation")
	o.Radius = o.Radius or 0.5
	o.Studs = o.Studs or o.Radius * self.Scale
	o.Duty = self.Duty
	o.Hot = o.Hot ~= false and self:Served("Forge")
	return Pools.Throw(propOf(self, prop), self.Item, points, times, arcs, o)
end

function Stage:Grow(throw, studs: number)
	if throw then Pools.Grow(throw, studs) end
end

function Stage:Hop(throw, high: number, seconds: number)
	if throw and not throw.Done then Pools.Hop(throw, high, seconds) end
end

function Stage:Redirect(throw, points, times, arcs, o)
	if not throw or throw.Done then return end
	o.At = o.At or self.At
	Pools.Redirect(throw, points, times, arcs, o)
end

function Stage:End(throw)
	if throw then Pools.End(throw) end
end

function Stage:Stick(throw, prop: string, off: CFrame, size: number?)
	if throw then Pools.Stick(throw, propOf(self, prop), self.Item, off, (size or 1) * self.Scale) end
end

function Stage:Cube(at, size: number, colour: Color3, seconds: number, o)
	if typeof(at) ~= "CFrame" then at = CFrame.new(at) end
	if not Eye.Sees(at.Position, 8) or not self.Duty:Lets() or self:Room(1, seconds) < 1 then return nil end -- (none that nobody looks at)
	return Pools.Cube(at, size, self.Paint and self.Paint(colour) or colour, seconds, o, self.Duty)
end

function Stage:Burst(at: Vector3, colours, n: number, o)
	o = o or {}
	if not Kit.Visible(at, 10) or not Eye.Sees(at, 10) then return end
	local life = o.Life or 0.9
	n = self:Room(n, life)
	local each = math.ceil(n / #colours)
	for i, c in ipairs(colours) do
		local m = math.min(each, n - (i - 1) * each)
		if m > 0 then
			Kit.Chunks(at, m, { Speed = o.Speed or 16, Size = o.Size or 0.5, Up = o.Up, Life = life, Color = self.Paint and self.Paint(c) or c, Ground = o.Ground, Spread = o.Spread })
		end
	end
end

function Stage:Dust(at: Vector3, n: number, colour: Color3, size: number?)
	if Kit.Visible(at, 6) and self.Duty:Lets() and Kit.Burst() then Kit.Emit("Dust", at, n, colour, size or 1) end
end

function Stage:Spark(at: Vector3, n: number, colour: Color3, size: number?)
	if Kit.Visible(at, 6) and self.Duty:Lets() and Kit.Burst() then Kit.Emit("Spark", at, n, colour, size or 1) end
end

function Stage:Ring(at: Vector3, radius: number, seconds: number, colour: Color3, width: number?)
	radius *= self.Wider
	if Kit.Visible(at, radius) then
		Kit.Shockwave(at, radius * 0.15, radius, { { Width = width or 1, Color = colour, T = 0.2 } }, seconds, 0.2)
	end
end

function Stage:Spot(name: string, at: Vector3?, radius: number?, colour: Color3?, transparency: number?, hole: number?, over: boolean?)
	local a = self.Spots[name]
	if not at then
		if a then
			a.AlwaysOnTop = false
			Kit.FreeRing(a)
		end
		self.Spots[name] = nil
		return
	end
	if not a then
		a = Kit.Ring()
		if not a then return end
		a.Height, a.Visible = 0.16, true
		self.Spots[name] = a
		self.SpotWas[name] = {}
	end
	radius, hole = radius * self.Wider, hole and hole * self.Wider
	local was = self.SpotWas[name] -- (written only where something about it changed)
	local small = Eye.Small(at)
	hole, transparency = hole or 0, transparency or 0.5
	if not was.At or (at - was.At).Magnitude > small then was.At, a.CFrame = at, Kit.Flat(at, at.Y + 0.14) end
	if not was.R or math.abs(radius - was.R) > small then was.R, a.Radius = radius, radius end
	if not was.H or math.abs(hole - was.H) > small then was.H, a.InnerRadius = hole, hole end
	if was.C ~= colour then was.C, a.Color3 = colour, colour end
	if not was.T or math.abs(transparency - was.T) > 0.008 then was.T, a.Transparency = transparency, transparency end
	if was.O ~= over then was.O, a.AlwaysOnTop = over, over == true end
end

function Stage:Beam(name: string, from: Vector3?, to: Vector3?, w0: number?, w1: number?, colour: Color3?, transparency: number?)
	local b = self.Beams[name]
	if not from then
		if b then Pools.FreeBeam(b) end
		self.Beams[name] = nil
		return
	end
	if not b then
		b = Pools.Beam()
		if not b then return end
		self.Beams[name] = b
	end
	if self.Wider > 1 then w0, w1 = w0 == w1 and w0 * self.Wider or w0, w1 * self.Wider end
	local small = Eye.Small(from)
	if not b.From or (from - b.From).Magnitude > small then b.From, b.A0.Position = from, from end
	if not b.To or (to - b.To).Magnitude > small then b.To, b.A1.Position = to, to end
	local beam = b.Beam
	if b.C ~= colour then
		b.C = colour
		beam.Color = ColorSequence.new(colour)
	end
	local t = transparency or 0.5
	if b.T ~= t then -- (a new sequence only when it changed: round yours to a few steps)
		b.T = t
		beam.Transparency = NumberSequence.new(t, math.min(t + 0.36, 1)) -- (gone where it lands: a spot of light takes over)
	end
	if not b.W0 or math.abs(w0 - b.W0) > small then b.W0, beam.Width0 = w0, w0 end
	if not b.W1 or math.abs(w1 - b.W1) > small then b.W1, beam.Width1 = w1, w1 end
	if not b.On then b.On, beam.Enabled = true, true end
end

---------------------------------------------------------------- helpers, ropes, pets, carried monsters (TurretFx.Actors, Pets, Held)
function Stage:Actor(prop: string, size: number?)
	local a = Actors.New(propOf(self, prop), self.Item, self.Model:GetAttribute("Mutation") or "", (size or 1) * self.Scale, self.Duty)
	if a then
		self.Actors[a] = true
		a.Wide = Combos.Wide[prop]
		a.Big = a.Wide and self.Wider or 1
	end
	return a
end

function Stage:Free(actor)
	if actor and self.Actors[actor] then
		self.Actors[actor] = nil
		Actors.Free(actor)
	end
end

function Stage:Rope(name: string, points, w0: number?, w1: number?, colour: Color3?, glow: boolean?, links: boolean?)
	local r = self.Ropes[name]
	if not points then
		if r then Actors.FreeRope(r) end
		self.Ropes[name] = nil
		return
	end
	if not r then
		r = Actors.Rope(self.Duty)
		if not r then return end
		self.Ropes[name] = r
	end
	if self.Paint and colour then colour = self.Paint(colour) end
	r.P, r.W0, r.W1, r.C, r.Glow, r.Links = points, w0 or 0.2, w1 or w0 or 0.2, colour, glow, links
end

function Stage:Pet(id: string)
	local p = not self.Gone and Pets.New(id, self.Model:GetAttribute("Mutation"), self.Paint, self.Duty)
	if p then self.Pets[p] = true end
	return p or nil
end

function Stage:FreePet(p)
	if p and self.Pets[p] then
		self.Pets[p] = nil
		Pets.Free(p)
	end
end

function Stage:Carry(monster, seconds: number, fn)
	if monster then Held.Carry(monster, self.At, seconds, fn) end
end

---------------------------------------------------------------- sound and camera
function Stage:Sound(name: string, at: Vector3?, o)
	at = at or self.Hitbox.Position
	if not Kit.Near(at, self.Look.Reach) then return end
	Kit.Sound(name, at, { Volume = (o and o.Volume or 1) * self.Look.Volume, Speed = o and o.Speed })
end

function Stage:Shake(strength: number, seconds: number, at: Vector3?)
	if not self.Own or self.Look.Shake <= 0 then return end
	Kit.Shake(at or self.Hitbox.Position, { Intensity = math.clamp(strength, 0, 1) * self.Look.Shake, Seconds = seconds, Range = self.Look.Reach })
end

function Stage:Screen(): boolean
	return self.Look.Screen and self.Own and not self.Low
end

function Stage:Lens(seconds: number, look): boolean
	return self:Screen() and Kit.Near(self.Hitbox.Position, self.Look.Reach) and Lens.Start(self.At, seconds, look)
end

---------------------------------------------------------------- film (TurretFx.Replay)
function Stage:Film()
	Replay.Keep(self.At)
end

function Stage:Replay(wait: number, window: number, seconds: number, look)
	Replay.Play(self.At, wait, window, seconds, look)
end

function Stage:Echo(monster, ago: number, seconds: number, look): boolean
	return monster and Replay.Echo(self.At, monster, ago, seconds, look)
end

---------------------------------------------------------------- every frame
-- What goes on whether it is seen or not: timers and plays. rest: only the timers (nothing of it is posed in this frame).
local going = {} -- the names of the plays of one frame
function Stage:Time(now: number, rest: boolean?)
	self.At = now
	for i = #self.Timers, 1, -1 do
		local e = self.Timers[i]
		if now >= e.At then
			table.remove(self.Timers, i)
			e.Fn(self)
		end
	end
	if rest then return end
	-- (from a list: a play may start or stop others, and a table can't be given new keys while it is walked)
	table.clear(going)
	for name in pairs(self.Plays) do table.insert(going, name) end
	for _, name in ipairs(going) do
		local a = self.Plays[name]
		if a then
			local k = (now - a.T0) / a.D
			if k >= 1 then
				self.Plays[name] = nil
				a.Fn(1, self)
				if a.Done then a.Done(self) end
			else
				a.Fn(math.max(k, 0), self)
			end
		end
	end
end

-- Where every group is now; the parts of those that moved go on the frame's list.
-- (And nobody pays for what can't be seen: a group that is out of the picture or hidden, or that moved less than about a pixel.)
function Stage:Pose(parts, cframes)
	local hb = self.Hitbox.CFrame
	local whole = Eye.Sees(hb.Position, self.Sphere) -- (any of the model at its place is in the picture)
	local small = Eye.Small(hb.Position) * self.Duty.Coarse
	for _, g in ipairs(self.List) do
		local world
		if g.To then
			world = g.To * g.CF
		elseif g.Pivot then
			world = g.Pivot.CFrame * g.CF
			if g.Outer and g.Outer.CF ~= CFrame.identity then world = g.Outer.World * g.Outer.Pivot.CFrame:ToObjectSpace(world) end
		else
			world = (g.Outer and g.Outer.World or hb) * g.Rel * g.CF
		end
		g.World = world
		local f, was = g.Size, g.Drawn
		local l, lWas = g.Long or f, g.DrawnLong
		-- (part sizes are written in steps of 6%, lengths of 3%)
		local resize = f ~= was and (f <= 0.02 or f == 1 or was <= 0.02 or math.abs(f - was) > 0.06 * was)
			or l ~= lWas and (l == 1 or math.abs(l - lWas) > (g.Long and 0.03 or 0.06) * lWas)
		local hidden = f <= 0.02
		if hidden and g.Drawn <= 0.02 then continue end
		if not hidden and not Eye.Sees(world.Position, g.Reach * math.max(f, l)) then
			-- (one that swung or flew out of the picture isn't left hanging where it was seen last)
			if g.EyeP and (whole or (g.EyeP - hb.Position).Magnitude > self.Sphere) then
				Eye.Forget(g)
				for _, p in ipairs(g.Parts) do
					table.insert(parts, p)
					table.insert(cframes, Kit.FAR)
				end
			end
			continue
		end
		if resize then Eye.Forget(g) end
		if Eye.Moved(g, world, g.Reach * math.max(f, l), small) then
			if resize then
				if not g.Built then
					g.Built, g.Along = {}, {}
					for i, p in ipairs(g.Parts) do
						g.Built[i] = p.Size
						local y = g.Off[i]:VectorToObjectSpace(Vector3.yAxis)
						g.Along[i] = Vector3.new(math.abs(y.X), math.abs(y.Y), math.abs(y.Z)) -- (which of its sides is the group's Y)
					end
				end
				if f > 0.02 then
					for i, p in ipairs(g.Parts) do p.Size = g.Built[i] * (Vector3.one * f + g.Along[i] * (l - f)) end
				end
				g.Drawn, g.DrawnLong = f, l
			end
			local drawn, long = g.Drawn, g.DrawnLong
			for i, p in ipairs(g.Parts) do
				local off = g.Off[i]
				local at = off.Position
				table.insert(parts, p)
				table.insert(cframes, drawn <= 0.02 and Kit.FAR or drawn == 1 and long == 1 and world * off
					or world * CFrame.new(at.X * drawn, at.Y * long, at.Z * drawn) * off.Rotation)
			end
		end
	end
	if self.Lamps then
		local n = #self.Lamps
		local on = math.floor(self.At * Cfg.Lamps.Hz) % n + 1
		if on ~= self.LampOn then
			for i, l in ipairs(self.Lamps) do
				-- two of eight lit, running round
				local lit = i == on or i == (on + math.floor(n / 2) - 1) % n + 1
				if l.Lit ~= lit then
					l.Lit = lit
					l.Part.Color = lit and l.On or l.Off
				end
			end
			self.LampOn = on
		end
	end
end

-- What stands on the horizon, one beside the other: [stage] = { its way in degrees, half its width }.
local horizon = setmetatable({}, { __mode = "k" })
function Stage:Horizon(dir: Vector3?, half: number?)
	horizon[self] = nil
	if not dir or not half then return nil end
	local want = math.deg(math.atan2(dir.X, dir.Z))
	local best, off = want, math.huge
	local function try(deg)
		local far = math.abs((deg - want + 180) % 360 - 180)
		if far >= off then return end
		for _, h in pairs(horizon) do
			if math.abs((deg - h[1] + 180) % 360 - 180) < half + h[2] - 0.01 then return end
		end
		best, off = deg, far
	end
	try(want)
	for _, h in pairs(horizon) do
		try(h[1] + half + h[2])
		try(h[1] - half - h[2])
	end
	horizon[self] = { best, half }
	return Vector3.new(math.sin(math.rad(best)), 0, math.cos(math.rad(best)))
end

-- Puts its lights out (out of view, or gone); a Step that draws them lights them again.
function Stage:Dark()
	for name in pairs(table.clone(self.Spots)) do self:Spot(name) end
	for name in pairs(table.clone(self.Beams)) do self:Beam(name) end
end

-- The turret went (moved, sold, destroyed). Things already in the air finish by themselves and start nothing new; what lies
-- around for seconds is the show's own to end, in its Cleanup(s).
function Stage:Clear()
	self.Gone = true
	self:Horizon()
	if self.Show.Cleanup then self.Show.Cleanup(self) end
	table.clear(self.Plays)
	table.clear(self.Timers)
	for a in pairs(table.clone(self.Actors)) do self:Free(a) end
	for name in pairs(table.clone(self.Ropes)) do self:Rope(name) end
	for p in pairs(table.clone(self.Pets)) do self:FreePet(p) end
	self:Dark()
end

return Stage
