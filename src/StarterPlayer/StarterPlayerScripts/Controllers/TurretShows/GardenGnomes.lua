-- Garden Gnomes: you never see one move. Whenever one has gone somewhere else it is put there only while neither the old nor the
-- new place is on this player's screen, frozen in the middle of something. What is on the screen stands still, and flowerpots
-- come out of it. Behind your back you hear giggling and whacks. Only the chief on the toadstool moves: he keeps the lookout.
-- From the act (Services.Acts.GardenGnomes): Gnomes(where each is or false: at home, what each does: true = a whack there, a point =
--   its pot lands there; seconds a pot flies; one gnome after the other, Act.Apart apart); Stand(where each is).
local Kit = require(script.Parent.Parent.MonsterFx.Kit)
local POT = { Color3.fromHex("e07a43"), Color3.fromHex("c9632f"), Color3.fromHex("5b3a21") }
local PETALS = { Color3.fromHex("ff8fc4"), Color3.fromHex("ffd84a"), Color3.fromHex("ffffff") }
local EARTH = Color3.fromHex("a5834f")
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local SIZE = 1.45   -- of a gnome out on the lane (the ones on the lawn are smaller: there wouldn't be room)
local LAWN = 3      -- so many of them stand on the lawn, the others live in the house
local FAR = 230     -- studs from the camera from which nobody can tell

local Show = { On = {}, Props = {} }

local COATS = { "Blue", "Orange", "Sky", "Pink", "Yellow" }
for i = 1, 5 do
	Show.Props["Gnome" .. i] = function(k)
		local C = k.C
		local HAT, HAT2 = Color3.fromHex("ea4636"), Color3.fromHex("cf372a")
		k:Box(nil, "GnomeBoots", 0, 0.2, 0, 0.8, 0.4, 0.64, C.DarkWood)
		k:Box(nil, "GnomeCoat", 0, 0.85, 0, 1, 0.95, 0.8, C[COATS[i]])
		k:Box(nil, "GnomeBeard", 0, 0.98, -0.4, 0.78, 0.92, 0.26, Color3.fromHex("fdf8ec"))
		k:Box(nil, "GnomeNose", 0, 1.42, -0.5, 0.3, 0.28, 0.3, Color3.fromHex("f0977a"))
		k:Box(nil, "GnomeBrim", 0, 1.62, 0, 1.14, 0.42, 1, HAT)
		k:Box(nil, "GnomeHat", 0, 2.05, 0.05, 0.78, 0.56, 0.72, HAT2, { rx = 6 })
		k:Box(nil, "GnomeHat", 0, 2.52, 0.15, 0.42, 0.56, 0.42, HAT, { rx = 16 })
		k:Group("Tool", nil, 0.58, 1, -0.1)
		k:Box("Tool", "GnomeSleeve", 0.58, 1.05, -0.2, 0.34, 0.34, 0.5, C[COATS[i]])
		k:Box("Tool", "GnomeHandle", 0.62, 1.3, -0.35, 0.16, 2.1, 0.16, C.PaleWood)
		if i % 3 == 1 then k:Box("Tool", "GnomeSpade", 0.62, 2.5, -0.35, 0.5, 0.66, 0.15, C.Steel)
		elseif i % 3 == 2 then k:Box("Tool", "GnomeRake", 0.62, 2.35, -0.35, 0.95, 0.26, 0.34, C.Gold)
		else k:Box("Tool", "GnomeMallet", 0.62, 2.4, -0.35, 0.5, 0.52, 0.95, C.Yellow) end
	end
end

function Show.Props.Pot(k)
	k:Disc(nil, "PotBody", 0, -0.1, 0, 0.9, 0.7, POT[1])
	k:Disc(nil, "PotRim", 0, 0.32, 0, 1.12, 0.26, POT[2])
	k:Box(nil, "PotStem", 0, 0.75, 0, 0.14, 0.7, 0.14, k.C.Green)
	k:Box(nil, "PotFlower", 0, 1.2, 0, 0.7, 0.26, 0.7, PETALS[1], { ry = 20 })
	k:Box(nil, "PotHeart", 0, 1.3, 0, 0.3, 0.26, 0.3, PETALS[2])
end

-- how they are caught: the tool's angle, leaning forward and sideways, turned away from whoever looks (degrees)
local WORK = { { 58, 14, 0 }, { -84, -22, 0 }, { 30, 6, 14 } }          -- about to hit; just hit; swinging
local INNOCENT = { { 0, 0, 0, 0 }, { 12, 0, -13, 24 }, { -8, 7, 10, -150 } } -- "who, me?", peeking, "nice weather"

function Show.Setup(s)
	s.G = {}
	for i = 1, s.A.Gnomes do s.G[i] = { Want = false, At = false, N = i, Name = "Gnome" .. i } end
end

local function onScreen(at)
	return Kit.Near(at, FAR) and Kit.Seen(at, 3)
end

local function spotOf(s, i, w)
	if w.At then return w.At end
	return i <= LAWN and s.Groups[w.Name].World.Position or s:Point("Door", 0, 2, 0)
end

-- puts gnome i where it wants to be, if nobody can see it happen
local function sneak(s, i, w)
	if not w.New then return end
	local from = spotOf(s, i, w)
	if onScreen(from) or w.Want and onScreen(w.Want) then return end
	w.New = false
	local moved = w.At ~= w.Want
	w.At = w.Want
	if i <= LAWN then s.Groups[w.Name].Size = w.At and 0 or 1 end
	if not w.At then
		s:Free(w.Actor)
		w.Actor = nil
		return
	end
	w.Actor = w.Actor or s:Actor(w.Name, SIZE)
	if not w.Actor then return end
	w.N += 1
	local cam = workspace.CurrentCamera
	local eye = cam and cam.CFrame.Position or s.Hitbox.Position
	local look = V3(eye.X - w.At.X, 0, eye.Z - w.At.Z)
	look = look.Magnitude > 0.1 and look.Unit or V3(0, 0, -1)
	local pose, yaw
	if w.Hits and w.N % 3 ~= 0 then
		pose = WORK[w.N % #WORK + 1]
		yaw = 60 + w.N * 97 % 240 -- (busy: not looking at you)
	else
		pose = INNOCENT[(w.N + i) % #INNOCENT + 1]
		yaw = pose[4]
	end
	w.Actor.CF = CFrame.lookAt(w.At, w.At + look) * ANG(0, rad(yaw), 0) * ANG(rad(pose[2]), 0, rad(pose[3]))
	w.Actor.Groups.Tool.CF = ANG(rad(pose[1]), 0, 0)
	if moved and s.At > (s.Giggle or 0) then
		s.Giggle = s.At + 2.2
		s:Sound("GnomeGiggle", w.At, { Speed = 0.9 + i * 0.06 })
	end
end

local function want(s, spots, does)
	for i, at in ipairs(spots) do
		local w = s.G[i]
		if w then
			w.New = w.New or w.Want ~= at
			w.Want, w.Hits = at, does and does[i] == true
			if w.Hits then w.New = true end
		end
	end
	for i, w in ipairs(s.G) do sneak(s, i, w) end
end

function Show.On.Stand(s, spots) want(s, spots) end

function Show.On.Gnomes(s, spots, does, fly)
	want(s, spots, does)
	-- the chief gives the sign
	s:Play("Sign", 0.5, function(k) s.Sign = sin(k * math.pi) end, function() s.Sign = 0 end)
	for i, to in ipairs(does) do
		local w = s.G[i]
		s:Later((i - 1) * s.A.Apart, function()
			local from = spotOf(s, i, w)
			if to == true then
				s:Sound("GnomeWhack", from)
				s:Dust(from, 4, EARTH, 1.4)
				s:Burst(from + V3(0, 1.5, 0), PETALS, 3, { Speed = 9, Size = 0.35 })
			elseif to then
				local up = from + V3(0, (w.At and 3.4 * SIZE or 2.6) * s.Scale * 0.7, 0)
				s:Sound("GnomeThrow", from)
				local d = (to - up).Magnitude
				s:Throw("Pot", { up, to }, { 0, fly }, { 0, 3 + d * 0.16 }, { Radius = 0.6, Studs = 0.95, OnEnd = function(at)
					local floor = s:Ground(at.X, at.Z)
					s:Burst(at, POT, 5, { Speed = 13, Size = 0.7, Ground = floor.Y })
					s:Burst(at, PETALS, 3, { Speed = 11, Size = 0.55, Ground = floor.Y })
					s:Dust(floor + V3(0, 1, 0), 5, POT[1], 1.7)
					s:Dust(floor, 3, PETALS[1], 1.5)
					s:Ring(floor, s.A.Pot, 0.28, POT[1], 1.1)
					s:Sound("GnomePot", at)
				end })
			end
		end)
	end
end

function Show.Step(s, _, now)
	local g = s.Groups
	local out = 0
	for i, w in ipairs(s.G) do
		sneak(s, i, w)
		if w.At then out += 1 end
	end
	-- the chief looks round, his beard blows, and he hops when he gives the sign
	local sign = s.Sign or 0
	g.Head.CF = CF(0, 0.45 * sign * s.Scale, 0) * ANG(0, rad(16) * sin(now * 1.1) * (1 - sign), rad(3) * sin(now * 2.2))
	g.Barrel.CF = CF(0, 0, -0.1 * s.Scale * (0.5 + 0.5 * sin(now * 0.8))) * ANG(rad(-12) * sign + rad(4) * sin(now * 1.7), 0, 0)
	g.Beard.CF = ANG(rad(7) * sin(now * 2.6) - rad(16) * sign, 0, rad(6) * sin(now * 1.9))
	g.Cap.Size = 1 + 0.015 * sin(now * 1.8) + 0.03 * sign
	local open = out > 0 and 1 or 0
	s.Open = (s.Open or 0) + (open - (s.Open or 0)) * 0.12
	g.Door.CF = ANG(0, rad(-105 + 6 * sin(now * 1.3)) * s.Open, 0)
end

return Show
