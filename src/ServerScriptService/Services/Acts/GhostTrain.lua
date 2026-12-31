-- Ghost Train (Shared.Turrets.GhostTrain): every Act.TrainEvery seconds, once somebody is on its rails, the horn sounds and rails of light
-- appear straight ahead of the tunnel; then the train runs down them through everyone, each once. It doesn't look for monsters:
-- the owner turned the tunnel (a gunner points it). Until it comes its passengers fly at the monsters and go off like a sneeze.
-- Shows: Ghosts(monsters, one for each ghost, seconds each of them flies); Boo(where, monsters hit); Horn(seconds until the train leaves
--   the tunnel, corners of its way over the ground (Util.ActPath), seconds down to the ground, seconds along it); Hit(monsters it ran over (at
--   most 12)).
local V3 = Vector3.new
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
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
	t.Train = { Way = way, Far = far, At = 0, From = now + A.Horn + down, Shot = t:Shot(t:Budget(A.TrainEvery) * A.TrainShare), Hit = {}, New = {},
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
		r.Tell = now + 0.12
		t:Show("Hit", r.New)
		r.New = {}
	end
	if s >= r.Far then
		t:Done(r.Shot)
		t.Train = nil
	end
end

return GhostTrain
