-- Rewind Clock (Shared.Turrets.RewindClock): lays a dial over the thickest crowd. Each tick the long hand and the short one opposite
-- it jump Act.Turn degrees on, and whoever is where they pass is hit. After Act.Ticks of them time runs backwards for a moment: the
-- hands turn back and hit again, and those on the dial, or past it already, walk back the way they came (paid from their Grit: never bosses, never
-- farther than it lets them). It remembers their way itself: a point every 3 studs.
-- Whoever hovers over its own building out of reach of a dial beside it gets one up there (Dial.Up), which isn't for those on foot below.
-- Shows: Lay(middle, the way 12 points, seconds); Tick(number, 1 to Act.Ticks, some of those in the way); Rewind(number of the tick it starts from, some of those who walk back).
-- State: Dial = its middle, looking to 12 (nil: none). After tick n the long hand is at n x Act.Turn degrees, clockwise from 12.
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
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

local function lay(t, now, aim)
	local A = t.A
	local d = flat(aim - t.Foot)
	local dir = d.Magnitude > 0.5 and d.Unit or t.Front
	local edge = flat(t:Edge(dir) - t.Foot).Magnitude
	local at = t.Foot + dir * math.clamp(d.Magnitude - (t.Wish and 0 or A.Lead), edge + A.Dial * 0.45, math.max(t.Range - A.Dial * 0.4, edge + A.Dial * 0.45))
	at = t:Ground(at.X, at.Z)
	local up = ActAim.Over(t, aim) and flat(at - aim).Magnitude > A.Dial * 0.9
	if up then at = V3(aim.X, t.Foot.Y, aim.Z) end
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
local function remember(t)
	local seen = {}
	for _, m in ipairs(t:Seen()) do
		local p = flat(m.Position)
		local w = t.Ways[m] or {}
		if t.Dial and off(t, m).Magnitude < t.A.Dial then t.Been[m] = true end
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
				if t.Dial == D then hit(t, from - (i - 1) * A.Turn, from - i * A.Turn, A.BackShare) end
			end)
		end
		return A.Back + 0.35
	end
	t.N += 1
	local n = t.N
	t:Show("Tick", n, swept(t, (n - 1) * A.Turn, n * A.Turn))
	t:Later(0.1, function()
		if t.Dial == D then hit(t, (n - 1) * A.Turn, n * A.Turn, A.Every) end
	end)
	return A.Every
end

function RewindClock.Step(t, now)
	if now > t.Look then
		t.Look = now + 0.2
		remember(t)
	end
	if t.Dial and now > t.Idle then
		t.Dial = nil
		t:Set("Dial", nil)
	end
end

return RewindClock
