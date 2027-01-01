-- Rewind Clock (Shared.Turrets.RewindClock): lays a dial over the thickest crowd. Each tick the long hand and the short one opposite
-- it jump Act.Turn degrees on, and whoever is where they pass is hit. After Act.Ticks of them time runs backwards for a moment: the
-- hands turn back and hit again, and those on the dial, or past it already, walk back the way they came (paid from their Grit: never bosses, never
-- farther than it lets them). It remembers their way itself: a point every 3 studs.
-- Whoever hovers over its own building out of reach of a dial beside it gets one up there (Dial.Up), which isn't for those on foot below.
-- Shows: Lay(middle, the way 12 points, seconds); Tick(number, 1 to Act.Ticks, some of those in the way); Rewind(number of the tick it starts from, some of those who walk back).
-- State: Dial = its middle, looking to 12 (nil: none). After tick n the long hand is at n x Act.Turn degrees, clockwise from 12.
-- Piloted it is turned by hand (below). Shows then: Wind(where the long hand is, its speed, how far back time can go, all in degrees, some of those it just hit);
-- Walk(those who take a step back).
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local V3 = Vector3.new
local RewindClock = {}

local function flat(v) return V3(v.X, 0, v.Z) end

function RewindClock.Start(t)
	t.N, t.Idle, t.Laid, t.Ways, t.Look, t.Been = 0, 0, -99, {}, 0, {} -- (Been: who was on the dial this hour)
end

-- With a gunner it is their aim that counts: whoever is farther from it only gets a scratch.
local function near(t, m)
	return not t.Wish or flat(m.Position - t.Wish).Magnitude < 13
end

local function place(t, aim)
	local A = t.A
	local d = flat(aim - t.Foot)
	local dir = d.Magnitude > 0.5 and d.Unit or t.Front
	local edge = flat(t:Edge(dir) - t.Foot).Magnitude
	local at = t.Foot + dir * math.clamp(d.Magnitude - (t.Wish and 0 or A.Lead), edge + A.Dial * 0.45, math.max(t.Range - A.Dial * 0.4, edge + A.Dial * 0.45))
	at = t:Ground(at.X, at.Z)
	local up = ActAim.Over(t, aim) and flat(at - aim).Magnitude > A.Dial * 0.9
	if up then at = V3(aim.X, t.Foot.Y, aim.Z) end
	return at, dir, up
end

local function lay(t, now, aim)
	local A = t.A
	local at, dir, up = place(t, aim)
	t.Dial = { At = at, Dir = dir, Side = V3(-dir.Z, 0, dir.X), Up = up }
	t.Laid, t.N, t.Been = now, 0, {}
	t:Set("Dial", CFrame.lookAt(at, at + dir))
	t:Show("Lay", at, dir, A.Lay)
end

-- from the middle of the dial to a monster, flat
local function off(t, m)
	local D = t.Dial
	return D.Up and m.Position.Y < D.At.Y and V3(1e4, 0, 0) or flat(m.Position - D.At)
end

-- who the hands pass on their way from one place to another (degrees)
local function swept(t, from, to)
	local A, D, out = t.A, t.Dial, {}
	local lo, wide = math.min(from, to), math.abs(to - from)
	for _, m in ipairs(t:Seen()) do
		local d = off(t, m)
		local r = d.Magnitude
		if r < A.Dial + 1 then
			-- (a boss is so wide that a hand meets it sooner)
			local more = m.Data.IsBoss and A.BossWide or 0
			local at = (math.deg(math.atan2(d:Dot(D.Side), d:Dot(D.Dir))) - lo + more) % 360
			if r < A.Hub or at < wide + 2 * more or (at - 180) % 360 < wide + 2 * more and r < A.Dial * A.Short + 1 then table.insert(out, m) end
		end
	end
	return out
end

local function hit(t, from, to, seconds)
	local list, rest = {}, {}
	for _, m in ipairs(swept(t, from, to)) do table.insert(near(t, m) and list or rest, m) end
	t:Share(list, t:Budget(seconds), { From = t.Dial.At })
	if #rest > 0 then t:Share(rest, seconds * 0.05, { From = t.Dial.At }) end
end

---------------------------------------------------------------- the way they came
local function remember(t, now)
	local seen = {}
	for _, m in ipairs(t:Seen()) do
		local p = flat(m.Position)
		local w = t.Ways[m] or {}
		if t.Dial and off(t, m).Magnitude < t.A.Dial then t.Been[m] = true end
		if w.Back and now < w.Back then seen[m] = w continue end -- (is being walked back along it)
		if not w[1] or (w[#w] - p).Magnitude > 3 then
			table.insert(w, p)
			if #w > 14 then table.remove(w, 1) end
		end
		seen[m] = w
	end
	t.Ways = seen
end

local function back(t)
	local A, list = t.A, {}
	for _, m in ipairs(t:Seen()) do
		if t.Been[m] and near(t, m) and not m.Data.IsBoss then table.insert(list, { M = m, D = flat(m.Position - t.Foot).Magnitude }) end
	end
	t.Been = {}
	table.sort(list, function(a, b) return a.D < b.D end) -- (who got the farthest first)
	local gone = {}
	for i = 1, math.min(#list, A.Most) do
		local m = list[i].M
		local w, p = t.Ways[m] or {}, flat(m.Position)
		local to
		for j = #w, 1, -1 do
			if (w[j] - p).Magnitude > A.Studs then break end
			to = w[j]
		end
		if to and (to - p).Magnitude > 4 and t:Move(m, t:Ground(to.X, to.Z), 0, A.Back) > 0 then
			table.insert(gone, m)
			t.Ways[m] = nil
		end
	end
	return gone
end

----------------------------------------------------------------
function RewindClock.Act(t, now)
	local A = t.A
	local aim = ActAim.Thick(t, 16)
	if not aim then return nil end
	t.Idle = now + A.Stay
	t:Aim(aim)
	t.Wish = t:Manned()
	local D = t.Dial
	if D and now - t.Laid > A.Again and (t.N == 0 or now - t.Laid > A.Again * 2) then
		-- is it still in the right place?
		local on, past = 0, 0
		for _, m in ipairs(t:Seen()) do
			if near(t, m) then
				if off(t, m).Magnitude < A.Dial then on += 1 else past += 1 end
			end
		end
		if on == 0 or past > on * (t.N == 0 and 1 or 3) or t.Wish and flat(t.Wish - D.At).Magnitude > A.Dial * 0.75 then D = nil end
	end
	if not D then
		lay(t, now, aim)
		return A.Lay
	end
	if t.N >= A.Ticks then
		-- the hour is full
		local from = t.N * A.Turn
		t.N = 0
		t:Show("Rewind", from, back(t))
		local one = A.Back / A.BackTicks
		for i = 1, A.BackTicks do
			t:Later((i - 0.5) * one, function()
				if t.Dial == D and not t.Desk then hit(t, from - (i - 1) * A.Turn, from - i * A.Turn, A.BackShare) end
			end)
		end
		return A.Back + 0.35
	end
	t.N += 1
	local n = t.N
	t:Show("Tick", n, swept(t, (n - 1) * A.Turn, n * A.Turn))
	t:Later(0.1, function()
		if t.Dial == D and not t.Desk then hit(t, (n - 1) * A.Turn, n * A.Turn, A.Every) end
	end)
	return A.Every
end

function RewindClock.Step(t, now)
	if now > t.Look then
		t.Look = now + 0.2
		remember(t, now)
	end
	if t.Dial and now > t.Idle then
		t.Dial = nil
		t:Set("Dial", nil)
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
RewindClock.Pilot = Pilot

-- t.Desk = { A, V, To, Zero = the long hand (Util.PilotMoves Clock), Paid = where it hit last, Struck = { [m] = true } who it hit this time round, Saved =
--   seconds for the way back, Half = degrees of this half round since HalfAt, Any = has it struck somebody in it, Turn = { From, Well, Came } while time runs back, StepAt, StepFrom = the last step they took back, New = hit and not told yet, Tell,
--   Told, Look }
function Pilot.Start(t, p)
	local a = t.Dial and t.N * t.A.Turn % 360 or 0
	t.Desk = { A = a, V = 0, To = a, Zero = a, Paid = a, Struck = {}, Saved = 0, Half = 0, HalfAt = os.clock(), New = {}, Tell = 0, Told = a, Look = 0 }
	t.Wish = nil
	p:Due(t)
end

-- the dial stays with the crowd
local function follow(t, L, now)
	L.Look = now + 0.25
	local aim = ActAim.Thick(t, 16)
	if not aim then return end
	t.Idle = now + t.A.Stay
	if t.Dial then
		if now - t.Laid < t.A.Pilot.Shift then return end
		local at, on, more = place(t, aim), 0, 0
		for _, m in ipairs(t:Seen()) do
			if off(t, m).Magnitude < t.A.Dial then on += 1 end
			if flat(m.Position - at).Magnitude < t.A.Dial then more += 1 end
		end
		if on > 0 and (L.A - L.Zero > 30 or more <= on * 1.3 + 1) then return end -- (never while there is time saved on it)
	end
	lay(t, now, aim)
	L.Struck = {}
end

-- what it passed since it hit last
local function strike(t, p, L, now)
	local from, to = L.Paid, L.A
	L.Paid = to
	local list = t.Dial and swept(t, from, to) or {}
	local R, P = L.Turn, t.A.Pilot
	L.Any = L.Any or #list > 0
	if to > from then
		-- half a round on: how quickly?
		L.Half += to - from
		if L.Half >= 180 then
			if L.Any then p:Score(math.min(180 / P.Hand.Speed / math.max(now - L.HalfAt, 0.1) * 1.1, 1), P.Score.On) end
			L.Half, L.HalfAt, L.Any = 0, now, false
		end
	elseif R then
		R.Came += from - to
		if R.Came >= 60 then
			R.Came = 0
			p:Score(R.Well, P.Score.Back)
		end
	end
	if #list == 0 then return end
	local due = p:Due(t)
	if to > from then
		L.Saved = math.min(L.Saved + due * t.A.Pilot.Save, t.A.Bank * 0.5)
		due *= 1 - t.A.Pilot.Save
		for _, m in ipairs(list) do L.Struck[m] = true end
	else
		local part = L.Saved * math.min((from - to) / math.max(from - L.Zero, 1), 1)
		L.Saved -= part
		due += part
	end
	-- (it counts as one tick: all it passes in that time)
	local shot = t:Shot(t:Budget(due))
	shot.Of = math.max(#swept(t, to, to + (to > from and -1 or 1) * P.Hand.Speed * t.A.Every), #list)
	t:Share(list, shot.Total, { Shot = shot, From = t.Dial.At })
	t:Done(shot)
	for _, m in ipairs(list) do if #L.New < 8 then table.insert(L.New, m.Model) end end
end

-- those it struck: on the dial, and too far gone already; and all there are on it
local function struck(t, L)
	local on, gone, all = {}, 0, 0
	for _, m in ipairs(t:Seen()) do
		local here = off(t, m).Magnitude < t.A.Dial + 1
		if here then all += 1 end
		if L.Struck[m] then if here then table.insert(on, m) else gone += 1 end end
	end
	return on, gone, all
end

-- they walk so many studs back the way they came
local function walk(t, on, studs, seconds, now)
	local list, gone = {}, {}
	for _, m in ipairs(on) do if not m.Data.IsBoss then table.insert(list, { M = m, D = flat(m.Position - t.Foot).Magnitude }) end end
	table.sort(list, function(a, b) return a.D < b.D end) -- (who got the farthest first)
	for i = 1, math.min(#list, t.A.Most) do
		local m = list[i].M
		local w, at, left = t.Ways[m], flat(m.Position), studs
		if not w then continue end
		local cut = #w
		while cut > 0 and left > 0 do
			local d = w[cut] - at
			if d.Magnitude > left then at, left = at + d.Unit * left, 0 else
				at, left, cut = w[cut], left - d.Magnitude, cut - 1
			end
		end
		local back, took = t:Move(m, t:Ground(at.X, at.Z), 0, seconds)
		if back > 0 then
			for j = #w, cut + 1, -1 do w[j] = nil end
			w.Back = now + took + 0.05
			table.insert(gone, m.Model)
		end
	end
	return gone
end

local function turnBack(t, p, L, now)
	local P = t.A.Pilot
	local R = L.Turn
	if not R then
		if L.V > -25 or L.A - L.Zero < 15 or not t.Dial then return end
		-- it turns round: how good a moment was that?
		local on, gone, all = struck(t, L)
		R = { From = L.A, Came = 0, Well = #on / math.max(#on + gone, all, 1) }
		L.Turn, L.StepAt, L.StepFrom = R, now, L.A
	end
	if now >= L.StepAt + P.Step then
		local studs = (L.StepFrom - L.A) / 360 * P.Studs
		if studs >= 3.1 and t.Dial then
			L.StepAt, L.StepFrom = now, L.A
			local gone = walk(t, (struck(t, L)), studs, P.Step * 0.85, now) -- (there before the next one)
			if #gone > 0 then t:Show("Walk", gone) end
		end
	end
	if L.V > 15 or L.A <= L.Zero + 0.5 then
		-- and that was it
		local part = (R.From - L.A) / 360
		if part * 12 >= P.Few then p:Score(R.Well * math.min(part * 1.1, 1), P.Score.Round * (0.4 + 0.6 * part)) end
		L.Turn, L.Struck, L.Half, L.HalfAt, L.Any = nil, {}, 0, now, false
	end
end

function Pilot.Step(t, p, now, dt)
	local P, L = t.A.Pilot, t.Desk
	if now >= L.Look then follow(t, L, now) end
	PilotMoves.Clock(L, -math.deg(p.X), dt, P.Hand)
	if t.Dial then t:Aim(t.Dial.At) else L.Zero = L.A end
	if math.abs(L.A - L.Paid) >= P.Slice or L.Paid ~= L.A and L.A == L.Zero then strike(t, p, L, now) end
	turnBack(t, p, L, now)
	if now >= L.Tell and (#L.New > 0 or math.abs(L.A - L.Told) > 1 or L.Still) then
		L.Tell, L.Still, L.Told = now + 0.14, math.abs(L.A - L.Told) > 1, L.A -- (once more when it stands)
		t:Show("Wind", math.floor(L.A % 360 * 10 + 0.5) / 10, math.floor(L.V + 0.5), math.floor((L.A - L.Zero) * 10 + 0.5) / 10, L.New)
		L.New = {}
	end
end

function Pilot.Rest(t)
	t.Desk = nil
	t.N, t.Been = 0, {}
end

return RewindClock
