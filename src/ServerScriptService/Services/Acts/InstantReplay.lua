-- Instant Replay (Shared.Turrets.InstantReplay): two acts of old footage (the monsters of a crowd as they were a moment ago run into
-- themselves, one after the other, each a small blast), then the last Window seconds of the castle again: piece by piece whoever stands where
-- the other turrets hit then is hit, as much of it where they hit much, all from its own DPS; what is left goes into the flash at
-- the end. With nothing on the film (it stands alone) it goes on with old footage.
-- Shows: Echo(whose echo runs (a list; one can be in it more than once), seconds till the first crash, seconds to the next); Crash(where the last
--   one crashes); Replay(how many seconds ago it starts, seconds till the clap, seconds it plays, the middle of it); Flash(where).
local Services = script.Parent.Parent
local TurretFilm = require(Services.TurretFilm)
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local V3 = Vector3.new
local UP = V3(0, 2, 0)
local InstantReplay = {}

function InstantReplay.Step() TurretFilm.Keep() end

local function flat(v) return V3(v.X, 0, v.Z) end

local function echo(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Crowd)
	if not aim then return nil end
	t:Aim(aim)
	local list = {}
	for _, o in ipairs(t:Near(m and m.Position or aim, A.Crowd)) do
		if #list < A.Echoes then table.insert(list, o) end
	end
	if #list == 0 then return nil end
	local alone = #list
	while #list < A.Few do table.insert(list, list[(#list - alone) % alone + 1]) end
	t:Show("Echo", list, A.Lead, A.Next)
	local shot = t:Shot(t:Budget(A.Every))
	for i, o in ipairs(list) do
		t:Later(A.Lead + A.Next * (i - 1), function()
			local at = o.Position -- (when it has died meanwhile: where that was)
			t:Blast(at, A.Crash, shot.Left / (#list - i + 1), { Shot = shot })
			if i == #list then
				t:Show("Crash", at)
				t:Done(shot)
			end
		end)
	end
	return A.Every
end

local function replay(t, pieces, sum, mid)
	local A = t.A
	t:Aim(mid)
	t:Show("Replay", A.Window, A.Clap, A.Plays, t:Ground(mid.X, mid.Z))
	local shot = t:Shot(t:Budget(A.EveryReplay))
	local left = sum
	for i, piece in ipairs(pieces) do
		t:Later(A.Clap + A.Plays * (i - 0.5) / #pieces, function()
			if piece.Sum <= 0 then return end
			local list, there = {}, {}
			for _, e in ipairs(piece) do
				for _, o in ipairs(t:Near(e.P, A.Spot)) do
					if not there[o] then
						there[o] = true
						table.insert(list, o)
					end
				end
			end
			t:Share(list, shot.Left * 0.9 * math.min(piece.Sum / left, 1), { Shot = shot })
			left -= piece.Sum
		end)
	end
	t:Later(A.Clap + A.Plays, function()
		t:Show("Flash", t:Ground(mid.X, mid.Z))
		t:Blast(mid, A.Round, shot.Left, { Shot = shot })
		t:Done(shot)
	end)
	return A.EveryReplay
end

function InstantReplay.Act(t)
	local A = t.A
	t.No = (t.No or 0) + 1
	if t.No >= A.Cycle then
		local _, aim = t:Pick("Pack", A.Crowd)
		if not aim then return nil end
		local far = t.Range + 6
		local pieces, sum, mid = TurretFilm.Cut(A.Window, A.Pieces, function(p) return flat(p - t.Pos).Magnitude < far end)
		-- somebody must be there to see it, and a gunner decides where
		if mid and sum >= A.Least and #t:Near(mid, A.Round) > 0 and not (t.Wish and flat(mid - t.Wish).Magnitude > A.Near) then
			t.No = 0
			return replay(t, pieces, sum, mid)
		end
	end
	return echo(t)
end

---------------------------------------------------------------- somebody is behind the camera
-- t.Cam = { X, Z (the middle of the picture), Take = { T0, In = { [monster] = { S = seconds in it on end, At } }, List (who is on film), Seen }, Good (takes), Save }
-- Shows: Frame(where (nil: nobody films any more), is it filming); Take(where, 0 nobody / 1 blurry / 2 a cut / 3 a good take, how many are on film, which good take this is, whose
--   echo runs, seconds of film, was anything of the castle on it); End(where, which way it lies from the turret).
local Pilot = {}
InstantReplay.Pilot = Pilot

function Pilot.Start(t, p)
	local P, to = t.A.Pilot, p:Spot(t)
	local x, z = PilotMoves.Clear(t.Foot, to.X, to.Z, P.Near)
	t.Cam = { X = x, Z = z, Ox = t.Foot.X, Oz = t.Foot.Z, Good = 0, Save = 0, Look = 0 }
end

-- THE END, where the picture is when it starts to fall
local function wrap(t, C)
	local E = t.A.Pilot.The
	local shot = t:Shot(t:Budget(C.Save))
	C.Save, C.Good = 0, 0
	t:Later(E.Wait, function()
		local at = t:Ground(C.X, C.Z)
		local dir = flat(at - t.Foot)
		dir = dir.Magnitude > 1 and dir.Unit or t.Front
		local side = V3(-dir.Z, 0, dir.X)
		t:Show("End", at, dir)
		shot.Of = math.max(#t:Near(at + UP, E.Round), 1)
		for i = 1, 3 do
			t:Later(E.Fall + E.Next * (i - 1), function()
				t:Blast(at + side * ((i - 2) * E.Wide) + UP, E.Radius, shot.Total * E.Share / 3, { Shot = shot, From = at + UP * 20 })
			end)
		end
		t:Later(E.Fall + E.Top, function()
			t:Blast(at + UP, E.Round, shot.Left, { Shot = shot, From = at + UP * 20 })
			t:Done(shot)
		end)
	end)
end

local function possible(t)
	local P, points = t.A.Pilot, {}
	for _, m in ipairs(t:Seen()) do table.insert(points, m.Position) end
	local _, sum = PilotMoves.Spots(points, P.Frame, P.Spots)
	return math.clamp(sum, 1, P.Full)
end

local function cut(t, p, now)
	local A, C = t.A, t.Cam
	local P, T = A.Pilot, C.Take
	C.Take, C.Cut, C.Next = nil, nil, now + P.Clap
	local list = {}
	for _, m in ipairs(T.List) do if m.Health > 0 then table.insert(list, m) end end
	local at, n, long = t:Ground(C.X, C.Z), #list, now - T.T0
	local most = #t:Seen() > 0 and possible(t) or 0
	local good = most > 0 and math.min(n / most / P.Good, 1) or 0
	local kind = n == 0 and 0 or good >= 1 and 3 or T.Seen > 2 * n + 2 and 1 or 2
	if kind == 3 then C.Good += 1 end
	-- what the castle did meanwhile is on it, too
	local _, sum = TurretFilm.Cut(long, 1, function(q) return flat(q - at).Magnitude < P.Frame * 1.6 end)
	local runs = {}
	for i = 1, math.min(n, P.Echoes) do runs[i] = list[math.floor((i - 0.5) * n / math.min(n, P.Echoes)) + 1] end
	t:Show("Take", at, kind, n, C.Good, runs, math.floor(long * 100) / 100, sum >= A.Least)
	if n > 0 then
		local due = p:Due(t)
		C.Save = math.min(C.Save + due * P.Save, P.Most * t._rate)
		local shot = t:Shot(t:Budget(due * (1 - P.Save)))
		shot.Of = n
		local crash = shot.Total * (1 - P.Rest)
		for i, o in ipairs(runs) do
			t:Later(P.Lead + P.Next * (i - 1), function()
				t:Blast(o.Position, A.Crash, crash / #runs, { Shot = shot })
				if i == #runs then
					t:Share(list, shot.Left, { Shot = shot })
					t:Done(shot)
				end
			end)
		end
		if C.Good >= P.Takes then
			wrap(t, C)
			C.Next = now + P.The.Wait + P.The.Fall + P.The.Top -- (nobody films during THE END)
		end
	end
	if p.Playing and most > 0 then p:Score(math.min(n / most / P.Best, 1), kind == 3 and P.Score.Take or P.Score.Poor) end
end

local function roll(C, now) C.Take, C.Look = { T0 = now, In = {}, List = {}, Seen = 0 }, now end

function Pilot.Rest(t, p)
	local C, now = t.Cam, os.clock()
	if not C then return end
	if C.Take then cut(t, p, now) end
	if C.Save > 0.4 then wrap(t, C) end
	t.Cam, t.No = nil, 0
	t:Show("Frame")
end

function Pilot.Press(t, _, now)
	local C = t.Cam
	C.Cut = nil
	if not C.Take and now >= (C.Next or 0) then roll(C, now) end
end
function Pilot.Release(t)
	if t.Cam.Take then t.Cam.Cut = true end
end

function Pilot.Step(t, p, now, dt)
	local P, C = t.A.Pilot, t.Cam
	if not C then return end
	local to = p:Spot(t)
	local x, z = PilotMoves.Clear(t.Foot, to.X, to.Z, P.Near)
	PilotMoves.Follow(C, x, z, dt, P.Speed, P.Soft, t.Range)
	local at, T = t:Ground(C.X, C.Z), C.Take
	t:Aim(at)
	if T and now - C.Look >= P.Tick then
		for _, m in ipairs(t:Near(at + UP, P.Frame)) do
			local e = T.In[m]
			if not e then
				e = { S = 0, At = C.Look }
				T.In[m] = e
				T.Seen += 1
			end
			if e.S < P.Still then
				e.S = (e.At == C.Look and e.S or 0) + now - C.Look -- (out of the picture in between: from the start)
				if e.S >= P.Still then table.insert(T.List, m) end
			end
			e.At = now
		end
		C.Look = now
	end
	if T and (now >= T.T0 + P.Roll or C.Cut and now >= T.T0 + P.Least) then cut(t, p, now)
	elseif not T and p.Held and now >= (C.Next or 0) then roll(C, now) end
	-- (for everybody else)
	local films = C.Take ~= nil
	if now >= (C.Tell or 0) and (films ~= C.Films or not C.Told or (at - C.Told).Magnitude > 1.5) then
		C.Tell, C.Told, C.Films = now + 0.15, at, films
		t:Show("Frame", at, films)
	end
end

return InstantReplay
