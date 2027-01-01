-- TurretActs: the engine of the new turrets (user requests 2026-12-31: "make turrets unique", "replace all previous turrets
-- with these ideas"; contract, the list and how to write an act: docs/design-review/castle/TURRET-BUILD.md).
-- Every placed turret whose item has an Act (Shared.Turrets.<Id>) gets a table t and its act, Services.Acts.<Id>:
--   Start(t), Act(t, now) -> seconds till the next one (nil: nothing to do), Step(t, now, dt)?, WaveStart(t, wave)?,
--   WaveEnd(t, wave)?, Stop(t)?, Save(t) -> table?, Load(t, saved)?, Ask(t, answer)? (what the player chose: item.Act.Ask)
-- The act decides what happens; the engine keeps the rules, so no act can break them:
--   the purse     a turret earns 1 second of its DPS a second while monsters are in reach and pays every hit from it, so it
--                 does its DPS and no more, whatever the act does. Seconds an act names are shared over what it hits.
--   hit limits    one hit does at most Data.TurretActRules Hit seconds of its DPS to one monster. Only health running out kills.
--   Grit          every hold, move, slow and Take goes through EnemyService, which pays it from the monster's grit.
--   show          t:Show is batched, capped and sent once a frame; t:Set is a model attribute.
--   combos        coats on monsters and what sets them off (Services.Combos; only with GameConfig.Combos): a hit with opts.Extra = true
--                 is paid from the turret's combo purse, hits as hard with a pilot as without, and sets nothing off itself.
-- Range, sight (D38), weather, augments, upgrades, Rebirth Stats and manning (D27) are TurretService's (TurretService.Kit).
-- An error in one act is reported once and never stops the others.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Data, Util = Shared:WaitForChild("Data"), Shared:WaitForChild("Util")
local Rules = require(Data:WaitForChild("TurretActRules"))
local TurretRoles = require(Data:WaitForChild("TurretRoles"))
local TurretRules = require(Util:WaitForChild("TurretRules"))
local TurretSight = require(Util:WaitForChild("TurretSight"))
local ActPath = require(Util:WaitForChild("ActPath"))
local RunState = RS:WaitForChild("RunState")

local EnemyService = require(script.Parent.EnemyService)
local PlacementService = require(script.Parent.PlacementService)
local AugmentService = require(script.Parent.AugmentService)
local LuckService = require(script.Parent.LuckService)
local TurretService = require(script.Parent.TurretService)
local TurretHelpers = require(script.Parent.TurretHelpers)
local TurretFilm = require(script.Parent.TurretFilm)
local Onlookers = require(script.Parent.Onlookers)
local Combos = require(script.Parent.Combos)
local Kit = TurretService.Kit

local RIDE = require(Data:WaitForChild("Manning")).Ride
local PURSE, SHOW, BURN, KINDS = Rules.Purse, Rules.Show, Rules.Burn, Rules.Kinds
local HOP2 = ((TurretRoles.Balance.Spill or {}).HopRange or 22) ^ 2
local V3 = Vector3.new

local TurretActs = {}
local live = {} -- [placed turret] = t
local T = {}    -- what an act can do (t:...)
T.__index = T

local function alive(m) return m ~= nil and EnemyService:GetEnemies()[m.Model] == m end

-- a call into an act: an error is reported once per turret kind and message, and doesn't stop anything else
local told = {}
local function safe(t, what, fn, ...)
	local ok, a = pcall(fn, ...)
	if ok then return a end
	local key = t.Item.Id .. what .. tostring(a)
	if not told[key] then
		told[key] = true
		warn(("[TurretActs] %s.%s: %s"):format(t.Item.Id, what, tostring(a)))
	end
	return nil
end

---------------------------------------------------------------- where it stands
-- Pos (its eye) comes from TurretService. Foot = the middle of its foot; Height = studs from there down to the ground in
-- front of it, past the building it stands on or hangs from (its front, or the outside of the wall it hangs on).
function T:_place()
	local obj = self.Obj
	local cf, size = obj.CFrame, obj.Size
	self.Pos = Kit.Of(obj).Pos
	self.Foot = cf.Position - V3(0, size.Y / 2, 0)
	local pieces = PlacementService:SightPieces()
	local boxes, skip = {}, nil
	for _, p in ipairs(pieces) do for _, b in ipairs(p.Boxes) do table.insert(boxes, b) end end
	local own = PlacementService:SightSkip(obj)
	if own then
		skip = {}
		for p in pairs(own) do skip[p.Key] = true end
	end
	self._boxes, self._skip = boxes, skip
	local look = cf.LookVector
	local front = V3(look.X, 0, look.Z)
	if front.Magnitude < 0.1 then front = V3(0, 0, -1) end
	self.Front = front.Unit
	self.Below = self:Edge(self.Front) -- (the ground in front of it: where something it drops lands, where monsters it lures go)
	self.Height = math.max(0, self.Foot.Y - self.Below.Y)
	self._height = self.A.Height and TurretRules.Height(self.Height) or 1
end

-- The ground just outside what the turret stands on or hangs from, in a direction: where something it drops lands.
function T:Edge(dir: Vector3): Vector3
	local d = V3(dir.X, 0, dir.Z)
	d = d.Magnitude > 1e-3 and d.Unit or self.Front
	local f = self.Foot
	local out = math.max(self.Obj.Size.X, self.Obj.Size.Z) / 2
	if self._skip then
		for _ = 1, 3 do -- (a stack: past every piece under it, one after the other)
			local before = out
			for _, b in ipairs(self._boxes) do
				if self._skip[b.Key] then
					local t0, t1 = ActPath.RayBox(b, f.X, f.Z, d.X, d.Z, 0.5)
					if t0 and t0 <= out + 1 and t1 > out then out = t1 end
				end
			end
			if out == before then break end
		end
	end
	return self:Ground(f.X + d.X * (out + 1), f.Z + d.Z * (out + 1))
end

function T:Ground(x: number, z: number): Vector3
	return V3(x, EnemyService:GroundY(x, z), z)
end

-- Something flying flat along dir from a point: does it meet a structure within max studs? -> where, the wall's normal (flat)
-- (what the turret stands on doesn't count, unless all), or nil.
function T:Bounce(from: Vector3, dir: Vector3, max: number, radius: number?, all: boolean?): (Vector3?, Vector3?)
	local d = V3(dir.X, 0, dir.Z)
	if d.Magnitude < 1e-6 then return nil, nil end
	d = d.Unit
	local s, nx, nz = ActPath.Ray(self._boxes, from.X, from.Y, from.Z, d.X, d.Z, max, radius, not all and self._skip or nil)
	if not s then return nil, nil end
	return from + d * s, V3(nx, 0, nz)
end

-- The corners of a path `length` studs over the ground (Util.ActPath), bouncing off walls at most `bounces` times, then
-- ending at the next one. Send them in a show message: the client's ActPath.At gives the same spots.
function T:Path(from: Vector3, dir: Vector3, length: number, radius: number?, bounces: number?)
	return ActPath.Make(Kit.Open() and {} or self._boxes, from, dir, length, { -- (Open: GameConfig.Placement.Sight.Alert)
		R = radius or 1, Bounces = bounces or 0, GroundY = function(x, z) return EnemyService:GroundY(x, z) end,
	})
end

-- How far out the structures reach that a point is in, along dir: the outside of the wall it looks out of (a face on a tower).
-- nil: the point is in none.
function T:Outside(point: Vector3, dir: Vector3): Vector3?
	local d = V3(dir.X, 0, dir.Z).Unit
	local out = nil
	for _ = 1, 4 do -- (a tower of several pieces: from one into the next)
		local before = out
		local from = out and out - 0.2 or 0
		for _, b in ipairs(self._boxes) do
			if point.Y <= b.Y1 and point.Y >= b.Y0 then
				local t0, t1 = ActPath.RayBox(b, point.X, point.Z, d.X, d.Z, 0)
				if t0 and t0 <= from and t1 > (out or 0) then out = t1 end
			end
		end
		if out == before then break end
	end
	return out and point + d * out or nil
end

-- The other new turrets of the same player that stand within r studs, the nearest first (their t; id: only that kind). For turrets that
-- work together (two arms and a tower) or look at each other.
function T:Others(r: number, id: string?)
	local out = {}
	if self._host then return out end -- (a copy works alone: two arms and a copy are no castle giant)
	for _, o in pairs(live) do
		if o ~= self and o.Owner == self.Owner and (id == nil or o.Item.Id == id) then
			local d = (o.Foot - self.Foot).Magnitude
			if d <= r then table.insert(out, { T = o, D = d }) end
		end
	end
	table.sort(out, function(a, b) return a.D ~= b.D and a.D < b.D or a.D == b.D and a.T.ShowId < b.T.ShowId end)
	for i, e in ipairs(out) do out[i] = e.T end
	return out
end

---------------------------------------------------------------- monsters: finding them
-- What it can reach now: monsters in range it sees (every one in range when it lobs), looked up afresh when the last look is
-- older than a moment. radius: only those nearer than that. The list is yours.
function T:Seen(radius: number?)
	local now = os.clock()
	if now - self._lookAt > 0.1 then self:_look(now) end
	local out, r2, p = {}, (radius or math.huge) ^ 2, self.Pos
	for _, m in ipairs(self._list) do
		if alive(m) then
			local dx, dz = m.Position.X - p.X, m.Position.Z - p.Z
			if dx * dx + dz * dz <= r2 then table.insert(out, m) end
		end
	end
	return out
end

-- is any part of the monster within r studs of (x, y, z)? One that flies counts down to the ground under it, so what rolls or lands
-- beneath it reaches it too (a log under a hornet); one lifted over a castle (Over) is that much higher off the ground
local function touches(m, x, y, z, r)
	local p = m.Position
	local dx, dz = p.X - x, p.Z - z
	local h = m.Height or 2
	local low, high = p.Y - h, p.Y + (m.Data.Flying and (m.Radius or 2) or h) * 0.8
	local dy = y < low and low - y or y > high and y - high or 0
	local reach = r + (m.Radius or 2)
	return dx * dx + dz * dz <= reach * reach and dy <= r
end

-- Every monster with some part within r studs of a point (walls don't matter here).
function T:Near(point: Vector3, r: number)
	local out, x, y, z = {}, point.X, point.Y, point.Z
	for _, m in pairs(EnemyService:GetEnemies()) do
		if touches(m, x, y, z, r) then table.insert(out, m) end
	end
	return out
end

-- Every monster within width / 2 studs of the line from a to b.
function T:Along(a: Vector3, b: Vector3, width: number)
	local out = {}
	local dx, dz = b.X - a.X, b.Z - a.Z
	local len2 = math.max(dx * dx + dz * dz, 1e-6)
	for _, m in pairs(EnemyService:GetEnemies()) do
		local p = m.Position
		local k = math.clamp(((p.X - a.X) * dx + (p.Z - a.Z) * dz) / len2, 0, 1)
		if touches(m, a.X + dx * k, a.Y + (b.Y - a.Y) * k, a.Z + dz * k, width / 2) then table.insert(out, m) end
	end
	return out
end

-- Who aims it by hand (D27), or nil. A pilot who plays it its own way (Services.PilotService) doesn't: when its Act runs, it is by itself.
local function gunner(t)
	local man = Kit.Manned(t.Obj)
	return man and not man.Pilot and man or nil
end

-- What the act goes for: a monster (nil when a gunner aims at none) and the point to aim at (nil: nothing to do).
-- how = "First" (the furthest along, the default), "Closest" (a boss first), "Strongest" or "Pack" (the middle of the biggest
-- crowd, radius studs wide), out of those in reach or, with `among`, out of these. Manned (D27) it is always what the gunner aims at.
function T:Pick(how: string?, radius: number?, among)
	local man = gunner(self)
	local list = among or self:Seen()
	if man then
		local m, at = man.Pick(self.Obj, self.Pos, self.Range, list)
		return m, at or (m and m.Position) or nil
	end
	if #list == 0 then return nil, nil end
	local m = Kit.Pick(list, how or "First", self.Pos, radius or 0)
	return m, m and m.Position or nil
end

-- Where the gunner aims, or nil when nobody mans it.
function T:Manned(): Vector3?
	local man = gunner(self)
	if not man then return nil end
	local m, at = man.Pick(self.Obj, self.Pos, self.Range, self:Seen())
	return at or (m and m.Position) or nil
end

-- Shoots whoever is in it (Act.Rider, the human cannonball) to a point on the ground, arc studs high, in s seconds. The server picks
-- the nearest safe spot (Services.HumanShot). Returns where they come down, or nil: nobody in it, or nowhere safe near there.
-- Till they land it does the gunner's damage.
function T:Ride(at: Vector3, arc: number, s: number): Vector3?
	local man = Kit.Manned(self.Obj)
	local spot = man and man.Ride and man.Ride(at, arc, s)
	if spot then self._rider, self._riderDown = man, os.clock() + s + 0.1 end
	return spot or nil
end
-- The same for its pilot (Act.Pilot), who comes back on a rope and stays on it: a trip (Services.HumanShot Trip has what o can be), or nil.
function T:Trip(at: Vector3, arc: number, s: number, o)
	local man = Kit.Manned(self.Obj)
	return man and man.Trip and man.Trip(at, arc, s, o) or nil
end

---------------------------------------------------------------- the purse
-- Seconds are the act's own (at its data's pace). When the turret is faster than its data (Swift, augments, manning) it acts
-- that much oftener and pays that much less of its purse each time: _rate; its Dps already has the extra speed in it.

-- How many seconds to spend on this act: the `seconds` it is worth, plus half of what the purse has over half full (hits that
-- found nobody come back to it), at most twice as many.
function T:Budget(seconds: number): number
	local over = self._purse * self._rate - seconds - self._bank * self._rate * 0.5
	seconds += math.clamp(over * 0.5, 0, seconds)
	if self._snack > 0 then -- (fed: this go and the next one, which comes at once, are that much bigger)
		self._bite = self._snack * (self._combo.Again and 0.5 or 1)
		seconds += self._bite * self._rate
	end
	return seconds
end

-- Takes up to `seconds` out of the purse for one thing that hits several monsters one after another (a boulder, a rolling
-- ball): shot.Left is what it still has. Hits given { Shot = shot } are paid from it, and count together for Act.Full.
-- t:Done(shot) gives back what is left; call it when the thing is gone.
-- shot.Of = n (set it before the first hit): the whole shot counts as one that hits n, however many each of its hits finds. For things
-- that differ in looks only (the junk cannon: a bomb and a pebble that skips do the same).
function T:Shot(seconds: number)
	local pay = math.min(seconds / self._rate, self._purse + self._snack)
	self:_draw(pay)
	local s = pay * self._rate
	return { Left = s, Total = s, N = 0, Hit = {}, Rate = self._rate }
end
function T:Done(shot)
	self:_earn(shot.Left / shot.Rate)
	shot.Left = 0
end
-- Puts up to `seconds` more into a shot that is still on its way (a ball its pilot rolls for as long as they like).
function T:Feed(shot, seconds: number)
	local pay = math.min(seconds / self._rate, self._purse + self._snack)
	self:_draw(pay)
	shot.Left += pay * shot.Rate
	shot.Total += pay * shot.Rate
end
-- (_snack: seconds the castle's Kitchen gave it, always 0 without one: Services.Combos Feed. _bite = so much of it goes into this one)
function T:_draw(seconds)
	if self._snack > 0 then
		local s = math.min(self._snack, math.max(self._bite or 0, seconds - self._purse), seconds)
		self._snack, self._bite = self._snack - s, nil
		seconds -= s
		if s > 0 then Combos.Ate(self, s) end
	end
	self._purse -= seconds
end
function T:_earn(seconds)
	self._purse = math.clamp(self._purse + seconds, 0, self._bank)
end

-- the seconds there are for a hit: at most `want` from the shot, or from the purse. pay(s) takes s of them (less than 0: back)
local function wallet(t, want, opts)
	if opts and opts.Extra then return Combos.Wallet(t, want) end
	local shot = opts and opts.Shot
	if shot then
		local there = math.min(want, shot.Left)
		return there / shot.Rate, function(s) shot.Left = math.max(shot.Left - s * shot.Rate, 0) end
	end
	return math.min(want / t._rate, t._purse + t._snack), function(s) if s > 0 and t._snack > 0 then t:_draw(s) else t:_earn(-s) end end
end

-- One hit of `secs` seconds of DPS (after the crowd factor). Returns the seconds the hit limit cut off, whether it killed, and
-- what was left over past its health.
local function strike(t, m, secs, opts)
	local boss, combos, extra = m.Data.IsBoss, Combos.On(), opts and opts.Extra
	local cap = TurretRules.Cap(boss, m.Elite ~= nil)
	local mult = 1
	local kind = opts and opts.Kind and KINDS[opts.Kind]
	if kind then
		if kind.Soaked and os.clock() < (m.SoakUntil or 0) then mult = combos and Combos.Bolt(t, m, secs, cap - secs, extra) or kind.Soaked end
		if kind.PutsOut then t:_putOut(m) end
	end
	local real = math.min(secs * mult, cap)
	local cut = secs - real / mult
	local source = { Player = t.Owner, CoinBonus = t.Obj.Stats.CoinBonus, Kind = "Turret", From = opts and opts.From or t.Pos,
		Single = opts and opts.Single or nil, Taker = t.Obj }
	local unit = t.Dps * (boss and t._boss or 1) / (extra and t._boost or 1)
	if real * unit <= 0 then return cut, false, 0 end
	local rec = combos and t.Obj.RunStat
	local had = rec and rec.Damage
	local killed, over = Kit.Hit(t.Obj, m, real * unit, source)
	if rec then Combos.Book(t, rec.Damage - had, real, extra) end
	t._hitAt = os.clock()
	if t._man then
		t._hits += 1
		if m.Health <= 0 then t._kills += 1 end
	end
	TurretFilm.Note(t, m.Position, real)
	if TurretActs.Watch then TurretActs.Watch(t, m, real, killed, opts) end
	over = killed and (over or 0) / unit or 0
	if combos and not extra then Combos.Landed(t, m, opts, real, over) end
	return cut, killed, over
end

-- overkill hops on to the nearest monster, which may die and pass it on (D8 Spill); under the same hit limits
local function hop(t, from, secs, skip, opts)
	local pool = t.Item.Lob and EnemyService:GetEnemies() or t._list -- (only onto what it sees, D38)
	for _ = 1, t.Item.Spill or 0 do
		if secs <= 1e-4 then return end
		local best, bestD
		for _, m in pairs(pool) do
			if not skip[m] and alive(m) then
				local dx, dz = m.Position.X - from.X, m.Position.Z - from.Z
				local d = dx * dx + dz * dz
				if d < (bestD or HOP2) then best, bestD = m, d end
			end
		end
		if not best then return end
		skip[best] = true
		from = best.Position
		local _, killed, over = strike(t, best, secs, opts)
		if not killed then return end
		secs = over
	end
end

-- Hits one monster with `seconds` of the turret's DPS, paid from the purse (or opts.Shot). It gets less when the purse has
-- less, and never more than the hit limit (the rest goes back). Returns the seconds paid and whether it died.
-- A monster that needed less leaves the rest in the shot, or it hops on (D8 Spill).
-- opts = { Shot, Kind ("Fire", "Lightning", ... Data.TurretActRules Kinds), Single (a front shield blocks part of it), From,
--   Extra (a combo's: see above) }
function T:Hurt(m, seconds: number, opts): (number, boolean)
	local taken = m.Gone and m.Gone.By == self.Obj and EnemyService:IsAlive(m)
	if not (seconds > 0) or not (alive(m) or taken) then return 0, false end
	local there, pay = wallet(self, seconds, opts)
	if there <= 0 then return 0, false end
	local shot, extra, f = opts and opts.Shot, opts and opts.Extra, nil
	if shot then
		if shot.Hit[m] then f = TurretRules.Factor(math.max(shot.N, 1), self.A.Full, self._most) else
			shot.Hit[m] = true
			shot.N += 1
			f = TurretRules.NextFactor(shot.N, self.A.Full, self._most)
		end
		if shot.Of then f = TurretRules.Factor(math.max(shot.Of, 1), self.A.Full, self._most) end
	else
		f = extra and 1 or TurretRules.Factor(1, self.A.Full, self._most)
	end
	pay(there)
	local at = m.Position
	local cut, killed, over = strike(self, m, there * f, opts)
	if cut > 0 then pay(-cut / f) end
	if over > 0 then
		-- what it didn't need: a boulder keeps it and rolls on with it; anything else hops to the next monster
		if shot or extra then pay(-over / f) else hop(self, at, over, { [m] = true }, opts) end
	end
	if not extra and Combos.On() then Combos.Done(self) end
	return there - cut / f, killed
end

-- Shares `seconds` of DPS out over a list of monsters: the same for each, the more monsters the better the turret does for its
-- money (Act.Full), nobody more than the hit limit (what that cuts off goes to the others, the rest back). opts as Hurt.
-- Returns how many it hit and how many of them died.
function T:Share(list, seconds: number, opts): (number, number)
	local hit = {}
	for _, m in ipairs(list) do if alive(m) then table.insert(hit, m) end end
	local n = #hit
	if n == 0 or not (seconds > 0) then return 0, 0 end
	local there, pay = wallet(self, seconds, opts)
	if there <= 0 then return 0, 0 end
	local shot, extra, f = opts and opts.Shot, opts and opts.Extra, nil
	if shot then
		for _, m in ipairs(hit) do
			if not shot.Hit[m] then shot.Hit[m] = true shot.N += 1 end
		end
		f = TurretRules.Factor(math.max(shot.Of or shot.N, 1), self.A.Full, self._most)
	else
		f = extra and 1 or TurretRules.Factor(n, self.A.Full, self._most)
	end
	pay(there)
	-- what each gets, in seconds after the factor; those at their limit leave the rest to the others
	local total, get, open = there * f, table.create(n, 0), n
	for _ = 1, 4 do
		if total <= 1e-6 or open == 0 then break end
		local each, left = total / open, 0
		open = 0
		for i, m in ipairs(hit) do
			local cap = TurretRules.Cap(m.Data.IsBoss, m.Elite ~= nil)
			if get[i] < cap then
				local g = math.min(each, cap - get[i])
				get[i] += g
				left += each - g
				if get[i] < cap then open += 1 end
			end
		end
		total = left
	end
	local kills, skip = 0, {}
	for _, m in ipairs(hit) do skip[m] = true end
	for i, m in ipairs(hit) do
		if alive(m) then
			local at = m.Position
			local cut, killed, over = strike(self, m, get[i], opts)
			total += cut
			if killed then kills += 1 end
			if over > 0 then
				if extra then total += over else hop(self, at, over, skip, opts) end
			end
		else
			total += get[i] -- (it died of an earlier one's overkill, or in an explosion)
		end
	end
	if total > 1e-6 then pay(-total / f) end
	if not extra and Combos.On() then Combos.Done(self) end
	return n, kills
end

-- Everything within r studs of a point, `seconds` of DPS in all. Returns how many it hit and how many died.
function T:Blast(point: Vector3, r: number, seconds: number, opts): (number, number)
	local o = opts and table.clone(opts) or {}
	r *= self.Obj.Stats.Blast or 1 -- (the trait Explosive)
	o.From, o.At, o.R = o.From or point, point, r -- (At, R: how far it goes, for Services.Combos)
	return self:Share(self:Near(point, r), seconds, o)
end

-- Where a straight shot from its eye to a point ends (D38): at the first structure in the way, else at the point.
function T:Stop(point: Vector3): Vector3
	if self.Item.Lob then return point end
	local view = self:_view()
	local k = view and TurretSight.FirstHit(view, point.X, point.Y, point.Z)
	return k and self.Pos:Lerp(point, k) or point
end

-- Everything within width / 2 studs of the line from a to b, `seconds` in all. A turret that doesn't lob or fly shoots it from
-- its eye or muzzle: it ends at the first wall (Stop).
function T:Line(a: Vector3, b: Vector3, width: number, seconds: number, opts): (number, number)
	b = self:Stop(b)
	local o = opts and table.clone(opts) or {}
	o.From = o.From or a
	return self:Share(self:Along(a, b, width), seconds, o)
end

---------------------------------------------------------------- fire and water
local burning = {} -- [monster] = { [t] = { T = t, Left (seconds of DPS still to come), Ends, F (its factor) } }; a combo's under [t._combo], Extra = true
local TICK, EXTRA = { Tick = true }, { Extra = true, Tick = true }

-- the rest of a fire that is out goes back to where it came from
local function back(rec)
	if rec.Extra then Combos.Earn(rec.T, rec.Left) else rec.T:_earn(rec.Left / rec.F) end
end

-- Sets a monster on fire: `seconds` of the turret's DPS in all, spread over `over` seconds, paid now from the purse (or
-- opts.Shot). One fire per turret and monster: lighting it again only tops it up. Soaked monsters don't burn.
function T:Burn(m, seconds: number, over: number, opts): boolean
	local now, extra, combos = os.clock(), opts and opts.Extra, Combos.On()
	if not alive(m) then return false end
	if combos and not extra then
		if Combos.Lit(self, m, seconds) then return false end -- (it only dried or thawed it)
	elseif KINDS.Fire.NotSoaked and now < (m.SoakUntil or 0) then
		return false
	end
	local by, key = burning[m], extra and self._combo or self
	local rec = by and by[key]
	local there, pay = wallet(self, seconds, opts)
	local f = TurretRules.Factor(1, self.A.Full, self._most)
	if extra then
		f = 1
	elseif opts and opts.Shot then
		local shot = opts.Shot
		if not shot.Hit[m] then shot.Hit[m] = true shot.N += 1 end
		f = TurretRules.Factor(math.max(shot.Of or shot.N, 1), self.A.Full, self._most)
	elseif opts and opts.Of then
		f = TurretRules.Factor(opts.Of, self.A.Full, self._most) -- lit as one of so many (a wave of fire)
	end
	local need = math.min(there, math.max(there - (rec and rec.Left / f or 0), 0))
	if need <= 0 and not rec then return false end
	pay(need)
	if not by then
		by = {}
		burning[m] = by
	end
	if not rec then
		rec = { T = self, Extra = extra, Left = 0, Ends = now }
		by[key] = rec
	end
	rec.Left += need * f
	rec.F = f
	if extra then rec.Who = self._combo.Who or rec.Who end -- (with whom it is)
	rec.Ends = math.max(rec.Ends, now + math.clamp(over, BURN.Min, BURN.Max))
	m.BurnUntil = math.max(m.BurnUntil or 0, rec.Ends)
	m.Model:SetAttribute("BurnUntil", workspace:GetServerTimeNow() + m.BurnUntil - now)
	if combos then
		Combos.Coat(self, m, "Burning")
		if not extra then Combos.Done(self) end
	end
	return true
end

function T:_putOut(m)
	local by = burning[m]
	if not by then return end
	burning[m] = nil
	for _, rec in pairs(by) do back(rec) end
	m.BurnUntil = nil
	m.Model:SetAttribute("BurnUntil", nil)
end

-- Soaks a monster for s seconds: it can't burn, and lightning hits it harder (Data.TurretActRules Kinds).
function T:Soak(m, s: number)
	if not alive(m) then return end
	self:_putOut(m)
	local now = os.clock()
	m.SoakUntil = math.max(m.SoakUntil or 0, now + s)
	m.Model:SetAttribute("SoakUntil", workspace:GetServerTimeNow() + m.SoakUntil - now)
	if Combos.On() then Combos.Coat(self, m, "Wet") end
end

-- A monster that burns within r studs of a point, or nil (always nil while GameConfig.Combos is off): food there goes off at once.
-- t:Cooked(m, point, r, seconds) = what goes off there with it, on top of the `seconds` the act does anyway.
function T:FireAt(point: Vector3, r: number)
	return Combos.On() and Combos.FireAt(self, point, r) or nil
end
function T:Cooked(m, point: Vector3, r: number, seconds: number)
	if Combos.On() then Combos.Cooked(self, m, point, r, seconds / self._rate) end
end

-- Which special room of the castle serves it (Data.CastleRooms: "Kitchen", "Forge", ...)? Always false while GameConfig.Combos is off.
function T:Served(room: string): boolean
	return Combos.On() and self.Obj.Rooms ~= nil and self.Obj.Rooms[room] ~= nil
end

local function burnTick(now)
	for m, by in pairs(burning) do
		local dead = not EnemyService:IsAlive(m)
		for key, rec in pairs(by) do
			local t = rec.T
			if dead or not live[t.Obj] then -- (what a copy lit goes on burning when it is something else by now)
				back(rec)
				by[key] = nil
			elseif m.Gone or m.Burrowed then
				rec.Ends += BURN.Tick -- (nothing burns in there: it goes on when the monster is back)
			else
				local ticks = math.max(1, math.floor((rec.Ends - now) / BURN.Tick + 0.5))
				local s = rec.Left / ticks
				rec.Left -= s
				if rec.Extra then Combos.As(t, rec.Who, strike, t, m, s, EXTRA) else strike(t, m, s, TICK) end
				if rec.Left <= 1e-6 then by[key] = nil end
			end
		end
		if next(by) == nil then burning[m] = nil end
	end
end

---------------------------------------------------------------- holding and moving (all of it paid from the monster's Grit)
-- Makes a monster stand for up to s seconds (kind: "Dance", "Slip", "Sleep", "Stuck", "Float", "Shake"). Returns the seconds it
-- really does: 0 when it shrugs it off.
function T:Hold(m, kind: string, s: number): number
	return EnemyService:Hold(m, kind, s, self.Obj)
end
-- Lets go of one it holds: it stands for at most s seconds more, and the rest of its Grit is its own again.
function T:Unhold(m, s: number)
	EnemyService:Unhold(m, self.Obj, s)
end
-- Pushes, pulls or throws it to a point, arc studs high at the top (0: it slides), in s seconds. Returns the studs it moves.
-- opts = { Over (over walls its arc clears), Flip, OnLand (fn(m)) }
function T:Move(m, to: Vector3, arc: number, s: number, opts): (number, number)
	if Combos.On() then opts = Combos.Carry(self, m, opts, "OnLand") end
	return EnemyService:Move(m, to, arc, s, self.Obj, opts)
end
function T:Slow(m, factor: number, s: number)
	EnemyService:Slow(m, factor, s)
end
-- Takes it off the lane for up to s seconds (eaten, lifted, abducted); kind = the act's own word for clients. Nobody but this
-- turret can hurt it meanwhile; if it lives it comes back out by itself. opts = { To (where: a point, or a function(m) asked
-- when it comes back; without it: where it was), Over and Arc (over walls an arc that high clears), OnBack (fn(m)) }, or just
-- the OnBack. The way there is paid from its Move allowance: it may get only part of it. Returns the seconds (0 when it can't)
-- and where it will come out (nil while a function decides).
function T:Take(m, kind: string, s: number, opts): (number, Vector3?)
	if Combos.On() then opts = Combos.Carry(self, m, opts, "OnBack") end
	return EnemyService:Take(m, kind, s, self.Obj, opts)
end
-- Lets go of one it took before its time is over: it comes out at `to` (a point; nil: where its Take said). false: it hasn't got it.
function T:Back(m, to: Vector3?): boolean
	return EnemyService:Back(m, self.Obj, to)
end

-- Decides where one it took will come out (t:Back(m) or its time puts it there): returns that place, as far as it can go, to draw it on its way.
function T:Settle(m, to: Vector3): Vector3?
	return EnemyService:Settle(m, self.Obj, to)
end

-- Lures it for up to s seconds: it goes for the ground in front of the turret (or `at`) and grabs at it, whatever it was doing.
-- Returns the seconds it really does: 0 when it can resist (bosses, Tanks, flyers, ghosts, no grit left).
function T:Tempt(m, s: number, at: Vector3?): number
	return EnemyService:Tempt(m, self.Obj, at or self.Below, s)
end

---------------------------------------------------------------- helpers and onlookers
-- Sends out something that walks to monsters by itself (Services.TurretHelpers says what o holds). nil: no more may go out.
function T:Send(o)
	return TurretHelpers.Send(self, o)
end
-- Those that are out; t:Room(most): may one more go; t:Dismiss(h): that one is gone.
function T:Helpers() return TurretHelpers.List(self) end
function T:Room(most: number?): boolean return TurretHelpers.Room(self, most) end
function T:Dismiss(h) TurretHelpers.Drop(self, h) end
-- Does any player have the point (r studs round it) in view? (Services.Onlookers)
function T:Watched(point: Vector3, r: number?): boolean
	return Onlookers.Sees(point, r)
end

---------------------------------------------------------------- the rest of t
-- Turns the turret (its model's group "Head") to a point. Returns its muzzle there, or its eye.
function T:Aim(point: Vector3): Vector3
	local muzzle = TurretService:Aim(self.Obj, point)
	local own = self._gun -- (a copy: where the turret it copies has its muzzle)
	if own then
		local rest = self.Obj.CFrame * own.Head
		local p = rest:PointToObjectSpace(point)
		muzzle = (rest * CFrame.Angles(0, math.atan2(-p.X, -p.Z), 0) * own.Muzzle).Position
	end
	return muzzle or self.Pos
end

-- Calls fn(t) in s seconds, unless the turret has gone by then.
function T:Later(s: number, fn)
	table.insert(self._later, { At = os.clock() + s, Fn = fn })
end

-- A state for clients: the attribute Act_<name> on its model (a copy's: Copy_<name>).
function T:Set(name: string, value)
	local key = (self._host and "Copy_" or "Act_") .. name
	if self.Obj.Model:GetAttribute(key) ~= value then self.Obj.Model:SetAttribute(key, value) end
end

-- How grown it is, k = 0 (as placed) to 1 (as big as it gets): Data.TurretActRules Grow of its DPS. Clients show the DPS of the
-- moment from the model attribute DpsFactor.
function T:Grow(k: number)
	self._grown = TurretRules.Grown(k)
	self:_dpsNow()
end

-- Extra Coins on the ground at a point: n = monsters' worth (1 = an average monster of this wave). All of a player's turrets of
-- this kind together pay at most Data.TurretActRules Coins.WaveShare of the wave. Returns the Coins dropped.
-- (this wave's: Unit, Most (before the player's multipliers), Used["userId:item id"]; Rest = what was too little to drop yet)
local coins = { Wave = nil, Used = {}, Rest = {} }
function T:Coins(n: number, at: Vector3?): number
	local owner = self.Owner
	if not owner or not (n > 0) then return 0 end
	local wave = math.max(1, tonumber(RunState:GetAttribute("Wave")) or 1)
	if coins.Wave ~= wave then
		local Worlds = require(Data:WaitForChild("Worlds"))
		local world = Worlds.List[tonumber(RunState:GetAttribute("WorldOrder")) or 1] or Worlds.List[1]
		local kills = require(Util:WaitForChild("CoinsByWave")).Wave(world, wave)
		coins = { Wave = wave, Used = {}, Rest = {}, Most = kills * Rules.Coins.WaveShare,
			Unit = kills / math.max(1, require(Util:WaitForChild("WaveMath")).WaveCount(world, wave)) }
	end
	local key = owner.UserId .. ":" .. self.Item.Id
	local give = math.min(n * coins.Unit, coins.Most - (coins.Used[key] or 0))
	if give <= 0 then return 0 end
	coins.Used[key] = (coins.Used[key] or 0) + give
	local rest = (coins.Rest[key] or 0) + give * LuckService:CoinMultiplier(owner) * AugmentService:Mult(owner, "CoinMult")
	local amount = math.floor(rest + 1e-6)
	coins.Rest[key] = rest - amount
	if amount < 1 then return 0 end
	local p = at or self.Foot
	require(script.Parent.CoinDropService):Drop(owner, self:Ground(p.X, p.Z), amount, false)
	return amount
end

-- The items a player's full bag deleted (RollService:DiscardOverflow), for turrets that throw them (the junk cannon). Only the
-- id is kept, for its looks: it is gone from the bag, pays nothing and is saved nowhere. t:Junk() -> the oldest one or nil, and how
-- many are left.
local junk = {} -- [player] = { item ids }
function TurretActs:Junk(player, itemId: string)
	local pile = junk[player] or {}
	junk[player] = pile
	table.insert(pile, itemId)
	if #pile > Rules.Junk.Keep then table.remove(pile, 1) end
end
function T:Junk(): (string?, number)
	local pile = junk[self.Owner]
	if not pile then return nil, 0 end
	return table.remove(pile, 1), #pile
end

---------------------------------------------------------------- show messages (Remotes.TurretShow; TURRET-BUILD.md "Show messages")
local showRemote
local outbox = {} -- { At, Pos, Size, Msg }
-- bytes of a value in a remote's packet, about
local function sizeOf(v)
	local ty = typeof(v)
	if ty == "number" then return 9 elseif ty == "boolean" then return 2 elseif ty == "string" then return #v + 2
	elseif ty == "Vector3" then return 13 elseif ty == "Instance" then return 10
	elseif ty == "table" then
		local n = 3
		for _, x in ipairs(v) do n += sizeOf(x) end
		return n
	end
	return 2
end

-- Tells clients something happened: the show's On[name](s, ...). Numbers, short strings, booleans, points, a monster (its state
-- or its Model) or a list of at most 12 of those. It can get lost: send how long things take, never a "stop".
function T:Show(name: string, ...)
	local now = os.clock()
	if now - self._showAt >= 1 then self._showAt, self._shows = now, 0 end
	self._seenAt = now
	if self._shows >= SHOW.PerTurret then
		self._lost = (self._lost or 0) + 1 -- (the bench reports it)
		return
	end
	self._shows += 1
	local msg, args = { self.ShowId, name }, table.pack(...)
	local size = 11 + #name + 5
	for i = 1, args.n do
		local v = args[i]
		if type(v) == "table" and typeof(v) == "table" then
			if v.Model then v = v.Model else
				local list = {}
				for k = 1, math.min(#v, SHOW.MaxList) do
					local x = v[k]
					list[k] = type(x) == "table" and typeof(x) == "table" and x.Model or x
				end
				v = list
			end
		elseif v == nil then
			v = false
		end
		msg[i + 2] = v
		size += sizeOf(v)
	end
	table.insert(outbox, { At = now, Pos = self.Pos, Size = size, Msg = msg })
	if TurretActs.WatchShow then TurretActs.WatchShow(self, name, size) end
end

-- once a frame: each player near enough gets what fits, in order; the rest waits a moment, then is dropped
local waiting = {} -- [player] = queue
local function flushShows()
	local now, stamp = os.clock(), workspace:GetServerTimeNow()
	if #outbox == 0 and next(waiting) == nil then return end
	for _, player in ipairs(Players:GetPlayers()) do
		local q = waiting[player] or {}
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		for _, e in ipairs(outbox) do
			if root and (root.Position - e.Pos).Magnitude <= SHOW.Distance then table.insert(q, e) end
		end
		local list, size, rest = {}, 9, {}
		for _, e in ipairs(q) do
			if #rest == 0 and size + e.Size <= SHOW.BytesPerFrame then
				size += e.Size
				table.insert(list, e.Msg)
			elseif now - e.At < SHOW.MaxWait then
				table.insert(rest, e)
			end
		end
		waiting[player] = #rest > 0 and rest or nil
		if #list > 0 then showRemote:FireClient(player, stamp, list) end
	end
	table.clear(outbox)
end

---------------------------------------------------------------- the engine
-- its DPS of the moment: the item's (mutation, trait), augments, upgrades, Rebirth Stats, the gunner, how grown, how high
function T:_dpsNow()
	local st, man, A = self.Obj.Stats, self._man, self.A
	if not man and self._rider and os.clock() < self._riderDown then man = self._rider end
	local bonus, boss = Kit.Bonus(self.Obj)
	local faster = AugmentService:Mult(self.Owner, "TurretFireRate") * (man and man.FireRateMult or 1)
	local g = Rules.Grow
	local host = self._host -- (a copy does the DPS on its host's card, however grown or high what it copies is)
	local factor = not host and (A.Grow or A.Height) and math.clamp((A.Grow and self._grown or 1) * self._height, g.From, g.To) or 1
	local share = host and self.Item.Soft or factor -- (the card shows it, the hits do it)
	self.Dps = (st.Damage or 0) * (st.FireRate or 0) * bonus * faster * (man and man.DamageMult or 1) * share
	self._boost = man and (man.FireRateMult or 1) * (man.DamageMult or 1) or 1 -- (not for what a combo adds)
	self._boss = boss
	self._rate = math.max(0.05, (st.FireRate or 0) * (host and host.A or A).Every * faster)
	if self._copy then return end -- (the card shows the DPS of what it is at the moment)
	local shown = share ~= 1 and math.floor(share * 1000 + 0.5) / 1000 or nil
	if self.Obj.Model:GetAttribute("DpsFactor") ~= shown then self.Obj.Model:SetAttribute("DpsFactor", shown) end
end

-- what it sees from where it stands (nil: everything, it lobs)
function T:_view()
	return Kit.View(self.Obj, Kit.Of(self.Obj), self.Range, self.Item.Lob == true)
end

function T:_look(now)
	local obj = self.Obj
	local rec = Kit.Of(obj)
	if not rec then return end
	if self._ver ~= PlacementService:SightVersion() then
		self._ver = PlacementService:SightVersion()
		self.Range = self.Range or obj.Stats.Range
		self:_view() -- (brings rec.Pos up to date when the ground gave way)
		self:_place()
	end
	self._man = Kit.Manned(obj)
	self.Range = Kit.Range(obj, rec) * self._reach
	self:_dpsNow()
	self._list = Kit.Visible(self:_view(), Kit.InRange(self.Pos, self.Range))
	self._lookAt = now
end

-- A wave starts for it: once for each wave, also when it is moved in the middle of one.
local function startWave(t, n)
	t.Waves += 1
	t._wave = n
	if t._act.WaveStart then safe(t, "WaveStart", t._act.WaveStart, t, n) end
end

-- a t: what a placed turret, or a copy one runs, needs to work
local nextShowId = 0
local function make(obj, item, act)
	nextShowId += 1
	local now, A = os.clock(), item.Act
	local bank = math.min(A.Bank or PURSE.Bank, PURSE.MaxBank)
	return setmetatable({
		Obj = obj, Item = item, A = A, Owner = obj.Owner, Rng = Random.new(), ShowId = nextShowId, Waves = 0,
		_act = act, _bank = bank, _purse = math.min(Rules.PlacedPurse, bank * PURSE.StartShare), _snack = 0, _rate = 1, _reach = 1, _grown = TurretRules.Grown(0), _height = 1,
		_due = now + 0.2, _lookAt = -1, _nextLook = 0, _list = {}, _later = {}, _hits = 0, _kills = 0, _hitAt = -1, _seenAt = -1, _showAt = -1, _shows = 0,
	}, T)
end

local function add(obj)
	local folder = script.Parent:FindFirstChild("Acts")
	local module = folder and folder:FindFirstChild(obj.Item.Id)
	if not module then
		warn("[TurretActs] no act for " .. obj.Item.Id)
		return
	end
	local ok, act = pcall(require, module)
	if not ok then
		warn(("[TurretActs] %s: %s"):format(obj.Item.Id, tostring(act)))
		return
	end
	local t = make(obj, obj.Item, act)
	obj.Model:SetAttribute("ShowId", t.ShowId)
	live[obj] = t
	t:_look(os.clock())
	local saved = type(obj.Entry) == "table" and type(obj.Entry.Act) == "table" and obj.Entry.Act or nil
	if saved then t.Waves, t._wave = tonumber(saved.W) or 0, tonumber(saved.N) end
	if act.Start then safe(t, "Start", act.Start, t) end
	if saved and type(saved.S) == "table" and act.Load then safe(t, "Load", act.Load, t, saved.S) end
	local n = tonumber(RunState:GetAttribute("Wave")) or 1
	if RunState:GetAttribute("WaveLive") == true and t._wave ~= n then startWave(t, n) end -- (placed in the middle of a wave)
end

-- What a turret keeps when it is moved, falls or is in a checkpoint (its entry's Act; picking it up starts it again)
local function save(t)
	local S = t._act.Save and safe(t, "Save", t._act.Save, t) or nil
	if type(t.Obj.Entry) == "table" and (t._act.Save or t.Waves > 0) then
		t.Obj.Entry.Act = { W = t.Waves, N = t._wave, S = type(S) == "table" and S or nil }
	end
end

local function stop(t)
	EnemyService:Release(t.Obj) -- whatever it had eaten or lifted comes back out
	TurretHelpers.Clear(t)
	if t._act.Stop then safe(t, "Stop", t._act.Stop, t) end
end

local function removed(obj)
	local t = live[obj]
	if not t then return end
	live[obj] = nil
	if t._copy then stop(t._copy) end
	stop(t)
end

-- Becomes another turret (the Copycat): o = that one's t (from t:Others). From now on that turret's act runs here, with this one's
-- DPS (less Util.TurretRules CopyOf's Soft when that one holds or moves monsters) and purse, from where this one stands, as many waves old as that one, with what its player picked for it (Ask "Pick"); its first act
-- comes in `wait` seconds. This turret's own Step goes on, its own Act doesn't. o = nil: itself again.
-- Clients: the attributes Copy (the other's item id) and CopyShow (the copy's own ShowId), its states as Copy_<name>
-- (Controllers.TurretFx.Copies draws it).
function T:Copy(o, wait: number?)
	local c, model = self._copy, self.Obj.Model
	if c then
		self._copy = nil
		self._purse = math.min(c._purse, self._bank)
		stop(c)
		for name in pairs(model:GetAttributes()) do
			if string.sub(name, 1, 5) == "Copy_" then model:SetAttribute(name, nil) end
		end
	end
	if not o then
		model:SetAttribute("Copy", nil)
		model:SetAttribute("CopyShow", nil)
		return
	end
	local act = o._act
	c = make(self.Obj, TurretRules.CopyOf(o.Item, self.Item), act)
	c._host, c._from, c._reach = self, o, o.Item.Stats.Range / self.Item.Stats.Range
	c._purse = math.min(self._purse, c._bank)
	c._due = os.clock() + (wait or 0.2)
	c.Waves, c._wave = o.Waves, o._wave
	local theirs = o.Obj.Model:FindFirstChild("Head")
	local yaw = theirs and theirs.PrimaryPart
	local muzzle = yaw and yaw:FindFirstChild("Muzzle")
	if muzzle then -- (as big as this one: Rarity sets the size)
		local k = self.Obj.Size.X / o.Obj.Size.X
		local rest = o.Obj.CFrame:ToObjectSpace(o.Obj.CFrame.Rotation + yaw.Position)
		c._gun = { Head = CFrame.new(rest.Position * k), Muzzle = CFrame.new(muzzle.Position * k) }
	end
	self._copy = c
	c:_look(os.clock())
	model:SetAttribute("Copy", o.Item.Id)
	model:SetAttribute("CopyShow", c.ShowId)
	if act.Start then safe(c, "Start", act.Start, c) end
	local ask = c.A.Ask
	if ask and ask.Kind == "Pick" and act.Save and act.Load then
		local S = safe(o, "Save", act.Save, o)
		if type(S) == "table" then safe(c, "Load", act.Load, c, S) end
	end
	if RunState:GetAttribute("WaveLive") == true and act.WaveStart then
		safe(c, "WaveStart", act.WaveStart, c, tonumber(RunState:GetAttribute("Wave")) or 1) -- (its Waves has this one already)
	end
end

-- does it still work? (a copy: as long as its host is that)
local function runs(t)
	local host = t._host
	if host then return live[t.Obj] == host and host._copy == t end
	return live[t.Obj] == t
end

local function stepOne(t, now, dt)
	if now >= t._nextLook then
		t._nextLook = now + Rules.Look
		t:_look(now)
	end
	if #t._list > 0 then t._purse = math.min(t._purse + dt, t._bank) end
	for i = #t._later, 1, -1 do
		local l = t._later[i]
		if now >= l.At then
			table.remove(t._later, i)
			safe(t, "Later", l.Fn, t)
			if not runs(t) then return end
		end
	end
	local act = t._act
	safe(t, "Helpers", TurretHelpers.Step, t, now, dt)
	if act.Step then safe(t, "Step", act.Step, t, now, dt) end
	if t._copy then return stepOne(t._copy, now, dt) end -- (it is somebody else at the moment)
	local man = t._man
	if man then -- the gunner's hitmarker
		if t._hits > 0 and now >= (t._toldAt or 0) then
			t._toldAt = now + 0.1
			if man.OnShot then man.OnShot(t.Obj, { Hits = t._hits, Kills = t._kills }) end
			t._hits, t._kills = 0, 0
		end
		man = Kit.Manned(t.Obj)
	end
	if man and man.Pilot then -- its own way of being piloted; while its pilot does nothing it fights by itself
		if man.Pilot:Step(t, now, dt) then
			t._due = math.max(t._due, now + Rules.Idle)
			return
		end
		man = nil
	end
	if man and man.Ride and t._in ~= man then -- somebody climbed in: loaded in a moment
		t._in, t._due = man, math.min(t._due, now + RIDE.Load)
	end
	if man and not man.Firing then return end -- it only acts while its gunner holds the trigger
	if now >= t._due and (man or #t._list > 0 or t.A.Always) then
		local wait = act.Act and safe(t, "Act", act.Act, t, now)
		if type(wait) == "number" and wait > 0 then
			wait /= t._rate
			if t._combo and t._combo.Again then wait = Combos.Again(t, wait) end -- (fed by the Kitchen: a double go)
			if now - t._due > wait then t._due = now end -- (an exact clock, as the old turrets; after a rest it starts now)
			t._due += wait
		else
			t._due = now + Rules.Idle
		end
	end
end

local nextBurn, nextSave = 0, 0
local function step(now, dt)
	for _, t in pairs(live) do
		local ok, err = pcall(stepOne, t, now, dt)
		if not ok then safe(t, "engine", error, err) end
	end
	if now >= nextBurn then
		nextBurn = now + BURN.Tick
		burnTick(now)
	end
	if now >= nextSave then
		nextSave = now + 1
		for _, t in pairs(live) do save(t) end
	end
end

-- a wave starts or ends (RunState WaveLive)
local function wave()
	local on, n = RunState:GetAttribute("WaveLive") == true, tonumber(RunState:GetAttribute("Wave")) or 1
	if on then coins.Wave = nil end -- (every wave has its own tenth, also the same number again: a new run, another world)
	local function tell(t)
		if on then
			t._purse = t._bank * PURSE.StartShare
			startWave(t, n)
		elseif t._act.WaveEnd then
			safe(t, "WaveEnd", t._act.WaveEnd, t, n)
		end
	end
	for _, t in pairs(live) do
		tell(t)
		if t._copy then tell(t._copy) end
		save(t)
	end
end

-- Puts a coat on monsters without a turret (a castle's Water Spout, Ice House, Tar Kettle: Services.CastleRooms). by = the item id it is put
-- down to. Tar on a fire: it goes up in flames, in the name of whoever lit it.
function TurretActs:Coat(list, kind: string, seconds: number, by: string)
	local who, lit = { Item = { Id = by }, _putOut = T._putOut }, {}
	for _, m in ipairs(list) do
		local t = nil
		for _, rec in pairs(kind == "Tarred" and burning[m] or {}) do t = t or live[rec.T.Obj] and rec.T end
		if kind == "Wet" then
			T.Soak(who, m, seconds)
		elseif t and alive(m) then
			lit[t] = true
			Combos.Poured(t, m, by)
		else
			Combos.Coat(who, m, kind, seconds)
		end
	end
	for t in pairs(lit) do Combos.Done(t) end
end

-- The t of a placed turret (other services, the tests).
function TurretActs:Get(obj) return live[obj] end

-- A turret that asks its player something (item.Act.Ask; SelectController's card, BuildController): here is the answer.
--   Kind "Spot": { X, Z } = a place on the ground, at most Ask.Reach studs from its foot, in no building -> act.Ask(t, Vector3)
--   Kind "Pick": the Id of one of Ask.Options -> act.Ask(t, id)
-- Returns ok, message.
function TurretActs:Ask(player, id, answer): (boolean, string?)
	local obj = type(id) == "string" and PlacementService:Get(id)
	local t = obj and live[obj]
	local ask = t and t.A.Ask
	if not ask or not t._act.Ask then return false, "It is gone" end
	if obj.Owner ~= player then return false, "That isn't yours" end
	if ask.Kind == "Spot" then
		local x, z = type(answer) == "table" and tonumber(answer.X), type(answer) == "table" and tonumber(answer.Z)
		if not x or not z or x ~= x or z ~= z then return false, "Bad position" end
		if V3(x - t.Foot.X, 0, z - t.Foot.Z).Magnitude > ask.Reach then return false, ask.Far end
		answer = t:Ground(x, z)
		if t:Outside(answer + V3(0, 2, 0), t.Front) then return false, ask.In end
	else
		local found = nil
		for _, o in ipairs(ask.Options) do if o.Id == answer then found = o.Id end end
		if not found then return false, "Pick one of them" end
		answer = found
	end
	safe(t, "Ask", t._act.Ask, t, answer)
	save(t)
	for _, h in pairs(live) do -- (whoever copies it does the same)
		local c = h._copy
		if c and c._from == t and ask.Kind == "Pick" then safe(c, "Ask", c._act.Ask, c, answer) end
	end
	return true
end

-- Admin TOOLS "Turrets +10 waves old": as if every new turret of this player had stood through n more waves (a volcano grows, an egg hatches).
function TurretActs:Age(player, n: number): number
	local count = 0
	for obj, t in pairs(live) do
		if obj.Owner == player then
			for _ = 1, n do startWave(t, t._wave or 1) end
			if t._copy then t._copy.Waves = t._copy._from.Waves end
			save(t)
			count += 1
		end
	end
	return count
end

function TurretActs:Init()
	local Remotes = RS:WaitForChild("Remotes")
	showRemote = Remotes:FindFirstChild("TurretShow")
	if not showRemote then
		showRemote = Instance.new("UnreliableRemoteEvent")
		showRemote.Name = "TurretShow"
		showRemote.Parent = Remotes
	end
	local ask = Remotes:FindFirstChild("TurretAsk") or Instance.new("RemoteFunction")
	ask.Name = "TurretAsk"
	ask.Parent = Remotes
	ask.OnServerInvoke = function(player, id, answer)
		if not require(script.Parent.RateLimit)(player, "TurretAsk", 0.2) then return false, "Slow down" end
		return self:Ask(player, id, answer)
	end
	Onlookers:Init()
	PlacementService:OnAdded(function(obj)
		if obj.Item.Act then add(obj) end
	end)
	PlacementService:OnRemoved(removed)
	Players.PlayerRemoving:Connect(function(player) waiting[player], junk[player] = nil, nil end)
	RunState:GetAttributeChangedSignal("WaveLive"):Connect(wave)
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(flushShows)
		if not ok then
			table.clear(outbox)
			warn("[TurretActs] show: " .. tostring(err))
		end
	end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(Rules.Tick)
			local now = os.clock()
			step(now, math.min(now - last, 0.1))
			last = now
		end
	end)
end

return TurretActs
