-- Copycat (Shared.Turrets.Copycat): looks who stands beside it and becomes that turret (t:Copy: from then on that one's act runs here,
-- with the Copycat's DPS). Never another Copycat. With nobody there it paints: Act.Strokes strokes through the thickest crowd, each hits whoever the
-- brush passes and everybody in it once more as it dries, then a bucket over their heads.
-- Shows: Stroke(which one, from, to, seconds till the brush is down, seconds it takes); Bucket(where, seconds till it lands). When somebody pulled it by
-- hand both also say how many it gets and how good that is (0 to 1).
-- Piloted (Act.Pilot): its pilot points at a turret of theirs (Eye(its foot, its size): the cat flies over and holds up a frame; nil: it has looked
-- enough) and a press paints that one, wherever it stands; from then on its own way is played (Services.PilotService Become). It stays that
-- (t.Motif) until its player chooses another one or that one is gone. With nobody there to paint, the pilot pulls the strokes.
local Util = game:GetService("ReplicatedStorage").Shared.Util
local ActAim = require(Util.ActAim)
local Motif = require(Util.Motif)
local PilotMoves = require(Util.PilotMoves)
local V3 = Vector3.new
local Copycat = {}

function Copycat.Step(t, now)
	if now < (t.NextPeek or 0) then return end
	t.NextPeek = now + t.A.Peek
	local model = nil
	if t.Motif then -- (what its player chose)
		if table.find(t:Others(t.A.Pilot.Reach), t.Motif) then return end
		t.Motif = nil
	end
	if t.ByHand then return end
	for _, o in ipairs(t:Others(t.A.Beside)) do -- (the nearest first)
		if not t.A.Never[o.Item.Id] then model = o break end
	end
	if model == t.Sitter then return end
	t.Sitter, t.No = model, 0
	t:Copy(model, t.A.Paint)
end

-- the n-th stroke, from here to there, for what `shot` has
local function lay(t, n, from, to, shot, ...)
	local A = t.A
	t:Show("Stroke", n, from, to, A.Lead, A.Sweep, ...)
	local dry = shot.Total * A.Wet
	for i = 1, A.Bites do
		t:Later(A.Lead + A.Sweep * (i - 0.5) / A.Bites, function()
			local there = t:Along(from:Lerp(to, (i - 1) / A.Bites), from:Lerp(to, i / A.Bites), A.Wide)
			t:Share(there, math.max(shot.Left - dry, 0) / (A.Bites - i + 1), { Shot = shot })
		end)
	end
	t:Later(A.Lead + A.Sweep + A.Dry, function()
		t:Share(t:Along(from, to, A.Wide), shot.Left, { Shot = shot })
		t:Done(shot)
	end)
end

local function stroke(t, n, m, aim)
	local A = t.A
	local mid = m and ActAim.Crowd(t, m, A.Wide / 2, A.Lead + A.Sweep / 2) or aim
	local way = V3(mid.X - t.Foot.X, 0, mid.Z - t.Foot.Z)
	local far = way.Magnitude
	way = far > 0.5 and way.Unit or t.Front
	-- (a crowd at the foot of the wall: the stroke turns till no end of it goes into the wall)
	local a = math.rad(A.Strokes[n])
	local edge = t:Edge(way) - t.Foot
	local room = math.clamp((far - V3(edge.X, 0, edge.Z).Magnitude - A.Off) / (A.Long / 2), 0, 1)
	if math.abs(math.cos(a)) > room then a = math.acos(room) * (a < 0 and -1 or 1) end
	local dir = V3(way.X * math.cos(a) - way.Z * math.sin(a), 0, way.X * math.sin(a) + way.Z * math.cos(a))
	local from, to = mid - dir * A.Long / 2, mid + dir * A.Long / 2
	lay(t, n, t:Ground(from.X, from.Z), t:Ground(to.X, to.Z), t:Shot(t:Budget(A.Every)))
end

local function pour(t, at, shot, ...)
	local A = t.A
	t:Show("Bucket", at, A.Fall, ...)
	t:Later(A.Fall, function()
		t:Blast(at, A.Splash, shot.Left, { Shot = shot })
		t:Done(shot)
	end)
end

local function bucket(t, m, aim)
	local A = t.A
	local at = m and ActAim.Crowd(t, m, A.Splash * 0.6, A.Fall) or aim
	pour(t, t:Ground(at.X, at.Z), t:Shot(t:Budget(A.Every)))
end

function Copycat.Act(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Wide * 0.7)
	if not aim then return nil end
	t:Aim(aim)
	t.No = (t.No or 0) % (#A.Strokes + 1) + 1
	if A.Strokes[t.No] then stroke(t, t.No, m, aim) else bucket(t, m, aim) end
	return A.Every
end

---------------------------------------------------------------- piloted
local Pilot = {}
Copycat.Pilot = Pilot

-- F: List = who can be painted, Feet = where they stand, Eye = the one the pilot points at; From = where they pressed, Pull = { from, to } the stroke they let go of, Next = when it can be painted
function Pilot.Start(t)
	t.Hand = { LookAt = 0, List = {}, Feet = {}, Next = 0 }
end

local function look(t, F, now)
	F.LookAt = now + t.A.Pilot.Look
	table.clear(F.List)
	table.clear(F.Feet)
	for _, o in ipairs(t:Others(t.A.Pilot.Reach)) do
		if Motif.Can(o.Item, t.A) then
			table.insert(F.List, o)
			table.insert(F.Feet, o.Foot)
		end
	end
	local byHand = #F.List == 0 or nil
	if byHand ~= t.ByHand then
		t.ByHand = byHand
		if byHand then -- (whoever it is can't be played: it is itself again)
			t.Sitter, t.Motif = nil, nil
			if t._copy then t:Copy(nil) end
		end
	end
end

local function seen(t)
	local points = {}
	for _, m in ipairs(t:Seen()) do table.insert(points, m.Position) end
	return points
end

-- how good the n-th thing was: of those there were to hit, and whether they were many
local function well(P, n, best)
	if best < 1 then return nil end
	local k = math.clamp((n / best - P.Good[1]) / (P.Good[2] - P.Good[1]), 0, 1)
	return k * (0.55 + 0.45 * math.min(n / P.Full, 1))
end

local function byHand(t, p, F, now)
	local A, P = t.A, t.A.Pilot
	if not F.Pull or now < F.Next then return end
	local a, b = F.Pull[1], F.Pull[2]
	F.Pull, F.Next = nil, now + P.Every
	t.No = (t.No or 0) % (#A.Strokes + 1) + 1
	local shot, points = t:Shot(p:Due(t)), seen(t)
	local k, n = nil, 0
	if A.Strokes[t.No] then
		local ax, az, bx, bz = Motif.Stroke(P, a.X, a.Z, b.X, b.Z, t.Foot.X, t.Foot.Z)
		local spot = PilotMoves.Spots(points, A.Wide / 2, 1)[1]
		if spot then
			local _, _, _, _, best = Motif.Best(P, points, spot.X, spot.Z, A.Wide)
			n = Motif.On(points, ax, az, bx, bz, A.Wide)
			k = well(P, n, best)
		end
		lay(t, t.No, t:Ground(ax, az), t:Ground(bx, bz), shot, n, k)
	else
		local spot = PilotMoves.Spots(points, A.Splash, 1)[1]
		for _, q in ipairs(points) do if (q.X - b.X) ^ 2 + (q.Z - b.Z) ^ 2 <= A.Splash ^ 2 then n += 1 end end
		k = spot and well(P, n, spot.N)
		pour(t, t:Ground(b.X, b.Z), shot, n, k)
	end
	if k then p:Score(k, P.Weight) end
end

function Pilot.Step(t, p, now)
	local F = t.Hand
	if now >= F.LookAt then look(t, F, now) end
	p.Lets = not t.ByHand or nil -- (while you look round your castle it goes on by itself)
	if t.ByHand then
		if F.Eye then
			F.Eye = nil
			t:Show("Eye")
		end
		return byHand(t, p, F, now)
	end
	p:Score(p.Skill, 0) -- (looking is no waste of time)
	local spot = p:Spot(t)
	local i = Motif.Near(F.Feet, spot.X, spot.Z)
	local o = i and F.List[i]
	if o and o ~= F.Eye and now >= (F.EyeAt or 0) then
		F.Eye, F.EyeAt = o, now + 0.15
		t:Show("Eye", o.Foot, o.Obj.Size)
	end
end

function Pilot.Press(t, p, now)
	local F = t.Hand
	if t.ByHand then
		F.From = p:Spot(t)
		return
	end
	look(t, F, now)
	local spot = p:Spot(t)
	local o = F.List[Motif.Near(F.Feet, spot.X, spot.Z) or 0]
	if not o then return end
	if not (t._copy and t.Sitter == o) then
		t.Sitter, t.No = o, 0
		t:Copy(o, t.A.Paint)
	end
	t.Motif = o
	if t._copy then p:Become(t, t._copy) end
end

function Pilot.Release(t, p)
	local F = t.Hand
	if t.ByHand and F.From then F.Pull, F.From = { F.From, p:Spot(t) }, nil end
end

function Pilot.Rest(t)
	if t.Hand and t.Hand.Eye then t:Show("Eye") end
	t.ByHand, t.Hand = nil, nil
end

return Copycat
