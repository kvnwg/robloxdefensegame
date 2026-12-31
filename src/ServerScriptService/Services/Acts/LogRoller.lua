-- Log Roller (Shared.Turrets.LogRoller): a log goes over the edge, drops to the ground and rolls out, slowing down as it goes. It
-- rolls over everybody in its way, each once, and breaks into firewood at a wall, on a boss, or when its way ends.
-- Shows: Kick(log number, seconds until it is down, corners of its way (Util.ActPath), seconds it rolls, the share of its speed
--   it loses on the way, how high it fell 0 to 1); Bonk(log number, the monsters it rolled over (at most 12)), at most every
--   0.12 s; Break(log number).
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local LogRoller = {}

function LogRoller.Start(t)
	t.Logs, t.Made = {}, 0
end

function LogRoller.Act(t, now)
	local A = t.A
	if #t.Logs >= A.Logs then return nil end
	local m, aim = t:Pick("Pack", 7)
	if not aim then return nil end
	local muzzle = t:Aim(aim)
	local high = math.clamp(t.Height / A.HighAt, 0, 1)
	local length, speed = A.Length[1] + (A.Length[2] - A.Length[1]) * high, A.Speed[1] + (A.Speed[2] - A.Speed[1]) * high
	local out = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
	local edge = t:Edge(out)
	local from = edge + (out.Magnitude > 0.1 and out.Unit or t.Front) * (A.Radius * 0.7) -- (it falls clear of the wall)
	from = t:Ground(from.X, from.Z)
	local falls = 0.3 + math.sqrt(math.max(muzzle.Y - from.Y, 0) / 60)
	-- at where they will be when it gets there
	if m then aim = ActAim.Lead(m, falls + (aim - from).Magnitude / speed) end
	local way = t:Path(from, V3(aim.X - from.X, 0, aim.Z - from.Z), length, A.Radius, 0)
	t.Made += 1
	-- it would stand still a little past its length; a wall cuts it short, still fast
	local far, still = ActPath.Length(way), length / 0.96
	local slow = 1 - math.sqrt(1 - far / still)
	local time = 2 * still / speed * slow
	table.insert(t.Logs, { No = t.Made, Shot = t:Shot(t:Budget(A.Every)), Way = way, Far = far, From = now + falls, Time = time, Slow = slow,
		Hit = {}, New = {}, Tell = 0 })
	t:Show("Kick", t.Made, falls, way, time, slow, high)
	return A.Every
end

function LogRoller.Step(t, now)
	local A = t.A
	for i = #t.Logs, 1, -1 do
		local log = t.Logs[i]
		if now >= log.From then
			local k = math.min((now - log.From) / log.Time, 1)
			local at, dir = ActPath.At(log.Way, log.Far * k * (2 - log.Slow * k) / (2 - log.Slow))
			local side = V3(-dir.Z, 0, dir.X) * A.Half
			at += V3(0, A.Radius, 0)
			local stop = k >= 1 or log.Shot.Left <= 1e-3
			for _, m in ipairs(t:Along(at - side, at + side, A.Radius * 2)) do
				if not log.Hit[m] then
					log.Hit[m] = true
					local boss = m.Data.IsBoss
					t:Hurt(m, boss and log.Shot.Total or log.Shot.Total / A.Full, { Shot = log.Shot, From = at })
					table.insert(log.New, m)
					stop = stop or boss
				end
			end
			if #log.New > 0 and (now >= log.Tell or stop) then
				log.Tell = now + 0.12
				t:Show("Bonk", log.No, log.New)
				log.New = {}
			end
			if stop then
				table.remove(t.Logs, i)
				t:Blast(at, A.Splinter, log.Shot.Left, { Shot = log.Shot })
				t:Done(log.Shot)
				t:Show("Break", log.No)
			end
		end
	end
end

return LogRoller
