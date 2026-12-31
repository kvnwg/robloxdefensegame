-- Garden Gnomes (Shared.Turrets.GardenGnomes): five gnomes. One that nobody looks at (t:Watched, also not where it steps next) runs
-- to a monster and whacks all round it; one that is looked at stands still and throws flowerpots from where it is. So they do
-- their work either way. Nobody left to fight: home, unseen of course. They are not TurretHelpers: monsters can't touch them.
-- Shows: Gnomes(where each is or false: in the garden, what each does: true = whacks there, a point = its pot lands there, false =
--   nothing; seconds a pot flies; gnome i is Act.Apart x (i - 1) later); Stand(where each is) when they have moved in between.
local HelperMath = require(game:GetService("ReplicatedStorage").Shared.Util.HelperMath)
local GardenGnomes = {}
local V3 = Vector3.new
local TALL = V3(0, 1.6, 0)

function GardenGnomes.Start(t)
	t.Gnomes, t.Fed = {}, -math.huge
	for i = 1, t.A.Gnomes do -- (At nil: in the garden; Side: where round a monster this one likes to stand)
		local a = i / t.A.Gnomes * 2 * math.pi
		t.Gnomes[i] = { At = nil, Ask = i * 0.05, Free = false, Side = V3(math.cos(a), 0, math.sin(a)), Lane = (i - (t.A.Gnomes + 1) / 2) * 2.4 }
	end
end

local function seen(t, at)
	return t:Watched((at or t.Foot) + TALL, t.A.Wide * (at and 1 or 2.5))
end

local function spots(t)
	local list = {}
	for i, g in ipairs(t.Gnomes) do list[i] = g.At or false end
	return list
end

-- where one comes down from the garden: side by side
local function gate(t, g)
	local at, f = t:Edge(t.Front), t.Front
	return t:Ground(at.X - f.Z * g.Lane, at.Z + f.X * g.Lane)
end

-- where one is off to
local function goal(t, g)
	return g.Prey and g.Prey.Ground + g.Side * (g.Prey.Radius + t.A.Reach) or gate(t, g)
end

-- They run: to their monster, or home. Every step only if nobody sees where it is nor where it will be.
function GardenGnomes.Step(t, now, dt)
	local A = t.A
	local idle = now - t.Fed > A.Bored
	local moved = false
	for _, g in ipairs(t.Gnomes) do
		local m = g.Prey
		if m and (m.Health <= 0 or m.Gone or idle) then g.Prey, m = nil, nil end
		if (m or idle and g.At) and now >= g.Ask then
			g.Ask = now + A.Glance
			local from = g.At or gate(t, g)
			local to = goal(t, g)
			local x, z = HelperMath.Walk(from.X, from.Z, to.X, to.Z, 0.3, A.Speed * A.Glance)
			local free = not seen(t, g.At) and not seen(t, t:Ground(x, z)) and not (idle and seen(t, nil))
			if g.Free and not free then moved = true end
			g.Free = free
		end
		if g.Free and (m or idle and g.At) then
			local from = g.At or gate(t, g)
			local to = goal(t, g)
			local x, z, there = HelperMath.Walk(from.X, from.Z, to.X, to.Z, 0.3, A.Speed * dt)
			g.At = t:Ground(x, z)
			if there and not m then g.At, g.Free, moved = nil, false, true end
		end
	end
	if moved then t:Show("Stand", spots(t)) end
end

-- each gets a monster of its own in the pack, one it can walk to in a straight line
local function choose(t, aim)
	local list = {}
	for _, m in ipairs(t:Near(aim, t.A.Pack)) do if not m.Data.Flying then table.insert(list, m) end end
	table.sort(list, function(a, b) return (a.Ground - aim).Magnitude < (b.Ground - aim).Magnitude end)
	for i, g in ipairs(t.Gnomes) do
		g.Prey = nil
		for k = 0, math.min(#list, 6) - 1 do
			local m = list[((i - 1) * 2 + k) % #list + 1]
			local from = g.At or gate(t, g)
			local way = m.Ground - from
			if not t:Bounce(from + V3(0, 1, 0), way, math.max(way.Magnitude - m.Radius, 0.1)) then
				g.Prey = m
				break
			end
		end
	end
end

function GardenGnomes.Act(t, now)
	local A = t.A
	local first, aim = t:Pick("Pack", A.Pack)
	if not aim then return nil end
	t.Fed = now
	t:Aim(aim)
	choose(t, aim)
	local shot = t:Shot(t:Budget(A.Every))
	local each = shot.Total / A.Gnomes
	local does = {}
	for i, g in ipairs(t.Gnomes) do
		local after = (i - 1) * A.Apart
		local at = g.At
		if at and #t:Near(at, A.Whack) > 0 and not seen(t, at) then
			does[i] = true
			t:Later(after, function() t:Blast(at, A.Whack, each, { Shot = shot, Kind = "Whack" }) end)
		else
			local m = g.Prey or first
			local to = m and m.Position or aim
			if m and not m.Target and m.Facing and not m.Data.Flying then to += m.Facing * m.Speed * (A.Fly + after) end -- (it walks on)
			does[i] = to
			t:Later(after + A.Fly, function() t:Blast(to, A.Pot, each, { Shot = shot, Kind = "Pot" }) end)
		end
	end
	t:Later(A.Fly + A.Gnomes * A.Apart, function() t:Done(shot) end)
	t:Show("Gnomes", spots(t), does, A.Fly)
	return A.Every
end

return GardenGnomes
