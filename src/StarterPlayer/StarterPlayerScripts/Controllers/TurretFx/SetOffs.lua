-- TurretFx SetOffs: the moment a combo goes off (Services.Combos sends it as "Combo" in the turret's own name; TurretShowController
-- calls Play). what = "Shards", "Flare", "Gust", "Bolt", "Steam", "Food", "Drift" (a Windmill's gust), "Jump"
-- (a Storm Spire's lightning, on from one to the next), "Rim" (an Observatory's: how = "Core": nobody stood on the rim); from = where the hit came from; points = where it happened.
-- Ice breaks the way it was hit (Data.Combos Break). The shell always comes off in plates and splinters fly to those round it, and:
--   Row    a log or a train ploughs through: plates and spikes of ice go up on both sides of its way, one monster after the other
--   Ring   something huge comes down: a crown of ice jumps out of the ground round it and runs outward
--   Chip   a boulder, a ball: the ice runs on ahead the way the hit went, spike after spike, each a bit smaller
--   Split  a trap, a sword, a gravestone: it stands there in two halves for a moment, then they fall apart
-- The loose pieces are cubes of TurretFx.Pools with a limit of their own (Data.Combos Draw.Pieces): a Common turret's few cubes
-- wouldn't be enough to see it. Much at once: what is only crumbs (o.Small) gets Draw.Crumbs of them, so that the one thing each of them
-- is known by is always there; and once half of them are in the air everything new comes with less. Sounds: Data.Audio Combo...
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Cfg = require(RS.Shared.Data.Combos)
local Eye = require(script.Parent.Eye)
local Pools = require(script.Parent.Pools)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)

local C, DRAW, M = Cfg.Colours, Cfg.Draw, Cfg.Marks
local V3, UP = Vector3.new, Vector3.yAxis
local ANG = CFrame.Angles

local SetOffs = {}

local function r(a: number, b: number): number return a + math.random() * (b - a) end
local function flat(v: Vector3): Vector3 return V3(v.X, 0, v.Z) end
local function unit(v: Vector3, other: Vector3): Vector3 return v.Magnitude > 0.05 and v.Unit or other end
local function pick(list) return list[math.random(#list)] end
local function round(a: number): Vector3 return V3(math.cos(a), 0, math.sin(a)) end

---------------------------------------------------------------- the pieces
local ends, most = {}, nil -- when each piece in the air is gone

local function count(): number -- how many are in the air, and how many may be
	local now = Kit.Clock()
	for i = #ends, 1, -1 do
		if ends[i] <= now then
			ends[i] = ends[#ends]
			ends[#ends] = nil
		end
	end
	most = Kit.Low() and DRAW.Pieces.Low or UserInputService.TouchEnabled and not UserInputService.MouseEnabled and DRAW.Pieces.Phone or DRAW.Pieces.Desktop
	return #ends
end
local function busy(): boolean
	return Kit.Low() or count() > most / 2
end

local function piece(s, at, size: number, colour: Color3, seconds: number, o)
	if typeof(at) ~= "CFrame" then at = CFrame.new(at) end
	if not Eye.Sees(at.Position, 6) or o.Small and not s.Duty:Lets() or count() >= most * (o.Small and DRAW.Crumbs or 1) then return end
	if Pools.Cube(at, size, colour, seconds, o, s.Duty) then table.insert(ends, Kit.Clock() + seconds) end
end

-- longer than wide, pointing the way it flies
local function splinter(s, at: Vector3, v: Vector3, size: number, colour: Color3, seconds: number, pull: number?, long: number?)
	piece(s, CFrame.lookAt(at, at + v), size, colour, seconds, { V = v, G = pull or 34, Box = V3(0.6, 0.6, long or 1.7), Small = true })
end

-- a plate of the shell: it stands on edge facing `out` and tips over outward as it flies
local function plate(s, at: Vector3, out: Vector3, size: number, speed: number)
	piece(s, CFrame.lookAt(at, at + out:Cross(UP)), size, pick(C.Ice), 0.55, { V = out * speed + UP * r(7, 10), G = 48, Box = V3(0.34, 1.25, 1), Tip = r(4, 7) })
end

-- ice that shoots out of the ground, leaning towards `lean`, and sinks back
local function spike(s, ground: Vector3, lean: Vector3, size: number, seconds: number)
	local up = (UP + lean * 0.55).Unit
	local at = CFrame.lookAt(ground - up * size * 1.1, ground - up * size * 1.1 + up:Cross(math.abs(lean.X) < 0.9 and Vector3.xAxis or Vector3.zAxis), up)
	local v = size * 8.2 / seconds -- (out by 2 of its sizes half way, and down again)
	piece(s, at, size, pick(C.Ice), seconds, { V = up * v, G = 2 * v / seconds, Box = V3(0.55, 2.3, 0.55), Shrink = false })
end

---------------------------------------------------------------- ice
local BREAK = {}

-- e = { P = the broken one's middle, G = the ground under it, S = its size }, dir = the way the hit went, i = the how many-th, few = less of it
function BREAK.Row(s, e, dir, i, few)
	local side = dir:Cross(UP)
	s:Later((i - 1) * 0.035, function()
		for _, sgn in ipairs({ -1, 1 }) do
			plate(s, e.P + side * sgn * 0.6 * e.S, (side * sgn + dir * 0.25).Unit, 1.05 * e.S, r(9, 13))
			if not few then splinter(s, e.P + UP * 0.5 * e.S, side * sgn * r(8, 14) + dir * r(3, 8) + UP * r(7, 12), r(0.55, 0.8) * e.S, pick(C.Ice), 0.55, 50) end
		end
	end)
	for k = 0, few and 1 or 2 do
		s:Later((i - 1) * 0.035 + k * 0.05, function()
			for _, sgn in ipairs({ -1, 1 }) do
				spike(s, e.G + side * sgn * (1.5 + 0.35 * k) * e.S + dir * (k * 1.5 - 0.6), side * sgn, r(1.05, 1.35) * (1 - 0.14 * k) * e.S, 0.5)
			end
		end)
	end
end

function BREAK.Chip(s, e, dir, i, few)
	local side = dir:Cross(UP)
	s:Later((i - 1) * 0.035, function()
		for _, sgn in ipairs({ -1, 1 }) do plate(s, e.P + dir * 0.5 * e.S + side * sgn * 0.5 * e.S, (dir + side * sgn * 0.45).Unit, 0.95 * e.S, r(12, 16)) end
		for _ = 1, few and 1 or 3 do splinter(s, e.P, dir * r(15, 26) + side * r(-5, 5) + UP * r(5, 10), r(0.5, 0.8) * e.S, pick(C.Ice), 0.55, 32) end
	end)
	for k = 1, few and 2 or 5 do
		s:Later((i - 1) * 0.035 + k * 0.045, function()
			spike(s, e.G + dir * (0.7 + 1.35 * k) * e.S + side * (k % 2 * 0.9 - 0.45), dir, (1.2 - 0.13 * k) * e.S, 0.46)
		end)
	end
end

function BREAK.Split(s, e, dir)
	local side = dir:Cross(UP)
	for _, sgn in ipairs({ -1, 1 }) do
		local at = CFrame.lookAt(e.P + side * sgn * 0.55 * e.S, e.P + side * sgn * 0.55 * e.S + dir)
		piece(s, at, e.S, C.Ice[2 + (sgn + 1) / 2], 0.14, { Box = V3(1, 3.3, 1.9), Shrink = false }) -- (two halves with a gap ...)
		s:Later(0.13, function() -- (... that fall)
			piece(s, at, e.S, C.Ice[2 + (sgn + 1) / 2], 0.6, { V = side * sgn * 5 + UP * 3, G = 26, Box = V3(1, 3.3, 1.9), Tip = -sgn * 3 })
			for _ = 1, 2 do splinter(s, e.P, side * sgn * r(5, 12) + UP * r(7, 12) + dir * r(-5, 5), r(0.5, 0.75) * e.S, pick(C.Ice), 0.55, 40) end
		end)
	end
	s:Beam("Split" .. math.random(3), e.G, e.P + UP * 3.4 * e.S, 0.5, 0.05, C.Ice[1], 0.1)
	s:Later(0.1, function() for i = 1, 3 do s:Beam("Split" .. i) end end)
end

-- one crown for all of them
local function crown(s, ground: Vector3, list, wide: number, few: boolean)
	local far = 0
	for _, e in ipairs(list) do far = math.max(far, flat(e.P - ground).Magnitude) end
	far = math.clamp(far + wide * 0.6, 5, 24)
	Kit.Shockwave(ground, 1, far, { { Width = 1.6, Color = C.Ice[1], T = 0.1 }, { Width = 3.4, Color = C.Ice[3], T = 0.55, Delay = 0.05 } }, 0.36, 0.25)
	local a0 = r(0, 6.28)
	for k = 0, 2 do -- three rows, each farther out, a little later and lower
		s:Later(k * 0.075, function()
			local n = math.floor((few and 5 or 8) + far * 0.2 + k * 2)
			for i = 1, n do
				local out = round(a0 + (i + k / 2) / n * 6.2832)
				spike(s, ground + out * far * (0.3 + 0.28 * k), out, r(1.5, 2) * (1 - 0.2 * k), 0.55)
			end
		end)
	end
end

local function shards(s, how, from: Vector3, points, wide: number)
	local mid = Vector3.zero
	for _, p in ipairs(points) do mid += p / #points end
	if not Kit.Visible(mid, 14) then return end
	s:Sound(#points > 2 and "ComboIceBig" or "ComboIce", mid)
	if #points > 3 then s:Shake(0.12, 0.15, mid) end
	local iced = wide > Cfg.SetOff.Shards.Radius
	-- the monsters round them, once for all: who broke, and who gets the splinters
	local reach = wide
	for _, p in ipairs(points) do reach = math.max(reach, (p - mid).Magnitude + wide) end
	local others, list = {}, {}
	local folder = workspace:FindFirstChild("Enemies")
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		local root = m:IsA("Model") and m.PrimaryPart
		if root and (root.Position - mid).Magnitude <= reach + 2 then
			table.insert(others, { P = root.Position, S = tonumber(m:GetAttribute("Scale")) or 1, High = tonumber(m:GetAttribute("RootHeight")) or 1.75 })
		end
	end
	for i, p in ipairs(points) do
		local at, near = nil, 2.5
		for _, o in ipairs(others) do
			local d = (o.P - p).Magnitude
			if d < near then at, near = o, d end
		end
		if at then at.Broke = true end
		list[i] = { P = p, G = p - UP * (at and at.High or 1.75), S = math.clamp(at and at.S or 1, 0.7, 2.4) * (iced and 1.3 or 1) }
	end
	local few = #points > 5 or busy()
	if how == "Ring" then
		local at = flat(from - mid).Magnitude < 20 and from or mid
		crown(s, V3(at.X, list[1].G.Y, at.Z), list, wide, few)
	end
	local fly = math.max(1, math.floor(9 / #points))
	for i, e in ipairs(list) do
		s:Dust(e.P, 2, C.Snow, 0.7)
		s:Spark(e.P, 5, C.Ice[1], iced and 1.5 or 1.1)
		if how == "Ring" then
			local out = unit(flat(e.P - from), round(i * 2.4))
			plate(s, e.P, out, 1.05 * e.S, r(9, 13))
			if not few then plate(s, e.P, (out + round(i * 1.7)).Unit, 0.9 * e.S, r(6, 10)) end
		else
			BREAK[how](s, e, unit(flat(e.P - from), s.Model:GetPivot().LookVector), i, few)
		end
		-- a splinter to each of the nearest
		table.sort(others, function(a, b) return (a.P - e.P).Magnitude < (b.P - e.P).Magnitude end)
		local n = 0
		for _, o in ipairs(others) do
			local d = (o.P - e.P).Magnitude
			if d > wide or n >= fly then break end
			if d > 0.6 and not o.Got then
				n += 1
				o.Got = not o.Broke
				local t = 0.1 + d * 0.008
				splinter(s, e.P, (o.P - e.P) / t, 0.6, C.Ice[1], t, 0, 3)
				s:Later(t, function() s:Spark(o.P, 4, C.Ice[2], 1) end)
			end
		end
	end
	if iced and how ~= "Ring" then s:Ring(V3(mid.X, list[1].G.Y, mid.Z), wide, 0.3, C.Ice[2], 0.7) end
end

---------------------------------------------------------------- fire
local function flare(s, _, _, points, wide: number)
	local few = #points > 4 or busy()
	for i, p in ipairs(points) do
		s:Later((i - 1) * 0.06, function()
			if not Kit.Visible(p, wide) then return end
			local ground = s:Ground(p.X, p.Z)
			if i <= 3 then s:Sound("ComboFlare", p, { Volume = i == 1 and 1 or 0.6 }) end
			if i == 1 then s:Shake(0.16, 0.2, p) end
			s:Ring(ground, wide, 0.26, C.Fire[2], 1.5)
			if i <= 6 then Kit.Disc(ground, wide * 0.6, C.Soot, 0.5, 1.8) end
			-- a pillar in steps, wide and red below, yellow on top, and a crown of flames round it
			for k, c in ipairs({ 3, 2, 1 }) do
				piece(s, CFrame.new(ground + UP * (0.4 + (few and 1.2 or 1.5) * k)) * ANG(0, k * 0.6, 0), (few and 2.6 or 3.4) - 0.8 * k, C.Fire[c], 0.3 + 0.05 * k, { V = UP * (3 + 5 * k), Glow = true, Box = V3(1, 1.25, 1) })
			end
			local n = few and 5 or 9
			for k = 1, n do
				local out = round(k / n * 6.2832 + r(-0.2, 0.2))
				piece(s, CFrame.lookAt(p + out * 0.9 - UP * 0.6, p + out * 9 - UP * 0.6), r(0.8, 1.3), C.Fire[k % 3 + 1], r(0.42, 0.62),
					{ V = out * r(5, 12) + UP * r(9, 17), G = 20, Glow = true, Box = V3(0.8, 1.4, 0.8), Small = k % 2 == 0 })
			end
			for _ = 1, few and 1 or 3 do
				piece(s, p + V3(r(-1, 1), 1.5, r(-1, 1)), r(0.9, 1.5), C.Soot, 1, { V = V3(r(-2, 2), r(8, 12), r(-2, 2)), Spin = 0.2, Small = true })
			end
			if Kit.Burst() then
				Kit.Emit("Fire", p, 10, C.Fire[2], 1.8, UP)
				Kit.Emit("Smoke", p + UP * 1.5, 5, C.Soot, 1.3, UP)
			end
		end)
	end
end

local function gust(s, _, from: Vector3, points)
	if not Kit.Visible(from, 14) then return end
	s:Sound("ComboGust", from)
	for _, p in ipairs(points) do
		-- the flame leans over in an arc above the heads, from the one that burns down to the next
		local way, n = p - from, Kit.Low() and 4 or 7
		local out = unit(flat(way), V3(0, 0, -1))
		for k = 1, n do
			local u = k / n
			s:Later(k * 0.035, function()
				local at = from + way * u + UP * (1.2 + M.High * 4 * u * (1 - u))
				local lean = (out + UP * (1.6 - 2.9 * u)).Unit
				piece(s, CFrame.lookAt(at, at + lean), 0.75 + 0.75 * math.sin(math.pi * math.min(u * 1.15, 1)), C.Fire[k % 3 + 1], 0.42 - 0.02 * k, { V = lean * 3.5, Glow = true, Box = V3(0.75, 0.75, 1.9) })
			end)
		end
		s:Later(n * 0.035, function()
			if Kit.Visible(p, 4) and Kit.Burst() then Kit.Emit("Fire", p, 6, C.Fire[2], 1.2, UP) end
		end)
	end
end

local function food(s, _, _, points, wide: number)
	local what = M.Food[s.Model:GetAttribute("Copy") or s.Model:GetAttribute("ItemId")] or M.Food.PopcornPot
	for i, p in ipairs(points) do
		if not Kit.Visible(p, wide) then continue end
		s:Sound("ComboFood", p)
		s:Ring(s:Ground(p.X, p.Z), wide, 0.24, C.Fire[1], 1)
		for k = 1, 7 do
			piece(s, p, r(0.6, 0.9), C.Fire[k % 2 + 1], 0.45, { V = round(k / 7 * 6.2832) * r(6, 11) + UP * r(7, 14), G = 30, Glow = true, Small = true })
		end
		if Kit.Burst() then Kit.Emit("Fire", p, 7, C.Fire[2], 1.4) end
		-- and one of it as big as a head flies up out of the crowd
		if i <= 2 then
			local turn, at = ANG(r(-0.55, 0.55), r(0, 6), r(-0.55, 0.55)), CFrame.new(p + UP * 1.5)
			for _, b in ipairs(what) do
				piece(s, at * turn * CFrame.new(b[1], b[2], b[3]), 1, b[7], M.Seconds, { V = UP * M.Up, G = M.Pull, Box = V3(b[4], b[5], b[6]) })
			end
		end
	end
end

---------------------------------------------------------------- wind
-- A Windmill's gust takes what came down light and lets it down again farther out: long white streaks over the heads, and what it takes along.
local function drift(s, _, from: Vector3, points, wide: number)
	local fly = Cfg.SetOff.Windmill.Fly
	local colours = M.Light[s.Model:GetAttribute("Copy") or s.Model:GetAttribute("ItemId")] or { C.Snow }
	for _, p in ipairs(points) do
		if not Kit.Visible((from + p) / 2, 16) then continue end
		s:Sound("ComboGust", from)
		local way = flat(p - from)
		local out = unit(way, V3(0, 0, -1))
		local side = out:Cross(UP)
		local few = busy()
		for k = 1, few and 3 or 6 do -- the wind
			s:Later(k * 0.05, function()
				local at = from - out * r(5, 9) + side * ((k % 3 - 1) * 2.6 + r(-0.6, 0.6)) + UP * r(3, 6)
				piece(s, CFrame.lookAt(at, at + out), 0.42, M.Wind, 0.5, { V = out * r(36, 46), G = 4, Glow = true, Box = V3(0.8, 0.8, r(11, 16)) })
			end)
		end
		for k = 1, few and 4 or 9 do -- what it carries: up in a swirl, over, and down where it lands
			local a = k * 2.4
			local at, to = from + round(a) * r(0.5, 2.5) + UP * r(0, 1), p + round(a + 2) * r(0.5, wide * 0.7)
			local time = fly * r(0.85, 1.05)
			piece(s, at, r(0.8, 1.35), colours[k % #colours + 1], time, { V = (to - at) / time + UP * 0.5 * 95 * time, G = 95, Spin = 1, Shrink = false })
		end
		s:Later(fly, function()
			s:Ring(p, wide, 0.26, M.Wind, 0.9)
			for k = 1, few and 3 or 8 do piece(s, p + UP * 0.5, r(0.45, 0.75), colours[k % #colours + 1], 0.4, { V = round(k * 0.79) * r(8, 13) + UP * r(5, 9), G = 36, Small = true }) end
			if Kit.Burst() then Kit.Emit("Cloud", p + UP, 5, M.Wind, 1.5, UP) end
		end)
	end
end

---------------------------------------------------------------- water
local function bolt(s, _, _, points)
	for i, p in ipairs(points) do
		if i > 6 or not Kit.Visible(p, 5) then continue end
		if i == 1 then s:Sound("ComboBolt", p) end
		local ground = s:Ground(p.X, p.Z)
		s:Ring(ground, 4, 0.22, C.Bolt, 0.8) -- (the puddle it stands in)
		s:Spark(p, 7, C.Bolt, 1.3)
		-- it runs down the water: a crooked bolt from over its head to its feet, for a blink
		local was = p + V3(r(-1, 1), 5.2, r(-1, 1))
		for k = 1, 4 do
			local to = p + V3(k == 4 and 0 or r(-0.9, 0.9), 5.2 - 1.75 * k, k == 4 and 0 or r(-0.9, 0.9)) + V3((k % 2 * 2 - 1) * 0.7, 0, 0)
			piece(s, CFrame.lookAt((was + to) / 2, to), 0.42, k % 2 == 0 and C.Snow or C.Bolt, 0.13, { Glow = true, Shrink = false, Box = V3(1, 1, ((to - was).Magnitude + 0.3) / 0.42) })
			was = to
		end
		for k = 1, 5 do -- and over the wet ground
			local out = round(k * 1.257 + r(-0.4, 0.4))
			piece(s, CFrame.lookAt(ground + UP * 0.35, ground + UP * 0.35 + out), 0.34, C.Bolt, 0.24, { V = out * 17 + UP * r(2, 6), G = 40, Glow = true, Box = V3(1, 0.8, 4.2) })
		end
	end
end

local function steam(s, _, _, points)
	for i, p in ipairs(points) do
		if i > 8 or not Kit.Visible(p, 5) then continue end
		if i == 1 then s:Sound("ComboSteam", p) end
		if Kit.Burst() then Kit.Emit("Steam", p + UP * 0.5, 7, C.Steam, 1.5, UP) end
		for _ = 1, 2 do piece(s, p + V3(r(-0.8, 0.8), 0.6, r(-0.8, 0.8)), r(0.5, 0.8), C.Steam, 0.7, { V = V3(r(-1, 1), r(5, 9), r(-1, 1)), Small = true }) end
	end
end

---------------------------------------------------------------- a Storm Spire's lightning
-- a crooked arc from one point to the next, over the heads; thick enough to be seen from across the map
local function arc(s, a: Vector3, b: Vector3, wide: number, seconds: number, small: boolean?)
	local long = (b - a).Magnitude
	local n, was = math.clamp(math.floor(long / 3.2 + 0.5), 2, 8), a
	local high, bend = math.min(long * 0.16, 3), math.min(0.5 + long * 0.05, 1.5)
	for k = 1, n do
		local u = k / n
		local to = a:Lerp(b, u) + UP * high * 4 * u * (1 - u)
		if k < n then to += V3(r(-bend, bend), r(-bend, bend) * 0.8, r(-bend, bend)) end
		piece(s, CFrame.lookAt((was + to) / 2, to), wide, C.Jolt[k % 2 + 1], seconds, { Glow = true, Shrink = false, Box = V3(1, 1, ((to - was).Magnitude + wide) / wide), Small = small })
		was = to
	end
end

local function jump(s, _, from: Vector3, points)
	if not Kit.Visible(from, 20) then return end
	local few = busy()
	s:Sound("ComboJump", from)
	-- out of the turret into what it hit, and on from one to the next, each a blink later
	local box = s.Hitbox
	local out = (box.CFrame * CFrame.new(-box.Size.X / 2, box.Size.Y * 0.2, box.Size.Z / 2)).Position
	if (from - out).Magnitude < 90 then arc(s, out, from, 0.34, 0.13) end
	s:Spark(from, 6, C.Jolt[2], 1.4)
	local was = from
	for i, p in ipairs(points) do
		local a = was
		was = p
		s:Later(0.05 * i, function()
			arc(s, a, p, 0.62, 0.15)
			s:Later(0.085, function() arc(s, a, p, 0.34, 0.12, true) end) -- (it flickers)
			s:Spark(p, 6, C.Jolt[2], 1.5)
			local ground = s:Ground(p.X, p.Z)
			s:Ring(ground, 3.2, 0.2, C.Jolt[2], 0.7)
			for k = 1, few and 2 or 4 do
				local o = round(k * 1.57 + r(-0.5, 0.5))
				piece(s, CFrame.lookAt(p, p + o + UP * 0.6), 0.32, C.Jolt[k % 2 + 1], 0.28, { V = o * r(9, 15) + UP * r(7, 12), G = 40, Glow = true, Box = V3(1, 1, 3), Small = true })
			end
		end)
	end
end

---------------------------------------------------------------- an Observatory's rim
-- Starlight runs out past where it came down, and stars stand up all round the rim. Nobody there: it runs inward and flashes in the middle.
local function rim(s, _, _, points, wide: number, how)
	local mid = points[1]
	if not Kit.Visible(mid, wide) then return end
	local few, ground = busy(), s:Ground(mid.X, mid.Z)
	local inner, n = wide / Cfg.SetOff.Observatory.Wider, math.clamp(math.floor(wide * (few and 0.7 or 1.1)), 5, few and 9 or 16)
	s:Sound("ComboRim", mid)
	local a0 = r(0, 6.28)
	if how == "Core" then
		for k = 1, n do
			local o = round(a0 + k / n * 6.2832)
			local at = ground + o * wide + UP * 0.8
			piece(s, CFrame.lookAt(at, at - o), 0.5, C.Star[k % 3 + 1], 0.26, { V = -o * wide / 0.26 + UP * 6, Glow = true, Box = V3(0.8, 0.8, 3.4), Shrink = false })
		end
		s:Later(0.24, function()
			piece(s, CFrame.new(ground + UP * 2), 1.5, C.Star[1], 0.3, { V = UP * 7, Glow = true, Box = V3(0.8, 2.6, 0.8) })
			s:Spark(ground + UP * 2, 9, C.Star[2], 1.7)
		end)
		return
	end
	Kit.Shockwave(ground, inner * 0.9, wide, { { Width = wide - inner + 0.6, Color = C.Star[3], T = 0.45 }, { Width = 0.7, Color = C.Star[1], T = 0.05 } }, 0.24, 0.5)
	for k = 1, n do
		s:Later(0.1 + k % 3 * 0.03, function()
			local o = round(a0 + k / n * 6.2832)
			local at = ground + o * (wide - 0.8)
			local size = r(0.95, 1.35)
			-- a star of two bars across each other stands up, turns, and is gone
			piece(s, CFrame.new(at + UP * 0.7), size, C.Star[k % 2 + 1], 0.5, { V = UP * r(5, 8), G = 9, Glow = true, Box = V3(0.34, 2.4, 0.34), Small = k % 2 == 0 })
			piece(s, CFrame.lookAt(at + UP * 0.7, mid), size, C.Star[k % 2 + 1], 0.5, { V = UP * r(5, 8), G = 9, Glow = true, Box = V3(1.7, 0.34, 0.34), Small = true })
		end)
	end
end

local PLAY = { Shards = shards, Flare = flare, Gust = gust, Food = food, Drift = drift, Bolt = bolt, Steam = steam, Jump = jump, Rim = rim }

-- s = the turret's stage
function SetOffs.Play(s, what: string, how, from, points, wide)
	local fn = PLAY[what]
	if not fn or type(points) ~= "table" or #points == 0 then return end
	local at = typeof(from) == "Vector3" and from or s.Hitbox.Position
	fn(s, BREAK[how] and how or how == "Ring" and how or "Chip", at, points, type(wide) == "number" and wide or 6, how)
end

return SetOffs
