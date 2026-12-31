-- Log Roller (Shared.Turrets.LogRoller): a log goes over the edge, drops to the ground and rolls out, slowing down as it goes. It
-- rolls over everybody in its way, each once, and breaks into firewood at a wall, on a boss, or when its way ends. At those who hover over its
-- own building it rolls across the roof.
-- Piloted (Act.Pilot): logs swing on a crane (Util.PilotMath Swing, its clock t.Hung), a press drops one on the pile. A straight pile of four rolls
-- where the pilot points, two abreast; one that slips takes them all along, and they go where they like.
-- Shows: Crane(on); Drop(which of the pile, how far off -1 to 1, does it slip); Timber({ { log number, seconds until it is down, corners, seconds it
--   rolls, share of its speed it loses } ... }, how high 0 to 1, astray); Kick(log number, seconds until it is down, corners of its way (Util.ActPath), seconds it rolls, the share of its speed
--   it loses on the way, how high it fell 0 to 1); Bonk(log number, the monsters it rolled over (at most 12)), at most every
--   0.12 s; Break(log number).
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local ActAim = require(RS.Shared.Util.ActAim)
local PilotMath = require(RS.Shared.Util.PilotMath)
local V3 = Vector3.new
local LogRoller = {}

function LogRoller.Start(t)
	t.Logs, t.Made = {}, 0
end

-- how far and fast from up here, and how high that is (0 to 1)
local function strength(t): (number, number, number)
	local A = t.A
	local high = math.clamp(t.Height / A.HighAt, 0, 1)
	return A.Length[1] + (A.Length[2] - A.Length[1]) * high, A.Speed[1] + (A.Speed[2] - A.Speed[1]) * high, high
end

-- a log comes down at a point in `falls` seconds and rolls along dir (or along `way`, over the roof). Returns it, and what clients need of it.
local function send(t, now, shot, from: Vector3, dir: Vector3, falls: number, way)
	local length, speed = strength(t)
	way = way or t:Path(from, dir, length, t.A.Radius, 0)
	t.Made += 1
	-- it would stand still a little past its length; a wall cuts it short, still fast
	local far, still = ActPath.Length(way), length / 0.96
	local slow = 1 - math.sqrt(1 - far / still)
	local time = 2 * still / speed * slow
	local log = { No = t.Made, Shot = shot, Way = way, Far = far, From = now + falls, Time = time, Slow = slow, Hit = {}, New = {}, Tell = 0 }
	table.insert(t.Logs, log)
	return log, { t.Made, falls, way, time, slow }
end

function LogRoller.Act(t, now)
	local A = t.A
	if #t.Logs >= A.Logs then return nil end
	local aim, m = ActAim.Thick(t, 7)
	if not aim then return nil end
	local muzzle = t:Aim(aim)
	local length, speed, high = strength(t)
	local function kick(...)
		local _, l = send(t, now, t:Shot(t:Budget(A.Every)), ...)
		t:Show("Kick", l[1], l[2], l[3], l[4], l[5], high)
		return A.Every
	end
	local roof = ActAim.Deck(t, m and ActAim.Lead(m, 0.3 + (aim - t.Foot).Magnitude / speed) or aim, length, A.Radius)
	if roof then return kick(roof[1], t.Front, 0.3, roof) end
	local out = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
	local edge = t:Edge(out)
	local from = edge + (out.Magnitude > 0.1 and out.Unit or t.Front) * (A.Radius * 0.7) -- (it falls clear of the wall)
	from = t:Ground(from.X, from.Z)
	local falls = 0.3 + math.sqrt(math.max(muzzle.Y - from.Y, 0) / 60)
	-- at where they will be when it gets there
	if m then aim = ActAim.Lead(m, falls + (aim - from).Magnitude / speed) end
	return kick(from, V3(aim.X - from.X, 0, aim.Z - from.Z), falls)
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
				log.Tell = now + (log.Pile and 0.42 or 0.12) -- (four at once: fewer messages each)
				t:Show("Bonk", log.No, log.New)
				log.New = {}
			end
			if stop then
				table.remove(t.Logs, i)
				t:Blast(at, A.Splinter, log.Shot.Left, { Shot = log.Shot })
				t:Done(log.Shot)
				t:Show("Break", log.No)
				if log.Pile then LogRoller.Down(t, log) end
			end
		end
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
LogRoller.Pilot = Pilot

-- one of a pile has broken: with the last of them it counts how many it was in all
function LogRoller.Down(t, log)
	local pile, P = log.Pile, t.A.Pilot
	for m in pairs(log.Hit) do pile.Hit[m] = true end
	pile.Left -= 1
	if pile.Left > 0 or not pile.By.Playing then return end
	local n = 0
	for _ in pairs(pile.Hit) do n += 1 end
	pile.By:Score(n / math.clamp(pile.There, 1, P.Full * pile.Logs / P.Logs), P.Score.Timber * pile.Logs / P.Logs)
end

local function timber(t, p, now)
	local A, P = t.A, t.A.Pilot
	local logs, wild = t.Pile, t.Slipped
	t.Pile, t.Lean, t.Goes, t.Slipped = {}, 0, nil, false
	t.Hung = now + P.Next
	if #logs == 0 then return end
	local muzzle = t:Aim(t.Foot + PilotMath.Dir(p.X) * 30)
	local pile = { By = p, Left = #logs, Logs = #logs, Hit = {}, There = #t:Seen() }
	local list, _, _, high = {}, strength(t)
	for i, shot in ipairs(logs) do
		local dir = PilotMath.Dir(p.X + (wild and math.rad(P.Wild) * (math.random() * 2 - 1) or 0))
		local side = V3(-dir.Z, 0, dir.X) * ((A.Half + 0.2) * (#logs == 1 and 0 or i % 2 == 0 and 1 or -1))
		local from = t:Edge(dir) + dir * (A.Radius * 0.7) + side
		from = t:Ground(from.X, from.Z)
		local falls = 0.3 + math.sqrt(math.max(muzzle.Y - from.Y, 0) / 60) + (i - 1) // 2 * P.Row
		local log, m = send(t, now, shot, from, dir, falls)
		log.Pile = pile
		table.insert(list, m)
	end
	t:Show("Timber", list, high, wild)
end

function Pilot.Start(t)
	t.Pile, t.Lean, t.Goes, t.Slipped, t.Hung = {}, 0, nil, false, os.clock()
	t:Show("Crane", true)
end

function Pilot.Press(t, p, now, since)
	local P = t.A.Pilot
	local n = #t.Pile + 1
	if t.Goes or now < t.Hung - P.Slack * 0.5 then return end -- (nothing hangs there yet)
	local mine = now - t.Hung
	if not since and mine < P.Next then return end -- (this press only woke the crane)
	if not since or math.abs(since - mine) > P.Slack then since = math.max(mine, 0) end
	local off = PilotMath.Swing(since, P.Swing[1] + (P.Swing[2] - P.Swing[1]) * (n - 1) / (P.Logs - 1)) * (n % 2 == 0 and -1 or 1)
	table.insert(t.Pile, t:Shot(t:Budget(p:Due(t))))
	t.Lean += off
	t.Slipped = math.abs(off) > P.Slips or math.abs(t.Lean) > P.Lean
	t:Show("Drop", n, off, t.Slipped)
	p:Score(1 - (math.abs(off) - P.Straight) / (P.Slips - P.Straight), P.Score.Drop)
	t.Hung = now + P.Next
	if t.Slipped or n >= P.Logs then t.Goes = now + P.Timber end
end

function Pilot.Step(t, p, now)
	t:Aim(t.Foot + PilotMath.Dir(p.X) * 30)
	if t.Goes and now >= t.Goes then timber(t, p, now) end
end

function Pilot.Rest(t, p)
	timber(t, p, os.clock()) -- (what lies there goes too)
	t:Show("Crane", false)
end

return LogRoller
