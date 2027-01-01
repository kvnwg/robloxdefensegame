-- Castle Giant (Shared.Turrets.CastleGiant): every Act.Every seconds the arm punches into the ground at the foot of its wall. The blow
-- runs under the lane from crowd to crowd (Act.Quake studs a second), and at each a giant fist comes out of the ground.
-- Two arms of the same player on one tower (a structure between them) wake it: it has a face where most monsters come from, and
-- after Act.ClapAfter punches both arms go into the ground together and two hands clap round the thickest crowd; each arm
-- pays its half from its own purse. No hit comes from the tower itself.
-- Piloted (Pilot): its two arms stand in the lane, left and right of the pilot's point, and each button brings one down; both at once clap.
--   Left, right, left, right: every blow puts some of its damage aside, after Charge of them the hands glow, and the clap pays it all out.
--   Arms(where, seconds; nothing: they go); Slam(1 left or 2 right, where, monsters hit, how many in turn); Crush(where, monsters hit, did they glow?).
--   State Arms = where they are.
-- States: Awake (true while there are two); the one that leads them also Face (where on the wall, its middle), FaceDir (which way it looks), FaceWide
--   (studs from arm to arm); Rest (true between waves).
-- Shows: Punch(where the arm goes in, seconds until it does, where the fists come up, seconds until each does); Dive(where the arm goes in,
--   seconds); Clap(where, seconds, which way the hands come from).
local V3 = Vector3.new
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local CastleGiant = {}

local function flat(v) return V3(v.X, 0, v.Z) end

---------------------------------------------------------------- two arms, one tower
local function sleep(t)
	t.Twin, t.Leads, t.Ready, t.Count = nil, nil, nil, 0
	for _, name in ipairs({ "Awake", "Face", "FaceDir", "FaceWide" }) do t:Set(name, nil) end
end

-- where the tower between two arms has its face, or nil: there is no tower there
local FACE_AT = { 3, -4, -9 } -- studs over the lower one's foot: beside arms on its sides, under arms on its roof
local function face(t, u)
	local across = flat(u.Foot - t.Foot)
	if across.Magnitude < 5 then return nil end
	local mid = (t.Foot + u.Foot) / 2
	local dir = V3(-across.Z, 0, across.X).Unit
	-- it looks where the monsters are; before they come: where its arms look, or away from the middle of the map
	local to = Vector3.zero
	for _, m in ipairs(t:Seen()) do to += flat(m.Position - mid) end
	if to.Magnitude < 1 then to = t.Front + u.Front end
	if math.abs(to:Dot(dir)) < 0.3 then to = flat(mid) end
	if to:Dot(dir) < 0 then dir = -dir end
	local y = math.min(t.Foot.Y, u.Foot.Y)
	for _, up in ipairs(FACE_AT) do
		local at = t:Outside(V3(mid.X, y + up, mid.Z), dir)
		if at and at.Y > 3 then return at, dir, across.Magnitude end
	end
	return nil
end

local function wake(t)
	local A = t.A
	local near = t:Others(A.Shoulders, "CastleGiant")
	local u = t.Twin
	if u then
		if not t.Leads then
			if not table.find(near, u) or u.Twin ~= t then sleep(t) end
			return
		end
		local at, dir = nil, nil
		if table.find(near, u) then at, dir = face(t, u) end
		if not at then
			sleep(u)
			sleep(t)
		elseif t.Look or (at - t.FaceAt).Magnitude > 1 and dir:Dot(t.FaceTo) > 0.9 then -- (a new wave may come from the other side)
			t.Look, t.FaceAt, t.FaceTo = nil, at, dir
			t:Set("Face", at)
			t:Set("FaceDir", dir)
		end
		return
	end
	for _, o in ipairs(near) do
		if not o.Twin and math.abs(o.Foot.Y - t.Foot.Y) <= A.Level then
			local at, dir, wide = face(t, o)
			if at then
				t.Twin, o.Twin, t.Leads, o.Leads = o, t, true, false
				t.Count, o.Count, t.FaceAt, t.FaceTo = 0, 0, at, dir
				t:Set("Face", at)
				t:Set("FaceDir", dir)
				t:Set("FaceWide", math.floor(wide * 10 + 0.5) / 10)
				t:Set("Awake", true)
				o:Set("Awake", true)
				return
			end
		end
	end
end

function CastleGiant.Start(t)
	t.Count, t.NextLook = 0, 0
	t:Set("Rest", true)
end
function CastleGiant.WaveStart(t)
	t.NewWave = true
	t:Set("Rest", nil)
end
function CastleGiant.WaveEnd(t)
	t:Set("Rest", true)
end
function CastleGiant.Stop(t)
	local u = t.Twin
	if u then sleep(u) end
end

function CastleGiant.Step(t, now)
	if now < t.NextLook then return end
	t.NextLook = now + 0.5
	if t.NewWave and #t:Seen() > 0 then t.NewWave, t.Look = nil, true end
	wake(t)
end

---------------------------------------------------------------- punch and clap
-- the crowds the fists come up under, the nearest first: { point }
local function crowds(t, m, aim, man)
	local A = t.A
	local from = t:Edge(aim - t.Foot)
	local function later(p) return A.Wind + flat(p - from).Magnitude / A.Quake end
	if man then -- (a gunner: all of them where they point)
		local side = V3(-(aim - t.Foot).Z, 0, (aim - t.Foot).X)
		side = side.Magnitude > 0.1 and side.Unit or V3(1, 0, 0)
		return from, { t:Ground(aim.X, aim.Z), t:Ground(aim.X + side.X * 3, aim.Z + side.Z * 3), t:Ground(aim.X - side.X * 3, aim.Z - side.Z * 3) }
	end
	local list = {}
	local function add(o)
		local p = ActAim.Crowd(t, o, A.Radius, later(o.Position))
		table.insert(list, t:Ground(p.X, p.Z))
	end
	add(m)
	local rest = t:Seen()
	t.Rng:Shuffle(rest)
	while #list < A.Fists do
		local best, most = nil, 0
		for i = 1, math.min(#rest, 40) do
			local o = rest[i]
			local free = true
			for _, p in ipairs(list) do if flat(o.Position - p).Magnitude < A.Apart then free = false break end end
			if free then
				local n = 0
				for _, q in ipairs(rest) do if flat(q.Position - o.Position).Magnitude < A.Radius then n += 1 end end
				if n > most then best, most = o, n end
			end
		end
		if not best then break end
		add(best)
	end
	for i = #list + 1, A.Fists do list[i] = list[(i - 1) % #list + 1] end
	table.sort(list, function(a, b) return flat(a - from).Magnitude < flat(b - from).Magnitude end)
	return from, list
end

local function punch(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Radius)
	if not aim then return false end
	t:Aim(aim)
	local from, list = crowds(t, m, aim, t:Manned() or not m)
	local shot = t:Shot(t:Budget(A.Every))
	local times, at, last = {}, A.Wind, from
	for i, p in ipairs(list) do
		at += math.max(flat(p - last).Magnitude / A.Quake, 0.18)
		times[i], last = at, p
	end
	t:Show("Punch", from, A.Wind, list, times)
	for i, p in ipairs(list) do
		t:Later(times[i], function()
			local hit = t:Near(p + V3(0, 1, 0), A.Radius)
			t:Share(hit, shot.Total / #list, { Shot = shot, From = p })
			local back = flat(p - t.Foot)
			back = back.Magnitude > 0.1 and back.Unit or t.Front
			for k = 1, math.min(#hit, 8) do
				local o = hit[k]
				if o.Health > 0 then t:Move(o, o.Position + back * A.TossBack, A.TossHigh, A.TossSeconds, { Flip = true }) end
			end
			if i == #list then t:Done(shot) end
		end)
	end
	return true
end

local function clap(t, u)
	local A = t.A
	local m = t:Pick("Pack", A.ClapRadius)
	if not m then return false end
	local p = ActAim.Crowd(t, m, A.ClapRadius, A.ClapWarn)
	local at = t:Ground(p.X, p.Z)
	local to = flat(at - (t.Foot + u.Foot) / 2)
	to = to.Magnitude > 0.1 and to.Unit or t.Front
	local side = V3(-to.Z, 0, to.X)
	for _, x in ipairs({ t, u }) do
		x:Aim(at)
		x:Show("Dive", x:Edge(at - x.Foot), A.Wind)
		local shot = x:Shot(x:Budget(A.Every))
		x:Later(A.ClapWarn, function()
			local hit = x:Near(at + V3(0, 1, 0), A.ClapRadius)
			if x == t then
				for k = 1, math.min(#hit, 14) do
					local o = hit[k]
					local off = (o.Position - at):Dot(side)
					if math.abs(off) > 1.5 then x:Move(o, o.Position - side * math.clamp(off, -A.ClapPull, A.ClapPull), 0, 0.2) end
				end
			end
			x:Share(hit, shot.Total, { Shot = shot, From = at })
			x:Done(shot)
		end)
	end
	t:Show("Clap", at, A.ClapWarn, side)
	return true
end

---------------------------------------------------------------- piloted
local Pilot = {}
CastleGiant.Pilot = Pilot

function Pilot.Start(t, p)
	local P, to = t.A.Pilot, p:Spot(t)
	local dir = flat(to - t.Foot)
	dir = dir.Magnitude > 1 and dir.Unit or t.Front
	local at = t.Foot + dir * math.max(P.Near + 4, flat(t:Edge(dir) - t.Foot).Magnitude + 9)
	at = t:Ground(at.X, at.Z)
	t.Arms = { X = at.X, Z = at.Z, At = at, From = os.clock() + 0.35, Ready = { 0, 0 }, Want = {}, Down = {}, Last2 = {}, Row = 0, Save = 0, Tell = 0 }
	t:Set("Arms", at)
	t:Show("Arms", at, t:Edge(dir))
end
function Pilot.Rest(t)
	t.Arms = nil
	t:Set("Arms", nil)
	t:Show("Arms")
	t.Busy = math.max(t.Busy or 0, os.clock() + 0.5)
end

-- as many as the best place within reach has
local function best(t, r, full)
	local all = {}
	for _, m in ipairs(t:Seen()) do table.insert(all, m.Position) end
	local _, most = PilotMoves.Spots(all, r, 1)
	return math.clamp(most, 1, full)
end
local function middles(hit, at, r)
	local n = 0
	for _, m in ipairs(hit) do if flat(m.Position - at).Magnitude <= r then n += 1 end end
	return n
end
-- seconds of its DPS for a blow, some of it put aside for the clap
local function pay(t, p, aside)
	local G, P = t.Arms, t.A.Pilot
	local due = p:Due(t)
	local put = math.min(due * aside, math.max(P.Most * t._rate - G.Save, 0))
	G.Save += put
	return due - put
end

local function slam(t, p, now, side)
	local G, P = t.Arms, t.A.Pilot
	local blow = { At = now }
	G.Last2[side] = blow
	G.Ready[side], G.Want[side], G.Down[side] = now + P.Next, nil, blow
	t:Later(P.Wind, function()
		if t.Arms ~= G or G.Down[side] ~= blow then return end -- (it became a clap, or its pilot is gone)
		G.Down[side] = nil
		local at = PilotMoves.Beside(t.Foot, G, side == 1 and -P.Out or P.Out)
		at = t:Ground(at.X, at.Z)
		local hit = t:Near(at + V3(0, 1, 0), P.Radius)
		local turn = side ~= G.Last
		G.Last = side
		if #hit >= P.Good and turn then G.Row += 1 end
		t:Show("Slam", side, at, #hit, G.Row)
		if #hit == 0 then
			p:Score(0, P.Score.Miss)
			return
		end
		local well = math.min(middles(hit, at, P.Radius) / best(t, P.Radius, P.Full), 1) ^ P.Sharp
		p:Score(turn and well or well * P.Same, P.Score.Fist)
		t:Share(hit, t:Budget(pay(t, p, P.Keep)), { From = at })
		for k = 1, math.min(#hit, 8) do
			local o = hit[k]
			if o.Health > 0 and not o.Data.IsBoss then
				local out = flat(o.Ground - at)
				t:Move(o, o.Ground + (out.Magnitude > 0.1 and out.Unit or t.Front) * P.Knock, P.Toss, P.Fly)
			end
		end
	end)
end

local function crush(t, p, now)
	local G, P = t.Arms, t.A.Pilot
	G.Down, G.Last2, G.Want, G.Both = {}, {}, {}, nil
	G.Ready = { now + P.ClapNext, now + P.ClapNext }
	t:Later(P.ClapWind, function()
		if t.Arms ~= G then return end
		local at, glow = G.At, G.Row >= P.Charge
		local hit = t:Near(at + V3(0, 1, 0), t.A.ClapRadius)
		G.Row, G.Last = 0, nil
		t:Show("Crush", at, #hit, glow)
		if #hit == 0 then
			p:Score(0, P.Score.Miss)
			return
		end
		local well = math.min(middles(hit, at, t.A.ClapRadius) / best(t, t.A.ClapRadius, P.FullClap), 1) ^ P.Sharp
		p:Score(glow and well or well * P.Early, P.Score.Clap)
		local side = PilotMoves.Beside(t.Foot, G, 1) - V3(G.X, 0, G.Z)
		for k = 1, math.min(#hit, 14) do
			local o = hit[k]
			local off = (o.Position - at):Dot(side)
			if math.abs(off) > 1.5 then t:Move(o, o.Position - side * math.clamp(off, -t.A.ClapPull, t.A.ClapPull), 0, 0.2) end
		end
		local due = pay(t, p, 0) + G.Save
		G.Save = 0
		t:Share(hit, t:Budget(due), { From = at })
	end)
end

-- since: how long ago the other fist went up, says its pilot's client
function Pilot.Press(t, p, now, since, side)
	local G, P = t.Arms, t.A.Pilot
	if not G or now < G.From - 0.1 then return end
	local other, early = G.Last2[3 - side], G.Want[3 - side]
	local gap = early and now - early or other and now - other.At
	if gap and gap <= P.Together + P.Lag then gap = since or gap end
	if gap and gap <= P.Together then
		if early then G.Both = now else crush(t, p, now) end
	elseif now >= G.Ready[side] - 0.03 then
		slam(t, p, now, side)
	else
		G.Want[side] = now
	end
end

function Pilot.Step(t, p, now, dt)
	local G, P = t.Arms, t.A.Pilot
	if not G then return end
	local to = p:Spot(t)
	local x, z = PilotMoves.Clear(t.Foot, to.X, to.Z, P.Near)
	G.Ox, G.Oz = t.Foot.X, t.Foot.Z
	PilotMoves.Follow(G, x, z, dt, P.Speed * ((G.Down[1] or G.Down[2]) and P.Heavy or 1), P.Soft, t.Range)
	G.At = t:Ground(G.X, G.Z)
	-- pressed a little too soon
	if G.Both then
		if now >= math.max(G.Ready[1], G.Ready[2]) then crush(t, p, now) elseif now - G.Both > P.Wait then G.Both = nil end
	else
		for side = 1, 2 do
			local w = G.Want[side]
			if w and now - w > P.Wait then G.Want[side] = nil elseif w and now >= G.Ready[side] then slam(t, p, now, side) end
		end
	end
	if now >= G.Tell then
		G.Tell = now + P.Tell
		t:Set("Arms", V3(math.round(G.At.X * 10) / 10, math.round(G.At.Y * 10) / 10, math.round(G.At.Z * 10) / 10))
	end
end

---------------------------------------------------------------- by itself
function CastleGiant.Act(t, now)
	local A, u = t.A, t.Twin
	if now < (t.Busy or 0) then return nil end
	if u and t.Count >= A.ClapAfter and not t:Manned() and not u:Manned() then
		t.Ready = t.Ready or now
		if u.Ready and clap(t, u) then
			t.Count, u.Count, t.Ready, u.Ready = 0, 0, nil, nil
			u.Busy = now + A.Every * 0.8
			return A.Every
		elseif now - t.Ready < A.Every * 1.1 then
			return nil -- (the other arm is still in the ground)
		end
		t.Count = 0
	end
	t.Ready = nil
	if not punch(t) then return nil end
	t.Count += 1
	return A.Every
end

return CastleGiant
