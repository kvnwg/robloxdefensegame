-- Haunted Organ (Shared.Turrets.HauntedOrgan): it plays its tunes note by note; a beat is the shorter the nearer the nearest monster is.
-- A note flies at somebody and glides on through everyone behind him, for as much of the purse as it is long. After the last
-- note the chorus: seven of them down a winding stave, through everyone on it, each once.
-- Shows: Note(which pipe, beats, seconds a beat lasts now, where it comes down, where its glide ends, seconds until it is down);
--   Chorus(the corners of the stave on the ground, seconds until they start, seconds they take); Hit(monsters it rode through (at most 12)).
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local ActAim = require(RS.Shared.Util.ActAim)
local V3, rad = Vector3.new, math.rad
local UP = Vector3.yAxis
local CORNERS = 9
local HauntedOrgan = {}

function HauntedOrgan.Start(t)
	t.Tune, t.NoteAt, t.Chorus, t.Since = 1, 0, nil, os.clock()
end

local function flat(v) return V3(v.X, 0, v.Z) end

-- seconds a beat lasts, from the nearest one
local function beat(t)
	local A = t.A
	local near = A.Close[2]
	for _, m in ipairs(t:Seen()) do near = math.min(near, flat(m.Position - t.Pos).Magnitude) end
	local k = math.clamp((near - A.Close[1]) / (A.Close[2] - A.Close[1]), 0, 1)
	return A.Beat[1] + (A.Beat[2] - A.Beat[1]) * k
end

local function chorus(t, now, aim)
	local A = t.A
	local dir = flat(aim - t.Foot)
	dir = dir.Magnitude > 0.5 and dir.Unit or t.Front
	local line = t:Path(t:Edge(dir), dir, A.ChorusLong, 3, 0)
	local from, long = line[1], ActPath.Length(line)
	local side = V3(-dir.Z, 0, dir.X) * (t.Tune % 2 == 0 and 1 or -1)
	local way = {}
	for i = 0, CORNERS do
		local d = long * i / CORNERS
		local p = from + dir * d + side * (A.Sway * math.sin(d / A.Wave * 2 * math.pi) * math.min(d / 20, 1))
		way[i + 1] = t:Ground(p.X, p.Z)
	end
	local far = ActPath.Length(way)
	local shot = t:Shot(t:Budget(math.min(now - t.Since, A.Bank * 0.8)) * A.ChorusShare)
	t.Since = now
	t.Chorus = { Way = way, Far = far, At = 0, From = now + A.ChorusWait, Shot = shot, Hit = {}, New = {} }
	t:Show("Chorus", way, A.ChorusWait, far / A.ChorusSpeed)
end

function HauntedOrgan.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", 9)
	if not aim then return nil end
	local tune = A.Tunes[t.Tune]
	t.NoteAt += 1
	local note = tune[t.NoteAt]
	if not note then
		chorus(t, now, aim)
		t.Tune, t.NoteAt = t.Tune % #A.Tunes + 1, 0
		return A.Rest
	end
	-- the long notes go for the thick of it, the others for anybody
	local b = beat(t)
	if not t:Manned() then
		if note[2] <= 0.5 then
			local seen = t:Seen()
			m = seen[t.Rng:NextInteger(1, #seen)] or m
		end
		aim = m.Position
	end
	t:Aim(aim)
	local fly = math.clamp((aim - t.Pos).Magnitude / A.Speed, A.FlyMin, A.FlyMost)
	if m then aim = ActAim.Lead(m, fly) end
	local dir = flat(aim - t.Foot)
	dir = CFrame.Angles(0, rad(t.Rng:NextNumber(-24, 24)), 0) * (dir.Magnitude > 0.5 and dir.Unit or t.Front)
	local a, z = aim - dir * (A.Glide / 3), aim + dir * (A.Glide * 2 / 3)
	a, z = t:Ground(a.X, a.Z) + UP * 2, t:Ground(z.X, z.Z) + UP * 2
	local gap = note[2] * b
	t:Show("Note", note[1], note[2], b, a, z, fly)
	local shot = t:Shot(t:Budget(gap) * A.NoteShare)
	t:Later(fly + 0.1, function()
		t:Line(a, z, A.Wide, shot.Total, { Shot = shot, From = a })
		t:Done(shot)
	end)
	return gap
end

function HauntedOrgan.Step(t, now)
	local r = t.Chorus
	if not r or now < r.From then return end
	local A = t.A
	local s = math.min((now - r.From) * A.ChorusSpeed, r.Far)
	local p, q = ActPath.At(r.Way, r.At), ActPath.At(r.Way, s)
	r.At = s
	for _, m in ipairs(t:Along(p + UP * 2, q + UP * 2, A.ChorusWide)) do
		if not r.Hit[m] then
			r.Hit[m] = true
			t:Hurt(m, r.Shot.Total / (m.Data.IsBoss and 3 or A.Full * 0.6), { Shot = r.Shot, From = p })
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
		t.Chorus = nil
	end
end

return HauntedOrgan
