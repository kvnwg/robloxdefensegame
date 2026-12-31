-- Snowball Roller (Shared.Turrets.SnowballRoller): lets a ball drop to the ground in front of the building and roll at the
-- crowd. A monster it meets is hurt a little, taken along a little, and makes it bigger; at the end of its way, or at a
-- wall, it bursts over everything around with what it has left.
-- Shows: Roll(ball number, from, seconds it falls, corners of its way (Util.ActPath), studs a second); Pick(ball number, the
-- monster, its radius now); Burst(ball number, where, how wide, monsters hit).
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local V3 = Vector3.new
local SnowballRoller = {}

function SnowballRoller.Start(t)
	t.Balls, t.Made = {}, 0
end

function SnowballRoller.Act(t, now)
	local A = t.A
	if #t.Balls >= A.Balls then return nil end
	local _, aim = t:Pick("Pack", 8)
	if not aim then return nil end
	local muzzle = t:Aim(aim)
	local dir = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
	local from = t:Edge(dir)
	local way = t:Path(from, V3(aim.X - from.X, 0, aim.Z - from.Z), A.Length, A.Radius, 0)
	local falls = 0.25 + math.sqrt(math.max(muzzle.Y - from.Y, 0) / 60)
	t.Made += 1
	table.insert(t.Balls, { No = t.Made, Shot = t:Shot(t:Budget(A.Every)), Way = way, Length = ActPath.Length(way), From = now + falls,
		R = A.Radius, Picked = 0, Hit = {} })
	t:Show("Roll", t.Made, muzzle, falls, way, A.Speed)
	return A.Every
end

local function burst(t, ball, at)
	local A = t.A
	local wide = A.Burst + A.BurstGrow * ball.Picked
	local n = t:Blast(at, wide, ball.Shot.Left, { Shot = ball.Shot, Kind = "Snow" })
	t:Done(ball.Shot)
	t:Show("Burst", ball.No, at, wide, n)
end

function SnowballRoller.Step(t, now)
	local A = t.A
	for i = #t.Balls, 1, -1 do
		local ball = t.Balls[i]
		if now >= ball.From then
			local d = (now - ball.From) * A.Speed
			local at, dir = ActPath.At(ball.Way, d)
			at += V3(0, ball.R, 0)
			for _, m in ipairs(t:Near(at, ball.R)) do
				if not ball.Hit[m] then
					ball.Hit[m] = true
					ball.Picked += 1
					ball.R = math.min(ball.R + A.Grow, A.RadiusMax)
					t:Hurt(m, ball.Shot.Total * A.Pick, { Shot = ball.Shot, Kind = "Snow", From = at })
					if ball.Picked <= A.CarryMost and m.Health > 0 then t:Move(m, m.Ground + dir * A.Carry, 0, A.Carry / A.Speed) end
					t:Show("Pick", ball.No, m, ball.R)
				end
			end
			if d >= ball.Length then
				table.remove(t.Balls, i)
				burst(t, ball, at)
			end
		end
	end
end

return SnowballRoller
