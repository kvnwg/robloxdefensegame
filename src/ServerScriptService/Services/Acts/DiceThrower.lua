-- Dice Thrower (Shared.Turrets.DiceThrower): the cup rattles, the die flies into the thickest crowd, squashes who is under it and
-- tumbles on a little. Then as many explosions as the number on top go off among the monsters round it, one after another.
-- Shows: Rattle(where it aims, seconds); Die(its number, from, seconds in the air, corners of the way it tumbles (Util.ActPath),
--   seconds that takes, the number on top); Land(its number, monsters hit); Boom(its number, where, which one, monsters hit).
-- State: Die = the Id of the die the owner has equipped (Data.Dice): it is painted like that.
local V3 = Vector3.new
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local DiceThrower = {}

-- the die its owner has equipped now (nil when his profile isn't there: the client paints it like the start die)
local function painted(t)
	local ok, id = pcall(function()
		return require(script.Parent.Parent.DataService):GetData(t.Owner).EquippedDie
	end)
	t:Set("Die", ok and type(id) == "string" and id or nil)
end

function DiceThrower.Start(t)
	t.Dice = 0
	painted(t)
end
DiceThrower.WaveStart = painted

-- the explosions: each at a monster near the die that had none yet, or somewhere round it
local function boom(t, no, at, i, shot, had)
	local A = t.A
	local spot
	for _, m in ipairs(t:Near(at, A.Reach)) do
		if not had[m] and (not spot or t.Rng:NextNumber() < 0.4) then
			spot = m.Position
			had[m] = true
		end
	end
	if not spot then
		local a = i * 2.4
		spot = t:Ground(at.X + math.cos(a) * A.Boom, at.Z + math.sin(a) * A.Boom)
	end
	spot = t:Ground(spot.X, spot.Z)
	local n = t:Blast(spot + V3(0, 1, 0), A.Boom, t.A.Each * shot.Unit, { Shot = shot, From = spot })
	t:Show("Boom", no, spot, i, n)
end

local function throw(t, aim, m, top)
	local A = t.A
	if m and m.Health > 0 then aim = m.Position end
	local muzzle = t:Aim(aim)
	local air = math.max(V3(aim.X - muzzle.X, 0, aim.Z - muzzle.Z).Magnitude / A.FlySpeed, A.FlyMin)
	if m and m.Health > 0 then aim = ActAim.Crowd(t, m, A.Pack, air) end
	local flat = V3(aim.X - muzzle.X, 0, aim.Z - muzzle.Z)
	local way = t:Path(t:Ground(aim.X, aim.Z), flat.Magnitude > 0.5 and flat or t.Front, A.Skip, A.Size * 0.8, 1)
	t.Dice += 1
	local no = t.Dice
	local spend = t:Budget(A.Every)
	local shot = t:Shot(spend * (A.Land + A.Each * top))
	shot.Unit = spend -- (Land and Each are parts of it)
	t:Show("Die", no, muzzle, air, way, A.Tumble, top)
	t:Later(air, function()
		t:Show("Land", no, (t:Blast(way[1] + V3(0, 1, 0), A.Squash, A.Land * spend, { Shot = shot, From = muzzle })))
	end)
	local rest = ActPath.At(way, ActPath.Length(way))
	local had = {}
	for i = 1, top do
		t:Later(air + A.Tumble + 0.12 + (i - 1) * A.Apart, function()
			boom(t, no, rest, i, shot, had)
			if i == top then t:Done(shot) end
		end)
	end
end

function DiceThrower.Act(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Pack)
	if not aim then return nil end
	t:Aim(aim)
	local top = t.Rng:NextInteger(1, 6)
	t:Show("Rattle", aim, A.Shake)
	t:Later(A.Shake, function() throw(t, aim, m, top) end)
	return top == 6 and A.Every * A.Again or A.Every
end

return DiceThrower
