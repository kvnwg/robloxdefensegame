-- Paint Popper (Shared.Turrets.PaintPopper): spits one colour at monsters beside those that already have it. When Match splats of
-- it sit within Near studs of each other, all of them pop and hit everybody round them; then it takes the next colour. A
-- monster on its own (a boss) can take several coats.
-- Shows: Spit(colour, monster, seconds in the air, where); Splat(colour, monster); Pop(colour, monsters that pop, the next colour).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local PaintPopper = {}

function PaintPopper.Start(t)
	t.Colour = t.Rng:NextInteger(1, t.A.Colours)
	t.Paint, t.Saved = {}, 0 -- Paint[monster] = { C, N (coats), Ends }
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

return PaintPopper
