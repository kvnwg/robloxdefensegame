-- Pinball Cannon (Shared.Turrets.PinballCannon): one ball for as long as there are monsters in reach. A run of bounces, about a second
-- of them, is worked out just before the one before it is over: to the nearest monster it hasn't just hit, every few bounces to a wall
-- (your castle's too) or, with none near, to a bumper that pops up in the lane. Each bounce hurts what it hits and what
-- stands round it. With nobody left it flies home and starts slow again.
-- Shows: Run(seconds till it starts, where from, where it bounces (points), when (seconds from its start), what off ("M" a monster, "W" a
--   wall, "B" a bumper, one letter each), the monsters of the M's, bounces before this run, fresh out of the cannon); Home(where from, seconds).
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local V3 = Vector3.new
local PinballCannon = {}

function PinballCannon.Start(t) t.Runs, t.N = {}, 0 end

local function flat(v) return V3(v.X, 0, v.Z) end

-- the next monster from a point: the nearest one, first those it hasn't hit lately, rather ahead of it than behind
local function nextOne(t, at, dir, seen, had, n, later)
	local best, bestD, bestAt
	for _, m in ipairs(seen) do
		if m.Health > 0 then
			local p = ActAim.Lead(m, later)
			local way = flat(p - at)
			local d = way.Magnitude
			if d <= t.A.Reach or n == 0 then
				local score = d + (had[m] and 60 / (n - had[m] + 1) or 0) + (d > 0.1 and dir.Magnitude > 0.1 and -4 * way.Unit:Dot(dir) or 0)
				if score < (bestD or math.huge) then best, bestD, bestAt = m, score, p end
			end
		end
	end
	return best, bestAt
end

function PinballCannon.Act(t, now)
	local A = t.A
	local m, aim = t:Pick(t.Ball and "Closest" or "Pack", 9)
	if not aim then return nil end
	local gunner = t:Manned()
	local muzzle = t:Aim(aim)
	local last = t.Runs[#t.Runs]
	local from = last and last.To or t.Ball
	local fresh = not from
	local start = math.max(last and last.Ends or 0, now + (fresh and A.Lead or 0.05))
	if fresh then
		start = math.max(start, t.HomeAt or 0)
		from, t.N, t.Had, t.Dir, t.BumpersAt = muzzle, 0, {}, Vector3.zero, {}
	end
	local shot = t:Shot(t:Budget(A.Every))
	local long = A.Every / shot.Rate
	local run = { From = start, At = {}, When = {}, Off = {}, Shot = shot, K = 1, Worth = 0, N0 = t.N }
	local seen = t:Seen()
	local at, clock, dir = from, 0, t.Dir
	while clock < long - A.Least and #run.At < A.Bounces do
		local n = t.N
		local to, what
		local later = start - now + clock
		if n % A.Table ~= A.Table - 1 then
			if n == 0 or (gunner and #run.At == 0) then -- (a gunner sends it where he aims, once a run)
				what = m or ActAim.Grab(t, aim, 7)
				to = what and ActAim.Lead(what, later) or t:Ground(aim.X, aim.Z)
				what = what or "B"
			else
				what, to = nextOne(t, at, dir, seen, t.Had, n, later + 0.1)
			end
			if what and what ~= "B" and n > 0 and flat(to - at).Magnitude < 3 then what = nil end -- (it is on it already: off a bumper first)
			if what and n > 0 then -- a wall in the way? Off it, then
				local way = t:Path(at, to - at, flat(to - at).Magnitude, A.Radius, 0)
				local there = way[#way]
				if flat(there - to).Magnitude > 1.5 then
					to, what = there, "W"
					if flat(there - at).Magnitude < 2 then what = nil end
				end
			end
		end
		if not what then
			-- on in the direction it bounced off: a wall, or a bumper
			local ways = { dir.Magnitude > 0.1 and dir or t.Front }
			for i = 1, 3 do
				local a = i * math.pi / 2
				local d = ways[1]
				ways[i + 1] = V3(d.X * math.cos(a) - d.Z * math.sin(a), 0, d.X * math.sin(a) + d.Z * math.cos(a))
			end
			for _, d in ipairs(ways) do
				local way = t:Path(at, d, A.Wall, A.Radius, 0)
				local there = way[#way]
				local far = flat(there - at).Magnitude
				if far < A.Wall - 0.5 and far > 3 then to, what = there, "W" break end
			end
			if not what then
				-- a bumper that is up already, or a new one, on the side of the turret's aim
				for _, b in ipairs(t.BumpersAt) do
					local far = flat(b - at).Magnitude
					if far > 5 and far < A.Bumper[2] + 3 then to = b break end
				end
				if not to then
					local r = A.Bumper[1] + (A.Bumper[2] - A.Bumper[1]) * t.Rng:NextNumber()
					local way = t:Path(at, (ways[1] + flat(aim - at) * 0.04), r, A.Radius, 0)
					to = way[#way]
					table.insert(t.BumpersAt, 1, to)
					t.BumpersAt[4] = nil
				end
				what = "B"
			end
		end
		local mob = type(what) ~= "string"
		if not mob or not what.Data.Flying then to = t:Ground(to.X, to.Z) + V3(0, A.Radius, 0) end
		local speed = n == 0 and A.Shot or math.min(A.Speed * A.Faster ^ n, A.SpeedMax)
		clock += math.max((to - at).Magnitude / speed, A.Least)
		local way = flat(to - at)
		if way.Magnitude > 0.1 then -- off it again: back, and off to one side
			local side = (n % 2 == 0 and 1 or -1) * (0.5 + 0.9 * t.Rng:NextNumber())
			local u = way.Unit
			dir = (-u * 0.6 + V3(-u.Z, 0, u.X) * side).Unit
		end
		if mob then t.Had[what] = n end
		table.insert(run.At, to)
		table.insert(run.When, clock)
		table.insert(run.Off, what)
		run.Worth += mob and 1 or A.Dull
		at = to
		t.N += 1
	end
	if #run.At == 0 then
		t:Done(shot)
		return nil
	end
	t.Dir, run.To, run.Ends = dir, at, start + clock
	t.Ball = at
	table.insert(t.Runs, run)
	local kinds, mobs = "", {}
	for _, w in ipairs(run.Off) do
		if type(w) == "string" then kinds ..= w else
			kinds ..= "M"
			table.insert(mobs, w)
		end
	end
	t:Show("Run", start - now, from, run.At, run.When, kinds, mobs, run.N0, fresh)
	return math.max(run.Ends - now - A.Lead, 0.1) * shot.Rate
end

local function bounce(t, run, k)
	local A = t.A
	local what, at = run.Off[k], run.At[k]
	local mob = type(what) ~= "string"
	local share = run.Shot.Total * (mob and 1 or A.Dull) / run.Worth
	if mob and what.Health > 0 and what.Model.Parent then
		at = what.Position
		t:Hurt(what, share * A.Direct, { Shot = run.Shot, From = at })
		share *= 1 - A.Direct
	end
	local hot = math.clamp((A.Faster ^ (run.N0 + k) - 1) / (A.SpeedMax / A.Speed - 1), 0, 1)
	t:Blast(at, A.Ring[1] + (A.Ring[2] - A.Ring[1]) * hot, share, { Shot = run.Shot })
end

function PinballCannon.Step(t, now)
	local run = t.Runs[1]
	while run do
		while run.K <= #run.At and now >= run.From + run.When[run.K] do
			bounce(t, run, run.K)
			run.K += 1
		end
		if run.K <= #run.At then return end
		t:Done(run.Shot)
		table.remove(t.Runs, 1)
		run = t.Runs[1]
	end
	-- nobody left: home, and slow again
	if t.Ball then
		local s = 0.35 + (t.Ball - t.Pos).Magnitude / 90
		t:Show("Home", t.Ball, s)
		t.HomeAt, t.Ball = now + s, nil
	end
end

function PinballCannon.WaveEnd(t)
	for _, run in ipairs(t.Runs) do t:Done(run.Shot) end
	t.Runs = {}
end

return PinballCannon
