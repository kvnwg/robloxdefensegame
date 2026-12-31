-- Rock Goat (Shared.Turrets.RockGoat): lowers its head, butts a boulder in an arc into the crowd; it lands with a thump, then
-- rolls on, off walls, and every monster it rolls into takes half of what the boulder has left. It breaks on a boss.
-- Shows: Butt(where it aims, seconds) as it winds up; Rock(from, seconds in the air, how high the arc goes, corners of the way
-- it rolls (Util.ActPath), seconds it rolls); Thump(where, monsters hit) when it lands.
-- Piloted (Act.Pilot): the pilot turns him, holds to back up and lets go to butt. The run-up decides how far out the boulder lands and how
-- big it is, so it is about letting go when the ring lies in front of the crowd: it rolls on away from the wall, through them.
-- Shows: Back(in so many seconds) he backs up (nil: not after all); Run(how much of a run-up 0-1, then as Rock, the boulder's radius); Thump(where, hit, how far round);
-- Rolled(monsters hit in all) when it is over: with nobody he sits down, dizzy.
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local PilotMath = require(RS.Shared.Util.PilotMath)
local V3 = Vector3.new
local RockGoat = {}

function RockGoat.Start(t)
	t.Rocks = {}
end

local function throw(t, target, aim)
	local A = t.A
	if target and target.Health > 0 then aim = target.Position end
	local muzzle = t:Aim(aim)
	-- ahead of a walking monster: where it will be when the boulder comes down
	local flat = V3(aim.X - muzzle.X, 0, aim.Z - muzzle.Z)
	local air = math.max(flat.Magnitude / A.FlySpeed, A.FlyMin)
	if target and target.Facing and not target.Target then aim += target.Facing * math.min(target.Speed * air, 8) end
	local dir = V3(aim.X - muzzle.X, 0, aim.Z - muzzle.Z)
	dir = dir.Magnitude > 0.5 and dir.Unit or t.Front
	local high = math.clamp(t.Height / 24, 0, 1)
	local way = t:Path(t:Ground(aim.X, aim.Z), dir, A.Roll + A.RollHigh * high, A.Radius, A.Bounces)
	local length = ActPath.Length(way)
	local roll = 2 * length / A.RollSpeed -- (it slows down evenly to a stop)
	local now = os.clock()
	table.insert(t.Rocks, { Shot = t:Shot(t:Budget(A.Every)), Way = way, Length = length, Lands = now + air, Ends = now + air + roll, Roll = roll, Hit = {} })
	t:Show("Rock", muzzle, air, 3 + flat.Magnitude * 0.12, way, roll)
end

-- it gives every monster it meets half of what it has left; on a boss it breaks, and gives it all
local function knock(t, rock, m)
	rock.Hit[m] = true
	t:Hurt(m, rock.Shot.Left * (m.Data.IsBoss and 1 or rock.Keep or t.A.Keep), { Shot = rock.Shot, From = rock.At })
end

function RockGoat.Act(t)
	local target, aim = t:Pick("First")
	if not aim then return nil end
	t:Aim(aim)
	t:Show("Butt", aim, t.A.Windup)
	t:Later(t.A.Windup, function() throw(t, target, aim) end)
	return t.A.Every
end

-- a pilot's boulder has come to rest
local function rolled(t, rock)
	local n, p = rock.Shot.N, rock.By
	t:Show("Rolled", n)
	if not p.Playing then return end
	local P = t.A.Pilot
	p:Score(n / math.clamp(rock.There, 1, P.Full), n > 0 and P.Score.Hit or P.Score.Miss)
end

function RockGoat.Step(t, now)
	local A = t.A
	for i = #t.Rocks, 1, -1 do
		local rock = t.Rocks[i]
		if now >= rock.Lands then
			local k = rock.Roll > 0 and math.clamp((now - rock.Lands) / rock.Roll, 0, 1) or 1
			local wide = rock.R or A.Radius
			rock.At = (ActPath.At(rock.Way, rock.Length * k * (2 - k))) + V3(0, wide, 0)
			local r = rock.Landed and wide or rock.Blast or A.Blast
			local n = 0
			for _, m in ipairs(t:Near(rock.At, r)) do
				if not rock.Hit[m] then
					knock(t, rock, m)
					n += 1
				end
			end
			if not rock.Landed then
				rock.Landed = true
				t:Show("Thump", rock.At, n, rock.Blast)
			end
			if now >= rock.Ends then
				t:Done(rock.Shot)
				table.remove(t.Rocks, i)
				if rock.By then rolled(t, rock) end
			end
		end
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
RockGoat.Pilot = Pilot

local function run(t, p, held)
	local A, P = t.A, t.A.Pilot
	local u = math.clamp(held / P.RunUp, 0, 1)
	local dir = PilotMath.Dir(p.X)
	local muzzle = t:Aim(t.Foot + dir * 30)
	local far = P.Near + (t.Range - P.Near) * u
	local at = t:Ground(t.Foot.X + dir.X * far, t.Foot.Z + dir.Z * far)
	local flat = V3(at.X - muzzle.X, 0, at.Z - muzzle.Z).Magnitude
	local air = math.max(flat / A.FlySpeed, A.FlyMin)
	local r = P.Radius + (P.RadiusMost - P.Radius) * u
	local way = t:Path(at, dir, P.Roll + (P.RollMost - P.Roll) * u, r, A.Bounces)
	local length = ActPath.Length(way)
	local roll = 2 * length / A.RollSpeed
	local lands = os.clock() + P.Charge + air
	table.insert(t.Rocks, { Shot = t:Shot(t:Budget(p:Due(t))), Way = way, Length = length, Lands = lands, Ends = lands + roll, Roll = roll, Hit = {},
		By = p, R = r, Blast = P.Blast + (P.BlastMost - P.Blast) * u, Keep = P.Keep, There = #t:Seen() })
	t.Ready = os.clock() + P.Next
	t:Show("Run", u, muzzle, air, 3 + flat * 0.12, way, roll, r)
end

function Pilot.Start(t)
	t.Ready = 0
end

-- (pressed too soon after the last one: he begins to back up when the next boulder is there)
function Pilot.Press(t, _, now)
	t.Backs = math.max(now, t.Ready)
	t:Show("Back", t.Backs - now)
end

function Pilot.Release(t, p, _, held)
	held -= t.Backs - p.HeldAt
	if held >= 0 then run(t, p, held) else t:Show("Back") end
end

function Pilot.Step(t, p, now)
	local P = t.A.Pilot
	t:Aim(t.Foot + PilotMath.Dir(p.X) * 30)
	if p.Held and now - t.Backs >= P.RunUp + P.Wait then -- his legs give in: off he goes
		p.Held = false
		run(t, p, P.RunUp)
	end
end

return RockGoat
