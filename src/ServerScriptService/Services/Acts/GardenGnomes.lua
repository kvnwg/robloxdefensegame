-- Garden Gnomes (Shared.Turrets.GardenGnomes): five gnomes. One that nobody looks at (t:Watched, also not where it steps next) runs
-- to a monster and whacks all round it; one that is looked at stands still and throws flowerpots from where it is. So they do
-- their work either way. Nobody left to fight: home, unseen of course. They are not TurretHelpers: monsters can't touch them.
-- Shows: Gnomes(where each is or false: in the garden, what each does: true = whacks there, a point = its pot lands there, false =
--   nothing; seconds a pot flies; gnome i is Act.Apart x (i - 1) later); Stand(where each is) when they have moved in between.
-- Piloted (Act.Pilot): the pilot points, holds the button (hands over the eyes) and they are off to that place and whack everybody there, until
-- the pilot looks again: then they stand round it as if nothing had happened. After a while nobody can foresee somebody there turns round:
-- eyes open just after that is best, too late and they are caught. Shows: Sneak(where, seconds till they are there, till somebody turns
-- round, times in a row); Whack(where some of them were hit); Freeze(where, 0 early / 1 just in time / 2 caught, who wears a pot).
local Shared = game:GetService("ReplicatedStorage").Shared
local HelperMath = require(Shared.Util.HelperMath)
local PilotMoves = require(Shared.Util.PilotMoves)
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
	if t.Den then return end -- (their pilot says when)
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

---------------------------------------------------------------- piloted
local Pilot = {}
GardenGnomes.Pilot = Pilot

-- t.Den = { At = where they are busy (nil: the pilot looks), From = since when, Come, Turn (seconds), Next = the next whack, Row = times in a row it
--   went well, Saved = seconds for the last whack, Open = since when the pilot looks, Pot = the next flowerpots }
function Pilot.Start(t, p, now)
	for _, g in ipairs(t.Gnomes) do g.Prey, g.Free = nil, false end
	local at = os.clock()
	t.Den = { Row = 0, Saved = 0, Open = at, Pot = at + t.A.Pilot.Peek }
	p:Due(t)
end

function Pilot.Press(t, p, now)
	local P, L = t.A.Pilot, t.Den
	if L.At then return end
	local at = t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y)
	local was = L.Was or t.Foot
	L.At, L.Was, L.From = at, at, now
	L.Come = math.min((at - was).Magnitude / P.Run, P.Come)
	L.Turn = P.Turn[1] + (P.Turn[2] - P.Turn[1]) * math.random()
	L.Next = now + L.Come
	t:Aim(at)
	t:Show("Sneak", at, L.Come, L.Turn, L.Row)
end

local function there(t, L)
	return t:Near(L.At, t.A.Pilot.Reach + t.A.Pilot.Wider * L.Row)
end

-- the pilot looks: one last whack all together, and they stand there
local function freeze(t, p, now, held: number)
	local P, L = t.A.Pilot, t.Den
	local list = there(t, L)
	t:Share(list, p:Due(t) + L.Saved, { Kind = "Whack", From = L.At })
	L.Saved = 0
	local late = held - L.Turn
	local how = late > P.Grace and 2 or late >= 0 and 1 or 0
	if p.Playing then
		local _, _, most = PilotMoves.Thickest(t:Seen(), t.Foot.X, t.Foot.Z, 0, math.pi, t.Range, P.Reach)
		local many = math.min(#list / math.clamp(most, 1, P.Most), 1)
		if how == 1 then p:Score(many * (late <= P.Quick and 1 or P.Fair), P.Score.Good)
		elseif how == 0 then p:Score(many * P.Early * math.clamp(held / L.Turn, 0, 1), P.Score.Early)
		else p:Score(0, P.Score.Caught) end
	end
	L.Row = how == 1 and #list > 0 and math.min(L.Row + 1, P.Rows) or how == 0 and L.Row or 0
	for i, g in ipairs(t.Gnomes) do
		local x, z = PilotMoves.Scatter(i, #t.Gnomes, P.Stand)
		g.At = t:Ground(L.At.X + x, L.At.Z + z)
	end
	local pots = {}
	if how == 1 then
		for _, m in ipairs(list) do if #pots < P.Pots and m.Health > 0 then table.insert(pots, m) end end
	end
	t:Show("Freeze", L.At, how, pots)
	L.At, L.Open, L.Pot = nil, now, now + P.Peek
end

function Pilot.Release(t, p, now, held)
	if t.Den.At then freeze(t, p, now, held) end
end

function Pilot.Step(t, p, now)
	local A, P, L = t.A, t.A.Pilot, t.Den
	if L.At then
		if now >= L.Next then
			L.Next = now + P.Every
			local list, due = there(t, L), p:Due(t)
			L.Saved += due * P.Save
			if #list > 0 then
				t:Share(list, due * (1 - P.Save), { Kind = "Whack", From = L.At })
				local hit = {}
				for i = 1, math.min(#list, A.Gnomes) do hit[i] = list[math.random(#list)].Position end
				t:Show("Whack", hit)
			end
		end
		-- (its own clock, in case the pilot's word never comes)
		if now - L.From > L.Turn + P.Grace + 0.25 then freeze(t, p, now, now - L.From) end
		return
	end
	local aim = t:Ground(t.Foot.X + p.X, t.Foot.Z + p.Y)
	t:Aim(aim)
	if now < L.Pot then return end
	L.Pot = now + P.Again
	-- looked at too long: flowerpots, out of nowhere
	local list = t:Near(aim, P.Reach)
	if #list == 0 then return end
	local shot = t:Shot(p:Due(t))
	local does = {}
	for i = 1, #t.Gnomes do
		local after = (i - 1) * A.Apart
		local to = list[(i - 1) % #list + 1].Position
		does[i] = to
		t:Later(after + A.Fly, function() t:Blast(to, A.Pot, shot.Total / A.Gnomes, { Shot = shot, Kind = "Pot" }) end)
	end
	t:Later(A.Fly + A.Gnomes * A.Apart, function() t:Done(shot) end)
	t:Show("Gnomes", spots(t), does, A.Fly)
end

function Pilot.Rest(t, p)
	local L = t.Den
	if L.At then freeze(t, p, os.clock(), os.clock() - L.From) end
	t.Den = nil
end

return GardenGnomes
