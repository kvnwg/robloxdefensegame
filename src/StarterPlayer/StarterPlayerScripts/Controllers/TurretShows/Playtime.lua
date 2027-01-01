-- Playtime: two eyes come up behind the horizon, look left, look right, and then there is a child, as big as a hill, with its chin on the
-- edge of the world and your castle on the table before it. Its arm reaches over all of it, and what it picks up it plays with: a car
-- drives through the monsters, a dinosaur jumps on them, an aeroplane takes some of them along, and a tower of blocks grows on top of
-- them until a finger flicks it over. Then it is so happy that it thumps the table (and draws on your screen). The arm comes from behind
-- the crowd, so nothing is ever between you and them. On the turret a small hand does the same with small toys.
-- Somebody plays it (Act.Pilot): it is past bedtime. Beside its face stands the door; footsteps, the door opens, and whoever lets go in time sees it sleep.
-- From the act (Services.Acts.Playtime): Peek, Car, Dino, Jump, Plane, Poke, Tower, Fall, Home, Room, Toy, Up, Steps, Look, Box (listed there).
local Crayon = require(script.Parent.Parent.TurretFx.Crayon)
local ANG, CF, V3, rad, deg, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.deg, math.sin, math.cos
local UP = Vector3.yAxis

local function hex(h) return Color3.fromHex(h) end
local SKIN, SKIN2, NAIL = hex("ffcf9e"), hex("f7bd88"), hex("ffe6cf")
local RED, CREAM, GOLD = hex("e8483f"), hex("fff3df"), hex("ffd23a")
local HAIR, HAIR2 = hex("a8512a"), hex("8f4222")
local INK, WHITE = hex("2b2a33"), hex("ffffff")
local BLUE, GREEN, PURPLE, ORANGE = hex("3f8ee8"), hex("55b848"), hex("8d5be0"), hex("ff9a3d")
local DUST = hex("efe6cf")
local BITS = { RED, GOLD, BLUE, GREEN }

local FAR = 235                 -- studs from the turret to its face: behind the rifts
local UPPER, FORE = 150, 130    -- how long its upper arm and its forearm are
local RISES = 0.9               -- seconds
local FACE = 0.9                -- how big it is drawn
local HALF = 21                 -- degrees of the horizon it takes up to each side (two children play side by side)
local HOVER = 34                -- how high the hand waits
local BLOCK = 10                -- how big a block is
local DOOR, ASIDE, BEDSIDE = 222, -27, 8 -- studs from the turret to the door; degrees beside the lane it stands, and its face (somebody plays it)
local GRIP = { Car = 9.4, Dino = 15.5, Plane = 3.4 } -- how high a toy is where it is held

local Show = { On = {}, Props = {} }

---------------------------------------------------------------- the child (in studs; it looks to -Z, 0 = the ground)
function Show.Props.Face(k)
	k:Box(nil, "Shirt", 0, 0, 34, 140, 30, 56, RED)
	-- the other hand holds on to the edge
	for i = 0, 3 do k:Box(nil, "Knuckle", -74 - i * 19, 12 - i * 2, -30, 17, 30, 22, i % 2 == 0 and SKIN or SKIN2) end
	k:Group("Nod", nil, 0, 6, 20)
	k:Box("Nod", "Skull", 0, 44, 12, 104, 66, 78, SKIN)
	k:Box("Nod", "Chin", 0, 7.4, 8, 84, 14, 70, SKIN)
	k:Mirror(function(s)
		k:Box("Nod", "Ear", s * 57, 38, 14, 12, 24, 16, SKIN2)
		k:Disc("Nod", "Cheek", s * 38, 22, -27.2, 19, 1, hex("ff9f8a"), { axis = "Z" })
		k:Disc("Nod", "White", s * 23, 41, -27.6, 31, 1.6, WHITE, { axis = "Z" })
		k:Box("Nod", "Lock", s * 50.5, 62, 0, 15, 38, 58, HAIR2)
	end)
	k:Box("Nod", "Hair", 0, 83, 14, 114, 20, 88, HAIR)
	for i, w in ipairs({ 24, 30, 26, 22 }) do -- (the fringe: cut at home)
		k:Box("Nod", "Fringe", ({ -39, -13, 15, 39 })[i], 74 - (i % 2) * 4, -29, w, 20 + (i % 3) * 5, 7 + i * 0.4, i % 2 == 0 and HAIR or HAIR2)
	end
	k:Ball("Nod", "Nose", 0, 26, -29, 15, SKIN2)
	-- a paper crown
	k:Box("Nod", "Crown", 2, 98, 10, 84, 12, 62, GOLD, { rz = -5 })
	for i = -2, 2 do k:Box("Nod", "Point", 2 + i * 17, 105 - i * 1.5, -20, 13, 13, 1.6, GOLD, { rz = 40 }) end
	for i = -1, 1 do k:Disc("Nod", "Jewel", 2 + i * 24, 98 - i * 2.1, -21.6, 8, 1, ({ RED, BLUE, GREEN })[i + 2], { axis = "Z" }) end
	k:Group("Look", "Nod", 0, 41, -28)
	k:Mirror(function(s)
		k:Disc("Look", "Pupil", s * 23, 41, -28.8, 19, 1, INK, { axis = "Z" })
		k:Disc("Look", "Glint", s * 23 - 4, 45, -29.5, 6, 0.8, WHITE, { axis = "Z" })
	end)
	k:Group("Lids", "Nod", 0, 41, 0)       -- (inside the head until it shuts its eyes)
	k:Mirror(function(s)
		k:Box("Lids", "Lid", s * 23, 41, -18, 33, 33, 3, SKIN2)
		k:Box("Lids", "Lash", s * 23 - 6, 41, -19.6, 15, 4, 1.6, INK, { rz = 28 }) -- (laughing: ^ ^)
		k:Box("Lids", "Lash", s * 23 + 6, 41, -19.8, 15, 4, 1.6, INK, { rz = -28 })
	end)
	k:Group("Brows", "Nod", 0, 60, -28)
	k:Mirror(function(s) k:Box("Brows", "Brow", s * 23, 60.5, -29.5, 26, 5, 6, HAIR2, { rz = s * -5 }) end)
	k:Group("Smile", "Nod", 0, 13, -28)
	k:Box("Smile", "Lips", 0, 11.6, -27.6, 44, 13.6, 1.4, hex("8f2f38"))
	k:Box("Smile", "Tooth", -8.6, 15.6, -28.5, 13, 5, 1, WHITE)
	k:Box("Smile", "Tooth", 11, 15.6, -28.5, 13, 5, 1, WHITE) -- (one is out)
	k:Group("Ooh", "Nod", 0, 12, -28)
	k:Disc("Ooh", "Lips", 0, 12, -27.7, 20, 1.6, hex("8f2f38"), { axis = "Z" })
	k:Group("Tongue", "Nod", 0, 12, -28)
	k:Box("Tongue", "Line", 0, 13, -27.6, 30, 3, 1.4, hex("8f2f38"))
	k:Box("Tongue", "Tip", 12, 9.6, -28.6, 11, 9, 2.4, hex("ff7f8f"))
end

-- the right hand, holding something: what it holds is at 0, its fingers on the castle's side (-Z), the arm goes off to +Z
function Show.Props.Hand(k)
	k:Box(nil, "Palm", 0, 11, 1.6, 13, 5, 11.6, SKIN)
	k:Box(nil, "Back", 0, 13.1, 1.8, 11, 1.8, 10, SKIN2)
	for i = 0, 3 do
		local x = -4.8 + i * 3.2
		local g, tip = i == 0 and "Index" or "Fing", i == 0 and "IndexTip" or "Tips"
		if i < 2 then
			k:Group(g, nil, 0, 11, -3.6)
			k:Group(tip, g, 0, 8.2, -8)
		end
		local c = i % 2 == 0 and SKIN or SKIN2
		k:Box(g, "Bone", x, 9.8, -5.6, 2.9, 3.1, 6, c, { rx = -32 })
		k:Box(tip, "Bone", x, 5, -8.3, 2.8, 7.4, 2.9, c)
		k:Box(tip, "Nail", x, 2.9, -9.9, 1.8, 2.4, 0.5, NAIL)
	end
	k:Box("Fing", "Plaster", 1.6, 9.9, -5.7, 3.3, 3.5, 2.2, hex("ff8fc4"), { rx = -32 }) -- (it fell off its bike)
	k:Group("Thumb", nil, -6, 10.4, 3)
	k:Box("Thumb", "Bone", -7.6, 8.4, 1.4, 3.2, 6, 3.4, SKIN2, { rz = -20 })
	k:Box("Thumb", "Bone", -7.4, 4, 0.2, 3, 5.6, 3, SKIN, { rz = 12, rx = 14 })
	-- the arm: along +Z from the wrist, laid towards the elbow by the show
	k:Group("Arm", nil, 0, 12, 7)
	k:Box("Arm", "Wrist", 0, 12, 10, 9, 7, 9, SKIN)
	k:Box("Arm", "Cuff", 0, 12, 15.6, 13.5, 11.5, 4, CREAM)
	for i = 0, 8 do
		local w = 11.4 + i * 0.75
		k:Box("Arm", "Sleeve", 0, 12, 23 + i * 13, w, w * 0.9, 13, i % 2 == 0 and RED or CREAM)
	end
end
function Show.Props.Upper(k) -- shoulder to elbow
	for i = 0, 7 do
		local w = 25 - i * 0.9
		k:Box(nil, "Sleeve", 0, 0, 9.4 + i * 18.75, w, w * 0.92, 18.75, i % 2 == 0 and RED or CREAM)
	end
	k:Ball(nil, "Elbow", 0, 0, UPPER, 21, RED)
end

---------------------------------------------------------------- the toys (in studs)
function Show.Props.Car(k)
	k:Box(nil, "Body", 0, 3.8, 0, 9, 3.6, 18, RED)
	k:Box(nil, "Stripe", 0, 5.66, 0, 2.6, 0.3, 18.3, CREAM)
	k:Box(nil, "Glass", 0, 7, 1, 7, 2.8, 8, hex("a9e2f7"))
	k:Box(nil, "Roof", 0, 8.8, 1, 7.6, 1, 8.6, RED)
	k:Mirror(function(s)
		k:Disc(nil, "Wheel", s * 4.8, 2.4, -5.4, 4.8, 2.2, INK, { axis = "X" })
		k:Disc(nil, "Wheel", s * 4.8, 2.4, 5.6, 4.8, 2.2, INK, { axis = "X" })
		k:Disc(nil, "Hub", s * 5.9, 2.4, -5.4, 2.4, 0.4, GOLD, { axis = "X" })
		k:Disc(nil, "Hub", s * 5.9, 2.4, 5.6, 2.4, 0.4, GOLD, { axis = "X" })
		k:Ball(nil, "Lamp", s * 3, 4.4, -9, 2.4, GOLD, { glow = true })
	end)
	k:Box(nil, "Bumper", 0, 2.4, -9.4, 8.4, 1.2, 1.4, CREAM)
end
function Show.Props.Dino(k) -- its feet are at 0
	k:Mirror(function(s) k:Box(nil, "Leg", s * 2.6, 2, 0.6, 2.8, 4, 4.4, hex("e07a24")) end)
	k:Box(nil, "Body", 0, 7, 1, 7, 7.4, 8, ORANGE)
	k:Box(nil, "Belly", 0, 6.6, -3.1, 4.6, 5.6, 0.6, CREAM)
	k:Box(nil, "Tail", 0, 4.8, 7, 4.4, 3.8, 6, ORANGE, { rx = -14 })
	k:Box(nil, "Tail", 0, 3.4, 11.6, 2.6, 2.4, 5, ORANGE, { rx = -10 })
	for i = 0, 2 do k:Box(nil, "Spike", 0, 14.8 - i * 3.6, 2.2 + i * 2.6, 1.4, 3, 3, PURPLE, { rx = 45 }) end
	k:Mirror(function(s) k:Box(nil, "Arm", s * 2.4, 7.8, -4, 1.1, 1.1, 2.6, hex("e07a24"), { rx = 20 }) end)
	k:Box(nil, "Head", 0, 13.4, -3, 6.6, 4.4, 8.6, ORANGE)
	k:Mirror(function(s)
		k:Ball(nil, "Eye", s * 3.1, 14.4, -3.4, 2.4, WHITE)
		k:Ball(nil, "Pupil", s * 3.9, 14.4, -4, 1.3, INK)
	end)
	k:Box(nil, "Teeth", 0, 10.9, -4.4, 5.8, 0.8, 5.2, WHITE)
	k:Group("Jaw", nil, 0, 10.6, 0)
	k:Box("Jaw", "Chin", 0, 9.8, -3.6, 5.6, 1.5, 6.8, hex("e07a24"))
end
function Show.Props.Plane(k) -- its middle is at 0
	k:Box(nil, "Hull", 0, 0, 1, 4.6, 4.4, 17, GOLD)
	k:Box(nil, "Nose", 0, 0, -8.6, 3.8, 3.6, 2.4, RED)
	k:Box(nil, "Wing", 0, -0.4, -1.6, 30, 1, 6.4, RED)
	k:Mirror(function(s) k:Box(nil, "Band", s * 11, -0.4, -1.6, 2.6, 1.3, 6.7, CREAM) end)
	k:Box(nil, "Glass", 0, 2.4, -2.6, 3, 1.4, 4, hex("a9e2f7"))
	k:Box(nil, "Fin", 0, 3.4, 8.2, 0.9, 5, 3.6, RED)
	k:Box(nil, "Fin", 0, 0.8, 8.2, 11, 0.8, 3.6, RED)
	k:Group("Prop", nil, 0, 0, -10.2)
	k:Box("Prop", "Blade", 0, 0, -10.2, 9, 1.3, 0.6, CREAM)
	k:Box("Prop", "Blade", 0, 0, -10.2, 1.2, 9, 0.5, CREAM)
end
-- toy blocks: a coloured cube with pale faces and a shape on them
local function block(colour, other, shape)
	return function(k)
		local b = BLOCK
		k:Box(nil, "Block", 0, b / 2, 0, b, b, b, colour)
		k:Box(nil, "Face", 0, b / 2, 0, b * 0.76, b * 0.76, b + 0.4, CREAM)
		k:Box(nil, "Face", 0, b / 2, 0, b + 0.4, b * 0.76, b * 0.76, CREAM)
		shape(k, b, other)
	end
end
Show.Props.Block1 = block(BLUE, RED, function(k, b, c)
	k:Disc(nil, "Dot", 0, b / 2, 0, b * 0.48, b + 0.9, c, { axis = "Z" })
	k:Disc(nil, "Dot", 0, b / 2, 0, b * 0.48, b + 0.9, c, { axis = "X" })
end)
Show.Props.Block2 = block(GOLD, BLUE, function(k, b, c)
	k:Box(nil, "Dot", 0, b / 2, 0, b * 0.38, b * 0.38, b + 0.9, c, { rz = 45 })
	k:Box(nil, "Dot", 0, b / 2, 0, b + 0.9, b * 0.38, b * 0.38, c, { rx = 45 })
end)
Show.Props.Block3 = block(RED, GREEN, function(k, b, c)
	k:Box(nil, "Dot", 0, b / 2, 0, b * 0.54, b * 0.18, b + 0.9, c)
	k:Box(nil, "Dot", 0, b / 2, 0, b * 0.18, b * 0.54, b + 1, c)
	k:Box(nil, "Dot", 0, b / 2, 0, b + 0.9, b * 0.18, b * 0.54, c)
	k:Box(nil, "Dot", 0, b / 2, 0, b + 1, b * 0.54, b * 0.18, c)
end)

-- the door to its room, somebody in it, and the light that falls out (0 = the ground; it looks to -Z)
local LIGHT, WOOD, DARK = hex("ffe9a0"), hex("5b7fd6"), hex("3a2c52")
function Show.Props.Door(k)
	k:Box(nil, "Light", 0, 52, 3, 52, 104, 1, LIGHT, { glow = true })
	k:Mirror(function(s) k:Box(nil, "Frame", s * 30, 55, 1, 8, 114, 9, CREAM) end)
	k:Box(nil, "Frame", 0, 109, 1, 52, 9, 9, CREAM)
	-- who looks in: hands on hips, slippers, a bun
	k:Group("Who", nil, 4, 0, 0)
	k:Mirror(function(s)
		k:Box("Who", "Leg", 4 + s * 5, 11, 0, 6, 22, 5, DARK)
		k:Box("Who", "Slipper", 4 + s * 6, 2.4, -3, 8, 5, 11, hex("ff8fc4"))
		k:Box("Who", "Arm", 4 + s * 15, 46, 0, 5, 19, 5, DARK, { rz = s * 38 })
		k:Box("Who", "Arm", 4 + s * 14, 34.5, 0, 5, 15, 5, DARK, { rz = s * -52 })
	end)
	k:Box("Who", "Gown", 4, 38, 0, 24, 36, 8, DARK)
	k:Group("Nod", "Who", 4, 58, 0)
	k:Ball("Nod", "Head", 4, 68, 0, 24, DARK)
	k:Ball("Nod", "Bun", 4, 82, 0, 12, DARK)
	k:Mirror(function(s) k:Ball("Nod", "Glow", 4 + s * 5, 69, -11, 4.6, WHITE, { glow = true }) end)
	k:Group("Leaf", nil, -26, 0, -2)
	k:Box("Leaf", "Wood", 0, 52, -2, 52, 104, 3, WOOD)
	for i = 0, 1 do k:Box("Leaf", "Panel", 0, 28 + i * 46, -3.8, 36, 36, 1.2, hex("7f9fe8")) end
	k:Ball("Leaf", "Knob", 20, 50, -5.4, 6.4, GOLD)
end
function Show.Props.Ray(k) -- (from 0 along -Z)
	for i = 1, 7 do
		k:Group("R" .. i, nil, 0, 0, 0)
		k:Box("R" .. i, "Ray", 0, 0.3 + i * 0.03, -92, 8, 0.16, 184, LIGHT, { glow = true, transp = 0.62 })
	end
end
function Show.Props.Chest(k) -- the toy box; 0 = the middle of its bottom
	k:Box(nil, "Bottom", 0, 0.7, 0, 24, 1.4, 15, WOOD)
	k:Mirror(function(s)
		k:Box(nil, "Side", s * 11.3, 6.5, 0, 1.4, 11, 15, BLUE)
		k:Box(nil, "Side", 0, 6.5, s * 6.9, 22, 11, 1.4, BLUE)
		k:Box(nil, "Rim", 0, 12.3, s * 6.9, 25, 1.6, 2.4, GOLD)
		k:Box(nil, "Rim", s * 11.5, 12.3, 0, 2.4, 1.6, 15, GOLD)
		k:Box(nil, "Star", 0, 6.5, s * 7.8, 5.6, 5.6, 0.6, GOLD, { rz = 45 })
	end)
end

---------------------------------------------------------------- how the hand is held: degrees from holding something (+ = open)
local POSE = {
	Hold = { Index = 0, IndexTip = 0, Fing = 0, Tips = 0, Thumb = 0 },
	Open = { Index = 26, IndexTip = 22, Fing = 20, Tips = 26, Thumb = 24 },
	Flat = { Index = 30, IndexTip = 56, Fing = 30, Tips = 56, Thumb = 46 },
	Point = { Index = 28, IndexTip = 52, Fing = -34, Tips = -52, Thumb = -14 },
	Curl = { Index = -26, IndexTip = -46, Fing = 14, Tips = 14, Thumb = -10 },
}
local JOINTS = { "Index", "IndexTip", "Fing", "Tips" }

local function smooth(u) u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end
local function flat(v) return V3(v.X, 0, v.Z) end

---------------------------------------------------------------- the child comes and goes
local function kid(s, dir)
	local c = s.Kid
	if c then return c end
	local f = 1 / s.Scale
	local want = dir
	dir = s:Horizon(dir, HALF)
	c = { Dir = dir, To = dir, Want = want, T0 = s.At, Face = s:Actor("Face", f), Hand = s:Actor("Hand", f), Upper = s:Actor("Upper", f), Pose = table.clone(POSE.Open), Tilt = 0, Blink = 0, Bob = 0 }
	c.P = s.Hitbox.Position + dir * 90 + UP * 120
	s.Kid = c
	return c
end

function Show.On.Peek(s, dir)
	kid(s, flat(dir).Unit)
	s:Sound("PlayPeek", s.Hitbox.Position + dir * 60)
end
local function away(s) -- (the toy in its hand goes)
	local e = s.Game
	if e and e.Toy then table.insert(s.Old, { A = e.Toy, T0 = s.At }) end
	s.Game = nil
end
function Show.On.Home(s)
	if s.Kid then s.Kid.Sets = s.At end
	away(s)
end

local function giggle(s, at)
	for i = 0, 4 do s:Later(i * 0.1, function() s:Sound("PlayGiggle", at, { Speed = 0.75 + (i % 2) * 0.18 + i * 0.03 }) end) end
end

-- A new game: what the last one left goes, its toy with it.
local function game_(s, kind, at)
	local c = kid(s, flat(at - s.Hitbox.Position).Unit)
	local dir = flat(at - s.Hitbox.Position).Unit
	if dir:Dot(c.Want) < 0.85 then c.Want, c.To = dir, s:Horizon(dir, HALF) end -- (it shuffles round the table on its knees)
	local was = s.Game
	if was and was.Toy then table.insert(s.Old, { A = was.Toy, T0 = s.At }) end
	local e = { Kind = kind, T0 = s.At, From = c.P }
	s.Game = e
	return e, c
end
local function toy(s, prop)
	local a = s:Actor(prop, 1 / s.Scale)
	if a then a.Clear = { At = UP * 6, R = 20 } end -- (you stand in the lane, and a dinosaur lands on you)
	return a
end
local function lands(s, at, r, colour, n)
	s:Ring(at, r, 0.4, colour or CREAM, 2.4)
	for i = 1, n or 4 do
		local a = i * 6.283 / (n or 4) + at.X
		s:Dust(at + V3(cos(a), 0.15, sin(a)) * r * 0.55, 1, DUST, 4.5)
	end
end

---------------------------------------------------------------- the games: PLAY[kind](s, e, t) -> where the hand holds, how it is tilted, its pose, how fast it gets into it
local PLAY = {}
local function bring(s, e, t, lead, to, high)
	local u = smooth(t / lead)
	return e.From:Lerp(to, u) + UP * (high or 16) * sin(u * math.pi)
end

function Show.On.Car(s, a, b)
	local e = game_(s, "Car", (a + b) / 2)
	e.A, e.B, e.Toy, e.Puff = a, b, toy(s, "Car"), 0
	s:Later(s.A.Lead * 0.6, function() s:Sound("PlayHonk", a) end)
	s:Later(s.A.Lead * 0.6 + 0.16, function() s:Sound("PlayHonk", a) end)
	s:Later(s.A.Lead, function() s:Sound("PlayCar", a) end)
	s:Later(s.A.Lead + s.A.CarPass, function()
		s:Sound("PlayCar", b, { Speed = 1.15 })
		lands(s, b, 9, CREAM, 5)
	end)
end
function PLAY.Car(s, e, t)
	local A = s.A
	local way = (e.B - e.A).Unit
	local grip = UP * GRIP.Car
	local p, turn
	if t < A.Lead then
		p, turn = bring(s, e, t, A.Lead, e.A + grip), 0
	else
		local u = (t - A.Lead) / A.CarPass
		if u < 1 then p, turn = e.A:Lerp(e.B, u), 0
		elseif u < 2 then p, turn = e.B:Lerp(e.A, u - 1), 180 * smooth((u - 1) * 4)
		else p, turn = e.A - way * (u - 2) * 14 + UP * (u - 2) * 60, 180 end
		p += grip + UP * math.abs(sin(t * 17)) * 0.5
		if u < 2 and s.At > e.Puff then
			e.Puff = s.At + 0.09
			local back = way * (u < 1 and -1 or 1)
			s:Dust(p - grip + back * 9 + UP * 0.8, 1, DUST, 4)
		end
	end
	if e.Toy then
		e.Toy.CF = CFrame.lookAt(p - grip, p - grip + way) * ANG(0, rad(turn), 0) * ANG(0, rad(4) * sin(t * 13), rad(3) * sin(t * 9))
		e.Toy.Size = math.min(0.3 + t * 5, 1)
	end
	return p, 0, "Hold"
end

-- (e.P = where its feet are at the start of every jump; the act says the next one a moment before)
local function jumps(s, e, i, p)
	e.P[i + 1] = p
	s:Later(e.T0 + s.A.Lead + i * s.A.Jump - s.At, function()
		s:Sound("PlayStomp", p)
		if i % 2 == 1 then s:Sound("PlayRawr", p) end
		s:Shake(0.4, 0.2, p)
		lands(s, p, s.A.JumpRadius, ORANGE, 5)
		s:Burst(p + UP, { DUST, ORANGE }, 5, { Speed = 17, Up = 1.5, Size = 1, Life = 0.5, Ground = p.Y, Spread = 4 })
		e.Rawr = s.At
	end)
end
function Show.On.Dino(s, p)
	local e = game_(s, "Dino", p)
	e.Toy = toy(s, "Dino")
	e.P = { p + UP * 22 }
	e.Look = -s.Kid.Dir
	jumps(s, e, 1, p)
end
function Show.On.Jump(s, i, p)
	local e = s.Game
	if e and e.Kind == "Dino" and #e.P == i then jumps(s, e, i, p) end
end
function PLAY.Dino(s, e, t)
	local A = s.A
	local grip = UP * GRIP.Dino
	local p, lean = nil, 0
	if t < A.Lead then
		p = bring(s, e, t, A.Lead, e.P[1] + grip)
	else
		local u = (t - A.Lead) / A.Jump
		local i = math.floor(u)
		local k = u - i
		local a, b = e.P[i + 1], e.P[i + 2]
		if b then
			p = i == 0 and a:Lerp(b, k * k) or a:Lerp(b, k) + UP * 15 * 4 * k * (1 - k)
			lean = (0.5 - k) * 34
			local way = flat(b - a)
			if way.Magnitude > 2 then e.Look = e.Look:Lerp(way.Unit, 0.2) end
		else
			p = e.P[#e.P] + UP * (u > A.Jumps and 30 * (u - A.Jumps) ^ 2 or 0)
		end
		p += grip
	end
	if e.Toy then
		local look = e.Look.Magnitude > 0.1 and e.Look.Unit or V3(0, 0, -1)
		e.Toy.CF = CFrame.lookAt(p - grip, p - grip + look) * ANG(rad(lean), 0, rad(5) * sin(t * 12))
		e.Toy.Size = math.min(0.3 + t * 5, 1)
		local since = e.Rawr and s.At - e.Rawr or 1
		e.Toy.Groups.Jaw.CF = ANG(rad(-34) * math.max(0, 1 - since / 0.4), 0, 0)
	end
	return p, lean * 0.3, "Hold"
end

local SEATS = { V3(-6.4, 0, -1.6), V3(6.4, 0, -1.6), V3(-10.6, 0, -1.6), V3(10.6, 0, -1.6), V3(-14, 0, -1.6), V3(14, 0, -1.6) }
function Show.On.Plane(s, at, to, models, landing, times)
	local e = game_(s, "Plane", at)
	e.Toy, e.At, e.To2, e.D = toy(s, "Plane"), at, to, s.A.FlyTime
	s:Sound("PlayWhee", at)
	s:Later(s.A.Lead, function() s:Sound("PlayFly", at) end)
	for i, m in ipairs(models) do
		local root = m and m.PrimaryPart
		if root then
			local start, land, secs = root.Position, landing[i] or to, times[i] or e.D
			local seat = SEATS[(i - 1) % #SEATS + 1]
			local fall = math.min(0.4, secs * 0.3)
			local last = start
			s:Carry(m, secs, function(_, t, h)
				if t < secs - fall then
					local on = e.PlaneCF and e.PlaneCF * CF(seat + UP * (h.Mid + 0.2)) or CF(start + UP * 20)
					local u = smooth(t / s.A.Lead)
					local p = start:Lerp(on.Position, u) + UP * 5 * sin(u * math.pi)
					last = p
					return CF(p) * (u < 1 and ANG(rad(-360) * u, i, 0) or on.Rotation * ANG(rad(-14) + rad(8) * sin(t * 14 + i), 0, rad(9) * sin(t * 11 + i * 2)))
				end
				local u = math.clamp((t - secs + fall) / fall, 0, 1)
				local p = last:Lerp(land + UP * h.Mid, u)
				return CF(p.X, last.Y + (land.Y + h.Mid - last.Y) * u * u, p.Z) * ANG(rad(-200) * u, i * 2, rad(60) * u)
			end)
			s:Later(secs, function()
				lands(s, land, s.A.FlyBlast, GOLD, 3)
				s:Sound("PlayStomp", land)
				if i == 1 then s:Shake(0.4, 0.25, land) giggle(s, land) end
			end)
		end
	end
end
-- where it flies: down to them, up in a big turn, over where they get off
local function course(e, t, lead)
	local u = math.clamp((t - lead) / (e.D - lead - 0.2), 0, 1.4)
	local round = u * math.pi * 2
	local mid = e.At:Lerp(e.To2, smooth(u))
	local out = 13 * math.sin(math.min(u, 1) * math.pi)
	return mid + V3(cos(round) * out, 9 + 17 * math.sin(math.min(u, 1) * math.pi * 0.62) + 40 * math.max(0, u - 1), sin(round) * out)
end
function PLAY.Plane(s, e, t)
	local L = s.A.Lead
	local grip = UP * GRIP.Plane
	local p, look, bank = nil, nil, 0
	if t < L then
		local first = course(e, L, L)
		p = bring(s, e, t, L, first + grip, 6) - grip
		look = course(e, L + 0.06, L) - first
	else
		p = course(e, t, L)
		look = course(e, t + 0.06, L) - p
		bank = 30 * sin(math.clamp((t - L) / (e.D - L), 0, 1) * math.pi)
	end
	if look.Magnitude < 0.05 then look = -s.Kid.Dir end
	e.Look = e.Look and e.Look:Lerp(look.Unit, 0.25) or look.Unit
	local cf = CFrame.lookAt(p, p + e.Look) * ANG(0, 0, rad(bank))
	e.PlaneCF = cf
	if e.Toy then
		e.Toy.CF, e.Toy.Size = cf, math.min(0.3 + t * 5, 1)
		e.Toy.Groups.Prop.CF = ANG(0, 0, t * 31)
	end
	return p + cf.UpVector * GRIP.Plane, 0, "Hold", nil, bank * 0.6
end

-- its forefinger, straight down on somebody's head
function Show.On.Poke(s, at)
	local e = game_(s, "Poke", at)
	e.At = at
	for i = 1, s.A.Pokes do
		s:Later(s.A.Lead + (i - 0.4) * s.A.Poke, function()
			s:Sound("PlayStomp", at, { Volume = 0.7 })
			s:Shake(0.3, 0.15, at)
			lands(s, at, s.A.PokeRadius, GOLD, 3)
			s:Spark(at + UP * 7, 5, GOLD, 3)
		end)
	end
	s:Later(s.A.Lead + s.A.Pokes * s.A.Poke, function() giggle(s, at) end)
end
function PLAY.Poke(s, e, t)
	local A = s.A
	-- (its fingertip is 4.8 beside, 8.7 under and 16.2 in front of where it holds things, pointing down like this)
	local dir = s.Kid.Dir
	local over = e.At + dir * 16.2 - dir:Cross(UP) * 4.8 + UP * 31
	local p
	if t < A.Lead then
		p = bring(s, e, t, A.Lead, over, 4)
	else
		local u = (t - A.Lead) / A.Poke
		local k = u - math.floor(u)
		local down = u < A.Pokes and (k < 0.6 and smooth(k / 0.6) ^ 2 or 1 - smooth((k - 0.6) / 0.4)) or 0
		p = over - UP * 13 * down
	end
	return p, -60, "Point"
end

---------------------------------------------------------------- the tower
function Show.On.Tower(s, at)
	local A = s.A
	local e = game_(s, "Tower", at)
	e.At, e.Blocks = at, {}
	for i = 1, 3 do
		s:Later(A.Lead + i * A.Block, function()
			local p = at + UP * BLOCK * (i - 1)
			s:Sound("PlayBlock", p, { Speed = 0.9 + i * 0.14 })
			s:Shake(0.35, 0.18, at)
			lands(s, at, A.BlockRadius * (i == 1 and 1.2 or 1), BITS[i], i == 1 and 6 or 3)
			e.Set = s.At
		end)
	end
	local flick = A.Lead + 3 * A.Block + A.Flick
	s:Later(flick + A.Topple + A.Boom, function()
		s:Sound("PlayThump", at)
		s:Shake(1, 0.6, at)
		s:Ring(at, A.Range, 0.9, GOLD, 7)
		s:Ring(at, A.Range * 0.6, 0.7, WHITE, 4)
		s:Ring(at, 24, 0.5, CREAM, 4)
		for i = 1, 6 do
			local a = i * 1.047
			s:Dust(at + V3(cos(a), 0.2, sin(a)) * 15, 1, DUST, 7)
		end
		e.Thump = s.At
		giggle(s, at)
		if s:Screen() then
			s:Sound("PlayDoodle")
			Crayon.Draw()
		end
	end)
	e.Toy = toy(s, "Block1")
	e.Blocks[1] = e.Toy
	for i = 2, 3 do s:Later(A.Lead + (i - 1) * A.Block + 0.16, function() if s.Game == e then e.Blocks[i] = toy(s, "Block" .. i) end end) end
	e.Toy = nil
end
function Show.On.Fall(s, dir)
	local e = s.Game
	if not e or e.Kind ~= "Tower" then return end
	local A, at = s.A, e.At
	e.Way = dir
	local flick = e.T0 + A.Lead + 3 * A.Block + A.Flick - s.At
	s:Later(flick - 0.02, function()
		s:Sound("PlayFlick", at + UP * BLOCK * 2.5)
		s:Spark(at + UP * BLOCK * 2.4 - dir * 5, 6, GOLD, 4)
	end)
	for i, far in ipairs(A.Falls) do
		s:Later(flick + A.Topple + (i - 1) * 0.06, function()
			local p = at + dir * far
			p = s:Ground(p.X, p.Z)
			s:Sound("PlayCrash", p, { Speed = 1.1 - i * 0.12 })
			s:Shake(0.6, 0.25, p)
			lands(s, p, A.BlockRadius * 1.2, BITS[i], 5)
			s:Burst(p + UP * 2, BITS, 5, { Speed = 24, Up = 1.6, Size = 1.4, Life = 0.7, Ground = p.Y, Spread = 5 })
		end)
	end
end
function PLAY.Tower(s, e, t)
	local A = s.A
	local dir = s.Kid.Dir
	local way = e.Way or dir
	local built, flick = A.Lead + 3 * A.Block, A.Lead + 3 * A.Block + A.Flick
	local fallen = flick + A.Topple
	local p, tilt, pose, snap = nil, 0, "Hold", nil
	local holding
	if t < built then
		local i = math.clamp(math.ceil((t - A.Lead) / A.Block), 1, 3)
		local top = e.At + UP * (BLOCK * i + 0.6)
		if i == 1 then
			local L = A.Lead + A.Block
			p = bring(s, e, t, L, top, 12)
			holding = 1
		else
			local k = (t - A.Lead - (i - 1) * A.Block) / A.Block
			local away = top + dir * 16 + UP * 24
			local was = top - UP * BLOCK
			if k < 0.34 then
				p, pose = was:Lerp(away, smooth(k / 0.34)), "Open"
			else
				p = away:Lerp(top, smooth((k - 0.34) / 0.66) ^ 1.5)
				holding = i
			end
		end
	elseif t < fallen then
		-- behind the top block, on the side away from where it is to fall
		local u = (t - built) / A.Flick
		local top = e.At + UP * (BLOCK * 3 + 0.6)
		local place = e.At + UP * BLOCK * 2.2 - way * 15 + dir * 4
		p = top:Lerp(place, smooth(u * 1.6)) + UP * 14 * sin(math.clamp(u * 1.6, 0, 1) * math.pi)
		pose = u < 1 and "Curl" or "Point"
		snap = u >= 1 and 60 or nil
		tilt = 16
		if u >= 1 then p += way * 5 * math.min((u - 1) * 5, 1) end
	else
		local u = (t - fallen) / A.Boom
		local high = e.At + UP * 30 + dir * 20 -- (the whole hand on the far side: its fingertips end where the tower stood)
		local from = e.At + UP * BLOCK * 2.2 - way * 10 + dir * 4
		pose = "Flat"
		if u < 0.6 then p, tilt = from:Lerp(high, smooth(u / 0.6)), 22 * smooth(u / 0.6)
		elseif u < 1 then
			local k = ((u - 0.6) / 0.4) ^ 2
			p, tilt = high:Lerp(e.At + UP * -6.4 + dir * 14, k), 22 - 22 * k
		else p = e.At + UP * (-6.4 + math.max(0, u - 1.35) * 30) + dir * 14 end
	end
	-- the blocks
	for i, b in ipairs(e.Blocks) do
		if not b then continue end
		local base = e.At + UP * BLOCK * (i - 1)
		local turn = CFrame.lookAt(Vector3.zero, dir) * ANG(0, rad(({ 6, -9, 4 })[i]), 0)
		if holding == i then
			b.CF = CF(p - UP * (BLOCK + 0.6)) * turn
		elseif t < flick then
			local shook = e.Set and math.max(0, 1 - (s.At - e.Set) / 0.3) or 0
			b.CF = CF(base) * ANG(rad(1.6) * shook * sin(t * 40), 0, rad(1.6) * shook * cos(t * 37)) * turn
		else
			local far = A.Falls[i]
			local late = (3 - i) * 0.07 -- (the top one goes first, each lands when the act says)
			local u = math.clamp((t - flick - late) / (A.Topple + (i - 1) * 0.06 - late), 0, 1)
			local g0 = e.At + way * far
			local down = s:Ground(g0.X, g0.Z)
			local mid = base + UP * BLOCK / 2
			local to = down + UP * BLOCK / 2
			local q = mid:Lerp(to, u)
			q = V3(q.X, mid.Y + (to.Y - mid.Y) * u * u + (1 + 2 * i) * sin(u * math.pi), q.Z)
			local axis = way:Cross(UP)
			local spin = CFrame.fromAxisAngle(axis, rad(-90 * i) * u)
			local jump = e.Thump and math.max(0, sin(math.min((s.At - e.Thump) / 0.34, 1) * math.pi)) * 5 or 0
			b.CF = CF(q + UP * jump) * spin * turn * CF(0, -BLOCK / 2, 0)
		end
	end
	return p, tilt, pose, snap
end

---------------------------------------------------------------- somebody plays it
-- what it holds: the toy they play with (s.Game while they do: At = where it is, Mode = Down, Up, Hide or Caught)
local function held(s, kind, at)
	local e, c = s.Game, s.Kid
	if e and e.Kind == "Hand" and e.Name == kind then
		local dir = flat(at - s.Hitbox.Position).Unit
		if not s.Pilot and dir:Dot(c.Want) < 0.85 then c.Want, c.To = dir, s:Horizon(dir, HALF) end
		return e
	end
	local pos = e and e.Kind == "Hand" and e.Pos
	e, c = game_(s, "Hand", at)
	e.Name, e.At, e.Pos, e.Mode, e.ModeAt, e.High = kind, at, pos or at, "Up", s.At, 30
	e.Toy, e.Look, e.Puff, e.Turn = toy(s, kind), -c.Dir, 0, 0
	return e
end
local function mode(s, e, name)
	if e.Mode ~= name then e.Mode, e.ModeAt = name, s.At end
end

function Show.On.Room(s, dir)
	if not dir then
		if s.Bed then s.Bed.Gone = s.At end
		away(s)
		return
	end
	local c = kid(s, flat(dir).Unit)
	if c.Sets then c.Sets, c.T0 = nil, s.At end
	s.Bed = { T0 = s.At, No = 1, Dir = c.Dir, Leaf = 0 }
	local out = s.Hitbox.Position + c.Dir * 40
	held(s, s.A.Pilot.Toys[1], s:Ground(out.X, out.Z))
end

local CALLS = { Car = { "PlayCar", 0.7 }, Plane = { "PlayFly", 0.9 } }
function Show.On.Toy(s, kind, at, n)
	if not s.Kid then return end
	local e = held(s, kind, at)
	e.At = at
	mode(s, e, "Down")
	local call = CALLS[kind]
	if call and s.At >= (e.Call or 0) then
		e.Call = s.At + call[2]
		s:Sound(call[1], at)
		if kind == "Car" and n > 0 then s:Sound("PlayHonk", at) end
	end
	if n > 0 then
		s:Ring(at, s.A.Pilot.Wide[kind] * 0.6, 0.3, n >= 5 and GOLD or CREAM, 1.6)
		s:Spark(at + UP * 3, math.min(n, 6), GOLD, 3)
		s:Shake(0.25, 0.12, at)
	end
end
function Show.On.Up(s, at)
	local e, R = s.Game, s.Bed
	if not (R and e and e.Kind == "Hand") then return end
	e.At = at
	-- (somebody is coming: it lies down and sleeps)
	mode(s, e, R.Door and "Hide" or "Up")
	if R.Door then s:Sound("PlayBlock", at, { Speed = 1.3, Volume = 0.5 }) end
end
function Show.On.Steps(s, secs)
	local R, P = s.Bed, s.A.Pilot
	if not R then return end
	R.Door, R.Seen = s.At + secs, nil
	for i = 1, P.Steps do
		s:Later(secs - (P.Steps + 1 - i) * P.Step, function()
			if s.Bed ~= R or R.Gone then return end
			R.Step = i
			local at = R.At or s.Hitbox.Position
			s:Sound("PlayStomp", at, { Speed = 0.9 + 0.08 * i, Volume = 0.35 + 0.2 * i })
			s:Shake(0.1 + 0.1 * i, 0.14, s.Hitbox.Position)
		end)
	end
	s:Later(secs, function()
		if s.Bed ~= R or R.Gone then return end
		s:Sound("DoorOpen", s.Hitbox.Position, { Speed = 0.7 })
		local e = s.Game
		if e and e.Kind == "Hand" and e.Mode == "Up" then mode(s, e, "Hide") end
	end)
end
function Show.On.Look(s, seen)
	local e, R = s.Game, s.Bed
	if not (R and e and e.Kind == "Hand") then return end
	R.Seen, R.SeenAt = seen, s.At
	mode(s, e, seen == 1 and "Caught" or "Hide")
	if seen == 1 then s:Sound("PlayPeek", s.Hitbox.Position, { Speed = 0.8 }) end
end

-- the other hand tips the whole box out
function Show.On.Box(s, at, n, row)
	local P = s.A.Pilot
	local T = { T0 = s.At, At = at, Toys = {}, Chest = toy(s, "Chest"), Hand = s:Actor("Hand", 1 / s.Scale), Pose = table.clone(POSE.Hold) }
	if s.Tip then
		for _, x in ipairs(s.Tip.Toys) do table.insert(s.Old, { A = x.A, T0 = s.At }) end
		s:Free(s.Tip.Chest) s:Free(s.Tip.Hand)
	end
	s.Tip = T
	local in_ = s.Game and s.Game.Name
	local names = { "Block1", "Block2", "Block3" }
	for _, name in ipairs(P.Toys) do if name ~= in_ then table.insert(names, 2, name) end end
	for i = 1, n do
		local a = i * 2.4 + at.X
		local out = i == 1 and 0 or P.BoxRadius * (0.45 + 0.4 * (i % 2))
		local to = s:Ground(at.X + cos(a) * out, at.Z + sin(a) * out)
		local name = names[(i - 1) % #names + 1]
		local lands_ = P.Tip + (i - 1) * P.Rain
		table.insert(T.Toys, { A = toy(s, name), To = to, T1 = lands_, Spin = V3(a * 3, a * 5, a * 2), Lie = name:sub(1, 5) == "Block" and 0 or ({ 0, 180, 90 })[i % 3 + 1] })
		s:Later(lands_, function()
			s:Sound(i % 2 == 0 and "PlayBlock" or "PlayCrash", to, { Speed = 0.8 + i * 0.1 })
			s:Shake(0.45, 0.2, to)
			lands(s, to, 9, BITS[(i - 1) % 4 + 1], 3)
			s:Burst(to + UP * 2, BITS, 4, { Speed = 20, Up = 1.6, Size = 1.2, Life = 0.6, Ground = to.Y, Spread = 4 })
		end)
	end
	s:Sound("PlayWhee", at, { Speed = 0.9 })
	s:Later(P.Tip + n * P.Rain, function()
		s:Ring(at, P.BoxRadius * 1.3, 0.5, GOLD, 4)
		giggle(s, at)
		if row > 0 and row % P.Days == 0 and s:Screen() then
			s:Sound("PlayDoodle")
			Crayon.Draw()
		end
	end)
end
local function tipping(s, T, now)
	local P, dir = s.A.Pilot, s.Kid and s.Kid.Dir or T.Dir
	T.Dir = dir
	local t = now - T.T0
	local last = P.Tip + #T.Toys * P.Rain
	local over = T.At + UP * 37 + dir * 5
	local u = smooth(t / 0.3)
	local p = over + (dir * 60 + UP * 50) * (1 - u) + (dir * 50 + UP * 60) * smooth((t - last - 0.1) / 0.5)
	local turn = 155 * smooth((t - 0.26) / 0.2)
	local shake = turn > 100 and t < last and 1.6 * sin(t * 42) or 0
	local face = CFrame.lookAt(p + UP * shake, p + UP * shake - dir)
	local chest = face * ANG(rad(-turn), 0, 0) * CF(0, -6, 0)
	if T.Chest then T.Chest.CF, T.Chest.Size = chest, math.min(0.4 + t * 4, 1) end
	if T.Hand then
		T.Hand.CF = face * CF(9, 4, 3) * ANG(rad(-turn * 0.25), 0, 0)
		T.Hand.Groups.Arm.CF = ANG(rad(turn * 0.25 - 20), 0, 0)
	end
	for _, x in ipairs(T.Toys) do
		if x.A then
			local t0 = x.T1 - 0.34
			if t < t0 then
				x.A.CF, x.A.Size = CF(p - UP * 2), 0.01
			else
				local k = math.clamp((t - t0) / 0.34, 0, 1)
				local hop = k == 1 and math.max(0, sin(math.min((t - x.T1) / 0.24, 1) * math.pi)) * 3 or 0
				local from = p - UP * 3
				local q = from:Lerp(x.To, k)
				q = V3(q.X, from.Y + (x.To.Y - from.Y) * k * k + hop, q.Z)
				local r = x.Spin * (1 - k)
				x.A.CF = CF(q) * ANG(r.X, x.Spin.Y + r.Y, r.Z)
				x.A.Size = math.min(0.4 + k, 1)
			end
		end
	end
	if t > last + 0.55 and not T.Out then
		T.Out = true
		for _, x in ipairs(T.Toys) do table.insert(s.Old, { A = x.A, T0 = now }) end
		T.Toys = {}
		T.Left = now + 0.4
	end
	if T.Out and now > T.Left then
		s:Free(T.Chest) s:Free(T.Hand)
		s.Tip = nil
	end
end

function PLAY.Hand(s, e)
	local now, P = s.At, s.A.Pilot
	local dt = math.clamp(now - (e.Last or now), 0, 0.1)
	e.Last = now
	local was = e.Pos
	if s.Pilot then
		e.Pos = e.At
	else
		local d = e.At - e.Pos
		e.Pos += d * math.min(1, math.max(P.Speed * 1.2 * dt / math.max(d.Magnitude, 0.01), 1 - math.exp(-7 * dt)))
		e.Pos = V3(e.Pos.X, s:Ground(e.Pos.X, e.Pos.Z).Y, e.Pos.Z)
	end
	local v = dt > 0 and flat(e.Pos - was) / dt or Vector3.zero
	e.V = (e.V or v):Lerp(v, 1 - math.exp(-14 * dt))
	if e.V.Magnitude > 5 then
		local look = e.Look:Lerp(e.V.Unit, 1 - math.exp(-11 * dt))
		e.Turn += (math.clamp(e.Look:Cross(e.V.Unit).Y * 60, -38, 38) - e.Turn) * (1 - math.exp(-9 * dt))
		if look.Magnitude > 0.1 then e.Look = look.Unit end
	else
		e.Turn *= math.exp(-6 * dt)
	end
	local m, since = e.Mode, now - e.ModeAt
	local want = m == "Down" and (e.Name == "Plane" and 5 or 0) or m == "Hide" and 0 or m == "Caught" and 13 or 8
	e.High += (want - e.High) * (1 - math.exp(-(m == "Up" and 9 or 22) * dt))
	local p, wob = e.Pos + UP * e.High, V3(0, 0, 0)
	if m == "Down" then
		if e.Name == "Dino" then
			local k = since / P.Beat
			p += UP * 7 * math.abs(sin(k * math.pi))
			if math.floor(k) > (e.Hops or 0) then
				s:Sound("PlayStomp", e.Pos, { Volume = 0.5 })
				if math.floor(k) % 4 == 1 then s:Sound("PlayRawr", e.Pos) end
				lands(s, e.Pos, 7, ORANGE, 3)
				s.Game.Rawr = now
			end
			e.Hops = math.floor(k)
			wob = V3(10 * sin(k * math.pi * 2), 0, 5 * sin(now * 12))
		else
			p += UP * math.abs(sin(now * 17)) * 0.5
			wob = V3(0, 4 * sin(now * 13), e.Name == "Plane" and -e.Turn or 3 * sin(now * 9))
			if now > e.Puff then
				e.Puff = now + 0.08
				s:Dust(e.Pos - e.Look * 9 + UP * 0.8, 1, DUST, e.Name == "Plane" and 3 or 4)
			end
		end
	else
		e.Hops = 0
		if m == "Caught" then wob = V3(0, 0, 3 * sin(now * 38)) end
	end
	local a = e.Toy
	if a then
		a.CF = CFrame.lookAt(p, p + e.Look) * ANG(rad(wob.X), rad(wob.Y), rad(wob.Z))
		local size = m == "Hide" and 0.3 or 1
		e.Size = (e.Size or 0.3) + (size - (e.Size or 0.3)) * (1 - math.exp(-20 * dt))
		a.Size = e.Size
		if a.Groups.Jaw then a.Groups.Jaw.CF = ANG(rad(-34) * math.max(0, 1 - (now - (e.Rawr or 0)) / 0.3), 0, 0) end
		if a.Groups.Prop then a.Groups.Prop.CF = ANG(0, 0, now * (m == "Down" and 31 or 9)) end
	end
	if m == "Hide" then
		-- flat on the floor over it, fast asleep
		local k = smooth(since / 0.14)
		return (p + UP * GRIP[e.Name]):Lerp(e.Pos + UP * (-6.2 + 0.5 * sin(now * 2.6)) + s.Kid.Dir * 14, k), 0, "Flat", 34
	end
	return p + UP * GRIP[e.Name] + (e.Name == "Plane" and UP or s.Kid.Dir) * 4, m == "Caught" and -12 or wob.X * 0.3, "Hold", nil, e.Name == "Plane" and m == "Down" and -e.Turn * 0.6 or 0
end

-- the door, and what its light does
local function room(s, c, dt, now)
	local R, P = s.Bed, s.A.Pilot
	local f = 1 / s.Scale
	R.Actor, R.Ray = R.Actor or s:Actor("Door", f), R.Ray or s:Actor("Ray", f)
	local up = smooth((now - R.T0) / RISES)
	if R.Gone then
		up = 1 - smooth((now - R.Gone) / 0.6)
		if now - R.Gone > 0.6 then
			s:Free(R.Actor) s:Free(R.Ray)
			s.Bed, c.Mood, c.Shut, c.Eye = nil, nil, nil, nil
			return
		end
	end
	local open, leaf = false, 0
	if R.Door then
		local left = R.Door - now
		if left > 0 then leaf = 6 * math.ceil(math.max(P.Steps * P.Step - left, 0) / P.Step) + 2 * math.abs(sin(now * 21))
		elseif left > -P.Look then open, leaf = true, 104
		else
			-- they have gone: the next toy
			s:Sound("DoorSlam", s.Hitbox.Position, { Speed = 1.1, Volume = 0.5 })
			R.Door, R.Seen = nil, nil
			R.No = R.No % #P.Toys + 1
			local e = s.Game
			if e and e.Kind == "Hand" then held(s, P.Toys[R.No], e.At) end
		end
	end
	R.Leaf += (leaf - R.Leaf) * (1 - math.exp(-(open and 16 or 20) * dt))
	local dir = ANG(0, rad(ASIDE), 0) * c.Dir
	local y = s:Ground(s.Hitbox.Position.X + c.Dir.X * 30, s.Hitbox.Position.Z + c.Dir.Z * 30).Y -- (the lane, not the wall it may stand on)
	local at = s.Hitbox.Position + dir * DOOR
	R.At = V3(at.X, y, at.Z)
	local D = R.Actor
	if D then
		D.CF = CFrame.lookAt(R.At, R.At - dir) + UP * (-122 * (1 - up) - 4)
		D.Groups.Leaf.CF = ANG(0, rad(R.Leaf), 0)
		local no = R.Seen == 1 and sin(now * 9) * 16 or 0
		D.Groups.Who.CF = CF(0, open and 1.2 * math.abs(sin(now * 5)) or 0, 0)
		D.Groups.Nod.CF = ANG(0, rad(no), rad(R.Seen == 1 and 0 or 7 * sin(now * 2.4)))
	end
	if R.Ray then
		local g0 = s.Hitbox.Position + dir * 200
		R.Ray.CF = R.Leaf > 1.5 and CFrame.lookAt(V3(g0.X, y, g0.Z), V3(g0.X, y, g0.Z) - dir) or nil
		for i = 1, 7 do -- (the outer ones come out from under the grass as the door opens: seven on top of one another are a plank, not light)
			local out = math.abs(i - 4)
			R.Ray.Groups["R" .. i].CF = R.Leaf > out * 20 and ANG(0, rad((i - 4) * 2.4 * math.min(R.Leaf / 100, 1)), 0) or CF(0, -60, 0)
		end
	end
	-- its face
	local e = s.Game
	local hiding = e and e.Kind == "Hand" and e.Mode == "Hide"
	c.Shut = hiding or nil
	c.Mood = hiding and "Smile" or R.Door and "Ooh" or s.Tip and "Smile" or "Tongue"
	c.Eye = R.Door and not hiding and R.At + UP * 60 or nil
end

---------------------------------------------------------------- every frame
local MOOD = { Car = "Ooh", Dino = "Smile", Plane = "Ooh", Poke = "Tongue", Tower = "Tongue" }

local function child(s, c, dt, now)
	-- round the table on its knees
	local ang = math.atan2(c.Dir:Cross(c.To).Y, c.Dir:Dot(c.To))
	local step = math.clamp(ang, -dt * 1.1, dt * 1.1)
	if math.abs(ang) > 0.01 then c.Dir = (CFrame.Angles(0, step, 0) * c.Dir).Unit end
	local shuffle = math.min(math.abs(ang) * 4, 1)
	-- (somebody plays it: a little to the side, there is a door beside it now)
	c.Aside = (c.Aside or 0) + ((s.Bed and not s.Bed.Gone and BEDSIDE or 0) - (c.Aside or 0)) * (1 - math.exp(-3.5 * dt))
	local out = ANG(0, rad(c.Aside), 0) * c.Dir
	local base = s.Hitbox.Position + out * FAR
	local y0 = s:Floor(0, 0).Y
	-- up: only the eyes first, and then the whole face
	local t = now - c.T0
	local low = t < RISES * 0.45 and -96 + 58 * smooth(t / (RISES * 0.45)) or -38 + 32 * smooth((t - RISES * 0.8) / 0.35)
	if c.Sets then
		low -= 96 * smooth((now - c.Sets) / RISES)
		if now - c.Sets > RISES then return false end
	end
	local e = s.Game
	local et = e and now - e.T0 or 0
	local laugh = e and e.Kind == "Tower" and et > s.A.Lead + 3 * s.A.Block + s.A.Flick
	local mood = t < RISES * 1.1 and "Ooh" or c.Mood or laugh and "Smile" or e and MOOD[e.Kind] or "Smile"
	local root = CFrame.lookAt(V3(base.X, y0 + low + math.abs(sin(now * 9)) * 3 * shuffle, base.Z), V3(base.X, y0 + low + math.abs(sin(now * 9)) * 3 * shuffle, base.Z) - out)
	c.Root = root
	local F = c.Face
	if F then
		F.CF, F.Size = root, FACE
		local g = F.Groups
		local to = (root * CF(0, 37, -25)):PointToObjectSpace(c.Eye or c.P)
		local side, up = math.clamp(to.X / 60, -1, 1), math.clamp(to.Y / 60, -1, 1)
		if t < RISES * 1.1 then side, up = sin(t * 9) * 0.9, 0 end
		c.Side = (c.Side or 0) + (side - (c.Side or 0)) * math.min(dt * 9, 1)
		c.Up = (c.Up or 0) + (up - (c.Up or 0)) * math.min(dt * 9, 1)
		g.Look.CF = CF(c.Side * 5, c.Up * 5, 0)
		g.Nod.CF = CF(0, laugh and 3 * math.abs(sin(now * 11)) or 0, 0) * ANG(rad(2) * c.Up, rad(-7) * c.Side, rad(3) * sin(now * 1.1) + rad(laugh and 4 * sin(now * 11) or 0))
		if now > c.Blink + 2.7 then c.Blink = now end
		local shut = now - c.Blink < 0.13 or laugh or c.Shut
		g.Lids.CF = CF(0, 0, shut and -10.6 or 0)
		g.Brows.CF = CF(0, mood == "Ooh" and 5 or mood == "Tongue" and -2.6 or laugh and 4 or 0, 0)
		for _, n in ipairs({ "Smile", "Ooh", "Tongue" }) do g[n].CF = CF(0, 0, n == mood and 0 or 12) end
	end
	return true
end

local function reaches(s, c, dt, now)
	local e = s.Game
	local p, tilt, pose, snap, bank
	if e and not c.Sets then
		p, tilt, pose, snap, bank = PLAY[e.Kind](s, e, now - e.T0)
	else
		local rest = s.Hitbox.Position + c.Dir * (c.Sets and 150 or 62) + UP * (HOVER + 2 * sin(now * 2) + (c.Sets and 70 or 0))
		p, tilt, pose = c.P:Lerp(rest, math.min(dt * 4.5, 1)), 4, "Open"
	end
	c.P = p
	c.Tilt += (tilt - c.Tilt) * math.min(dt * 22, 1)
	c.Bank = (c.Bank or 0) + ((bank or 0) - (c.Bank or 0)) * math.min(dt * 12, 1)
	local H = c.Hand
	if not H then return end
	H.CF = CFrame.lookAt(p, p - c.Dir) * ANG(rad(c.Tilt), 0, rad(c.Bank))
	local want, g = POSE[pose], H.Groups
	for i, n in ipairs(JOINTS) do
		c.Pose[n] += (want[n] - c.Pose[n]) * math.min(dt * (snap or 20), 1)
		g[n].CF = ANG(rad(c.Pose[n] + (pose == "Open" and 7 * sin(now * 5 + i) or 0)), 0, 0)
	end
	c.Pose.Thumb += (want.Thumb - c.Pose.Thumb) * math.min(dt * 20, 1)
	g.Thumb.CF = ANG(0, 0, rad(-c.Pose.Thumb))
	-- shoulder, elbow, wrist
	local wrist = H.CF * V3(0, 12, 7)
	local shoulder = (c.Root * CF(s.Bed and -80 or 58, 8, 20)).Position -- (played: the arm between its face and the door)
	local d = wrist - shoulder
	local far = math.min(d.Magnitude, UPPER + FORE - 2)
	local along = (UPPER * UPPER + far * far - FORE * FORE) / (2 * far)
	local high = math.sqrt(math.max(UPPER * UPPER - along * along, 0))
	local way = d.Unit
	local up = (UP - way * way.Y).Unit
	local elbow = shoulder + way * along + up * high
	if c.Upper then c.Upper.CF = CFrame.lookAt(shoulder, shoulder - (elbow - shoulder)) end
	g.Arm.CF = H.CF.Rotation:Inverse() * CFrame.lookAt(wrist, wrist - (elbow - wrist)).Rotation
end

function Show.Setup(s)
	s.Old = {}
end

function Show.Step(s, dt, now)
	local c = s.Kid
	if c then
		if child(s, c, dt, now) then
			reaches(s, c, dt, now)
			s.Big = { At = c.Root.Position + UP * 50, R = 90 }
		else
			s:Free(c.Face) s:Free(c.Hand) s:Free(c.Upper)
			s:Horizon()
			s.Kid, s.Big, c = nil, nil, nil
		end
	end
	-- toys it has done with
	if s.Bed and c then room(s, c, dt, now) end
	if s.Tip then tipping(s, s.Tip, now) end
	local e = s.Game
	if e and e.Kind ~= "Tower" and s.Tower then
		for _, b in ipairs(s.Tower) do table.insert(s.Old, { A = b, T0 = now }) end
		s.Tower = nil
	end
	if e and e.Kind == "Tower" then s.Tower = e.Blocks end
	for i = #s.Old, 1, -1 do
		local o = s.Old[i]
		local u = (now - o.T0) / 0.22
		if u >= 1 or not o.A then
			s:Free(o.A)
			table.remove(s.Old, i)
		else
			o.A.Size = 1 - u
		end
	end

	-- on the turret: the small hand does what the big one does
	local G, f = s.Groups, s.Scale
	local want = V3(0, 0.55 + 0.1 * sin(now * 2), 0)
	if c and e then
		local from = G.Head.World:PointToObjectSpace(c.P)
		want = V3(math.clamp(from.X / 60, -1, 1) * 1.1, math.clamp(from.Y / 40, 0, 1) * 0.75, math.clamp((from.Z + 40) / 60, -1, 1) * 0.8)
	end
	s.Small = (s.Small or want):Lerp(want, math.min(dt * 16, 1))
	G.Cloud.CF = CF(s.Small.X * 0.3 * f, 0.07 * sin(now * 1.4) * f, 0)
	G.Hand.CF = CF(s.Small * f) * ANG(rad(6) * sin(now * 3), 0, 0)
	s:Reach("Sleeve", G.Hand.World * V3(0, 0.96 * f, 0.36 * f), G.Cloud.World.Position, 2.2)
	for i = 1, 3 do
		local g = G["Toy" .. i]
		local hop = math.max(0, sin(now * (3 + i * 0.7) + i * 2))
		g.CF = CF(0, 0.1 * hop * f * (e and 1.8 or 1), 0) * ANG(0, 0, rad(e and 9 or 4) * sin(now * 5 + i))
	end
end

function Show.Cleanup(s)
	local c = s.Kid
	if c then s:Free(c.Face) s:Free(c.Hand) s:Free(c.Upper) end
	if s.Game then
		s:Free(s.Game.Toy)
		for _, b in ipairs(s.Game.Blocks or {}) do s:Free(b) end
	end
	for _, b in ipairs(s.Tower or {}) do s:Free(b) end
	for _, o in ipairs(s.Old) do s:Free(o.A) end
	if s.Bed then s:Free(s.Bed.Actor) s:Free(s.Bed.Ray) end
	if s.Tip then
		s:Free(s.Tip.Chest) s:Free(s.Tip.Hand)
		for _, x in ipairs(s.Tip.Toys) do s:Free(x.A) end
	end
	s.Kid, s.Game, s.Tower, s.Bed, s.Tip = nil, nil, nil, nil, nil
	table.clear(s.Old)
end

return Show
