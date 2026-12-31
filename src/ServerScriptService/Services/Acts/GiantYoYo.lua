-- Giant Yo-Yo (Shared.Turrets.GiantYoYo): down the wall, out over the ground to the end of its string (or to the next wall), a
-- moment on the spot, and back the same way. Everybody it meets is hit once on the way out and once on the way back.
-- Shows: Cast(corners of its way over the ground, seconds down the wall, out, on the spot, back to the wall, up the wall);
--   Whack(monsters it just hit, at most 12), at most every 0.12 s.
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local GiantYoYo = {}

function GiantYoYo.Act(t, now)
	local A = t.A
	if t.Yo then return nil end
	local high = math.clamp(t.Height / A.HighAt, 0, 1)
	local length = A.String[1] + (A.String[2] - A.String[1]) * high
	local m, aim = t:Pick("Pack", 6)
	if not aim then return nil end
	if m then -- (where the crowd will be when it gets there)
		local far = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z).Magnitude
		aim = ActAim.Crowd(t, m, A.Throw, 0.22 + t.Height / A.Wall + A.Out * math.min(far / length, 1))
	end
	local muzzle = t:Aim(aim)
	local dir = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
	local edge = t:Edge(dir)
	local from = edge + (dir.Magnitude > 0.1 and dir.Unit or t.Front) * (A.Radius * 0.7) -- (it runs down clear of the wall)
	from = t:Ground(from.X, from.Z)
	local way = t:Path(from, V3(aim.X - from.X, 0, aim.Z - from.Z), length, A.Radius, 0)
	local far, wall = ActPath.Length(way), math.max(muzzle.Y - from.Y, 0)
	local yo = { Way = way, Far = far, New = {}, Tell = 0, Hit = { {}, {}, {} } }
	-- (a wall that cuts its way short makes it no slower)
	local cut = math.max(far / length, 0.25)
	yo.Down, yo.Up = 0.22 + wall / A.Wall, 0.12 + wall / A.Wall
	yo.Out, yo.Back = A.Out * cut, A.Back * cut
	yo.Shot = t:Shot(t:Budget(math.max(A.Every, yo.Down + yo.Out + A.Sleep + yo.Back + yo.Up)))
	yo.T1 = now + yo.Down      -- it is on the ground
	yo.T2 = yo.T1 + yo.Out     -- at the end of its string
	yo.T3 = yo.T2 + A.Sleep    -- off it goes
	yo.T4 = yo.T3 + yo.Back    -- back at the wall
	yo.T5 = yo.T4 + yo.Up      -- in the hand
	t.Yo = yo
	t:Show("Cast", way, yo.Down, yo.Out, A.Sleep, yo.Back, yo.Up)
	return A.Every
end

function GiantYoYo.Step(t, now)
	local A, yo = t.A, t.Yo
	if not yo or now < yo.T1 then return end
	if now < yo.T4 then
		local leg = now < yo.T2 and 1 or now < yo.T3 and 2 or 3
		local d = leg == 1 and (now - yo.T1) / yo.Out * yo.Far or leg == 2 and yo.Far or (yo.T4 - now) / yo.Back * yo.Far
		local share = leg == 1 and A.Part or leg == 2 and A.Spin or 1 - A.Part - A.Spin
		local at = ActPath.At(yo.Way, d) + V3(0, A.Radius, 0)
		for _, m in ipairs(t:Near(at, leg == 2 and A.Throw or A.Radius)) do
			if not yo.Hit[leg][m] then
				yo.Hit[leg][m] = true
				t:Hurt(m, yo.Shot.Total * share / (m.Data.IsBoss and 1 or A.Full), { Shot = yo.Shot, From = at })
				table.insert(yo.New, m)
			end
		end
	end
	if #yo.New > 0 and now >= yo.Tell then
		yo.Tell = now + 0.12
		t:Show("Whack", yo.New)
		yo.New = {}
	end
	if now >= yo.T5 then
		t:Done(yo.Shot)
		t.Yo = nil
	end
end

return GiantYoYo
