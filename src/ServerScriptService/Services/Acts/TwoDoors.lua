-- Two Doors (Shared.Turrets.TwoDoors): the red door is the turret, the blue one stands at t.Door on the ground (the player's choice,
-- Ask; else Act.Apart studs in front of it). It is no placed thing: it can't be lost, counts for nothing and stands in nobody's way.
-- Every Act.Every seconds one of them licks (they take turns): its carpet shoots out at the thickest crowd, bites all on it
-- (t:Share), pulls up to Eats of them in (t:Take), and the other door spits them onto the crowd farther out (t:Blast).
-- Shows: Lick(is it the blue door, the way the carpet goes, seconds); Spit(is it the red door, those in it, where each lands, seconds,
--   where the heap lands).
-- State Door = where the blue door stands.
-- Piloted (Act.Pilot): the blue door hangs in the sky over the pointer (State Sky = the point under it), a press opens a red trapdoor in the grass. Who falls in
-- comes out of the blue one; over the trapdoor they fall in again (a lap, bitten each time), anywhere else it is the last time: with all that was put aside.
-- Shows: Hatch(where); Fell(those in it, seconds they are gone at most); Lap(which, the point under the blue door, seconds); Out(where they come down, seconds,
--   laps, where each of them lands); Shut(where, is somebody stuck in it).
local Util = game:GetService("ReplicatedStorage").Shared.Util
local ActAim, PilotMoves = require(Util.ActAim), require(Util.PilotMoves)
local V3 = Vector3.new
local TwoDoors = {}

local function flat(v) return V3(v.X, 0, v.Z) end

---------------------------------------------------------------- the second door
local function free(t, x, z)
	local p = t:Ground(x, z)
	return t:Outside(p + V3(0, 2, 0), t.Front) == nil and p or nil
end
local function stand(t, p)
	t.Door = p
	t:Set("Door", p)
end
-- where it stands until the player says something else
local function first(t)
	local A = t.A
	for _, far in ipairs({ 0, 8, 16, 24, -8 }) do
		for _, side in ipairs({ 0, 12, -12 }) do
			local at = t.Below + t.Front * (A.Apart + far) + V3(-t.Front.Z, 0, t.Front.X) * side
			local p = free(t, at.X, at.Z)
			if p then return p end
		end
	end
	return t.Below
end
function TwoDoors.Start(t)
	stand(t, first(t))
end
function TwoDoors.Load(t, saved) -- (moved too far away from it: it comes along)
	local x, z = tonumber(saved.X), tonumber(saved.Z)
	local p = x and z and (V3(x, 0, z) - flat(t.Foot)).Magnitude <= t.A.Ask.Reach and free(t, x, z)
	if p then stand(t, p) end
end
function TwoDoors.Save(t) return { X = t.Door.X, Z = t.Door.Z } end
function TwoDoors.Ask(t, at) stand(t, at) end -- (checked by the engine: near enough, not in a building)
function TwoDoors.WaveStart(t) -- (something was built on it)
	if not free(t, t.Door.X, t.Door.Z) then stand(t, first(t)) end
end

---------------------------------------------------------------- in one door, out of the other
-- the way the carpet goes: down the wall the red door stands on, then over the ground
local function carpet(t, blue, aim)
	local A = t.A
	local from = blue and t.Door or t.Foot
	local d = flat(aim - from)
	local dir = d.Magnitude > 0.5 and d.Unit or t.Front
	if blue then return { from, t:Ground(from.X + dir.X * A.Tongue, from.Z + dir.Z * A.Tongue) } end
	local base = t:Edge(dir)
	local far = math.max(flat(aim - base).Magnitude + 8, 16)
	local out = t:Ground(base.X + dir.X * far, base.Z + dir.Z * far)
	if from.Y - base.Y < 2 then return { from, out } end
	return { from, V3(base.X, from.Y, base.Z), base, out }
end

-- where the other door spits them: the thickest crowd farther out than where they come from
local function goal(t, from)
	local A = t.A
	local far = flat(from - t.Foot).Magnitude
	local best, most = nil, 1
	local seen = t:Seen()
	for _ = 1, math.min(#seen, 24) do
		local m = seen[t.Rng:NextInteger(1, #seen)]
		if flat(m.Position - t.Foot).Magnitude >= far then
			local n = 0
			for _, o in ipairs(seen) do if flat(o.Position - m.Position).Magnitude < A.Splash then n += 1 end end
			if n > most then best, most = m, n end
		end
	end
	if best then return ActAim.Crowd(t, best, A.Splash, A.Stay) end
	local dir = flat(from - t.Foot)
	return from + (dir.Magnitude > 0.5 and dir.Unit or t.Front) * A.Back * 0.4
end

function TwoDoors.Act(t)
	local A = t.A
	local man = t:Manned()
	local m, aim = t:Pick("Pack", A.Wide)
	if not aim then return nil end
	-- the blue door's own crowd
	local near, blue = nil, false
	if not man then
		local best, most = nil, 0
		local round = t:Near(t.Door, A.Tongue - 3)
		for i = 1, math.min(#round, 20) do
			local o = round[t.Rng:NextInteger(1, #round)]
			local n = #t:Near(o.Position, A.Wide * 0.7)
			if n > most then best, most = o, n end
		end
		near = best
		blue = near ~= nil and not t.WasBlue -- (they take turns)
	end
	t.WasBlue = blue
	if blue then m, aim = near, near.Position end
	if not blue or not man then t:Aim(aim) end
	if m then aim = ActAim.Lead(m, A.Out) end
	local way = carpet(t, blue, aim)
	local shot = t:Shot(t:Budget(A.Every))
	t:Show("Lick", blue, way, A.Out)
	t:Later(A.Out, function()
		local a, b = way[#way - 1], way[#way]
		local list = t:Along(a, b, A.Wide)
		t:Share(list, shot.Total * A.Bites, { Shot = shot, Kind = "Bite", From = a })
		-- the nearest to the end go in: the ones it can swallow
		table.sort(list, function(x, y) return flat(x.Position - b).Magnitude < flat(y.Position - b).Magnitude end)
		local to = man and aim or goal(t, #list > 0 and list[1].Position or aim)
		to = t:Ground(to.X, to.Z)
		local inside, lands = {}, {}
		for _, o in ipairs(list) do
			if #inside >= A.Eats then break end
			if o.Health > 0 and not o.Gone and not o.Data.IsBoss and o.Radius <= A.Gulp then
				local k = #inside + 1
				local turn, r = k * 2.4, k == 1 and 0 or 3.5
				local s, land = t:Take(o, "Eaten", A.Stay, { To = t:Ground(to.X + math.cos(turn) * r, to.Z + math.sin(turn) * r), Over = true, Arc = 30 })
				if s > A.Stay * 0.6 then
					table.insert(inside, o)
					table.insert(lands, land)
				elseif s > 0 then
					t:Back(o)
				end
			end
		end
		t:Show("Spit", blue, inside, lands, A.Stay, to)
		t:Later(A.Stay + 0.05, function() -- (they are out)
			t:Blast(to, A.Splash, shot.Left, { Shot = shot })
			t:Done(shot)
		end)
	end)
	return A.Every
end

---------------------------------------------------------------- piloted
-- t.Sky = { X, Z = the point under the blue door, Tell = when everybody else hears of it again }; t.Trap = the red one in the grass: { At, In = those who
--   fall, Lap, NextAt, Save = seconds put aside }
local Pilot = {}
TwoDoors.Pilot = Pilot

local function sky(t)
	return t:Ground(t.Sky.X, t.Sky.Z)
end

function Pilot.Start(t)
	t.Sky = { X = t.Door.X, Z = t.Door.Z, Tell = 0 }
	t.Trap, t.Want, t.Ready = nil, nil, 0
	t:Set("Sky", sky(t))
end

local function release(t)
	local G = t.Trap
	t.Trap = nil
	if G then for _, m in ipairs(G.In) do t:Back(m) end end
end
function Pilot.Rest(t)
	release(t)
	t.Want, t.Next = nil, os.clock() + 1.5
	t:Set("Sky", nil)
end

local function open(t, p, now)
	local at = p:Spot(t)
	at = t:Ground(PilotMoves.Clear(t.Foot, at.X, at.Z, t.A.Pilot.Near))
	local out = t:Outside(at + V3(0, 2, 0), t.Front)
	if out then at = t:Ground(out.X, out.Z) end
	t.Want = nil
	t.Trap = { At = at, In = {}, Lap = 0, NextAt = now + t.A.Pilot.Drop, Save = 0 }
	t:Aim(at)
	t:Show("Hatch", at)
end

-- as many as the best place for the rain has
local function most(t)
	local points = {}
	for _, m in ipairs(t:Seen()) do table.insert(points, m.Position) end
	local _, n = PilotMoves.Spots(points, t.A.Splash, 1)
	return math.clamp(n, 1, t.A.Pilot.Full)
end

-- the end of it, at `to` in `secs` seconds; laps = how good that is, 0 to 1
local function rain(t, p, to, secs, well)
	local G, A, P = t.Trap, t.A, t.A.Pilot
	t.Trap, t.Ready = nil, os.clock() + secs + P.Next
	local shot = t:Shot(t:Budget(p:Due(t) + G.Save))
	t:Later(secs, function()
		for _, m in ipairs(G.In) do t:Back(m) end
		local n = #t:Near(to + V3(0, 1, 0), A.Splash)
		if p.Playing then p:Score(math.min(n / most(t), 1) * well, n > 0 and P.Score.Rain or P.Score.Miss) end
		t:Blast(to, A.Splash, shot.Left, { Shot = shot })
		t:Done(shot)
	end)
end

-- the trapdoor is open: down with them
local function drop(t, p, now)
	local G, A, P = t.Trap, t.A, t.A.Pilot
	local list, long = t:Near(G.At + V3(0, 1, 0), P.Wide), 0.15
	for _, s in ipairs(P.Laps) do long += s end
	table.sort(list, function(a, b) return flat(a.Position - G.At).Magnitude < flat(b.Position - G.At).Magnitude end)
	for _, m in ipairs(list) do
		if #G.In >= P.Eats then break end
		if m.Radius <= A.Gulp and t:Take(m, "Fall", long, { Over = true, Arc = 30 }) > 0 then table.insert(G.In, m) end
	end
	if #G.In == 0 then
		-- nobody there; or nobody fits through (a boss, or their Grit is gone): they are stuck in it, and it bites
		t:Show("Shut", G.At, #list > 0)
		rain(t, p, G.At, 0.05, 0.6)
		return false
	end
	t:Show("Fell", G.In, long)
	return true
end

-- they come out of the blue door
local function fall(t, p, now)
	local G, P = t.Trap, t.A.Pilot
	local at = sky(t)
	local over = flat(at - G.At).Magnitude <= P.Over
	if over and G.Lap < #P.Laps - 1 then
		G.Lap += 1
		G.NextAt = now + P.Laps[G.Lap]
		t:Show("Lap", G.Lap, at, P.Laps[G.Lap])
		return
	end
	local secs = P.Laps[math.min(G.Lap + 1, #P.Laps)]
	local out, lands = over and G.At or at, {}
	for i, m in ipairs(G.In) do
		local r = i == 1 and 0 or 3.5
		lands[i] = t:Settle(m, t:Ground(out.X + math.cos(i * 2.4) * r, out.Z + math.sin(i * 2.4) * r)) or out
	end
	t:Show("Out", out, secs, G.Lap, lands)
	rain(t, p, out, secs, 0.4 + 0.6 * math.min(G.Lap / P.Good, 1))
end

function Pilot.Press(t, p, now)
	if not t.Trap and now >= t.Ready then open(t, p, now) else t.Want = now end
end

function Pilot.Step(t, p, now, dt)
	local P, S, G = t.A.Pilot, t.Sky, t.Trap
	S.Ox, S.Oz = G and G.At.X, G and G.At.Z
	PilotMoves.Follow(S, t.Foot.X + p.X, t.Foot.Z + p.Y, dt, P.Fly, P.Soft, G and P.Pull or nil)
	if now >= S.Tell then
		S.Tell = now + P.Tell
		t:Set("Sky", sky(t))
	end
	if not G then
		if t.Want and now >= t.Ready then open(t, p, now) end
		return
	end
	if now < G.NextAt then return end
	if G.Lap > 0 then -- (through the trapdoor once more: it bites)
		local due = p:Due(t)
		G.Save += due * (1 - P.Loop)
		local shot = t:Shot(t:Budget(due * P.Loop))
		shot.Of = #G.In
		for _, m in ipairs(G.In) do t:Hurt(m, shot.Total / #G.In, { Shot = shot, Kind = "Bite", From = G.At }) end
		t:Done(shot)
	elseif not drop(t, p, now) then
		return
	end
	fall(t, p, now)
end

return TwoDoors
