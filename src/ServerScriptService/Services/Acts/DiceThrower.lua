-- Dice Thrower (Shared.Turrets.DiceThrower): the cup rattles, the die flies into the thickest crowd, squashes who is under it and
-- tumbles on a little. Then as many explosions as the number on top go off among the monsters round it, one after another.
-- Shows: Rattle(where it aims, seconds); Die(its number, from, seconds in the air, corners of the way it tumbles (Util.ActPath),
--   seconds that takes, the number on top); Land(its number, monsters hit); Boom(its number, where, which one, monsters hit).
--   Piloted: Shake(on or off); Toss(its number, x, z where it will lie (from the foot), the numbers on top and on its far side when it comes down);
--   Tip(its number, side) (Util.DieRoll); Go(its number, the number on top): now it counts; then Boom.
-- State: Die = the Id of the die the owner has equipped (Data.Dice): it is painted like that. Roll = how the pilot's next die will come down (top x 10 +
--   far side): his own screen shows the throw at once.
local V3 = Vector3.new
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local DieRoll = require(game:GetService("ReplicatedStorage").Shared.Util.DieRoll)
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
local function boom(t, no, at, i, shot, had, seconds)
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
	local n = t:Blast(spot + V3(0, 1, 0), A.Boom, seconds, { Shot = shot, From = spot })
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
	t:Show("Die", no, muzzle, air, way, A.Tumble, top)
	t:Later(air, function()
		t:Show("Land", no, (t:Blast(way[1] + V3(0, 1, 0), A.Squash, A.Land * spend, { Shot = shot, From = muzzle })))
	end)
	local rest = ActPath.At(way, ActPath.Length(way))
	local had = {}
	for i = 1, top do
		t:Later(air + A.Tumble + 0.12 + (i - 1) * A.Apart, function()
			boom(t, no, rest, i, shot, had, A.Each * spend)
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

---------------------------------------------------------------- piloted
-- Hold: you shake the cup. Let go: the die flies where you point and rolls over once. Then a big hand of yours is beside it: the side you push comes up
-- (Util.DieRoll). A six counts at once, any other number when you have pushed three times or waited too long. Which number comes down is the die's
-- own business; nothing is staked on it and nothing is lost by it.
local Pilot = {}
DiceThrower.Pilot = Pilot

-- how the next one will come down
local function fresh(t)
	local C = t.Toss
	C.Top = t.Rng:NextInteger(1, 6)
	repeat C.North = t.Rng:NextInteger(1, 6) until C.North ~= C.Top and C.North ~= 7 - C.Top
	t:Set("Roll", C.Top * 10 + C.North)
end

-- t.Toss = { Shot = what it has saved, Down = he shakes the cup, L = the die on the lane (Util.DieRoll), No, Paid = that die's shot, Top, North = the next one's }
function Pilot.Start(t)
	t.Toss = { Shot = t:Shot(0) }
	fresh(t)
end

local function ground(t, x, z) return t:Ground(t.Foot.X + x, t.Foot.Z + z) end

-- whoever it comes down on
local function squash(t, shot, x, z, share, wait)
	t:Later(math.max(wait, 0), function()
		t:Blast(ground(t, x, z) + V3(0, 1, 0), t.A.Squash, share * shot.Total, { Shot = shot })
	end)
end

local function toss(t, p, now)
	local A, P, C = t.A, t.A.Pilot, t.Toss
	local L = DieRoll.New(P, p.X, p.Y, C.Top, C.North, now, A.Size * (t.Item.ModelScale or 1) * P.Big)
	t.Dice += 1
	C.L, C.No, C.Paid, C.Shot = L, t.Dice, C.Shot, t:Shot(0)
	C.Paid.Of = #t:Near(ground(t, p.X, p.Y), A.Reach)
	t:Aim(ground(t, p.X, p.Y))
	t:Show("Toss", C.No, p.X, p.Y, C.Top, C.North)
	fresh(t)
	squash(t, C.Paid, L.X, L.Z, P.Shares.Land, L.Air)
	for _, tip in ipairs(L.Tips) do squash(t, C.Paid, tip.X1, tip.Z1, P.Shares.Tip, tip.End - now) end
end

-- its number counts
local function go(t, p)
	local A, P, C = t.A, t.A.Pilot, t.Toss
	local L, shot, no, top = C.L, C.Paid, C.No, DieRoll.Top(C.L)
	C.L, C.Paid = nil, nil
	local x, z = DieRoll.At(L, math.huge)
	local at = ground(t, x, z)
	-- how good: the number, and whether it lies among them
	local here, best = #t:Near(at, A.Reach), 1
	local seen = t:Seen()
	for i = 1, #seen, math.max(1, #seen // 12) do best = math.max(best, #t:Near(seen[i].Position, A.Reach)) end
	if p and #seen > 0 then p:Score(((top - 1) / 5) ^ P.Strict * (0.5 + 0.5 * math.min(here / best * 1.25, 1)), P.Score * math.min(#seen / 6, 1)) end
	t:Show("Go", no, top)
	shot.Of = math.max(here, 1)
	local each = shot.Total * (1 - P.Shares.Land - P.Shares.Tip * (P.Rolls + P.Tips)) / math.max(top, P.Few)
	local had = {}
	for i = 1, top do
		t:Later(P.Lead + (i - 1) * P.Apart, function()
			boom(t, no, at, i, shot, had, each)
			if i == top then t:Done(shot) end
		end)
	end
end

-- since = seconds since the throw on the pilot's own screen: what he pushed is what he saw
function Pilot.Press(t, p, now, since)
	local P, C = t.A.Pilot, t.Toss
	local L = C.L
	if L then
		local at = math.clamp(L.T0 + (since or now - L.T0), now - 0.6, now + 0.1)
		if at <= DieRoll.Over(L, P) then
			local side = DieRoll.Side(L, at, p.X, p.Y)
			local tip = DieRoll.Push(L, P, side, at)
			if tip then
				t:Show("Tip", C.No, side)
				squash(t, C.Paid, tip.X1, tip.Z1, P.Shares.Tip, tip.End - now)
			end
			return
		end
		go(t, p)
	end
	C.Down = true
	t:Show("Shake", true)
end

function Pilot.Release(t, p, now)
	local C = t.Toss
	if not C.Down then return end
	C.Down = false
	toss(t, p, now)
end

function Pilot.Step(t, p, now, dt)
	local P, C = t.A.Pilot, t.Toss
	p.PaidAt = now
	if C.Shot.Left < P.Most * t._rate then t:Feed(C.Shot, dt * t._rate * P.Fill) end
	if C.L then
		if now > DieRoll.Over(C.L, P) + P.Late then go(t, p) end
	else t:Aim(ground(t, p.X, p.Y)) end
end

function Pilot.Rest(t)
	local C = t.Toss
	if not C then return end
	if C.L then go(t, nil) end
	if C.Down then t:Show("Shake", false) end
	t.Toss = nil
	t:Done(C.Shot)
end

return DiceThrower
