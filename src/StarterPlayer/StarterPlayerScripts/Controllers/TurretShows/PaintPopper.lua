-- Paint Popper: puffs up its cheeks and spits a blob of paint; the monster wears it on its head. When three of a colour are
-- close together, bands of that colour snap tight between them and all of it bursts; the chameleon takes the next colour. Its
-- eyes never look the same way.
-- From the act (Services.Acts.PaintPopper): Spit(colour, monster or false, seconds in the air, where); Splat(colour, monster);
--   Pop(colour, the monsters that pop, the next colour, how many pops in a row, who gets a dab from what flies
--   about). Piloted: Dab(monsters, their colours) = a small one each.
local Heads = require(script.Parent.Parent.TurretFx.Heads)
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local SKIN = { Color3.fromHex("f0402f"), Color3.fromHex("2f86f0"), Color3.fromHex("ffcf2e") }
local PALE = { Color3.fromHex("ff9a8c"), Color3.fromHex("9ccbff"), Color3.fromHex("fff0a8") }
local TUG = 0.16 -- seconds the bands pull before it all bursts

local Show = { On = {}, Props = {} }

local function blob(i) -- 1 in radius, in the air
	return function(k)
		k:Box(nil, "Blob", 0, 0, 0, 1.35, 1.35, 1.35, SKIN[i])
		k:Box(nil, "Blob", 0, 0, 0, 1.85, 0.8, 0.8, SKIN[i])
		k:Box(nil, "Blob", 0, 0, 0, 0.8, 1.85, 0.8, SKIN[i])
		k:Box(nil, "Shine", -0.45, 0.45, -0.6, 0.4, 0.4, 0.3, PALE[i])
	end
end
local function coat(i) -- a splat on a head, 1 in radius: its underside at 0, drips down the sides
	return function(k)
		k:Box(nil, "Coat", 0, 0.12, 0, 1.75, 0.3, 1.5, SKIN[i], { ry = 8 })
		k:Box(nil, "Coat", 0.1, 0.3, 0.1, 1, 0.34, 1.1, SKIN[i], { ry = -20 })
		k:Box(nil, "Drip", -0.92, -0.35, -0.4, 0.3, 1.1, 0.5, SKIN[i])
		k:Box(nil, "Drip", -0.92, -0.1, 0.35, 0.3, 0.6, 0.4, SKIN[i])
		k:Box(nil, "Drip", 0.92, -0.55, 0.1, 0.3, 1.5, 0.5, SKIN[i])
		k:Box(nil, "Drip", 0.35, -0.42, -0.9, 0.5, 1.2, 0.3, SKIN[i])
		k:Box(nil, "Drip", -0.4, -0.2, 0.9, 0.5, 0.8, 0.3, SKIN[i])
		k:Box(nil, "Shine", -0.35, 0.36, -0.3, 0.42, 0.14, 0.3, PALE[i])
	end
end
for i = 1, 3 do
	Show.Props["Blob" .. i] = blob(i)
	Show.Props["Coat" .. i] = coat(i)
	Show.Props["Dab" .. i] = function(k) -- a small one
		k:Box(nil, "Coat", 0, 0.14, 0, 1.5, 0.34, 1.35, SKIN[i], { ry = 12 })
		k:Box(nil, "Drip", 0.62, -0.25, -0.35, 0.34, 0.9, 0.5, SKIN[i])
		k:Box(nil, "Drip", -0.2, -0.2, -0.72, 0.5, 0.7, 0.3, SKIN[i])
	end
end

local function wear(s, colour: number)
	if s.Wears == colour then return end
	s.Wears = colour
	s:Colour("Skin", SKIN[colour])
	s:Colour("Band", PALE[colour])
end

function Show.On.Wear(s, colour) wear(s, colour) end -- (its pilot picks one)

function Show.On.Spit(s, colour, _, air, at)
	local g = s.Groups
	wear(s, colour)
	s:Sound("PaintSpit")
	s:Play("Spit", 0.34, function(k)
		-- cheeks out, then all of it forward
		local puff = k < 0.3 and k / 0.3 or math.max(1 - (k - 0.3) / 0.15, 0)
		local out = k > 0.3 and sin((k - 0.3) / 0.7 * math.pi) or 0
		g.Cheeks.Size = 1 + 0.7 * puff
		g.Face.CF = CFrame.new(0, 0, (0.2 * puff - 0.45 * out) * s.Scale) * ANG(rad(9) * puff - rad(13) * out, 0, 0)
	end, function() g.Cheeks.Size = 1 end)
	local from = s:Point("Face", 0, 3.6, -1.7)
	s:Throw("Blob" .. colour, { from, at }, { 0, air }, { 0, 1 + (at - from).Magnitude * 0.05 }, {
		Radius = 1, Studs = 0.95,
		OnEnd = function(p)
			s:Sound("PaintSplat", p)
			s:Burst(p, { SKIN[colour] }, 4, { Speed = 8, Up = 1, Size = 0.4, Life = 0.5 })
		end,
	})
end

local function put(s, prop: string, colour: number, m, small: boolean)
	local on = s.Coats[m]
	local n = on and on.C == colour and on.N + 1 or 1
	if on then s:End(on.T) end
	local part, off, wide = Heads.Of(m)
	local size = wide * (small and 0.62 or 0.56)
	local at = m.PrimaryPart.Position
	local t
	t = s:Throw(prop .. colour, { at, at }, { 0, s.A.Dry }, { 0, 0 }, {
		Radius = 1, Studs = size * 1.35, On = part, Off = off,
		OnEnd = function() if s.Coats[m] and s.Coats[m].T == t then s.Coats[m] = nil end end,
	})
	s:Grow(t, size)
	s.Coats[m] = t and { T = t, C = colour, N = n, Size = size, Small = small } or nil
end

function Show.On.Dab(s, monsters, colours)
	s.Coats = s.Coats or {}
	for i, m in ipairs(monsters) do
		if m and m.Parent and m.PrimaryPart then
			put(s, "Dab", colours[i], m, true)
			s:Burst(m.PrimaryPart.Position + UP * 2, { SKIN[colours[i]] }, 2, { Speed = 6, Up = 1, Size = 0.35, Life = 0.4 })
		end
	end
end

function Show.On.Splat(s, colour, m)
	if not (m and m.Parent and m.PrimaryPart) then return end
	s.Coats = s.Coats or {}
	local on = s.Coats[m]
	if on and on.C == colour and not on.T.Done and not on.Small then -- another coat: it gets thicker
		on.N = math.min(on.N + 1, 3)
		s:Grow(on.T, on.Size * (1 + 0.1 * on.N))
		return
	end
	put(s, "Coat", colour, m, false)
end

function Show.On.Pop(s, colour, monsters, next_, row, new)
	local at = {}
	for _, m in ipairs(monsters) do
		local root = m and m.Parent and m.PrimaryPart
		if root then table.insert(at, root.Position + UP * (m:GetAttribute("Radius") or 1.5) * 0.7) end
	end
	-- the bands between them, for a moment
	s.Band = (s.Band or 0) % 2 + 1
	local set = s.Band * 10
	for i = 1, math.min(#at, 4) do
		local a, b = at[i], at[i % #at + 1]
		if #at > 1 and (i < #at or #at > 2) then
			s:Beam("Band" .. set + i, a, b, 1.1, 1.1, SKIN[colour], 0.1)
			s:Later(TUG, function() s:Beam("Band" .. set + i) end)
		end
	end
	s:Later(TUG, function()
		s:Sound("PaintPop", at[1], row and { Speed = 1 + 0.18 * (row - 1) } or nil)
		for i, m in ipairs(monsters) do
			local on = m and s.Coats and s.Coats[m]
			if on then s:End(on.T) end
			local p = at[i]
			if p then
				local floor = s:Ground(p.X, p.Z)
				s:Ring(floor, s.A.Pop, 0.32, SKIN[colour], 1.8)
				s:Burst(p, { SKIN[colour], SKIN[colour], PALE[colour] }, i <= 3 and 6 or 3, { Speed = 13, Up = 2, Size = 0.6, Life = 0.7, Ground = floor.Y })
				s:Dust(p, 3, SKIN[colour], 1.7)
			end
		end
		if new and #new > 0 then -- what flies about
			local c, from, tint = colour % s.A.Colours + 1, at[1], {}
			for i = 1, #new do tint[i] = c end
			for _, m in ipairs(new) do
				local root = m and m.Parent and m.PrimaryPart
				if from and root then s:Beam("Fling", from, root.Position + UP * 2, 0.9, 0.3, SKIN[c], 0.05) end
			end
			s:Later(0.12, function() s:Beam("Fling") end)
			Show.On.Dab(s, new, tint)
		end
		-- it changes with a twirl of the tail
		if row and s.Mine then return end -- (its pilot picks the colour, and is at it already)
		wear(s, next_)
		if row and row > 1 then return end
		s:Play("Change", 0.6, function(k)
			local g = s.Groups
			g.Tail.CF = ANG(0, 0, rad(50) * sin(k * math.pi))
			g.Body.CF = CFrame.new(0, 0.35 * s.Scale * sin(k * math.pi), 0)
		end)
	end)
end

-- it is gone: the paint comes off
function Show.Cleanup(s)
	for _, on in pairs(s.Coats or {}) do s:End(on.T) end
end

function Show.Step(s, _, now)
	local g = s.Groups
	if not s.Wears and s.State.Colour then wear(s, s.State.Colour) end -- (you came later)
	-- each eye looks somewhere else, with a jerk
	for i, name in ipairs({ "EyeL", "EyeR" }) do
		local t = now * (0.9 + 0.35 * i) + i * 7
		local turn = math.floor(t)
		local a, b = sin(turn * 12.9 + i) , sin((turn + 1) * 12.9 + i)
		local e = math.clamp((t - turn) * 7, 0, 1)
		local look, lift = a + (b - a) * e, sin(turn * 4.7 + i * 2)
		local side = i * 2 - 3
		g[name].CF = ANG(rad(22) * lift, rad(-side * 28 + 38 * look), 0)
	end
	if not s.Plays.Change then
		g.Tail.CF = ANG(0, 0, rad(7) * sin(now * 1.7))
		-- the slow back and forth of a chameleon
		g.Body.CF = CFrame.new(0, 0, 0.14 * s.Scale * sin(now * 3.3)) * ANG(0, 0, rad(3) * sin(now * 1.2))
	end
	if not s.Plays.Spit then g.Face.CF = ANG(rad(3) * sin(now * 1.6), 0, 0) end
end

return Show
