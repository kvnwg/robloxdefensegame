-- Dragon Egg (Shared.Turrets.DragonEgg): counts the waves it stands (the engine's t.Waves, kept with it wherever it goes: Act.Keep).
-- As an egg it spits sparks that come down all over the crowd (t:Blast). Hatched, it breathes fire: a strip through the thickest crowd,
-- from one side to the other while it sits, along the lane once it flies; Act.Bites hits along the way (t:Share), then the strip
-- burns on. All of it is Every seconds of its DPS, which grows with it (t:Grow).
-- Shows: Sparks(where each lands, seconds between two, seconds in the air); Breath(from, to, seconds till it starts, seconds it
--   sweeps, studs wide). State Form = 0 (the egg) to #Act.Forms (it flies).
-- Piloted (Act.Pilot): the egg is balanced (the pointer is how far it leans, in studs), and spits what it has saved when its pilot says so. The dragon is
-- where its pilot flies it (the pointer), at most as fast as it can go; while they hold and it has breath, the ground under its fire burns.
-- Shows: Sparks as above; Fell(1 or -1: to the right or left); Swoop(monsters hit, how good from 0 to 1). States Lean (radians), Toasty (kept warm: this wave
--   counts twice), Ride (where it is over the ground), Blow (it breathes fire).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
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
function DragonEgg.WaveEnd(t) -- (it hatches in the break, where you can look at it)
	if t.Form == 0 and t.Toasty then t.Waves += 1 end
	t.Toasty, t.Warm = nil, 0
	t:Set("Toasty", nil)
	age(t)
end

-- (n of them, gap seconds apart, with what the shot has)
local function sparks(t, m, aim, shot, n: number, gap: number)
	local A = t.A
	local crowd, points = t:Near(aim, A.Around), {}
	for i = 1, n do
		local o = i > 1 and crowd[t.Rng:NextInteger(1, math.max(#crowd, 1))] or m
		local late = A.Fly + (i - 1) * gap
		local p = o and ActAim.Lead(o, late) or aim
		local a, r = t.Rng:NextNumber() * 6.28, i > 1 and t.Rng:NextNumber() * 3 or 0
		points[i] = t:Ground(p.X + math.cos(a) * r, p.Z + math.sin(a) * r)
		t:Later(late, function()
			t:Blast(points[i], A.Splash, shot.Left / (n - i + 1), { Shot = shot, Kind = "Fire" })
			if i == n then t:Done(shot) end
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
	if t.Form == 0 then
		sparks(t, m, aim, t:Shot(t:Budget(A.Every)), A.Sparks, A.Spit / A.Sparks)
	else
		breath(t, m, aim)
	end
	return A.Every
end

---------------------------------------------------------------- piloted
local Pilot = {}
DragonEgg.Pilot = Pilot

-- what its pilot has: Shot = what is saved up; the egg's: Since (the last spit), All and Good (seconds sat on it since, and how many of those well), Down =
-- it lies there until then, Spit; the dragon's: At, Dir, Air (seconds of breath), Blow, Out (no breath left: only when they let go), Beat, Spot (where its fire
-- was last), Hit, N, Used (this breath: whom, how many, seconds), Beats, Well (how many, and how many of those over a crowd), Spent, Hot (its way, for the ground that burns on)
function Pilot.Start(t, p)
	local now = os.clock()
	local K = { Egg = t.Form == 0, Form = t.Form, Shot = t:Shot(t:Budget(p:Due(t))), Since = now, All = 0, Good = 0, Tell = 0,
		At = t:Ground(t.Foot.X, t.Foot.Z), Dir = t.Front, Air = math.huge, Beat = 0 } -- (Air: a full breath, in fly)
	local R = t.A.Pilot.Ride
	K.Shot.Of = K.Egg and t.A.Pilot.Egg.Of or R.Of[1] + R.Of[2] * t.A.Forms[t.Form].Size
	t.K = K
end

function Pilot.Rest(t)
	local K = t.K
	t.K = nil
	if K then t:Done(K.Shot) end
	t:Set("Lean", nil)
	t:Set("Ride", nil)
	t:Set("Blow", nil)
end

function Pilot.Press(t)
	if t.K then t.K.Spit = true end
end

local function sit(t, p, K, now, dt)
	local E = t.A.Pilot.Egg
	local lean = math.clamp(p.X / E.Studs, -1.2, 1.2)
	if K.Down then
		if now < K.Down then return end
		if math.abs(lean) >= E.Good then return end -- (not up again on their screen yet)
		K.Down = nil
	end
	K.All += dt
	if math.abs(lean) >= E.Over then
		K.Down = now + E.Up * 0.8
		t:Set("Lean", nil)
		t:Show("Fell", lean > 0 and 1 or -1)
		return
	elseif math.abs(lean) <= E.Good then
		K.Good += dt
		t.Warm = (t.Warm or 0) + dt
		if t.Warm >= E.Warm and not t.Toasty then
			t.Toasty = true
			t:Set("Toasty", true)
		end
	end
	if now >= K.Tell then
		K.Tell = now + 0.12
		t:Set("Lean", math.round(lean * 50) / 50)
	end
	if K.All >= E.Late or K.Spit and K.All >= E.Least then
		local m, aim = t:Pick("Pack", 9)
		if aim then
			local long = math.min(K.All / E.Late, 1)
			t:Aim(aim)
			local shot = K.Shot
			K.Shot = t:Shot(0)
			K.Shot.Of = shot.Of
			sparks(t, m, aim, shot, math.round(E.Sparks[1] + (E.Sparks[2] - E.Sparks[1]) * long), E.Gap)
			p:Score((K.Good / K.All) ^ 1.5, E.Score * long)
			K.All, K.Good = 0, 0
		end
	end
	K.Spit = nil
end

-- the breath is over: how good that was, and the ground burns on
local function swooped(t, p, K)
	local A, R, shot = t.A, t.A.Pilot.Ride, K.Shot
	K.Blow, K.Spot = false, nil
	t:Set("Blow", nil)
	local good = K.Well / math.max(K.Beats, 1)
	if K.Used >= R.Least * 0.8 then
		t:Show("Swoop", K.N, math.round(good * 100) / 100)
		local f = t.A.Forms[t.Form]
		p:Score(good, (R.Score[1] + R.Score[2] * f.Size) * math.min(K.Used / (R.Fair * f.Long / R.Air), 1))
	end
	local hot, wide, burn = K.Hot, K.Wide, K.Spent * A.Burn / (1 - A.Burn) / A.Burns
	if burn <= 0 then return end
	for i = 1, A.Burns do
		t:Later((i - 0.5) * A.BurnEvery, function()
			local on, list = {}, {}
			for j = 1, #hot - 1 do
				for _, m in ipairs(t:Along(hot[j], hot[j + 1], wide)) do
					if not on[m] then
						on[m] = true
						table.insert(list, m)
					end
				end
			end
			if #list > 0 then t:Share(list, math.min(burn, shot.Left), { Shot = shot, Kind = "Fire", From = hot[1] }) end
		end)
	end
end

local function fly(t, p, K, now, dt)
	local A, R = t.A, t.A.Pilot.Ride
	local f = A.Forms[t.Form]
	local breath = f.Long / R.Air
	K.Air = math.min(K.Air, breath)
	-- it is where they fly it, never faster than it can
	local dx, dz = t.Foot.X + p.X - K.At.X, t.Foot.Z + p.Y - K.At.Z
	local far = math.sqrt(dx * dx + dz * dz)
	if far > 0.05 then
		local go = math.min(math.max(R.Speed, R.Swoop) * 1.2 * dt, far)
		K.At = t:Ground(K.At.X + dx / far * go, K.At.Z + dz / far * go)
		local dir = (K.Dir + V3(dx, 0, dz) / far * math.min(0.5 * go, 1))
		if dir.Magnitude > 0.05 then K.Dir = dir.Unit end
	end
	local reach = PilotMoves.Dive(K, K.Blow == true, f.Size, dt, R)
	local spot = t:Ground(K.At.X + K.Dir.X * reach, K.At.Z + K.Dir.Z * reach)
	t:Aim(spot)
	if not p.Held then K.Out = false end
	if p.Held and not K.Out and K.Air > (K.Blow and 0 or R.Least) then
		if not K.Blow then
			K.Blow, K.Hit, K.N, K.Used, K.Spent, K.Hot, K.Spot, K.Wide, K.Beat, K.Beats, K.Well = true, {}, 0, 0, 0, { spot }, spot, f.Wide, now, 0, 0
			t:Set("Blow", true)
		end
		K.Air -= dt
		K.Used += dt
		if now >= K.Beat then
			K.Beat = now + R.Beat
			local list = t:Along(K.Spot, spot, f.Wide)
			K.Beats += 1
			K.Well += math.min(#list / math.clamp(#t:Seen() * R.Share, 1, R.Full), 1)
			for _, m in ipairs(list) do
				if not K.Hit[m] then K.Hit[m], K.N = true, K.N + 1 end
			end
			if #list > 0 then
				-- (all of it by the end of a breath or sooner, but for what the ground burns with)
				local before = K.Shot.Left
				t:Share(list, before * (1 - A.Burn) * R.Beat / math.clamp(K.Air, R.Beat, R.Pour), { Shot = K.Shot, Kind = "Fire", From = K.At })
				K.Spent += before - K.Shot.Left
			end
			if (spot - K.Hot[#K.Hot]).Magnitude > 5 then table.insert(K.Hot, spot) end
			K.Spot = spot
		end
		if K.Air <= 0 then
			K.Out = true
			swooped(t, p, K)
		end
	else
		if K.Blow then swooped(t, p, K) end
		K.Air = math.min(K.Air + R.Refill * dt, breath)
	end
	if now >= K.Tell then
		K.Tell = now + 0.1
		if not K.Said or (K.Said - K.At).Magnitude > 0.3 then
			K.Said = K.At
			t:Set("Ride", V3(math.round(K.At.X * 10) / 10, math.round(K.At.Y * 10) / 10, math.round(K.At.Z * 10) / 10))
		end
	end
end

function Pilot.Step(t, p, now, dt)
	local K = t.K
	if K and K.Form ~= t.Form then -- (it hatched under them, or grew)
		local at, dir = K.At, K.Dir
		Pilot.Rest(t)
		Pilot.Start(t, p)
		K = t.K
		if not K.Egg then K.At, K.Dir = at, dir end
	end
	if not K then return end
	p.PaidAt = now
	if K.Shot.Left < (K.Egg and t.A.Pilot.Egg.Late * 1.5 or t.A.Pilot.Ride.Most) * t._rate then t:Feed(K.Shot, dt * t._rate) end
	if K.Egg then sit(t, p, K, now, dt) else fly(t, p, K, now, dt) end
end

return DragonEgg
