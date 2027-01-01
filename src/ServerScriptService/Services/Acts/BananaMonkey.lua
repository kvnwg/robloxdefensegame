-- Banana Monkey (Shared.Turrets.BananaMonkey): a banana splats over what is round its landing and leaves its peel. A peel keeps
-- the rest of its damage until somebody slips on it, slides into the nearest other monster and hits all of them; a peel nobody
-- steps on gives it back.
-- Piloted (Act.Pilot) the monkey itself slides from banana to banana (t.Surf), and home when there is none left or a wall in the way.
-- Shows: Leap(seconds, where he comes down); Dot(where a banana goes, seconds); Slide(how many in a row, corners of his way (Util.ActPath), seconds,
--   does he run out); Hits(monsters he ran into); Home(seconds he sits there, seconds of the jump, how many it were, did he hit a wall);
--   Toss(peel number, seconds until it leaves the hand, seconds in the air, where it lands, did it eat it first);
--   Slip(peel number, the monster, where it slides to, seconds); Gone(peel number).
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local ActPath = require(RS.Shared.Util.ActPath)
local V3 = Vector3.new
local BananaMonkey = {}

function BananaMonkey.Start(t)
	t.Peels, t.Made = {}, 0
end

local function drop(t, i, tell)
	local peel = table.remove(t.Peels, i)
	t:Done(peel.Shot)
	if tell then t:Show("Gone", peel.No) end
end

function BananaMonkey.Act(t, now)
	local A = t.A
	if t.Surf then return nil end -- (still on the way home)
	local m, aim = t:Pick("Pack", 4)
	if not aim then return nil end
	m = m or ActAim.Grab(t, aim, A.Grab) -- (a gunner pointed between two)
	local muzzle = t:Aim(aim)
	t.Made += 1
	local eat = t.Made % A.EatEvery == 0
	local wait = eat and A.Munch or 0.12
	local air = math.max((aim - muzzle).Magnitude / A.FlySpeed, A.FlyMin)
	if m then aim = ActAim.Crowd(t, m, A.Splat, wait + air) end
	local at = t:Ground(aim.X, aim.Z)
	if #t.Peels >= A.Peels then drop(t, 1, true) end
	table.insert(t.Peels, { No = t.Made, At = at, Down = now + wait + air, Shot = t:Shot(t:Budget(A.Every)), Part = eat and A.EatPart or A.Part })
	t:Show("Toss", t.Made, wait, air, at, eat)
	return A.Every
end

-- m slipped: it slides into the nearest other monster, or on the way it was going
local function slip(t, peel, m)
	local A = t.A
	local from = m.Ground
	local best, bestD
	for _, o in ipairs(t:Near(from, A.Slide + 1)) do
		if o ~= m then
			local d = (V3(o.Position.X - from.X, 0, o.Position.Z - from.Z)).Magnitude
			if d > 0.5 and d < (bestD or math.huge) then best, bestD = o, d end
		end
	end
	local dir = best and V3(best.Position.X - from.X, 0, best.Position.Z - from.Z).Unit or m.Facing or t.Front
	local far = best and math.clamp(bestD, 2, A.Slide) or A.Slide * 0.7
	local held = t:Hold(m, "Slip", A.Slip)
	local studs = held > 0 and t:Move(m, from + dir * far, 0, far / A.SlideSpeed) or 0
	local to = studs > 0 and from + dir * studs or from
	local secs = studs / A.SlideSpeed
	t:Show("Slip", peel.No, m, to, secs)
	-- they all go down in a heap when it gets there
	t:Later(secs, function()
		t:Blast(to, A.Bump, peel.Shot.Left, { Shot = peel.Shot })
		t:Done(peel.Shot)
	end)
end

---------------------------------------------------------------- piloted: the monkey surfs
local function phase(S, name, now, secs)
	S.Phase, S.From, S.Till = name, now, now + secs
end

-- to the next banana, or on without one
local function stretch(t, S, now)
	local A, P = t.A, t.A.Pilot
	local to = table.remove(S.Queue, 1)
	local way = to and V3(to.X - S.At.X, 0, to.Z - S.At.Z) or S.Dir * P.Coast
	if way.Magnitude < 0.5 then way = S.Dir * 0.5 end
	S.Dir = way.Unit
	S.Way = t:Path(S.At, S.Dir, way.Magnitude, 1, 0)
	S.Far = ActPath.Length(S.Way)
	S.Wall = S.Far < way.Magnitude * 0.9 - 0.6
	local secs = to and S.Far / P.Speed or P.Out * S.Far / P.Coast
	if to then
		S.N += 1
		-- what he does on the way there and until the next one
		local on = #t:Along(S.At, S.Way[#S.Way], P.Wide)
		S.Shot = t:Shot(t:Budget(S.By:Due(t)))
		S.Shot.Of = math.max(on, 1)
		S.Each, S.Hit, S.Hits = S.Shot.Total / math.clamp(on, 1, P.Full * 1.5), {}, 0
	end
	S.There = to ~= nil
	phase(S, to and "Slide" or "Out", now, secs)
	t:Show("Slide", S.N, S.Way, secs, not to)
end

-- how well the last stretch went, once he is on the next one or has run out
local function count(t, S)
	if not S.Shot then return end
	t:Done(S.Shot)
	S.Shot = nil
	local P = t.A.Pilot
	if S.By.Playing then S.By:Score(math.min(S.Hits / math.clamp(#t:Seen(), 1, P.Full), 1) * (0.6 + 0.4 * math.min(S.N / 4, 1)), P.Score) end
end

local function home(t, S, now, wall)
	local P = t.A.Pilot
	count(t, S)
	t:Show("Home", P.Dizzy, P.Home, S.N, wall)
	phase(S, "Home", now, P.Dizzy + P.Home)
end

function BananaMonkey.Glide(t, S, now)
	local P = t.A.Pilot
	local k = math.clamp((now - S.From) / math.max(S.Till - S.From, 0.01), 0, 1)
	if S.Phase == "Leap" then
		if k < 1 then return end
		t:Blast(S.At, P.Splat, S.Shot.Total, { Shot = S.Shot })
		t:Done(S.Shot)
		S.Shot = nil
		stretch(t, S, now)
	elseif S.Phase == "Home" then
		if k >= 1 then t.Surf, t.Ready = nil, now end
	else
		local out = S.Phase == "Out"
		local at = ActPath.At(S.Way, S.Far * (out and k * (2 - k) or k))
		if S.Shot then
			for _, m in ipairs(t:Along(S.At, at, P.Wide)) do
				if not S.Hit[m] then
					S.Hit[m] = true
					S.Hits += 1
					t:Hurt(m, S.Each, { Shot = S.Shot, From = at })
					local side = V3(m.Position.X - at.X, 0, m.Position.Z - at.Z)
					side -= S.Dir * side:Dot(S.Dir)
					side = side.Magnitude > 0.05 and side.Unit or V3(-S.Dir.Z, 0, S.Dir.X)
					-- now and then one goes flying; everybody else is hit where it stands and walks on
					if now >= S.FlyAt and t:Hold(m, "Slip", P.Fly) > 0 then
						S.FlyAt = now + P.FlyEvery
						t:Move(m, m.Ground + (side + S.Dir * 0.6).Unit * P.Aside, P.High, P.Fly, { Flip = true })
					end
					if #S.Tell < 8 then table.insert(S.Tell, m) end
				end
			end
		end
		S.At = at
		if #S.Tell > 0 and (now >= S.TellAt or k >= 1) then
			S.TellAt = now + 0.22
			t:Show("Hits", S.Tell)
			S.Tell = {}
		end
		if S.Wall and k >= 1 then
			home(t, S, now, true)
		elseif #S.Queue > 0 and (out or k >= 1) then
			count(t, S)
			stretch(t, S, now)
		elseif k >= 1 then
			if out then home(t, S, now, false) else stretch(t, S, now) end
		end
	end
end

function BananaMonkey.Step(t, now)
	local A = t.A
	if t.Surf then BananaMonkey.Glide(t, t.Surf, now) end
	for i = #t.Peels, 1, -1 do
		local peel = t.Peels[i]
		if now >= peel.Down then
			if not peel.Lies then
				peel.Lies = true
				t:Blast(peel.At, A.Splat, peel.Shot.Total * peel.Part, { Shot = peel.Shot })
			elseif now >= peel.Down + 0.12 then
				local on = t:Near(peel.At, A.Step)
				if #on > 0 then
					table.remove(t.Peels, i)
					slip(t, peel, on[1])
				elseif now >= peel.Down + A.Lie then
					drop(t, i, false)
				end
			end
		end
	end
end

local Pilot = {}
BananaMonkey.Pilot = Pilot

function Pilot.Start(t)
	t.Ready, t.Want = 0, nil
end

local function leap(t, p, now)
	local P = t.A.Pilot
	local at = t.Want
	t.Want = nil
	t:Aim(at)
	local dir = V3(at.X - t.Foot.X, 0, at.Z - t.Foot.Z)
	local S = { By = p, At = at, Dir = dir.Magnitude > 0.1 and dir.Unit or t.Front, N = 1, Queue = {}, Shot = t:Shot(t:Budget(p:Due(t))), Tell = {}, TellAt = 0, FlyAt = 0 }
	t.Surf = S
	phase(S, "Leap", now, P.Leap)
	t:Show("Leap", P.Leap, at)
end

function Pilot.Press(t, p, now)
	local P, S = t.A.Pilot, t.Surf
	local at = p:Spot(t)
	if not S or S.Phase == "Home" then
		t.Want = at -- (he takes it when he is back)
		if not S then leap(t, p, now) end
	elseif now >= t.Ready then
		t.Ready = now + P.Next * 0.7 -- (the client keeps to Next; messages come closer together now and then)
		if #S.Queue >= P.Ahead then table.remove(S.Queue) end
		table.insert(S.Queue, at)
		t:Show("Dot", at, 0.25)
	end
end

function Pilot.Step(t, p, now)
	t:Aim(p:Spot(t))
	if t.Want and not t.Surf then leap(t, p, now) end
end

function Pilot.Rest(t)
	local S = t.Surf
	t.Want = nil
	if S and S.Phase ~= "Home" then home(t, S, os.clock(), false) end
end

return BananaMonkey
