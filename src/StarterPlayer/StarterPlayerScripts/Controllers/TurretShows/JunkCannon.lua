-- The Junk Cannon: the bag gives a squeeze, a piece of junk pops up in it and down the pipe, the trumpet swells and blows it out. It
-- tumbles into the crowd and bounces on, every kind in its own way. What was yours trails cubes in the colour of its rarity; an
-- Epic or rarer one is a bomb with its fuse lit.
-- From the act (Services.Acts.JunkCannon): Fire(what it is, the item's id or false, from, where it comes down each time, seconds in the
--   barrel, seconds in the air, seconds between two bounces). State Full: how many items are waiting (0 to 4).
local Shared = game:GetService("ReplicatedStorage").Shared
local ItemCatalog = require(Shared.Util.ItemCatalog)
local Rarities = require(Shared.Data.Rarities)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local UP = Vector3.yAxis
local hex = Color3.fromHex
local RED, DARK, STEEL, INK, WHITE, GOLD = hex("d9483b"), hex("343b48"), hex("cfd8e6"), hex("2b2a33"), hex("fbf6ea"), hex("f0bd4a")
local STONE, STONE2, BLUE, WOOD, SPARK = hex("b3afa6"), hex("8d8a82"), hex("3f78c4"), hex("c99a62"), hex("ffd23a")
local SMOKE, SOOT, FIRE, DUST = hex("e9e4d8"), hex("55525c"), hex("ff8a2b"), hex("d9ccb0")

local Show = { On = {}, Props = {} }

-- all of them about 1 in radius
function Show.Props.Boot(k)
	k:Box(nil, "Leg", 0.4, 0.4, 0, 0.8, 1.2, 0.85, RED)
	k:Box(nil, "Cuff", 0.4, 1, 0, 0.95, 0.28, 1, WHITE)
	k:Box(nil, "Foot", -0.15, -0.35, 0, 1.75, 0.75, 0.85, RED)
	k:Box(nil, "Sole", -0.12, -0.8, 0, 1.95, 0.24, 1, INK)
end
function Show.Props.Pan(k)
	k:Disc(nil, "Pan", 0, 0, 0, 1.9, 0.42, DARK)
	k:Disc(nil, "Inside", 0, 0.2, 0, 1.5, 0.1, STEEL)
	k:Box(nil, "Grip", 1.45, 0, 0, 1.3, 0.24, 0.36, WOOD)
end
function Show.Props.Clock(k)
	k:Disc(nil, "Case", 0, 0, 0, 1.8, 0.75, BLUE, { axis = "Z" })
	k:Disc(nil, "Dial", 0, 0, 0, 1.4, 0.85, WHITE, { axis = "Z" })
	k:Box(nil, "Hand", 0.05, 0.22, 0, 0.16, 0.6, 0.95, INK)
	k:Box(nil, "Hand", 0.2, 0, 0, 0.5, 0.16, 0.95, INK)
	k:Ball(nil, "Bell", -0.55, 0.92, 0, 0.72, GOLD)
	k:Ball(nil, "Bell", 0.55, 0.92, 0, 0.72, GOLD)
end
function Show.Props.Pebble(k)
	k:Box(nil, "Stone", 0, 0, 0, 1.7, 1, 1.1, STONE)
	k:Box(nil, "Stone", 0.05, 0, 0, 1.1, 1.35, 1, STONE2)
	k:Box(nil, "Stone", 0, 0, 0, 1.05, 0.85, 1.6, STONE)
end
function Show.Props.Block(k)
	k:Box(nil, "Brick", -0.5, 0.48, 0, 0.94, 0.86, 1.2, STONE)
	k:Box(nil, "Brick", 0.5, 0.48, 0, 0.94, 0.86, 1.1, STONE2)
	k:Box(nil, "Brick", 0, -0.46, 0, 1.3, 0.86, 1.15, STONE)
	k:Box(nil, "Brick", 0.92, -0.46, 0, 0.5, 0.8, 1.05, STONE2)
	k:Box(nil, "Mortar", 0, 0, 0, 1.8, 1.7, 0.9, WHITE)
end
function Show.Props.Cog(k)
	k:Disc(nil, "Cog", 0, 0, 0, 1.55, 0.5, STEEL, { axis = "Z" })
	for i = 0, 2 do k:Box(nil, "Teeth", 0, 0, 0, 0.42, 2.05, 0.46, STEEL, { rz = i * 60 }) end
	k:Disc(nil, "Hub", 0, 0, 0, 0.75, 0.66, GOLD, { axis = "Z" })
end
function Show.Props.Bomb(k)
	k:Lump(nil, "Bomb", 0, 0, 0, 1.75, INK)
	k:Box(nil, "Cap", 0, 0.95, 0, 0.6, 0.3, 0.6, GOLD)
	k:Box(nil, "Fuse", 0.1, 1.25, 0, 0.16, 0.5, 0.16, WHITE, { rz = -20 })
	k:Box(nil, "Spark", 0.2, 1.55, 0, 0.42, 0.42, 0.42, FIRE, { glow = true, ry = 45 })
end

-- how big (radius in studs, at the model's size), what flies off, the sound of a bounce, how high it bounces
local KIND = {
	Boot = { Size = 1.65, Bits = { RED, WHITE }, Sound = "JunkThud", High = 3.4 },
	Pan = { Size = 1.7, Bits = { STEEL, DARK }, Sound = "JunkClang", High = 4.2 },
	Clock = { Size = 1.6, Bits = { BLUE, GOLD }, Sound = "JunkRing", High = 3.8 },
	Pebble = { Size = 1.3, Bits = { STONE, STONE2 }, Sound = "JunkThud", High = 2 },
	Block = { Size = 1.8, Bits = { STONE, WHITE }, Sound = "JunkThud", High = 2.6 },
	Cog = { Size = 1.75, Bits = { STEEL, GOLD }, Sound = "JunkClang", High = 3.6 },
	Bomb = { Size = 1.9, Bits = { INK, FIRE }, Sound = "JunkBoom", High = 0 },
}

function Show.Setup(s) s.Air, s.Puff = {}, 0 end

function Show.On.Fire(s, sort, id, _, points, load, fly, gap)
	local K = KIND[sort]
	local g = s.Groups
	if not K or not points then return end
	local item = id and ItemCatalog.Get(id)
	local own = item and Rarities.ById[item.Rarity].Color
	s:Sound("JunkLoad")
	s:Play("Load", load, function(k)
		local e = sin(k * math.pi)
		g.Bag.CF = CF(0, -0.25 * e * s.Scale, 0) * ANG(rad(-9) * e, 0, 0)
		g.Pile.CF = CF(0, (1.1 * e - 0.5 * k) * s.Scale, 0) * ANG(0, 0, rad(12) * e)
		s.Puff = 0.13 * k * k
	end, function()
		-- out it goes
		local mouth = s:Point("Barrel", 0, 2.85, -2.4)
		s:Sound("JunkFire")
		s:Dust(mouth, 6, SMOKE, 1.6)
		s:Burst(mouth, own and { own, GOLD } or { GOLD, SMOKE }, 5, { Speed = 13, Size = 0.42, Life = 0.5 })
		s:Play("Kick", 0.5, function(k)
			local e = (1 - k) ^ 2 * math.cos(k * 9)
			g.Barrel.CF = CF(0, 0, 0.7 * e * s.Scale) * ANG(rad(10) * e, 0, 0)
			g.Bag.CF = CF(0, 0.3 * math.abs(e) * s.Scale, 0.2 * e * s.Scale) * ANG(rad(12) * e, 0, 0)
			g.Pile.CF = CF(0, 0.75 * sin(math.min(k * 1.6, 1) * math.pi) * s.Scale, 0) * ANG(0, 0, rad(-10) * e)
			s.Puff = 0.13 * math.max(1 - k * 5, 0) - 0.05 * sin(k * math.pi)
		end)
	end)
	-- the way: out of the trumpet, down, and on from bounce to bounce
	local from = s:Point("Barrel", 0, 2.85, -1.9)
	local way, times, arcs = { from }, { load }, { 0 }
	for i, p in ipairs(points) do
		way[i + 1], times[i + 1] = p, load + fly + gap * (i - 1)
		arcs[i + 1] = i == 1 and s.A.High or K.High / i ^ 0.4
	end
	local n = #points
	local function down(i, p)
		local last = i >= n
		if sort == "Bomb" then
			s:Sound("JunkBoom", p)
			s:Burst(p + UP, { own or FIRE, FIRE, SPARK }, 15, { Speed = 24, Size = 0.85, Ground = p.Y })
			s:Dust(p + UP, 9, SOOT, 2.8)
			s:Ring(p, s.A.Sorts.Bomb.Radius, 0.35, own or FIRE, 1.6)
			return
		end
		s:Sound(K.Sound, p, { Speed = 1 + 0.1 * i, Volume = 1 - 0.15 * (i - 1) })
		s:Ring(p, s.A.Sorts[sort].Radius * 0.8, 0.28, own or DUST, 0.7)
		s:Dust(p, 4, DUST, 1.3)
		s:Spark(p + UP * 0.6, 4, own or SPARK, 1.2)
		s:Burst(p + UP * 0.5, last and { own or K.Bits[1], K.Bits[1], K.Bits[2] } or { K.Bits[1] }, last and 9 or 3,
			{ Speed = last and 15 or 10, Size = last and 0.6 or 0.4, Ground = p.Y })
	end
	local throw = s:Throw(sort, way, times, arcs, { Radius = 1, Studs = 0.7 * s.Scale, OnLeg = function(leg, p) down(leg - 1, p) end, OnEnd = function(p) down(n, p) end })
	if throw then
		s:Later(load, function() s:Grow(throw, K.Size * s.Scale) end)
		table.insert(s.Air, { Throw = throw, Colour = own or sort == "Bomb" and SMOKE, From = s.At + load + 0.05, Next = 0 })
	end
end

function Show.Step(s, _, now)
	local g = s.Groups
	local full = (s.State.Full or 0) / 4
	-- the bag breathes, fatter the more is waiting; the junk in it rattles
	g.Bag.Size = 1 + 0.1 * full
	if not s.Plays.Load and not s.Plays.Kick then
		g.Bag.CF = ANG(0, 0, rad(2) * sin(now * 2.3))
		g.Pile.CF = CF(0, (0.12 + 0.35 * full) * math.abs(sin(now * 3.1)) * s.Scale, 0) * ANG(rad(4) * sin(now * 2.7), rad(6) * sin(now * 1.3), 0)
		g.Barrel.CF = ANG(rad(2.5) * sin(now * 1.6), 0, rad(1.5) * sin(now * 1.1))
	end
	g.Barrel.Size = 1 + s.Puff
	-- the plates look about, each where it likes
	g.EyeL.CF = ANG(0, 0, 0.9 * sin(now * 1.7) + 0.6 * sin(now * 0.6))
	g.EyeR.CF = ANG(0, 0, -1.2 * sin(now * 1.3 + 1))
	for i = #s.Air, 1, -1 do
		local a = s.Air[i]
		if a.Throw.Done then table.remove(s.Air, i) elseif a.Colour and now > a.From and now >= a.Next then
			a.Next = now + 0.06
			s:Cube(a.Throw.Last, 0.6 * s.Scale, a.Colour, 0.35)
		end
	end
end

return Show
