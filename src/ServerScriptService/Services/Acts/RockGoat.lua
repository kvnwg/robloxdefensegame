-- Rock Goat (Shared.Turrets.RockGoat): lowers its head, butts a boulder in an arc into the crowd; it lands with a thump, then
-- rolls on, off walls, and every monster it rolls into takes half of what the boulder has left. It breaks on a boss.
-- Shows: Butt(where it aims, seconds) as it winds up; Rock(from, seconds in the air, how high the arc goes, corners of the way
-- it rolls (Util.ActPath), seconds it rolls); Thump(where, monsters hit) when it lands.
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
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
	t:Hurt(m, rock.Shot.Left * (m.Data.IsBoss and 1 or t.A.Keep), { Shot = rock.Shot, From = rock.At })
end

function RockGoat.Act(t)
	local target, aim = t:Pick("First")
	if not aim then return nil end
	t:Aim(aim)
	t:Show("Butt", aim, t.A.Windup)
	t:Later(t.A.Windup, function() throw(t, target, aim) end)
	return t.A.Every
end

function RockGoat.Step(t, now)
	local A = t.A
	for i = #t.Rocks, 1, -1 do
		local rock = t.Rocks[i]
		if now >= rock.Lands then
			local k = rock.Roll > 0 and math.clamp((now - rock.Lands) / rock.Roll, 0, 1) or 1
			rock.At = (ActPath.At(rock.Way, rock.Length * k * (2 - k))) + V3(0, A.Radius, 0)
			local r = rock.Landed and A.Radius or A.Blast
			local n = 0
			for _, m in ipairs(t:Near(rock.At, r)) do
				if not rock.Hit[m] then
					knock(t, rock, m)
					n += 1
				end
			end
			if not rock.Landed then
				rock.Landed = true
				t:Show("Thump", rock.At, n)
			end
			if now >= rock.Ends then
				t:Done(rock.Shot)
				table.remove(t.Rocks, i)
			end
		end
	end
end

return RockGoat
