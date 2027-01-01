-- Ghost Train (Shared.Turrets.GhostTrain): every Act.TrainEvery seconds, once somebody is on its rails, the horn sounds and rails of light
-- appear straight ahead of the tunnel; then the train runs down them through everyone, each once. It doesn't look for monsters:
-- the owner turned the tunnel (a gunner points it). Until it comes its passengers fly at the monsters and go off like a sneeze.
-- Shows: Ghosts(monsters, one for each ghost, seconds each of them flies); Boo(where, monsters hit); Horn(seconds until the train leaves
--   the tunnel, corners of its way over the ground (Util.ActPath), seconds down to the ground, seconds along it); Hit(monsters it ran over (at
--   most 12)).
-- Piloted (Act.Pilot): one endless train that its pilot drives over the ground, through everything. States Nose = where it is (nil: none), Cars = its
--   wagons. Shows: Depart(where it reaches the ground, yaw); Loop(the middle, studs round it, monsters inside, how good from 0 to 1); Hit as above.
local V3 = Vector3.new
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local GhostTrain = {}

function GhostTrain.Start(t)
	t.Next, t.Train = os.clock() + 3, nil
end
function GhostTrain.WaveStart(t)
	t.Next = os.clock() + 3
end

-- the way it would run now
local function rails(t, aim)
	local A = t.A
	local dir = aim and V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z) or t.Front
	dir = dir.Magnitude > 0.5 and dir.Unit or t.Front
	local edge = t:Edge(dir)
	local out = math.min(math.max(t.Foot.Y - edge.Y, 0) * A.Slope, A.SlopeMost)
	if out > 0.5 and t:Bounce(edge + V3(0, 4, 0), dir, out, 3) then out = 0 end -- (a wall in the way: straight down)
	return t:Path(edge + dir * out, dir, A.Long, 3, 0), out
end

local function onRails(t, way)
	local n = 0
	for i = 1, #way - 1 do n += #t:Along(way[i] + V3(0, 1, 0), way[i + 1] + V3(0, 1, 0), t.A.Wide) end
	return n
end

local function train(t, now)
	local A = t.A
	local man = t:Manned()
	if man then t:Aim(man) else t:Aim(t.Foot + t.Front * 40) end
	local way = rails(t, man)
	local n = onRails(t, way)
	if n == 0 and not man or n < A.Crowd and now < t.Next + A.Wait then return end
	local from = t.Pos
	local down = (way[1] - from).Magnitude / A.Speed
	local far = ActPath.Length(way)
	t.Next = now + A.TrainEvery
	t.Train = { Way = way, Far = far, At = 0, From = now + A.Horn + down, Shot = t:Shot(t:Budget(A.TrainEvery * t._rate) * A.TrainShare), Hit = {}, New = {},
		Share = math.clamp(n + 5, 6, A.Full) }
	t:Show("Horn", A.Horn, way, down, far / A.Speed)
end

local function ghosts(t)
	local A = t.A
	local m, aim = t:Pick("Pack", 12)
	if not aim then return false end
	local man = t:Manned()
	local prey = man and t:Near(aim, 9) or t:Seen()
	t.Rng:Shuffle(prey)
	if m then table.insert(prey, 1, m) end
	if #prey == 0 then return false end
	local list, bodies, times = {}, {}, {}
	for i = 1, A.Ghosts do
		local o = prey[(i - 1) % #prey + 1]
		list[i], bodies[i] = o, o.Model
		times[i] = math.clamp((o.Position - t.Pos).Magnitude / A.GhostSpeed + (i - 1) * 0.12, A.GhostMin, A.GhostMost)
	end
	t:Show("Ghosts", bodies, times)
	local shot = t:Shot(t:Budget(A.Every) * A.GhostShare)
	for i, o in ipairs(list) do
		t:Later(times[i], function()
			local at = o.Position -- (where it was last, if it is dead)
			t:Show("Boo", at, (t:Blast(at, A.GhostRadius, shot.Total / A.Ghosts, { Shot = shot, From = t.Pos })))
			if i == A.Ghosts then t:Later(0.5, function() t:Done(shot) end) end
		end)
	end
	return true
end

function GhostTrain.Act(t)
	-- (the horn sounds from here: a gunner who holds his fire holds the train too)
	local now = os.clock()
	if not t.Train and now >= t.Next and #t:Seen() > 0 then train(t, now) end
	return ghosts(t) and t.A.Every or nil
end

---------------------------------------------------------------- the pilot's train
local Pilot = {}
GhostTrain.Pilot = Pilot

function Pilot.Start(t, p)
	local way = rails(t)
	local yaw = PilotMath.Yaw(t.Front)
	t.Snake = PilotMoves.Rails(way[1], yaw, t.A.Pilot)
	t.Snake.Shot = t:Shot(t:Budget(p:Due(t)))
	t.Snake.Shot.Of = t.A.Full
	t.Snake.Hit, t.Snake.New, t.Snake.On, t.Snake.Dizzy = {}, {}, 0, {}
	p.X, p.Y = way[1].X - t.Foot.X, way[1].Z - t.Foot.Z
	t:Show("Depart", way[1], yaw)
	t:Set("Cars", t.A.Pilot.Wagons[1])
end
function Pilot.Rest(t)
	local S = t.Snake
	t.Snake = nil
	t.Next = math.max(t.Next, os.clock() + 2)
	t:Set("Nose", nil)
	t:Set("Cars", nil)
	if S then t:Done(S.Shot) end
end

local function runOver(t, S, now, list, at)
	local P = t.A.Pilot
	for _, m in ipairs(list) do
		if now >= (S.Hit[m] or 0) then
			S.Hit[m] = now + P.Again
			S.On += 1
			t:Hurt(m, S.Shot.Left * P.Run * (m.Data.IsBoss and 3 or 1), { Shot = S.Shot, From = at })
			if #S.New < 12 then table.insert(S.New, m.Model) end
		end
	end
end

local function loop(t, p, S, now, first)
	local P = t.A.Pilot
	local x, z, area, wide = PilotMoves.Land(S, first)
	if area < P.Small * 0.9 then return end
	local at, list, new, boss = t:Ground(x, z), {}, 0, false
	for _, m in ipairs(t:Near(at + V3(0, 1, 0), wide)) do
		if PilotMoves.Inside(S, first, m.Position.X, m.Position.Z) then
			table.insert(list, m)
			boss = boss or m.Data.IsBoss == true
			if now >= (S.Dizzy[m] or 0) then
				new += 1
				S.Dizzy[m] = now + P.Dizzy
			end
		end
	end
	S.Mark = #S.Trail
	-- how good that was: against the most there are to have in one now; those who were in one a moment ago make it count less
	local fresh, everybody = {}, t:Seen()
	local reach = t.Range - P.Tight * 1.5 -- (further out no loop goes round them)
	for _, m in ipairs(everybody) do
		if ((S.Dizzy[m] or 0) <= now or S.Dizzy[m] == now + P.Dizzy) and V3(m.Position.X - t.Foot.X, 0, m.Position.Z - t.Foot.Z).Magnitude < reach then
			table.insert(fresh, m.Position)
		end
	end
	local best = PilotMoves.Spots(fresh, 9, 1)[1]
	local good = boss and 1 or best and math.clamp((new / math.min(best.N, P.Full) - P.Poor) / (P.Fits - P.Poor), 0, 1) or 0
	local much = boss and 1 or math.clamp(new / (0.5 * math.clamp(#everybody, 1, P.Full)), 0, 1)
	t:Show("Loop", at, math.round(wide * 10) / 10, #list, math.round(good * much * 100) / 100)
	t:Share(list, S.Shot.Left * P.Loop, { Shot = S.Shot, From = at })
	if best then p:Score(good, new > 0 and P.Score.Loop * much or P.Score.Empty) end
end

function Pilot.Step(t, p, now, dt)
	local P, S = t.A.Pilot, t.Snake
	if not S then return end
	if S.Shot.Left < P.Most * t._rate then t:Feed(S.Shot, dt * t._rate) end
	p.PaidAt = now
	-- it goes where its pilot's is, never faster than it can
	local to, last = p:Spot(t), S.At
	local d = V3(to.X - last.X, 0, to.Z - last.Z)
	local far = d.Magnitude
	if far > 0.05 then
		local at = last + d / far * math.min(far, P.Fast * 1.15 * dt)
		at = t:Ground(at.X, at.Z)
		local laid = PilotMoves.Lay(S, at, P)
		t:Aim(at)
		runOver(t, S, now, t:Along(last + V3(0, 1, 0), at + V3(0, 1, 0), P.Wide), at)
		local first = laid and PilotMoves.Loop(S, P.Close + 0.6, P)
		if first then loop(t, p, S, now, first) end
	end
	-- the wagons
	if now >= (S.Look or 0) then
		S.Look = now + 0.15
		local cars, T = math.min(P.Wagons[1] + S.On // P.PerWagon, P.Wagons[2]), S.Trail
		t:Set("Cars", cars)
		for i = 1, cars do
			local at = T[#T - math.floor(10 * P.Size * i / P.Lay)]
			if at then runOver(t, S, now, t:Near(at + V3(0, 1, 0), P.Wide / 2), at) end
		end
	end
	if now >= (S.Tell or 0) then
		S.Tell = now + 0.1
		t:Set("Nose", V3(math.round(S.At.X * 10) / 10, math.round(S.At.Y * 10) / 10, math.round(S.At.Z * 10) / 10))
		if #S.New > 0 and now >= (S.TellHit or 0) then
			S.TellHit = now + 0.25
			t:Show("Hit", S.New)
			S.New = {}
		end
	end
end

function GhostTrain.Step(t, now)
	local A = t.A
	local r = t.Train
	if not r or now < r.From then return end
	local s = math.min((now - r.From) * A.Speed, r.Far)
	local a, b = ActPath.At(r.Way, r.At), ActPath.At(r.Way, s)
	r.At = s
	for _, m in ipairs(t:Along(a + V3(0, 1, 0), b + V3(0, 1, 0), A.Wide)) do
		if not r.Hit[m] then
			r.Hit[m] = true
			t:Hurt(m, r.Shot.Total / (m.Data.IsBoss and 3 or r.Share), { Shot = r.Shot, From = a })
			if #r.New < 12 then table.insert(r.New, m.Model) end
		end
	end
	if #r.New > 0 and (now >= (r.Tell or 0) or s >= r.Far) then
		r.Tell = now + 0.16
		t:Show("Hit", r.New)
		r.New = {}
	end
	if s >= r.Far then
		t:Done(r.Shot)
		t.Train = nil
	end
end

return GhostTrain
