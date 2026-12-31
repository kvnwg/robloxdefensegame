-- Snowball Roller (Shared.Turrets.SnowballRoller): lets a ball drop to the ground in front of the building and roll at the
-- crowd. A monster it meets is hurt a little, taken along a little, and makes it bigger; at the end of its way, at a wall,
-- on a boss or when nobody is left ahead, it bursts over everything around with what it has left.
-- Shows: Roll(ball number, from, seconds it falls, corners of its way (Util.ActPath), studs a second); Pick(ball number, the
-- monsters it picked up (at most 12), its radius now), at most every 0.2 s; Burst(ball number, where, how wide, monsters hit).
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
		R = A.Radius, Picked = 0, Hit = {}, New = {}, Tell = 0, Look = 0 })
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
			local stop = d >= ball.Length
			for _, m in ipairs(t:Near(at, ball.R)) do
				if not ball.Hit[m] then
					ball.Hit[m] = true
					ball.Picked += 1
					ball.R = math.min(ball.R + A.Wider, A.RadiusMax)
					t:Hurt(m, ball.Shot.Total * A.Pick, { Shot = ball.Shot, Kind = "Snow", From = at })
					if m.Data.IsBoss then
						stop = true
					elseif ball.Picked <= A.CarryMost and m.Health > 0 then
						t:Move(m, m.Ground + dir * A.Carry, 0, A.Carry / A.Speed)
					end
					table.insert(ball.New, m)
				end
			end
			if #ball.New > 0 and now >= ball.Tell then
				ball.Tell = now + 0.2
				t:Show("Pick", ball.No, ball.New, ball.R)
				ball.New = {}
			end
			if ball.Picked > 0 and now >= ball.Look and not stop then
				ball.Look = now + 0.2
				stop = true
				for _, m in ipairs(t:Along(at, at + dir * A.Ahead, 2 * A.Burst)) do
					if not ball.Hit[m] then
						stop = false
						break
					end
				end
			end
			if stop then
				table.remove(t.Balls, i)
				burst(t, ball, at)
			end
		end
	end
end

return SnowballRoller
