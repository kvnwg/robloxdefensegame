-- Flying Saucer (Shared.Turrets.FlyingSaucer): flies out when somebody comes, and from then on makes trips: over to the thickest crowd, beam on,
-- up to Act.Lift of them go up (t:Take, paid from their Grit), two tests hurt those and everybody left standing in the beam, meanwhile it
-- carries them to the next crowd near there, and drops them. Whom it can't lift it tests where he stands: three tests and
-- no drop. Every CowEvery trips a cow comes down after them.
-- Shows: Fly(from, to, seconds); Beam(where, where it drops them, the monsters, where each lands, seconds for each, how many tests,
--   the number of the trip); Cow(where it lands, in how many seconds); Home(from, seconds). State: Away = is it out there.
local V3 = Vector3.new
local UP = Vector3.yAxis
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local FlyingSaucer = {}

local function flat(v) return V3(v.X, 0, v.Z) end
local function unit(v, or_) return v.Magnitude > 0.1 and v.Unit or or_ end

function FlyingSaucer.Start(t)
	t.Trips, t.Idle, t.Spent, t.There = 0, 0, os.clock(), false
	t:Set("Away", false)
end

-- Where they are dropped: over the most others within reach, not on the castle; nobody there: up the lane.
local function dropAt(t, at, list)
	local A = t.A
	local mine = {}
	for _, m in ipairs(list) do mine[m] = true end
	local out = unit(flat(at - t.Foot), t.Front)
	local best, bestN
	for i = -3, 4 do
		local dir = CFrame.Angles(0, i * math.pi / 4, 0) * out
		for _, far in ipairs(A.Carry) do
			local p = at + dir * far
			local need = flat(t:Edge(dir) - t.Foot).Magnitude + 4
			if flat(p - t.Foot).Magnitude > need then
				local n = 0
				for _, m in ipairs(t:Near(p, A.Radius)) do if not mine[m] then n += 1 end end
				n += dir:Dot(out) -- (as many here as there: the way they came from)
				if not bestN or n > bestN then best, bestN = p, n end
			end
		end
	end
	best = best or at
	return t:Ground(best.X, best.Z)
end

local function trip(t, now, at)
	local A = t.A
	t.Trips += 1
	local shot = t:Shot(t:Budget(math.min(now - t.Spent, A.Bank)))
	t.Spent = now
	local under = t:Near(at + UP, A.Radius)
	table.sort(under, function(a, b) return flat(a.Position - at).Magnitude < flat(b.Position - at).Magnitude end)
	local able = {}
	for _, m in ipairs(under) do
		if #able < A.Lift and not m.Data.IsBoss and m.Radius <= A.LiftSize then table.insert(able, m) end
	end
	local to = t.Wish and at or dropAt(t, at, able)
	local secs = A.Up + 2 * A.Each + A.Fall
	local up, models, lands, times = {}, {}, {}, {}
	local coming = 0
	local all = shot.Total
	local cow = #able >= 3 and t.Trips % A.CowEvery == 0
	local drop = all * (1 - A.TestShare) * (cow and 1 - A.CowPart or 1)
	for i, m in ipairs(able) do
		local a = i * 2.4
		local s, land = t:Take(m, "Beamed", secs, { To = to + V3(math.cos(a), 0, math.sin(a)) * (2 + 0.55 * i), Over = true, Arc = A.High,
			OnBack = function(x)
				t:Blast(x.Ground, A.DropRadius, drop / #models, { Shot = shot, Kind = "Drop" })
				coming -= 1
				if coming == 0 and not cow then t:Done(shot) end
			end })
		if s > 0 then
			coming += 1
			table.insert(up, m)
			table.insert(models, m.Model)
			table.insert(lands, land)
			table.insert(times, s)
		end
	end
	if #up == 0 then to, cow = at, false end
	local tests = #up > 0 and 2 or 3
	local part = (#up > 0 and all * A.TestShare or all) / tests
	t:Show("Beam", at, to, models, lands, times, tests, t.Trips)
	for i = 1, tests do
		t:Later(A.Up + (i - 0.5) * A.Each, function()
			local where = at:Lerp(to, (i - 0.5) / tests)
			local list = t:Near(where + UP, A.Radius)
			for _, m in ipairs(up) do if m.Gone and m.Health > 0 then table.insert(list, m) end end
			t:Share(list, part, { Shot = shot, From = where + UP * 20, Kind = i % 2 == 0 and "Zap" or nil })
			if i == tests and #up == 0 then t:Done(shot) end
		end)
	end
	if cow then
		t:Later(secs + A.CowLate, function()
			t:Blast(to + UP, A.CowRadius, all * (1 - A.TestShare) * A.CowPart, { Shot = shot, Kind = "Drop" })
			t:Done(shot)
		end)
		t:Show("Cow", to, secs + A.CowLate)
	end
	t.At = to
	return A.Up + tests * A.Each + (#up > 0 and A.Fall * 0.6 or 0)
end

function FlyingSaucer.Act(t, now)
	local A = t.A
	if t.There then -- (it has got there: beam on)
		t.There = false
		return trip(t, now, t.At)
	end
	local m, aim = t:Pick("Pack", A.Radius)
	if not aim then return nil end
	t.Idle = now + A.Stay
	t.Wish = t:Manned()
	t:Aim(aim)
	local from = t.At or t.Foot
	local secs = t.At and math.clamp(flat(aim - from).Magnitude / A.Speed, 0.25, A.Out) or A.Out
	local at = m and ActAim.Crowd(t, m, A.Radius, secs) or aim
	at = t:Ground(at.X, at.Z)
	t:Set("Away", true)
	t:Show("Fly", from, at, secs)
	t.At, t.There = at, true
	return secs
end

function FlyingSaucer.Step(t, now)
	if t.At and now > t.Idle and not t.There then
		t:Show("Home", t.At, t.A.Out)
		t:Set("Away", false)
		t.At = nil
	end
end

return FlyingSaucer
