-- Garden Gnomes: you never see one move. Whenever one has gone somewhere else it is put there only while neither the old nor the
-- new place is on this player's screen, frozen in the middle of something. What is on the screen stands still, and flowerpots
-- come out of it. Behind your back you hear giggling and whacks. Only the chief on the toadstool moves: he keeps the lookout.
-- From the act (Services.Acts.GardenGnomes): Gnomes(where each is or false: at home, what each does: true = a whack there, a point =
--   its pot lands there; seconds a pot flies; one gnome after the other, Act.Apart apart); Stand(where each is).
-- Piloted: Sneak, Whack and Freeze (what they mean: the act). While the pilot's hands are over the eyes nobody sees a gnome: dust runs to the place,
-- and there is a cloud with hats and tools sticking out of it. s.Cover (0 to 1, only on the pilot's own screen) = how far the garden gloves are up.
local Kit = require(script.Parent.Parent.MonsterFx.Kit)
local Heads = require(script.Parent.Parent.TurretFx.Heads)
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local POT = { Color3.fromHex("e07a43"), Color3.fromHex("c9632f"), Color3.fromHex("5b3a21") }
local PETALS = { Color3.fromHex("ff8fc4"), Color3.fromHex("ffd84a"), Color3.fromHex("ffffff") }
local EARTH = Color3.fromHex("a5834f")
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local SIZE = 1.45   -- of a gnome out on the lane (the ones on the lawn are smaller: there wouldn't be room)
local PILOTED = 1.9  -- ...and when their pilot looks at them from far off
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

---------------------------------------------------------------- piloted: the cloud, the gloves, a pot for a hat
local PUFF = { Color3.fromHex("fff4dc"), Color3.fromHex("f3e2bd"), Color3.fromHex("ffffff") }
local ALARM = Color3.fromHex("ff3b30")
local GLOVE, GLOVE2, CUFF = Color3.fromHex("63bdff"), Color3.fromHex("ffd23f"), Color3.fromHex("ffffff")
local PUFFS = 13 -- cubes the cloud is made of
local function puff(i: number): (Vector3, number) -- where the i-th is in the cloud, and how big
	if i > 10 then return V3(1.1 * math.cos(i * 2.1), 3.5, 1.1 * sin(i * 2.1)), 1.25 end
	local a = i * 2.399963
	return V3(math.cos(a) * (2 + i % 3 * 0.55), 0.9 + i % 4 * 0.6, sin(a) * (2 + i % 3 * 0.55)), 1.25 + i * 7 % 5 * 0.2
end
local FINGERS = 4

function Show.Props.Scuffle(k)
	for i = 1, PUFFS do
		local at, r = puff(i)
		k:Group("Puff" .. i, nil, at.X, at.Y, at.Z)
		k:Box("Puff" .. i, "Puff", at.X, at.Y, at.Z, r, r * 0.9, r, PUFF[(i - 1) % 3 + 1], { ry = i * 27, rx = i * 13 % 40 - 20 })
	end
	local C = k.C
	for i = 1, 2 do
		k:Group("Hat" .. i, nil, 0, 0, 0)
		k:Box("Hat" .. i, "GnomeBrim", 0, 0, 0, 1.7, 0.6, 1.5, Color3.fromHex("ea4636"))
		k:Box("Hat" .. i, "GnomeHat", 0, 0.65, 0, 1.1, 0.8, 1, Color3.fromHex("cf372a"))
		k:Box("Hat" .. i, "GnomeHat", 0, 1.35, 0.1, 0.6, 0.8, 0.6, Color3.fromHex("ea4636"))
	end
	k:Group("Mallet", nil, 0, 0, 0)
	k:Box("Mallet", "GnomeHandle", 0, 1, 0, 0.3, 2.6, 0.3, C.PaleWood)
	k:Box("Mallet", "GnomeMallet", 0, 2.4, 0, 0.9, 0.9, 1.7, C.Yellow)
	k:Group("Spade", nil, 0, 0, 0)
	k:Box("Spade", "GnomeHandle", 0, 1, 0, 0.3, 2.6, 0.3, C.PaleWood)
	k:Box("Spade", "GnomeSpade", 0, 2.6, 0, 0.95, 1.2, 0.25, C.Steel)
end

-- somebody turns round
function Show.Props.Alarm(k)
	for _, e in ipairs({ { 4.3, 1.3, 1.7 }, { 3, 1.4, 1.35 }, { 1.9, 0.9, 1 }, { 0, 1.15, 1.2 } }) do -- (height, how high, how wide)
		k:Box(nil, "Bang", 0, e[1], 0, e[3], e[2], 0.9, ALARM, { mat = Enum.Material.Neon })
		k:Box(nil, "Back", 0, e[1], 0.35, e[3] + 0.55, e[2] + 0.5, 0.6, Color3.new(1, 1, 1))
	end
end

-- a left garden glove as its wearer sees it (the other one is turned round): palm at the bottom, fingers up
function Show.Props.Glove(k)
	k:Box(nil, "Palm", 0, -0.55, 0, 2.55, 1.3, 0.5, GLOVE)
	k:Box(nil, "Back", 0.1, -0.6, 0.2, 1.5, 0.7, 0.2, CUFF) -- (its patch)
	k:Box(nil, "Band", 0, -1.3, 0, 2.3, 0.3, 0.56, GLOVE2)
	k:Box(nil, "Cuff", 0, -1.75, 0, 2.85, 0.75, 0.66, CUFF)
	for i = 1, FINGERS do
		local f, x = "F" .. i, (i - (FINGERS + 1) / 2) * 0.68
		local long = ({ 1.45, 1.65, 1.5, 1.15 })[i] -- (palms towards you: the little fingers are in the middle)
		k:Group(f, nil, x, 0, 0)
		k:Box(f, "Finger", x, long * 0.24, 0, 0.6, long * 0.62, 0.48, GLOVE)
		k:Box(f, "Knuckle", x, long * 0.52, 0, 0.64, long * 0.1, 0.52, GLOVE2)
		k:Box(f, "Finger", x, long * 0.68, 0, 0.55, long * 0.26, 0.44, GLOVE)
		k:Box(f, "Tip", x, long * 0.88, 0, 0.56, long * 0.18, 0.46, CUFF)
		k:Box(f, "Tip", x, long, 0, 0.38, long * 0.1, 0.34, CUFF) -- (rounded off)
	end
	k:Group("Thumb", nil, -1.1, -0.7, 0)
	k:Box("Thumb", "Finger", -1.5, -0.45, 0, 0.6, 1, 0.46, GLOVE, { rz = 48 })
	k:Box("Thumb", "Tip", -1.95, -0.05, 0, 0.56, 0.4, 0.44, CUFF, { rz = 48 })
end

-- and a flowerpot is a hat, too
function Show.Props.PotHat(k)
	k:Disc(nil, "PotRim", 0, 0, 0, 1.25, 0.3, POT[2])
	k:Disc(nil, "PotBody", 0, 0.45, 0, 1, 0.7, POT[1])
	k:Box(nil, "PotStem", 0, 1, 0, 0.14, 0.5, 0.14, k.C.Green)
	k:Box(nil, "PotFlower", 0, 1.3, 0, 0.8, 0.24, 0.8, PETALS[1], { ry = 20 })
	k:Box(nil, "PotHeart", 0, 1.42, 0, 0.34, 0.24, 0.34, PETALS[2])
end

-- how they are caught: the tool's angle, leaning forward and sideways, turned away from whoever looks (degrees)
local WORK = { { 58, 14, 0 }, { -84, -22, 0 }, { 30, 6, 14 } }          -- about to hit; just hit; swinging
local INNOCENT = { { 0, 0, 0, 0 }, { 12, 0, -13, 24 }, { -8, 7, 10, -150 } } -- "who, me?", peeking, "nice weather"

function Show.Setup(s)
	s.G = {}
	s.Pots = {}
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

---------------------------------------------------------------- piloted
local function hide(s, w, i)
	if w.At or i <= LAWN then s:Dust(spotOf(s, i, w) + V3(0, 1, 0), 3, PUFF[1], 1.3) end
	if i <= LAWN then s.Groups[w.Name].Size = 0 end
	s:Free(w.Actor)
	w.Actor, w.At, w.Want, w.New = nil, nil, false, false
end

local function cloudGone(s)
	local d = s.Den
	if not d then return end
	s:Free(d.Cloud)
	s:Free(d.Alarm)
	s.Den = nil
end

-- off they go (turn = false: nobody knows yet when somebody turns round)
function Show.On.Sneak(s, at, come, turn, row)
	local from = s.G[1].At or s:Point("Door", 0, 0.4, 0)
	cloudGone(s)
	for i, w in ipairs(s.G) do hide(s, w, i) end
	s.Den = { At = at, Out = from, From = s.At, Come = math.max(come, 0.05), Turn = turn or nil, Row = row, Puffs = 0, Hit = 0 }
	s:Sound("GnomeGiggle", from, { Speed = 1.25 })
	s:Play("Sign", 0.5, function(k) s.Sign = sin(k * math.pi) end, function() s.Sign = 0 end)
end

function Show.On.Whack(s, hits)
	local d = s.Den
	if d then d.Hit = s.At end
	for i, at in ipairs(hits) do
		s:Later((i - 1) * 0.05, function()
			s:Burst(at + V3(0, 1.5, 0), PETALS, 3, { Speed = 13, Size = 0.5, Up = 0.7 })
			if i <= 2 then s:Sound("GnomeWhack", at) end
		end)
	end
end

-- a pot on the head of each
function Show.On.Pots(s, list)
	for _, p in ipairs(s.Pots) do s:Free(p.A) end
	table.clear(s.Pots)
	for _, m in ipairs(list) do
		local root = m and m.Parent and m.PrimaryPart
		local a = root and s:Actor("PotHat", 1)
		if a then
			table.insert(s.Pots, { M = m, A = a, From = s.At, Turn = math.random() * 6 })
			s:Sound("GnomePot", root.Position, { Volume = 0.5, Speed = 1.3 })
		end
	end
end

-- somebody looks: they stand there. Hands behind their backs, or, caught, with the mallet in the air
function Show.On.Freeze(s, at, how, pots)
	cloudGone(s)
	local P = s.A.Pilot
	s:Dust(at + V3(0, 2, 0), 9, PUFF[1], 2.6)
	s:Burst(at + V3(0, 2, 0), PUFF, 7, { Speed = 20, Size = 1.1, Up = 0.5, Ground = at.Y })
	s:Ring(at, P.Reach, 0.3, how == 1 and PETALS[2] or PUFF[1], 1.3)
	s:Sound("GnomeWhack", at, { Speed = 0.75, Volume = 1.3 })
	for i, w in ipairs(s.G) do
		local x, z = PilotMoves.Scatter(i, #s.G, P.Stand)
		s:Free(w.Actor)
		if i <= LAWN then s.Groups[w.Name].Size = 0 end
		w.At = s:Ground(at.X + x, at.Z + z)
		w.Want, w.New, w.N = w.At, false, w.N + 1
		w.Actor = s:Actor(w.Name, PILOTED)
		if w.Actor then
			local cam = workspace.CurrentCamera
			local look = cam and V3(cam.CFrame.X - w.At.X, 0, cam.CFrame.Z - w.At.Z) or V3(0, 0, -1)
			look = look.Magnitude > 0.1 and look.Unit or V3(0, 0, -1)
			local pose = how == 2 and WORK[i % #WORK + 1] or INNOCENT[(w.N + i) % #INNOCENT + 1]
			w.Actor.CF = CFrame.lookAt(w.At, w.At + look) * ANG(0, rad(how == 2 and 90 * i or pose[4] * 0.3), 0) * ANG(rad(pose[2]), 0, rad(pose[3]))
			w.Actor.Groups.Tool.CF = ANG(rad(pose[1]), 0, 0)
		end
	end
	if #pots > 0 then Show.On.Pots(s, pots) end
end

-- the dust that runs there, the cloud they are in, and the "!" over it
local function den(s, d, now)
	local t = now - d.From
	if t < d.Come then
		local n = math.floor(t / 0.035)
		while d.Puffs < n do
			d.Puffs += 1
			local at = d.Out:Lerp(d.At, d.Puffs * 0.035 / d.Come)
			s:Dust(s:Ground(at.X, at.Z) + V3((math.random() - 0.5) * 3, 0.6, (math.random() - 0.5) * 3), 2, PUFF[2], 1.5)
		end
		return
	end
	d.Cloud = d.Cloud or s:Actor("Scuffle", 1)
	local c = d.Cloud
	if c then
		local big = math.min((t - d.Come) / 0.15, 1) * (1.15 + 0.15 * d.Row)
		c.Size = big * s.Scale
		c.CF = CF(d.At) * ANG(0, now * 1.7, 0)
		for i = 1, PUFFS do -- (each swells and sinks back, one after the other: it boils)
			local w = now * 2.3 + i * 0.37
			local out, g = sin(w % 1 * math.pi), c.Groups["Puff" .. i]
			local at = puff(i)
			g.CF = CF(at.X * 0.3 * (w % 1), 1.2 * (w % 1), at.Z * 0.3 * (w % 1)) * ANG(0, w, 0)
			g.Size = 0.3 + 1.05 * out
		end
		-- hats and tools come out of it, here and there
		for i, name in ipairs({ "Hat1", "Hat2", "Mallet", "Spade" }) do
			local w = now * 2.6 + i * 1.57
			local part = w % 1
			local a = math.floor(w) * 2.4 + i * 1.6
			local out = sin(part * math.pi)
			c.Groups[name].CF = CF(math.cos(a) * 2.4, 2 + 2.6 * out, sin(a) * 2.4) * ANG(0, a * 3, 0) * ANG(rad(-20 + 60 * part) * (i > 2 and 1.6 or 0.6), 0, rad(18))
		end
	end
	if math.floor(t / 0.11) ~= d.Star then
		d.Star = math.floor(t / 0.11)
		local a = d.Star * 2.4
		s:Dust(d.At + V3(math.cos(a * 1.7) * 3.4, 1 + d.Star % 3, sin(a * 1.7) * 3.4), 1, PUFF[1 + d.Star % 2], 2.4)
		s:Spark(d.At + V3(math.cos(a) * 4, 4, sin(a) * 4), 1, PETALS[2], 1.2)
	end
	if d.Turn and t >= d.Turn then
		if not d.Alarm then
			d.Alarm = s:Actor("Alarm", 1)
			s:Sound("WantedNew", d.At, { Speed = 1.9 })
		end
		if d.Alarm then
			local cam = workspace.CurrentCamera
			local at = d.At + V3(0, 7.6 + 0.6 * sin(now * 30), 0)
			local eye = cam and cam.CFrame.Position or at + V3(0, 0, 10)
			local k = math.min((t - d.Turn) / 0.12, 1)
			local far = 1 + (eye - at).Magnitude / 60
			d.Alarm.Size = s.Scale * k * (1.7 - 0.7 * k) * far
			d.Alarm.CF = CFrame.lookAt(at, V3(eye.X, at.Y, eye.Z)) * ANG(0, 0, rad(8) * sin(now * 40))
		end
	end
end

-- the gloves: in front of the pilot's own eyes, or, for everybody else, on the pilot's face
local function gloves(s, now)
	local k = s.Cover or s.Den and not s.Mine and 1 or 0
	if k <= 0.01 then
		if s.Gloves then
			s:Free(s.Gloves[1])
			s:Free(s.Gloves[2])
			s.Gloves = nil
		end
		return
	end
	s.Gloves = s.Gloves or { s:Actor("Glove", 1), s:Actor("Glove", 1) }
	local alarm = s.Den and s.Den.Alarm ~= nil
	local shake = alarm and 0.05 * sin(now * 70) or 0
	local cam = workspace.CurrentCamera
	for i, side in ipairs({ -1, 1 }) do
		local a = s.Gloves[i]
		if not a then continue end
		if s.Mine and cam then
			local v = cam.ViewportSize
			local far = 2.4
			local high = math.tan(rad(cam.FieldOfView) / 2) * far
			local wide = high * v.X / math.max(v.Y, 1)
			-- (between the two hands there is room for what they are up to)
			a.Size, a.Stretch = 1, V3(wide * 0.25, high * 0.72, 0.7)
			a.CF = cam.CFrame * CF(side * wide * (0.74 + 0.3 * (1 - k) + (alarm and 0.08 or 0)), -high * (0.5 + 2 * (1 - k)) + shake, -far)
				* ANG(0, 0, side * rad(alarm and 8 or 17)) * ANG(0, side > 0 and math.pi or 0, 0)
		else
			local head = s.Groups.Head.World * s.Groups.Head.CF:Inverse() -- (the way the turret looks, without the chief's own head)
			local look = V3(head.LookVector.X, 0, head.LookVector.Z).Unit
			local hb, S = s.Hitbox, s.A.Pilot.Seat
			local at = CFrame.lookAt(hb.Position, hb.Position + look) * CF(S.X * s.Scale, S.Y * s.Scale - hb.Size.Y / 2 + 4.35, S.Z * s.Scale)
			a.Size, a.Stretch = 0.36, nil
			a.CF = at * CF(side * 0.44, -0.05, -0.95) * ANG(0, side > 0 and math.pi or 0, 0)
		end
		for f = 1, FINGERS do
			local x = f - (FINGERS + 1) / 2
			a.Groups["F" .. f].CF = CF(0, 0.05 * sin(now * 3 + f) * k, 0) * ANG(0, 0, rad(-(alarm and 9 or 5) * x))
		end
	end
end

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
		if not s.Den then sneak(s, i, w) end
		if w.At or s.Den then out += 1 end
	end
	if s.Den then
		if now - s.Den.From > 6 then cloudGone(s) else den(s, s.Den, now) end
	end
	gloves(s, now)
	for i = #s.Pots, 1, -1 do
		local p = s.Pots[i]
		local root = p.M.Parent and p.M.PrimaryPart
		local t = now - p.From
		if not root or t > s.A.Pilot.PotSeconds then
			if root then s:Burst(p.A.CF and p.A.CF.Position or root.Position, POT, 4, { Speed = 10, Size = 0.5 }) end
			s:Free(p.A)
			table.remove(s.Pots, i)
		else
			-- (it wobbles, and it is as big as its head)
			local part, off, wide = Heads.Of(p.M)
			p.A.Size = math.clamp(wide * 0.75, 1, 6) * (1 + 0.5 * math.max(0, 1 - t * 6))
			p.A.CF = part.CFrame * off * CF(0, -0.1 * wide, 0) * ANG(0, p.Turn, rad(9) * sin(now * 7 + i))
		end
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
