-- Paint Popper (Shared.Turrets.PaintPopper): spits one colour at monsters beside those that already have it. When Match splats of
-- it sit within Near studs of each other, all of them pop and hit everybody round them; then it takes the next colour. A
-- monster on its own (a boss) can take several coats.
-- Shows: Spit(colour, monster, seconds in the air, where); Splat(colour, monster); Pop(colour, monsters that pop, the next colour).
-- Piloted (Act.Pilot): monsters near the pointer get a dab of paint by themselves; the pilot points at one and holds the button until the
-- chameleon has the colour, and it flies when the button goes up. A pop paints neighbours, which can pop in turn. State Colour = the one it
-- has now. Shows: Dab(monsters, their colours); the others as above (Pop: then how many in a row, and who gets a dab of the colour after it from what flies about).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local PaintPopper = {}

function PaintPopper.Start(t)
	t.Colour = t.Rng:NextInteger(1, t.A.Colours)
	t.Paint, t.Saved = {}, 0 -- Paint[monster] = { C, N (coats), Ends }
	t:Set("Colour", t.Colour)
end

local function apart(a, b) return (V3(a.Position.X - b.Position.X, 0, a.Position.Z - b.Position.Z)).Magnitude end

-- the wet ones of a colour (dead and dry ones go)
local function wet(t, colour, now)
	local out = {}
	for m, p in pairs(t.Paint) do
		if m.Health <= 0 or m.Model.Parent == nil or now >= p.Ends then t.Paint[m] = nil
		elseif p.C == colour then table.insert(out, m) end
	end
	return out
end

-- all splats of m's colour that hang together with it
local function group(t, m, now)
	local list, n = { m }, t.Paint[m].N
	local rest = wet(t, t.Paint[m].C, now)
	local i = 1
	while list[i] do
		for _, o in ipairs(rest) do
			if not table.find(list, o) and apart(list[i], o) <= t.A.Near + (o.Radius or 0) then
				table.insert(list, o)
				n += t.Paint[o].N
			end
		end
		i += 1
	end
	return list, n
end

-- who gets the next splat: an unpainted neighbour of those that have the colour already, else the middle of the thickest crowd
local function choose(t, now)
	local m, aim = t:Pick("Pack", t.A.Near * 0.6)
	if not aim or t:Manned() then return m, aim end
	local mine, best, bestN = wet(t, t.Colour, now), nil, 0
	if #mine == 0 then return m, aim end
	local alone
	for _, o in ipairs(t:Seen()) do
		local n = 0
		for _, p in ipairs(mine) do
			if p == o then alone = o elseif apart(p, o) <= t.A.Near then n += 1 end
		end
		local paint = t.Paint[o]
		if n > bestN and not (paint and paint.C == t.Colour) then best, bestN = o, n end
	end
	best = best or alone or m -- (nobody beside it: another coat)
	return best, best and best.Position or aim
end

local function pop(t, colour, list)
	local A = t.A
	local hit, seen = {}, {}
	for _, m in ipairs(list) do
		t.Paint[m] = nil
		for _, o in ipairs(t:Near(m.Position, A.Pop)) do
			if not seen[o] then seen[o] = true table.insert(hit, o) end
		end
	end
	local spend = t:Budget(t.Saved)
	t.Saved = 0
	if t.Colour == colour then t.Colour = colour % A.Colours + 1 end
	t:Set("Colour", t.Colour)
	t:Show("Pop", colour, list, t.Colour)
	t:Share(hit, spend, { From = list[1].Position })
end

function PaintPopper.Act(t, now)
	local A = t.A
	local m, aim = choose(t, now)
	if not aim then return nil end
	local colour = t.Colour
	local air = math.max((aim - t:Aim(aim)).Magnitude / A.FlySpeed, A.FlyMin)
	if m then aim = ActAim.Lead(m, air) end
	t:Show("Spit", colour, m or false, air, aim)
	t.Saved += A.Every * (1 - A.Part)
	t:Later(air, function()
		local list = t:Near(aim, A.Splat)
		if m and m.Health > 0 and not table.find(list, m) and (m.Position - aim).Magnitude < 6 then table.insert(list, m) end
		if #list == 0 then return end
		if not (m and table.find(list, m)) then m = list[1] end
		t:Share(list, A.Every * A.Part)
		if m.Health <= 0 then return end
		local on = t.Paint[m]
		t.Paint[m] = { C = colour, N = on and on.C == colour and on.N + 1 or 1, Ends = os.clock() + A.Dry }
		t:Show("Splat", colour, m)
		local together, n = group(t, m, os.clock())
		if n >= A.Match then pop(t, colour, together) end
	end)
	return A.Every
end

---------------------------------------------------------------- piloted
local Pilot = {}
PaintPopper.Pilot = Pilot

-- t.Game = { Next = when the next dabs come, Row = how many pops in a row this is }
function Pilot.Start(t, p)
	t.Game = { Next = 0 }
	p:Due(t)
end

-- the monster nearest to where the pilot points
local function chosen(t, x: number, z: number)
	local best, bestD
	for _, m in ipairs(t:Seen()) do
		local d = math.sqrt((m.Position.X - x) ^ 2 + (m.Position.Z - z) ^ 2) - (m.Radius or 0)
		if d < (bestD or t.A.Near) then best, bestD = m, d end
	end
	return best
end

local function paint(t, m, colour: number)
	local on = t.Paint[m]
	t.Paint[m] = { C = colour, N = on and on.C == colour and on.N + 1 or 1, Ends = os.clock() + t.A.Dry }
end

-- the most that one blob could make pop round there
local function most(t, x: number, z: number, now): number
	local A, of, best = t.A, {}, 0
	for c = 1, A.Colours do
		for _, m in ipairs(wet(t, c, now)) do
			if not of[m] then
				local list, n = group(t, m, now)
				local all = { C = c, N = n }
				for _, o in ipairs(list) do of[o] = all end
			end
		end
	end
	for _, o in ipairs(t:Seen()) do
		if (o.Position.X - x) ^ 2 + (o.Position.Z - z) ^ 2 <= A.Pilot.Look ^ 2 then
			local sums, had = {}, {}
			for m, all in pairs(of) do
				if not had[all] and apart(o, m) <= A.Near + (m.Radius or 0) then
					had[all] = true
					sums[all.C] = (sums[all.C] or 1) + all.N
					best = math.max(best, sums[all.C])
				end
			end
		end
	end
	return best
end

-- three or more of a colour: they pop, everybody round them is hit, and a few neighbours get the next colour
local pops
local function burst(t, p, L, colour: number, list, well: number, row: number)
	local A, P = t.A, t.A.Pilot
	local hit, seen = {}, {}
	for _, m in ipairs(list) do
		t.Paint[m] = nil
		seen[m] = true
	end
	for _, m in ipairs(list) do
		for _, o in ipairs(t:Near(m.Position, A.Pop)) do
			if not hit[o] then
				hit[o] = true
				table.insert(hit, o)
			end
		end
	end
	local spend = t.Saved * (1 - P.Rest)
	t.Saved -= spend
	while #list > 12 do table.remove(list) end
	local new, nextC = {}, colour % A.Colours + 1
	for _, o in ipairs(row < P.Chains and hit or {}) do
		if #new < P.Fling and not seen[o] and o.Health > 0 and not (t.Paint[o] and t.Paint[o].C == nextC) then
			paint(t, o, nextC)
			table.insert(new, o)
		end
	end
	t:Show("Pop", colour, list, t.Colour, row, new)
	t:Share(hit, spend, { From = list[1].Position })
	if p.Playing then p:Score(well, row == 1 and P.Score.Pop or P.Score.Chain) end
	if #new == 0 then return end
	t:Later(P.Chain, function() pops(t, p, L, new, row + 1) end)
end

function pops(t, p, L, list, row: number)
	if t.Game ~= L then return end
	for _, m in ipairs(list) do
		local on = t.Paint[m]
		if on and m.Health > 0 then
			local together, n = group(t, m, os.clock())
			if n >= t.A.Match then burst(t, p, L, on.C, together, 1, row) return end
		end
	end
end

function Pilot.Release(t, p, now, held)
	local A, P, L = t.A, t.A.Pilot, t.Game
	t.Colour = (t.Colour - 1 + math.floor(held / P.Turn)) % A.Colours + 1
	t:Set("Colour", t.Colour)
	local colour = t.Colour
	local m = chosen(t, t.Foot.X + p.X, t.Foot.Z + p.Y)
	local aim = m and m.Position or t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y)
	local air = math.max((aim - t:Aim(aim)).Magnitude / P.FlySpeed, P.FlyMin)
	if m then aim = ActAim.Lead(m, air) end
	t:Show("Spit", colour, m or false, air, aim)
	local could = most(t, aim.X, aim.Z, now)
	t:Later(air, function()
		local list = t:Near(m and m.Health > 0 and m.Position or aim, A.Splat)
		if #list == 0 then return end
		if not (m and table.find(list, m)) then m = list[1] end
		local due = p:Due(t)
		local keep = math.min(due * P.Save, math.max(P.Most - t.Saved, 0))
		t.Saved += keep
		t:Share(list, due - keep)
		if m.Health <= 0 then return end
		paint(t, m, colour)
		t:Show("Splat", colour, m)
		if t.Game ~= L then return end
		local together, n = group(t, m, os.clock())
		if n >= A.Match then burst(t, p, L, colour, together, math.min(P.Fair + (1 - P.Fair) * (n - A.Match) / (P.Good - A.Match) + (n >= could and P.Best or 0), 1), 1)
		elseif p.Playing then p:Score(n > 1 and P.Pair or 0, P.Score.Splat) end
	end)
end

-- paint on those near the pointer: any colour but one that would pop by itself, best one that makes a pair (pairs are what the pilot joins)
function Pilot.Step(t, p, now)
	local A, P, L = t.A, t.A.Pilot, t.Game
	local x, z = t.Foot.X + p.X, t.Foot.Z + p.Y
	local m = chosen(t, x, z)
	t:Aim(m and m.Position or t:Ground(x, z))
	if now < L.Next then return end
	L.Next = now + P.DabEvery
	local n = 0
	for c = 1, A.Colours do n += #wet(t, c, now) end
	if n >= P.Dabs then return end
	local bare = {}
	for _, o in ipairs(t:Seen()) do
		if not t.Paint[o] then table.insert(bare, { o, (o.Position.X - x) ^ 2 + (o.Position.Z - z) ^ 2 }) end
	end
	table.sort(bare, function(a, b) return a[2] < b[2] end)
	local list, colours = {}, {}
	for i = 1, math.min(#bare, P.Dab, P.Dabs - n) do
		local o, first = bare[i][1], t.Rng:NextInteger(1, A.Colours)
		local best, bestN = nil, 0
		for k = 0, A.Colours - 1 do
			local c = (first + k - 1) % A.Colours + 1
			paint(t, o, c)
			local _, many = group(t, o, now)
			t.Paint[o] = nil
			if many < A.Match and many > bestN then best, bestN = c, many end
		end
		if best then
			paint(t, o, best)
			table.insert(list, o)
			table.insert(colours, best)
		end
	end
	if #list > 0 then t:Show("Dab", list, colours) end
end

function Pilot.Rest(t)
	t.Game = nil
	t:Set("Colour", t.Colour)
end

return PaintPopper
