-- Dragon Egg (Shared.Turrets.DragonEgg): counts the waves it stands (the engine's t.Waves, kept with it wherever it goes: Act.Keep).
-- As an egg it spits sparks that come down all over the crowd (t:Blast). Hatched, it breathes fire: a strip through the thickest crowd,
-- from one side to the other while it sits, along the lane once it flies; Act.Bites hits along the way (t:Share), then the strip
-- burns on. All of it is Every seconds of its DPS, which grows with it (t:Grow).
-- Shows: Sparks(where each lands, seconds between two, seconds in the air); Breath(from, to, seconds till it starts, seconds it
--   sweeps, studs wide). State Form = 0 (the egg) to #Act.Forms (it flies).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local DragonEgg = {}

local function flat(v) return V3(v.X, 0, v.Z) end

local function age(t)
	local form = 0
	for i, f in ipairs(t.A.Forms) do if t.Waves >= f.At then form = i end end
	t.Form = form
	t:Set("Form", form)
	t:Grow(math.clamp(t.Waves / t.A.Grown, 0, 1))
end
DragonEgg.Start = age
DragonEgg.WaveEnd = age -- (it hatches in the break, where you can look at it)

local function sparks(t, m, aim)
	local A = t.A
	local shot = t:Shot(t:Budget(A.Every))
	local crowd, points = t:Near(aim, A.Around), {}
	local gap = A.Spit / A.Sparks
	for i = 1, A.Sparks do
		local o = i > 1 and crowd[t.Rng:NextInteger(1, math.max(#crowd, 1))] or m
		local late = A.Fly + (i - 1) * gap
		local p = o and ActAim.Lead(o, late) or aim
		local a, r = t.Rng:NextNumber() * 6.28, i > 1 and t.Rng:NextNumber() * 3 or 0
		points[i] = t:Ground(p.X + math.cos(a) * r, p.Z + math.sin(a) * r)
		t:Later(late, function()
			t:Blast(points[i], A.Splash, shot.Left / (A.Sparks - i + 1), { Shot = shot, Kind = "Fire" })
			if i == A.Sparks then t:Done(shot) end
		end)
	end
	t:Show("Sparks", points, gap, A.Fly)
end

local function breath(t, m, aim)
	local A = t.A
	local f = A.Forms[t.Form]
	local mid = m and ActAim.Crowd(t, m, f.Wide / 2, A.Lead + A.Sweep / 2) or aim
	local dir = flat(mid - t.Foot)
	dir = dir.Magnitude > 0.5 and dir.Unit or t.Front
	if not f.Flies then dir = V3(-dir.Z, 0, dir.X) * (t.Other and -1 or 1) end -- (left to right, right to left)
	t.Other = not t.Other
	local a, b = mid - dir * f.Long / 2, mid + dir * f.Long / 2
	a, b = t:Ground(a.X, a.Z), t:Ground(b.X, b.Z)
	t:Show("Breath", a, b, A.Lead, A.Sweep, f.Wide)
	local shot = t:Shot(t:Budget(A.Every))
	local burn = shot.Total * A.Burn
	for i = 1, A.Bites do
		t:Later(A.Lead + (i - 0.5) / A.Bites * A.Sweep, function()
			local p, q = a:Lerp(b, (i - 1) / A.Bites), a:Lerp(b, i / A.Bites)
			t:Share(t:Along(p, q, f.Wide), (shot.Left - burn) / (A.Bites - i + 1), { Shot = shot, Kind = "Fire", From = p })
		end)
	end
	for i = 1, A.Burns do
		t:Later(A.Lead + A.Sweep + (i - 0.5) * A.BurnEvery, function()
			t:Share(t:Along(a, b, f.Wide), shot.Left / (A.Burns - i + 1), { Shot = shot, Kind = "Fire", From = a })
			if i == A.Burns then t:Done(shot) end
		end)
	end
end

function DragonEgg.Act(t)
	local A = t.A
	local m, aim = t:Pick("Pack", 9)
	if not aim then return nil end
	t:Aim(aim)
	if t.Form == 0 then sparks(t, m, aim) else breath(t, m, aim) end
	return A.Every
end

return DragonEgg
