-- Jack-in-the-Box (Shared.Turrets.JackInTheBox): one act is one note. Each stings a monster and those beside it; at note PopAt
-- (sooner with monsters at its feet, or when its gunner lets go) all it saved up goes into the pop over the thickest crowd.
-- Shows: Note(which, where it lands, seconds in the air); Pop(where, studs round it, seconds until Jack is there, 0 to 1 of the
--   tune played, monsters that run).
-- Piloted (Act.Pilot): the pilot turns the handle, and the tune goes as fast as they do. Notes and pop as above; POP, the end of the tune or a
-- handle that stands still lets him out where the crowd is thickest. Shows: Note and Pop as above; Track(where he would land, or false).
local Shared = game:GetService("ReplicatedStorage").Shared
local ActAim = require(Shared.Util.ActAim)
local PilotMoves = require(Shared.Util.PilotMoves)
local V3 = Vector3.new
local JackInTheBox = {}

function JackInTheBox.Start(t)
	t.At, t.Played, t.Saved, t.Last = 1, 0, 0, 0
end

-- they run away from the box, and a little apart
local function scare(t, at, list, run)
	for _, m in ipairs(list) do
		if m.Health > 0 then
			local d = V3(m.Position.X - t.Foot.X, 0, m.Position.Z - t.Foot.Z)
			local out = V3(m.Position.X - at.X, 0, m.Position.Z - at.Z)
			d = (d.Magnitude > 0.1 and d.Unit or t.Front) + (out.Magnitude > 0.1 and out.Unit * 0.6 or Vector3.zero)
			d = d.Magnitude > 0.1 and d.Unit or t.Front
			t:Move(m, m.Ground + d * run, 1.2, run / t.A.RunSpeed)
		end
	end
end

local function pop(t, aim)
	local A = t.A
	local k = math.clamp((t.Played - A.MinNotes) / (A.PopAt - 1 - A.MinNotes), 0, 1)
	local r = A.Radius[1] + (A.Radius[2] - A.Radius[1]) * k
	local run = A.Run[1] + (A.Run[2] - A.Run[1]) * k
	local spend = t:Budget(math.max(t.Saved, 0.5))
	local at = t:Ground(aim.X, aim.Z)
	t.At, t.Played, t.Saved = A.PopAt + 1, 0, 0
	t:Show("Pop", at, r, A.Jump, k)
	t:Later(A.Jump, function()
		local list = t:Near(at, r)
		t:Share(list, spend, { From = at })
		scare(t, at, list, run)
	end)
end

function JackInTheBox.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Radius[1])
	if not aim then return nil end
	t.Last = now
	t:Aim(aim)
	if t.At == A.PopAt then
		pop(t, aim)
		return A.Tune[A.PopAt][2] * A.Eighth[2]
	end
	-- somebody it sees, anybody: the notes fly all over the place
	if not t:Manned() then
		local seen = t:Seen()
		if #seen > 0 then m = seen[t.Rng:NextInteger(1, #seen)] end
	elseif not m then -- (its gunner points at the ground: whoever is nearest there)
		m = ActAim.Grab(t, aim, A.Radius[1])
	end
	local at = m and m.Position + (m.Facing and not m.Target and m.Facing * (m.Speed * A.Fly) or Vector3.zero) or aim
	local which = t.At
	local note = A.Tune[which]
	local secs = note[2] * (which > A.PopAt and A.Eighth[1] or A.Eighth[1] + (A.Eighth[2] - A.Eighth[1]) * (which - 1) / (A.PopAt - 2))
	local sting = secs * A.NotePart
	t:Show("Note", which, at, A.Fly)
	t:Later(A.Fly, function() t:Blast(at, A.Sting, sting) end)
	t.Saved += secs - sting
	t.At = which % #A.Tune + 1
	if which < A.PopAt then t.Played += 1 end
	-- it can't hold it any longer
	if t.Played >= A.MinNotes and t.At < A.PopAt and not t:Manned() then
		for _, o in ipairs(t:Seen(A.Close + 4)) do
			if (V3(o.Position.X - t.Foot.X, 0, o.Position.Z - t.Foot.Z)).Magnitude < A.Close + (o.Radius or 0) then t.At = A.PopAt break end
		end
	end
	return secs
end

function JackInTheBox.Step(t, now)
	-- its gunner let go of the trigger: pop
	if t.Played >= 4 and t.At < t.A.PopAt and now - t.Last > 0.8 then
		local aim = t:Manned()
		if aim then pop(t, aim) end
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
JackInTheBox.Pilot = Pilot

-- t.Wind = { Turn = turns since the last pop, Owed = turns the hand made that it hasn't, Next = the note that is due, From = when the first was, Saved = seconds for the
--   pop, Out = he is out until then, Moved = when the handle last moved, Goal = where he would land, LookAt }
local function wind(t, now)
	t.Wind = { Turn = 0, Owed = 0, Next = 1, Saved = 0, Out = 0, Moved = now, LookAt = 0 }
end

function Pilot.Start(t, _)
	wind(t, os.clock())
end

local function letOut(t, p, now)
	local A, P, W = t.A, t.A.Pilot, t.Wind
	local k = math.clamp((W.Next - 2) / (A.PopAt - 2), 0, 1)
	local r = P.Radius[1] + (P.Radius[2] - P.Radius[1]) * k
	local run = P.Run[1] + (P.Run[2] - P.Run[1]) * k
	local shot = t:Shot(W.Saved + p:Due(t))
	local at = W.Goal or t:Ground(t.Foot.X + t.Front.X * 14, t.Foot.Z + t.Front.Z * 14)
	local brisk = math.min(W.Turn / math.max(now - (W.From or now), 0.1) / P.Good, 1) -- (how quick the tune was)
	W.Turn, W.Owed, W.Next, W.Saved, W.Out, W.From = 0, 0, 1, 0, now + P.Out, nil
	t:Show("Pop", at, r, A.Jump, k)
	t:Later(A.Jump, function()
		local list = t:Near(at, r)
		t:Share(list, shot.Left, { Shot = shot, From = at })
		t:Done(shot)
		scare(t, at, list, run)
		if p.Playing then p:Score(k * brisk * math.min(#list / P.Many, 1), P.Score.Pop * (0.3 + 0.7 * k)) end
	end)
end

function Pilot.Press(t, p, now)
	if t.Wind.Next > 1 and now >= t.Wind.Out then letOut(t, p, now) end
end

-- a note: at somebody it sees, anybody
local function note(t, p, speed)
	local A, P, W = t.A, t.A.Pilot, t.Wind
	local which, seen = W.Next, t:Seen()
	W.Next += 1
	W.From = W.From or os.clock()
	local due = p:Due(t)
	local m = #seen > 0 and seen[t.Rng:NextInteger(1, #seen)] or nil
	local at = m and m.Position + (m.Facing and not m.Target and m.Facing * (m.Speed * P.Fly) or Vector3.zero)
		or t.Pos + t.Front * 20 + V3(t.Rng:NextNumber(-8, 8), 2, 0)
	local sting = m and due * A.NotePart or 0
	W.Saved = math.min(W.Saved + due - sting, t._bank * t._rate)
	t:Show("Note", which, at, P.Fly)
	if m then
		t:Later(P.Fly, function() t:Blast(at, A.Sting, sting) end)
		p:Score(speed / P.Good, P.Score.Note)
	end
end

function Pilot.Step(t, p, now, dt)
	local A, P, W = t.A, t.A.Pilot, t.Wind
	if now >= W.LookAt then -- where he would land
		W.LookAt = now + P.Look
		local _, aim = t:Pick("Pack", P.Radius[1] + 2)
		local at = aim and t:Ground(aim.X, aim.Z) or nil
		if (at ~= nil) ~= (W.Goal ~= nil) or at and (at - W.Goal).Magnitude > 1.2 then t:Show("Track", at or false) end
		W.Goal = at or nil
	end
	if W.Goal then t:Aim(W.Goal) end
	local came = PilotMoves.Since(p.X, p.Round or 0) / P.Studs
	p.Round = p.X
	W.Owed = math.min(W.Owed + came, 3)
	if now < W.Out then return end
	local on = math.min(W.Owed, P.Fast * 1.1 * dt)
	W.Owed -= on
	W.Turn += on
	if on > 0 then
		W.Speed = (W.Speed or 0) + (on / dt - (W.Speed or 0)) * math.min(4 * dt, 1)
		W.Moved = now
	elseif W.Next > 1 and now - W.Moved > P.Slip then
		letOut(t, p, now)
		return
	end
	t.Beats = t.Beats or PilotMoves.Beats(A.Tune)
	while on > 0 and W.Turn * P.Eighths > t.Beats[W.Next] - 0.01 do
		if W.Next >= A.PopAt then
			letOut(t, p, now)
			return
		end
		note(t, p, W.Speed)
	end
end

function Pilot.Rest(t)
	t.At, t.Played, t.Saved = 1, 0, 0
end

return JackInTheBox
