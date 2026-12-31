-- Chicken Coop (Shared.Turrets.ChickenCoop): lets a chicken out every couple of seconds. It runs to the nearest monster and pecks;
-- monsters that tread on it make it fall, and the egg it leaves goes off with everything the chicken still had. One that lives
-- through its time runs home, and what it had left goes back into the purse. With nobody on foot about she flutters over to one that flies, can't
-- reach it, and is so angry that she leaves the egg under it.
-- Shows: Hop(chicken's number, from the hatch, to the ground, seconds); Run(number, from, a monster or its home, studs a second,
-- seconds it stays out at most) for every new way (Services.TurretHelpers); Egg(number, where, seconds till it goes off); Bang(where, how wide, hits).
-- An egg beside a monster that somebody else set on fire (t:FireAt, only with GameConfig.Combos) goes off at once, and harder.
-- Piloted (Act.Pilot) the hens run a line the pilot draws (t.Trail) and leave an egg at each of its points.
-- Shows: Rush(the points of the line, seconds until they are at the first, seconds along it); Crack(monsters it hits, seconds from bang to bang).
local Shared = game:GetService("ReplicatedStorage").Shared
local ActAim = require(Shared.Util.ActAim)
local PilotMath = require(Shared.Util.PilotMath)
local HOT = require(Shared.Data.Combos).SetOff.Food
local V3 = Vector3.new
local ChickenCoop = {}

local function egg(t, no, at, shot)
	local A = t.A
	local fuse = t:FireAt(at, HOT.Reach) and HOT.Fuse or A.Fuse
	t:Show("Egg", no, at, fuse)
	t:Later(fuse, function()
		local fire = t:FireAt(at, HOT.Reach)
		if fire then t:Cooked(fire, at, A.Blast, shot.Left) end
		local n = t:Blast(at, A.Blast, shot.Left, { Shot = shot, Kind = "Egg" })
		t:Done(shot)
		t:Show("Bang", at, A.Blast, n)
	end)
end

local function flutter(t, m)
	local A = t.A
	local hatch = t:Aim(m.Position)
	local air = A.Out + (m.Position - hatch).Magnitude / A.Flutter
	local under = ActAim.Floor(t, ActAim.Lead(m, air + A.Fuse))
	local shot = t:Shot(t:Budget(A.Every))
	t.Flown = (t.Flown or 0) - 1 -- (those on foot count up)
	local no = t.Flown
	t:Show("Hop", no, hatch, under, air)
	t:Later(air, function() egg(t, no, under, shot) end)
	return A.Every
end

function ChickenCoop.Act(t)
	local A = t.A
	local m, aim = t:Pick("Closest")
	if not aim then return nil end
	if m and m.Data.Flying then
		local walks = false
		for _, o in ipairs(t:Seen()) do walks = walks or not o.Data.Flying end
		if not walks then return flutter(t, m) end
	end
	if not t:Room(A.Hens) then return nil end
	local hatch = t:Aim(aim)
	local foot = t:Edge(aim - t.Foot)
	local out = A.Out + math.max(t.Foot.Y - foot.Y, 0) / A.Fall
	local shot = t:Shot(t:Budget(A.Every))
	local peck = shot.Total * A.Pecks / A.PeckTimes
	local h = t:Send({ Say = "Run", At = foot, Speed = A.Speed, Delay = out, Life = A.Life, Reach = A.Reach, Hearts = A.Hearts, Most = A.Hens,
		OnReach = function(_, m)
			t:Hurt(m, peck, { Shot = shot, Kind = "Peck" })
			return m.Health > 0 and A.PeckEvery or 0
		end,
		OnFall = function(h) egg(t, h.No, h.At, shot) end,
		OnHome = function() t:Done(shot) end,
	})
	if not h then
		t:Done(shot)
		return nil
	end
	t:Show("Hop", h.No, hatch, foot, out)
	return A.Every
end

---------------------------------------------------------------- piloted: a line of eggs
local function rush(t, p, now)
	local P, D = t.A.Pilot, t.Want
	t.Want = nil
	local eggs = {}
	for i, at in ipairs(D) do eggs[i] = t:Ground(at.X, at.Z) end
	t:Aim(eggs[1])
	local along = (#eggs - 1) * P.Gap / P.Run
	t.Trail = { By = p, Eggs = eggs, Laid = now + P.Out + along, Next = 1 }
	t.Trail.Ends = t.Trail.Laid + P.Wait
	t:Show("Rush", eggs, P.Out, along)
end

-- they go off: whoever is near one gets the same share, once
local function crack(t, L, now)
	local P, p = t.A.Pilot, L.By
	local there, on, seen = #t:Seen(), 0, {}
	for _, at in ipairs(L.Eggs) do
		for _, m in ipairs(t:Near(at + V3(0, 1, 0), P.Radius)) do
			if not seen[m] then seen[m], on = true, on + 1 end
		end
	end
	L.Went, L.Hit = now, {}
	L.Shot = t:Shot(t:Budget(p:Due(t)))
	L.Shot.Of = math.max(on, 1)
	L.Each = L.Shot.Total / math.max(on, 1)
	t:Show("Crack", on, P.Chain)
	for _, at in ipairs(L.Eggs) do -- (the first of them that lies beside a fire)
		local fire = t:FireAt(at, HOT.Reach)
		if fire then
			t:Cooked(fire, at, P.Radius + P.Gap, L.Shot.Total)
			break
		end
	end
	if p.Playing then p:Score(on / math.clamp(there, 1, P.Full), on > 0 and P.Score.Hit or P.Score.Miss) end
end

function ChickenCoop.Step(t, now)
	local L = t.Trail
	if not L then return end
	local P = t.A.Pilot
	if not L.Went then
		if now >= L.Ends or now >= L.Laid and (L.Now or t.Want) then crack(t, L, now) end
		return
	end
	while L.Next <= #L.Eggs and now >= L.Went + (L.Next - 1) * P.Chain do
		local at = L.Eggs[L.Next]
		for _, m in ipairs(t:Near(at + V3(0, 1, 0), P.Radius)) do
			if not L.Hit[m] then
				L.Hit[m] = true
				t:Hurt(m, L.Each, { Shot = L.Shot, Kind = "Egg", From = at })
				local off = V3(m.Position.X - at.X, 0, m.Position.Z - at.Z)
				off = off.Magnitude > 0.1 and off.Unit or t.Front
				if not m.Data.IsBoss then t:Move(m, m.Ground + off * P.Toss, P.High, 0.4, { Flip = true }) end
			end
		end
		L.Next += 1
	end
	if L.Next > #L.Eggs then
		t:Done(L.Shot)
		t.Trail = nil
	end
end

local Pilot = {}
ChickenCoop.Pilot = Pilot

function Pilot.Press(t, p, now)
	local L = t.Trail
	if L and now >= L.Laid then L.Now = true end
	t.Want = nil
	local at = p:Spot(t)
	t.Draw = { { X = at.X, Z = at.Z } }
end

function Pilot.Release(t)
	if t.Draw and #t.Draw >= 2 then t.Want = t.Draw end
	t.Draw = nil
end

function Pilot.Step(t, p, now)
	local P, at = t.A.Pilot, p:Spot(t)
	t:Aim(at)
	if t.Draw then
		PilotMath.Draw(t.Draw, at.X, at.Z, P, function(x, z, dx, dz, max)
			return t:Bounce(V3(x, at.Y + 1, z), V3(dx, 0, dz), max, 0.5)
		end)
	end
	if t.Want and not t.Trail then rush(t, p, now) end
end

function Pilot.Rest(t)
	t.Draw, t.Want = nil, nil
	if t.Trail then t.Trail.Now = true end
end

return ChickenCoop
