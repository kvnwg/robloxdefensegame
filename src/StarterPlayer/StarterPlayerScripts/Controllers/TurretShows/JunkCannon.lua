-- The Junk Cannon: the bag gives a squeeze, a piece of junk pops up in it and down the pipe, the trumpet swells and blows it out. It
-- tumbles into the crowd and bounces on, every kind in its own way. What was yours trails cubes in the colour of its rarity; an
-- Epic or rarer one is a bomb with its fuse lit.
-- From the act (Services.Acts.JunkCannon): Fire(what it is, the item's id or false, from, where it comes down each time, seconds in the
--   barrel, seconds in the air, seconds between two bounces). State Full: how many items are waiting (0 to 4).
-- With a pilot its junk lies on the lane (s.Heap): Spill, Nozzle, Salvo, Mine, Puff, Tidy, as in the act.
local Shared = game:GetService("ReplicatedStorage").Shared
local PilotMoves = require(Shared.Util.PilotMoves)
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

---------------------------------------------------------------- piloted: the heap on the lane
-- s.Heap = { [number] = a piece { Kind, Own (its colour, when it was yours), A = its actor, At = where it lies, In = in the bag, Go = where it is
-- going }, N = how many are in the bag, First = since when }
local function mouth(s) return s:Point("Barrel", 0, 2.85, -2.1) end

local function piece(s, i: number)
	s.Heap = s.Heap or { N = 0 }
	local c = s.Heap[i]
	if not c then
		c = { Kind = s.A.Trash[i % #s.A.Trash + 1], At = s.Hitbox.Position }
		s.Heap[i] = c
	end
	return c
end

local function become(s, c, kind, id)
	local item = id and ItemCatalog.Get(id)
	if c.A and kind ~= c.Kind then s:Free(c.A) c.A = nil end
	c.Kind, c.Own = KIND[kind] and kind or "Boot", item and Rarities.ById[item.Rarity].Color or nil
end

-- as it lies there: each its own way round
local function lying(s, c, i: number)
	local up = KIND[c.Kind].Size * s.Scale * 0.52
	return CF(c.At + V3(0, up, 0)) * ANG(0, i * 2.4, 0) * ANG(rad(18) * sin(i * 1.7), 0, rad(24) * sin(i * 2.9))
end

-- through the air to `mid`, and on to `at`, where it lies then
local function throw(s, i: number, from, mid, at, wait: number, fly: number, lie: number, high: number)
	local c = piece(s, i)
	c.In, c.At = false, at
	c.Go = { T = s.At + wait, Fly = fly, Lie = lie, From = from, Mid = mid, High = high }
end

function Show.Suck(s, i: number)
	local c = piece(s, i)
	if c.In or c.Go and c.Go.Into then return false end
	c.Go = { Into = true, T = s.At, From = c.A and c.A.CF and c.A.CF.Position or c.At }
	return true
end

-- down the pipe: the bag swallows
local function plop(s, c)
	local H = s.Heap
	c.In, c.Go = true, nil
	H.N += 1
	H.First = H.First or s.At
	s:Sound("JunkLoad", nil, { Speed = 0.85 + 0.06 * H.N })
	s:Play("Plop", 0.16, function(k) s.Gulp = 0.12 * sin(k * math.pi) end, function() s.Gulp = 0 end)
end

-- everything in the list comes out at once
function Show.Salvo(s, list, at, spots, wide: number, sneeze)
	local P, n = s.A.Pilot, #list
	local from = mouth(s)
	for j, i in ipairs(list) do
		local dx, dz = PilotMoves.Scatter(j, n, wide * 0.85)
		local mid = s:Ground(at.X + dx, at.Z + dz)
		throw(s, i, from, mid, spots[j] or mid, 0, P.Fly + P.Ripple * (j - 1) / math.max(n - 1, 1), P.Lie, P.High * (0.8 + 0.4 * ((i * 0.618) % 1)))
	end
	local H = s.Heap
	if H then H.N, H.First = 0, nil end
	s.Draw = nil
	local much = n / P.Pieces
	s:Sound("JunkFire", nil, { Speed = 1.15 - 0.4 * much, Volume = 0.8 + 0.4 * much })
	s:Dust(from, 5 + math.floor(8 * much), SMOKE, 1.6 + 1.2 * much)
	s:Burst(from, { GOLD, SMOKE, RED }, 5 + math.floor(9 * much), { Speed = 14 + 12 * much, Size = 0.45, Life = 0.5 })
	s:Play("Kick", 0.5 + 0.25 * much, function(k)
		local g, e = s.Groups, (1 - k) ^ 2 * math.cos(k * 9) * (1 + 1.1 * much)
		g.Barrel.CF = CF(0, 0, 0.7 * e * s.Scale) * ANG(rad(10) * e, 0, 0)
		g.Bag.CF = CF(0, 0.3 * math.abs(e) * s.Scale, 0.2 * e * s.Scale) * ANG(rad(12) * e, 0, sneeze and rad(14) * e or 0)
		g.Pile.CF = CF(0, 0.75 * sin(math.min(k * 1.6, 1) * math.pi) * s.Scale, 0) * ANG(0, 0, rad(-10) * e)
		s.Puff = 0.2 * much * math.max(1 - k * 4, 0) - 0.05 * sin(k * math.pi)
	end)
	s:Later(P.Fly, function()
		s:Sound(n >= P.Enough and "JunkBoom" or "JunkThud", at, { Volume = 0.6 + 0.4 * much })
		s:Ring(at, wide, 0.35, DUST, 0.8 + much)
		s:Dust(at, 5 + math.floor(7 * much), DUST, 1.6 + much)
		if n >= P.Enough then s:Shake(0.25, 0.25, at) end
	end)
end

function Show.On.Spill(s, sorts, ids, spots, seconds)
	Show.On.Tidy(s, true)
	local from = mouth(s)
	for i, kind in ipairs(sorts) do
		become(s, piece(s, i), kind, ids[i])
		throw(s, i, from, spots[i], spots[i], 0, seconds * (0.7 + 0.3 * i / #sorts), 0.01, 4)
	end
	-- (it coughs them up)
	s:Sound("LeapWhoosh")
	s:Dust(from, 5, SMOKE, 1.4)
	s:Play("Kick", 0.6, function(k)
		s.Groups.Bag.CF = ANG(rad(-22) * sin(k * math.pi), 0, 0)
		s.Groups.Pile.CF = CF(0, 0.9 * sin(k * math.pi) * s.Scale, 0)
		s.Puff = 0.14 * (1 - k) * math.abs(sin(k * 12))
	end)
end

function Show.On.Nozzle(s, at, new)
	s.Draw = { At = at, Till = s.At + 0.6 }
	for _, i in ipairs(new) do Show.Suck(s, i) end
end

function Show.On.Salvo(s, list, at, spots, wide, sneeze) Show.Salvo(s, list, at, spots, wide, sneeze) end

function Show.On.Mine(s, i, kind, id) become(s, piece(s, i), kind, id) end

function Show.On.Puff(s)
	s.Draw = nil
	s:Sound("DicePuff", nil, { Speed = 1.3 })
	s:Dust(mouth(s), 3, SMOKE, 1)
	s:Play("Kick", 0.4, function(k) s.Groups.Barrel.CF = ANG(rad(-14) * sin(k * math.pi), 0, 0) end)
end

function Show.On.Tidy(s, quiet)
	local H = s.Heap
	s.Heap, s.Draw = nil, nil
	if not H then return end
	for i = 1, 12 do
		local c = H[i]
		if c and c.A then
			local a = c.A
			if quiet or not a.CF then s:Free(a) continue end
			local cf, size = a.CF, a.Size
			s:Play("Tidy" .. i, 0.25 + 0.03 * i, function(k)
				a.CF, a.Size = cf + V3(0, 1.5 * sin(k * math.pi), 0), size * (1 - k * k)
			end, function() s:Free(a) end)
		end
	end
end

-- what lies, flies and is drawn in, every frame
local function heap(s, H, now)
	local P = s.A.Pilot
	for i = 1, P.Pieces do
		local c = H[i]
		if not c then continue end
		local K, go = KIND[c.Kind], c.Go
		local size = K.Size * s.Scale
		local cf
		if c.In then
			cf = nil
		elseif not go then
			cf = lying(s, c, i)
			if s.Draw and (s.Draw.At - c.At).Magnitude < P.Nozzle * 1.5 then -- (it stirs as the trumpet comes near)
				cf = cf * CF(0, 0.25 * math.abs(sin(now * 14 + i)), 0) * ANG(0.2 * sin(now * 21 + i), 0, 0.2 * sin(now * 17 + i * 2))
			end
		elseif go.Into then
			local k = (now - go.T) / P.Draw
			if k >= 1 then
				plop(s, c)
			else
				local e, to = k * k * (3 - 2 * k), mouth(s)
				local side = V3(math.cos(k * 9 + i), 0.6 + sin(k * 9 + i), sin(k * 9 + i)) * (2.2 * sin(k * math.pi))
				cf = CF(go.From:Lerp(to, e) + side) * ANG(k * 11, i, k * 9)
				size *= 1 - 0.6 * k * k
			end
		else
			local t = now - go.T
			if t < go.Fly then
				local k = math.max(t, 0) / go.Fly
				cf = CF(go.From:Lerp(go.Mid, k) + V3(0, 4 * go.High * k * (1 - k), 0)) * ANG(k * 9, i, k * 7)
				size *= 0.35 + 0.65 * math.min(k * 2.2, 1)
			else
				if not go.Hit then
					go.Hit = true
					s:Sound(K.Sound, go.Mid, { Volume = 0.6, Speed = 0.95 + 0.03 * i })
					s:Burst(go.Mid + UP * 0.5, { c.Own or K.Bits[1], K.Bits[2] }, 4, { Speed = 12, Size = 0.45, Ground = go.Mid.Y })
				end
				local k = math.min((t - go.Fly) / go.Lie, 1)
				local rest = lying(s, c, i)
				cf = CF(go.Mid:Lerp(c.At, k) + V3(0, rest.Position.Y - c.At.Y + 3 * K.High * k * (1 - k), 0)) * rest.Rotation * ANG((1 - k) * 7, 0, (1 - k) * 5)
				if k >= 1 then c.Go = nil end
			end
		end
		if cf and not c.A then c.A = s:Actor(c.Kind, size / s.Scale) end
		if c.A then
			c.A.CF, c.A.Size = cf, size
			if cf and go and c.Own and now >= (c.Trail or 0) then
				c.Trail = now + 0.07
				s:Cube(cf.Position, 0.55 * s.Scale, c.Own, 0.3)
			end
		end
	end
	-- the draught: dust and grass are drawn up with it
	local D = s.Draw
	if D and now < D.Till then
		local to = mouth(s)
		s:Beam("Draught", to, D.At + UP * 0.4, 2.2 * s.Scale, P.Nozzle * 1.7, WHITE, 0.72)
		if now >= (s.Mote or 0) then
			s.Mote = now + 0.035
			local a, r = now * 40 % (2 * math.pi), P.Nozzle * (0.25 + 0.75 * math.random())
			local at = D.At + V3(math.cos(a) * r, 0.4, sin(a) * r)
			s:Cube(at, 0.38, math.random() < 0.5 and DUST or hex("9cc659"), 0.32, { V = (to - at) / 0.32, Spin = 3 })
		end
	else
		s:Beam("Draught")
	end
end

function Show.Step(s, _, now)
	local g = s.Groups
	local H = s.Heap
	if H then heap(s, H, now) elseif s.Beams and s.Beams.Draught then s:Beam("Draught") end
	local full = H and 1.6 * H.N / s.A.Pilot.Pieces or (s.State.Full or 0) / 4
	local itch = H and H.First and math.max(now - H.First - s.A.Pilot.Itch, 0) or 0
	local drawn = s.Draw and now < s.Draw.Till
	-- the bag breathes, fatter the more is waiting; the junk in it rattles
	g.Bag.Size = 1 + (H and 0.24 or 0.1) * full + (s.Gulp or 0)
	if itch > 0 and not s.Plays.Kick then -- (it has to sneeze)
		local e = math.min(itch * 1.6, 1)
		g.Bag.CF = ANG(rad(7) * e * sin(now * 41), 0, rad(8) * e * sin(now * 37))
		g.Barrel.CF = CF(0, 0, 0.5 * e * s.Scale) * ANG(rad(20) * e + rad(3) * sin(now * 45), 0, rad(5) * e * sin(now * 39))
	elseif drawn and not s.Plays.Kick then -- (it draws: everything on it flutters)
		g.Barrel.CF = CF(0, 0, -0.35 * s.Scale) * ANG(rad(1.6) * sin(now * 47), 0, rad(2) * sin(now * 38))
		g.Bag.CF = ANG(rad(2) * sin(now * 33), 0, 0)
		s.Puff = 0.07 + 0.05 * sin(now * 30)
	elseif not s.Plays.Load and not s.Plays.Kick then
		if H then s.Puff = 0 end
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
