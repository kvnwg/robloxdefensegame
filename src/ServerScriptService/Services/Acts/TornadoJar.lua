-- Tornado Jar (Shared.Turrets.TornadoJar): lets the tornado out when somebody comes, then moves it on in legs of a second towards the
-- thickest crowd, or round in it; it stops at walls, but climbs over the building its jar stands on. It hits everybody in it a few times a second. Every GustEvery seconds it
-- lifts some of them (t:Take) and throws them back up the lane, where they and those they fall on are hurt.
-- What it takes in: a monster somebody else set alight or soaked, a snowball or a log rolling through it. The ball bursts there and
-- the log breaks (their turret gets back what they had left to do), and the tornado has fire, water, snow or logs in it for a while.
-- Shows: Out(where it comes down, seconds); Go(from, to, seconds); Gust(the monsters, where each comes down, seconds for each,
--   how wide); Thud(where, monsters hit); Home(from, seconds). State: Mix = letters of what is in it (F fire, W water, S snow, L logs).
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local ActAim = require(RS.Shared.Util.ActAim)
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
		if not t.Mine[m] then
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
local function gust(t, now, at)
	local A = t.A
	local near = {}
	for _, m in ipairs(t:Near(at + UP * A.GustRadius, A.GustRadius)) do
		if not m.Data.IsBoss and m.Radius <= A.LiftSize then table.insert(near, m) end
	end
	if #near < A.GustFrom then return end
	table.sort(near, function(a, b) return (a.Position - at).Magnitude < (b.Position - at).Magnitude end)
	local away = unit(flat(at - t.Foot), t.Front)
	local shot = t:Shot(t:Budget(math.min(now - t.Gusted, A.Bank * 0.7)) * A.GustShare)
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
local function go(t, from, d, through)
	local A = t.A
	local far = math.min(d.Magnitude, A.Speed * A.Every)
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
	t.At = go(t, from, d, through)
	takeIn(t, now, from)
	if now - t.Gusted >= A.GustEvery then gust(t, now, from) end
	t.Leg = { From = from, To = t.At, T0 = now, Shot = t:Shot(t:Budget(A.Every)), Tick = 0 }
	t:Show("Go", from, t.At, A.Every)
	return A.Every
end

local function tick(t, leg, now)
	local A, mix = t.A, t.Mix
	local shot = leg.Shot
	local at = leg.From:Lerp(leg.To, (leg.Tick - 0.5) / A.Ticks)
	local r = A.Radius + (mix.L and A.LogsWider or 0)
	local list = t:Near(at + UP * r, r)
	local part = shot.Total / A.Ticks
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
	local A, leg = t.A, t.Leg
	if leg then
		while leg.Tick < A.Ticks and now >= leg.T0 + (leg.Tick + 0.5) / A.Ticks * A.Every do
			leg.Tick += 1
			tick(t, leg, now)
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

return TornadoJar
