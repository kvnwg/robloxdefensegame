-- Tornado Jar (Shared.Turrets.TornadoJar): lets the tornado out when somebody comes, then moves it on in legs of a second towards the
-- thickest crowd, or round in it; it stops at walls, but climbs over the building its jar stands on. It hits everybody in it a few times a second. Every GustEvery seconds it
-- lifts some of them (t:Take) and throws them back up the lane, where they and those they fall on are hurt.
-- What it takes in: a monster somebody else set alight or soaked, a snowball or a log rolling through it. The ball bursts there and
-- the log breaks (their turret gets back what they had left to do), and the tornado has fire, water, snow or logs in it for a while.
-- Shows: Out(where it comes down, seconds); Go(from, to, seconds); Gust(the monsters, where each comes down, seconds for each,
--   how wide); Thud(where, monsters hit); Home(from, seconds). State: Mix = letters of what is in it (F fire, W water, S snow, L logs).
-- Piloted (Act.Pilot): it swings after the pointer (Util.PilotMoves.Drift), through a thing that lies on the far side of the crowd, and the next one; with
-- three in it, it lets everything go in the thick of them. What the pilot puts into it is for show and for that one great hit: nobody burns, gets wet or
-- walks slower for it, and the gust comes no oftener than by itself. Over walls it goes as if they weren't there.
-- Shows: Go; Thing(which, where: it lies there now; nil: gone); Pick(which); Burst(where, monsters hit). State Load = letters of what the pilot put in.
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local ActAim = require(RS.Shared.Util.ActAim)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local V3 = Vector3.new
local UP = Vector3.yAxis
local TornadoJar = {}

local function flat(v) return V3(v.X, 0, v.Z) end
local function unit(v, or_) return v.Magnitude > 0.1 and v.Unit or or_ end

function TornadoJar.Start(t)
	t.Mix, t.Mine, t.Idle, t.Gusted = {}, {}, 0, os.clock()
end

---------------------------------------------------------------- what gets into it
-- things of other turrets that roll over the lane: fn(their t, now, near) calls near(where) and ends the ones that are
local THINGS = {
	SnowballRoller = { "S", function(o, now, near)
		for _, ball in ipairs(o.Balls or {}) do
			if now >= ball.From and near(ball.At) then o:Done(ball.Shot) return true end
		end
	end },
	LogRoller = { "L", function(o, now, near)
		for _, log in ipairs(o.Logs or {}) do
			local k = (now - log.From) / log.Time
			if k > 0 and k < 1 and near((ActPath.At(log.Way, log.Far * k * (2 - log.Slow * k) / (2 - log.Slow)))) then o:Done(log.Shot) return true end
		end
	end },
}

local function takeIn(t, now, at)
	local A, mix = t.A, t.Mix
	for m, till in pairs(t.Mine) do if till <= now then t.Mine[m] = nil end end
	for _, m in ipairs(t:Near(at + UP * A.Radius, A.Radius)) do
		if not t.Mine[m] and m.CoatFrom ~= t then -- (a coat of its own it doesn't take in again, or it would never lose it)
			if now < (m.BurnUntil or 0) then mix.F, mix.S, mix.W = now + A.MixFor, nil, nil end
			if now < (m.SoakUntil or 0) then mix.W, mix.F = now + A.MixFor, nil end
		end
	end
	local Acts, Placed = require(SSS.Services.TurretActs), require(SSS.Services.PlacementService)
	for _, obj in pairs(Placed:GetAll()) do
		local thing = THINGS[obj.Item.Id]
		local other = thing and Acts:Get(obj)
		if other and thing[2](other, now, function(p) return flat(p - at).Magnitude < A.Radius end) then
			mix[thing[1]] = now + A.MixFor
			if thing[1] == "S" then mix.F = nil end
		end
	end
	local word = ""
	for _, c in ipairs({ "F", "W", "S", "L" }) do
		if (mix[c] or 0) > now then word ..= c else mix[c] = nil end
	end
	if word ~= t.Word then
		t.Word = word
		t:Set("Mix", word)
	end
end

---------------------------------------------------------------- the gust
-- (seconds: of its DPS for the ones it throws; nothing given: what it may spend)
local function gust(t, now, at, seconds)
	local A = t.A
	local near = {}
	for _, m in ipairs(t:Near(at + UP * A.GustRadius, A.GustRadius)) do
		if not m.Data.IsBoss and m.Radius <= A.LiftSize then table.insert(near, m) end
	end
	if #near < A.GustFrom then return end
	table.sort(near, function(a, b) return (a.Position - at).Magnitude < (b.Position - at).Magnitude end)
	local away = unit(flat(at - t.Foot), t.Front)
	local shot = t:Shot(seconds or t:Budget(math.min(now - t.Gusted, A.Bank * 0.7) * t._rate) * A.GustShare)
	local list, lands, times = {}, {}, {}
	local up = 0
	for i = 1, math.min(#near, A.Lift) do
		local m = near[i]
		local dir = CFrame.Angles(0, math.rad(t.Rng:NextNumber(-65, 65)), 0) * away
		local s, land = t:Take(m, "Whirled", A.Whirl * t.Rng:NextNumber(0.8, 1), { To = at + dir * t.Rng:NextNumber(A.Throw[1], A.Throw[2]), Over = true, Arc = A.Arc,
			OnBack = function(x)
				local n = t:Blast(x.Ground, A.LandRadius, shot.Total / #list, { Shot = shot, Kind = "Drop" })
				t:Show("Thud", x.Ground, n)
				up -= 1
				if up == 0 then t:Done(shot) end
			end })
		if s > 0 then
			up += 1
			table.insert(list, m.Model)
			table.insert(lands, land)
			table.insert(times, s)
		end
	end
	if #list == 0 then t:Done(shot) return end
	t.Gusted = now
	t:Show("Gust", list, lands, times, A.GustRadius)
end

---------------------------------------------------------------- its way
-- studs from a point out to the edge of its own building (less than 0: over it)
local function outside(t, p)
	local d = flat(p - t.Foot)
	return d.Magnitude - flat(t:Edge(unit(d, t.Front)) - t.Foot).Magnitude
end

-- One leg along d: where it ends. The walls of others stop it; its own building doesn't, if that is what lies between it and them
-- (`through`): it climbs over it, to those who hover up there or down to those on the other side. t.Up = it is up there.
local function go(t, from, d, through, time)
	local A = t.A
	local far = math.min(d.Magnitude, A.Speed * time)
	if not t.Up then
		local way = t:Path(from, d, far, 2, 0)
		local to = way[#way]
		if not through or flat(to - from).Magnitude > far / 2 or outside(t, from) > A.Climbs then return to end
	end
	local to = from + unit(d, t.Front) * far
	t.Up = outside(t, to) < 0
	if t.Up then return V3(to.X, t.Foot.Y, to.Z) end
	local foot = t:Edge(unit(flat(to - t.Foot), t.Front))
	local rest = flat(to - foot)
	if rest.Magnitude < 1 then return foot end
	local way = t:Path(foot, rest, rest.Magnitude, 2, 0)
	return way[#way]
end

function TornadoJar.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Radius)
	if not aim then return nil end
	t:Aim(aim)
	t.Idle = now + A.Stay
	if not t.At then
		local dir = unit(flat(aim - t.Foot), t.Front)
		local way = t:Path(t:Edge(dir), dir, math.min(5, flat(aim - t.Foot).Magnitude), 2, 0)
		t.At = way[#way]
		t.Gusted = now
		t:Show("Out", t.At, A.Out)
		return A.Out
	end
	local from = t.At
	local d = flat((m and ActAim.Lead(m, 1) or aim) - from)
	local side = V3(-d.Z, 0, d.X)
	local through = false
	if d.Magnitude < 6 then
		-- it is there: round and round in it
		t.Round = (t.Round or 0) + t.Rng:NextNumber(1.2, 2.4)
		d = V3(math.cos(t.Round), 0, math.sin(t.Round)) * t.Rng:NextNumber(5, 9)
	else
		-- it climbs over its building only to clearly more of them than it has round it here
		through = #t:Near(from + UP * A.Radius, A.Radius) * A.ClimbFor <= #t:Near(aim, A.Radius)
		d += unit(side, t.Front) * t.Rng:NextNumber(-5, 5)
	end
	local time = A.Every / math.max(t._rate, 1) -- (a faster one is called that much oftener: shorter legs)
	t.At = go(t, from, d, through, time)
	takeIn(t, now, from)
	if now - t.Gusted >= A.GustEvery then gust(t, now, from) end
	t.Leg = { From = from, To = t.At, T0 = now, Time = time, Shot = t:Shot(t:Budget(A.Every)), Tick = 0 }
	t:Show("Go", from, t.At, time)
	return A.Every
end

-- everybody in it, with it at that place
local function inside(t, at)
	local r = t.A.Radius + (t.Mix.L and t.A.LogsWider or 0)
	return t:Near(at + UP * r, r)
end

local function whirl(t, at, list, part, shot, now)
	local A, mix = t.A, t.Mix
	if #list == 0 then return end
	t:Share(list, mix.F and part / 2 or part, { Shot = shot, From = at, Kind = mix.S and "Snow" or mix.W and "Water" or nil })
	for _, m in ipairs(list) do
		if m.Health > 0 and not m.Gone then
			if mix.F and t:Burn(m, part / 2 / #list, A.Burns, { Shot = shot }) then t.Mine[m] = now + A.Burns + 1 end
			if mix.S then t:Slow(m, A.Slows, 1) end
			if mix.W then
				t:Soak(m, A.Soaks)
				t.Mine[m] = now + A.Soaks + 1
			end
		end
	end
end

function TornadoJar.Step(t, now)
	if t.Storm then return end -- (its pilot has it)
	local A, leg = t.A, t.Leg
	if leg then
		while leg.Tick < A.Ticks and now >= leg.T0 + (leg.Tick + 0.5) / A.Ticks * leg.Time do
			leg.Tick += 1
			local at = leg.From:Lerp(leg.To, (leg.Tick - 0.5) / A.Ticks)
			whirl(t, at, inside(t, at), leg.Shot.Total / A.Ticks, leg.Shot, now)
		end
		if leg.Tick >= A.Ticks then
			t:Done(leg.Shot)
			t.Leg = nil
		end
	end
	if t.At and now > t.Idle and not leg then
		t:Show("Home", t.At, A.Out)
		t.At, t.Up, t.Mix = nil, nil, {}
		if t.Word ~= "" then
			t.Word = ""
			t:Set("Mix", "")
		end
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
TornadoJar.Pilot = Pilot

-- t.Storm = { X, Z, Vx, Vz = where it is (studs from the foot) and how fast it goes, From = it is out from then on, Load = { letters }, Full = since when,
--   Thing = { Kind, X, Z, Till }, Next = when there is another, In = { [monster] = when it was in it last }, Got = { [monster] = true } caught since the last one, N = how many, Saved = seconds for
--   the great hit, Beat, Tell, Said, Look, Thick = { X, Z, N } the thickest place, looked up now and then }
function Pilot.Start(t, p)
	local now, A = os.clock(), t.A
	if t.Leg then
		t:Done(t.Leg.Shot)
		t.Leg = nil
	end
	local fresh = not t.At
	if fresh then
		local edge = t:Edge(t.Front) + t.Front * 3
		t.At, t.Gusted = t:Ground(edge.X, edge.Z), now
		t:Show("Out", t.At, A.Out)
	end
	t.Storm = { X = t.At.X - t.Foot.X, Z = t.At.Z - t.Foot.Z, Vx = 0, Vz = 0, From = now + (fresh and A.Out or 0), Load = {}, Next = 0, In = {}, Got = {}, N = 0, Saved = 0,
		Beat = 0, Tell = 0, Took = 0, Look = 0, Thick = nil }
	p:Due(t)
end

local function load(t, F, letter: string?)
	if letter then table.insert(F.Load, letter) else F.Load, F.Full = {}, nil end
	t:Set("Load", #F.Load > 0 and table.concat(F.Load) or nil)
end

-- the next thing: beside the thick of them, on the side where the storm is not, in no structure and in reach
local function lay(t, F, now)
	local A, P = t.A, t.A.Pilot
	local c = F.Thick
	if not c then return end
	-- (left and right of the lane in turn, so that its pilot sees it lie there: a slalom)
	local out = math.sqrt(c.X * c.X + c.Z * c.Z)
	local dir = out > 3 and V3(c.X / out, 0, c.Z / out) or t.Front
	local side = V3(-dir.Z, 0, dir.X)
	local on = (c.X - F.X) * side.X + (c.Z - F.Z) * side.Z
	if math.abs(on) < 4 then on = F.Vx * side.X + F.Vz * side.Z end
	side = side * (on >= 0 and 1 or -1) + dir * t.Rng:NextNumber(-0.6, 0.6)
	local yaw, far = math.atan2(side.Z, side.X), A.Radius + P.Beyond
	local from, best, bx, bz = t:Ground(t.Foot.X + c.X, t.Foot.Z + c.Z), -1, nil, nil
	for i = 0, 6 do
		local a = yaw + math.rad(38) * (i % 2 == 0 and i / 2 or -(i + 1) / 2)
		local way = t:Path(from, V3(math.cos(a), 0, math.sin(a)), far, 3, 0)
		local at = way[#way]
		local x, z = at.X - t.Foot.X, at.Z - t.Foot.Z
		local off = math.sqrt(x * x + z * z)
		local fine = math.min(flat(at - from).Magnitude, far) - i * 1.5
		if off > t.Range - 3 then fine -= 30 end
		if off < 13 then fine -= 20 end
		if fine > best or not bx then best, bx, bz = fine, x, z end
	end
	local open = {}
	for _, kind in ipairs(P.Things) do if not table.find(F.Load, kind) and kind ~= F.Last then table.insert(open, kind) end end
	local kind = open[t.Rng:NextInteger(1, #open)]
	F.Thing, F.Last = { Kind = kind, X = bx, Z = bz, Till = now + P.Lost }, kind
	t:Show("Thing", kind, t:Ground(t.Foot.X + bx, t.Foot.Z + bz))
end

-- everything that is in it flies out
local function burst(t, p, F, now, at)
	local A, P = t.A, t.A.Pilot
	local lift = now - t.Gusted >= A.GustEvery
	local n = t:Blast(at, P.Burst, F.Saved * (lift and 1 - A.GustShare or 1), { Kind = "Burst" })
	if lift then gust(t, now, at, F.Saved * A.GustShare) end
	p:Score(math.min(n / math.clamp(#t:Seen() * P.Share, 1, P.Most * 2), 1), P.Score.Burst)
	F.Saved, F.Got, F.N, F.Next = 0, {}, 0, now + P.Next
	load(t, F)
	t:Show("Burst", at, n)
end

function Pilot.Step(t, p, now, dt)
	local A, P, F = t.A, t.A.Pilot, t.Storm
	if now < F.From then return end
	-- where it goes
	PilotMoves.Drift(F, p.X, p.Y, dt, P.Speed, P.Gain, P.Soft)
	local at = t:Ground(t.Foot.X + F.X, t.Foot.Z + F.Z)
	-- (it goes over whatever is in its way: over the jar's own building it is up on the roof, with those who hover there)
	t.Up = outside(t, at) < 0
	if t.Up then at = V3(at.X, t.Foot.Y, at.Z) end
	t.At, t.Idle = at, now + A.Stay
	t:Aim(at)
	if now >= F.Look then
		F.Look = now + 0.4
		local x, z, n = PilotMoves.Thickest(t:Seen(), t.Foot.X, t.Foot.Z, 0, math.pi, t.Range, A.Radius)
		F.Thick = x and { X = x, Z = z, N = n } or nil
	end
	if now >= F.Took then
		F.Took = now + 0.5
		takeIn(t, now, at)
	end
	-- whoever is in it
	if now >= F.Beat then
		F.Beat = now + 1 / P.Ticks
		local list = inside(t, at)
		if #list > 0 then
			local due = p:Due(t)
			local save = math.clamp(P.SaveMost - F.Saved, 0, due * P.Save)
			F.Saved += save
			local shot = t:Shot(due - save)
			-- (as by itself: whoever was in it within a second counts as hit by the same one)
			local n = 0
			for _, m in ipairs(list) do F.In[m] = now end
			for m, at0 in pairs(F.In) do if now - at0 < 1 then n += 1 else F.In[m] = nil end end
			shot.Of = n
			whirl(t, at, list, shot.Total, shot, now)
			t:Done(shot)
			for _, m in ipairs(list) do
				if not F.Got[m] then F.Got[m], F.N = true, F.N + 1 end
			end
			local thick = F.Thick and F.Thick.N or 1
			if F.Full and (#list >= math.max(thick * P.Thick, 1) or now - F.Full > P.Late) then burst(t, p, F, now, at) end
		end
		if now - t.Gusted >= A.GustEvery + P.Grace then gust(t, now, at) end
	end
	-- what lies about
	local thing = F.Thing
	if thing then
		if (thing.X - F.X) ^ 2 + (thing.Z - F.Z) ^ 2 <= P.Pick ^ 2 then
			F.Thing, F.Next = nil, now + P.Next
			local quick = math.clamp((P.Slow - P.Lost + thing.Till - now) / (P.Slow - P.Quick), 0, 1)
			p:Score(math.min(F.N / math.clamp(#t:Seen() * P.Share, 1, P.Most), 1) ^ 2 * quick, P.Score.Pick)
			t:Show("Pick", thing.Kind, F.N)
			F.Got, F.N = {}, 0
			load(t, F, thing.Kind)
			if #F.Load >= P.Holds then F.Full = now end
		elseif now >= thing.Till then
			F.Thing, F.Next = nil, now + P.Next
			t:Show("Thing")
		end
	elseif not F.Full and now >= F.Next then
		F.Next = now + 0.5
		lay(t, F, now)
	end
	if now >= F.Tell then
		F.Tell = now + 0.2
		if not F.Said or (F.Said - at).Magnitude > 0.3 then
			t:Show("Go", F.Said or at, at, 0.24)
			F.Said = at
		end
	end
end

function Pilot.Rest(t)
	local F = t.Storm
	if not F then return end
	if F.Thing then t:Show("Thing") end
	load(t, F)
	t.Storm = nil
	t.Gusted = math.max(t.Gusted, os.clock() - t.A.GustEvery)
end

return TornadoJar
