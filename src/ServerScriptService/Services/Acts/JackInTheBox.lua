-- Jack-in-the-Box (Shared.Turrets.JackInTheBox): one act is one note. Each stings a monster and those beside it; at note PopAt
-- (sooner with monsters at its feet, or when its gunner lets go) all it saved up goes into the pop over the thickest crowd.
-- Shows: Note(which, where it lands, seconds in the air); Pop(where, studs round it, seconds until Jack is there, 0 to 1 of the
--   tune played, monsters that run).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local JackInTheBox = {}

function JackInTheBox.Start(t)
	t.At, t.Played, t.Saved, t.Last = 1, 0, 0, 0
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
		for _, m in ipairs(list) do
			if m.Health > 0 then
				-- away from the box, and a little apart
				local d = V3(m.Position.X - t.Foot.X, 0, m.Position.Z - t.Foot.Z)
				local out = V3(m.Position.X - at.X, 0, m.Position.Z - at.Z)
				d = (d.Magnitude > 0.1 and d.Unit or t.Front) + (out.Magnitude > 0.1 and out.Unit * 0.6 or Vector3.zero)
				d = d.Magnitude > 0.1 and d.Unit or t.Front
				t:Move(m, m.Ground + d * run, 1.2, run / A.RunSpeed)
			end
		end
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

return JackInTheBox
