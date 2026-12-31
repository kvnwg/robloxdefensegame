-- Copycat (Shared.Turrets.Copycat): looks who stands beside it and becomes that turret (t:Copy: from then on that one's act runs here,
-- with the Copycat's DPS). Never another Copycat. With nobody there it paints: Act.Strokes strokes through the thickest crowd, each hits whoever the
-- brush passes and everybody in it once more as it dries, then a bucket over their heads.
-- Shows: Stroke(which one, from, to, seconds till the brush is down, seconds it takes); Bucket(where, seconds till it lands).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local Copycat = {}

function Copycat.Step(t, now)
	if now < (t.NextPeek or 0) then return end
	t.NextPeek = now + t.A.Peek
	local model = nil
	for _, o in ipairs(t:Others(t.A.Beside)) do -- (the nearest first)
		if not t.A.Never[o.Item.Id] then model = o break end
	end
	if model == t.Sitter then return end
	t.Sitter, t.No = model, 0
	t:Copy(model, t.A.Paint)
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
	from, to = t:Ground(from.X, from.Z), t:Ground(to.X, to.Z)
	t:Show("Stroke", n, from, to, A.Lead, A.Sweep)
	local shot = t:Shot(t:Budget(A.Every))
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

local function bucket(t, m, aim)
	local A = t.A
	local at = m and ActAim.Crowd(t, m, A.Splash * 0.6, A.Fall) or aim
	at = t:Ground(at.X, at.Z)
	t:Show("Bucket", at, A.Fall)
	local shot = t:Shot(t:Budget(A.Every))
	t:Later(A.Fall, function()
		t:Blast(at, A.Splash, shot.Left, { Shot = shot })
		t:Done(shot)
	end)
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

return Copycat
