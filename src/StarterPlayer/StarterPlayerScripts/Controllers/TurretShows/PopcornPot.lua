-- Popcorn Pot: it squats, hops and spits a handful of golden kernels. They lie at the monsters' feet, trembling, until each in turn
-- swells into a big white popcorn that jumps up and falls apart.
-- Piloted, it rains: every handful pops as it lands, golden while the heat is right, black when it went up (s.Heat, 0 to 1: the fire and the rattle).
-- From the act (Services.Acts.PopcornPot): Rain(seconds in the air, where each lands, heat, did it burn); Toss(handful, seconds in the air, where each lands); Pop(handful, which, monsters hit).
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local CREAM, BUTTER = Color3.fromHex("fff6dc"), Color3.fromHex("ffe28a")
local GOLD, AMBER, STEAM = Color3.fromHex("ffc02e"), Color3.fromHex("e08a1c"), Color3.fromHex("f4efe6")
local FIRE = Color3.fromHex("ff8a2b")
local SOOT, COAL = Color3.fromHex("4a4440"), Color3.fromHex("2c2826")

local Show = { On = {}, Props = {} }

function Show.Props.Kernel(k) -- 0.5 in radius
	k:Box(nil, "Corn", 0, 0.05, 0, 0.9, 0.7, 0.7, GOLD)
	k:Box(nil, "Corn", 0, 0.05, 0, 0.7, 0.9, 0.6, GOLD)
	k:Box(nil, "Tip", 0, -0.42, 0, 0.4, 0.3, 0.4, AMBER)
end

function Show.Props.Puff(k) -- 1 in radius
	-- a blossom of stepped lumps, butter in the middle
	k:Box(nil, "Puff", 0, 0, 0, 1.3, 1, 1.3, CREAM)
	k:Box(nil, "Puff", 0, 0.1, 0, 1.9, 0.72, 0.72, CREAM)
	k:Box(nil, "Puff", 0, 0.1, 0, 0.72, 0.72, 1.9, CREAM)
	k:Box(nil, "Puff", 0, 0.1, 0, 0.8, 1.8, 0.8, CREAM, { ry = 45 })
	k:Box(nil, "Butter", 0.42, 0.62, -0.42, 0.62, 0.5, 0.62, BUTTER)
	k:Box(nil, "Butter", -0.45, -0.5, 0.42, 0.6, 0.5, 0.6, BUTTER)
end

function Show.Props.Golden(k) -- 1 in radius
	k:Box(nil, "Puff", 0, 0, 0, 1.3, 1, 1.3, BUTTER)
	k:Box(nil, "Puff", 0, 0.1, 0, 1.9, 0.72, 0.72, BUTTER)
	k:Box(nil, "Puff", 0, 0.1, 0, 0.72, 0.72, 1.9, BUTTER)
	k:Box(nil, "Puff", 0, 0.1, 0, 0.8, 1.8, 0.8, BUTTER, { ry = 45 })
	k:Box(nil, "Butter", 0.42, 0.62, -0.42, 0.72, 0.5, 0.72, GOLD)
	k:Box(nil, "Butter", -0.45, -0.5, 0.42, 0.6, 0.5, 0.6, GOLD)
end

function Show.Props.Burnt(k) -- 1 in radius
	k:Box(nil, "Puff", 0, 0, 0, 1.3, 1, 1.3, COAL)
	k:Box(nil, "Puff", 0, 0.1, 0, 1.9, 0.72, 0.72, SOOT)
	k:Box(nil, "Puff", 0, 0.1, 0, 0.72, 0.72, 1.9, SOOT)
	k:Box(nil, "Puff", 0, 0.1, 0, 0.8, 1.8, 0.8, COAL, { ry = 45 })
	k:Box(nil, "Ember", 0.42, 0.62, -0.42, 0.62, 0.5, 0.62, FIRE, { glow = true })
end

-- one bursts open and jumps up
local function burst(s, at: Vector3, size: number, prop: string?)
	local a = math.random() * 6.28
	local off = Vector3.new(math.cos(a), 0, math.sin(a)) * 2.2
	local puff = s:Throw(prop or "Puff", { at + UP * 0.4, at + off }, { 0, 0.62 }, { 0, 3.4 }, {
		Radius = 1, Studs = 0.7, Hot = false,
		OnEnd = function(p)
			s:Burst(p + UP * 0.6, prop == "Burnt" and { COAL, SOOT } or { CREAM, BUTTER }, 3, { Speed = 7, Size = 0.4, Life = 0.45, Ground = p.Y })
		end,
	})
	s:Grow(puff, size)
end

function Show.On.Rain(s, air, points, heat, burnt)
	local g = s.Groups
	s.Heat, s.HeatAt = burnt and 0.3 or heat, s.At
	local good = heat >= s.A.Pilot.Good[1] and not burnt
	s:Play("Toss", burnt and 0.6 or 0.3, function(k)
		local hop = sin(k * math.pi) * (burnt and 2.2 or good and 0.7 or 0.25)
		g.Pot.CF = CFrame.new(0, 0.5 * hop * s.Scale, 0) * ANG(rad(-10) * hop, 0, burnt and rad(14) * sin(k * 25) * (1 - k) or 0)
		g.Hair.CF = CFrame.new(0, 0.6 * hop * s.Scale, 0)
	end)
	local from = s:Point("Pot", 0, 4.6, -0.3)
	s:Sound("CornToss", nil, { Volume = burnt and 1 or 0.45, Speed = burnt and 0.6 or 0.9 + 0.35 * heat })
	s:Dust(from, burnt and 9 or 1, burnt and COAL or STEAM, burnt and 2 or 0.8)
	if burnt then s:Burst(from, { COAL, FIRE, SOOT }, 10, { Speed = 16, Up = 14, Size = 0.6, Life = 0.9 }) end
	for i, at in ipairs(points) do
		local late = air * (0.86 + 0.28 * (i % 4) / 3)
		s:Throw(burnt and "Burnt" or "Kernel", { from, at }, { 0, late }, { 0, 6 + i % 3 }, {
			Radius = burnt and 1 or 0.5, Studs = 0.8,
			OnEnd = function(p)
				burst(s, p, good and 1.75 or 1.2, burnt and "Burnt" or good and "Golden" or nil)
				if i <= 3 then s:Sound("CornPop", p, { Volume = 0.7, Speed = burnt and 0.7 or 0.95 + 0.1 * (i % 3) }) end
				if good then s:Spark(p + UP, 3, BUTTER, 1.2) end
				if burnt then s:Dust(p + UP * 0.5, 2, SOOT, 1.2) end
			end,
		})
	end
end

function Show.On.Toss(s, no, air, points)
	local g = s.Groups
	s.Hands = s.Hands or {}
	local hand = {}
	s.Hands[no] = hand
	s:Sound("CornToss")
	s:Play("Toss", 0.5, function(k)
		-- down, then up with its mouth full
		local squat = k < 0.25 and k / 0.25 or 0
		local hop = k >= 0.25 and sin((k - 0.25) / 0.75 * math.pi) or 0
		g.Pot.CF = CFrame.new(0, (-0.25 * squat + 0.8 * hop) * s.Scale, 0) * ANG(rad(-16) * hop, 0, 0)
		g.Hair.CF = CFrame.new(0, (0.55 * hop - 0.2 * squat) * s.Scale, 0)
	end)
	local from = s:Point("Pot", 0, 4.6, -0.3)
	s:Dust(from, 3, STEAM, 0.9)
	for i, at in ipairs(points) do
		hand[i] = s:Throw("Kernel", { from, at, at }, { 0, air * (0.9 + 0.2 * (i % 3) / 2), air + s.A.Lie + 1 }, { 0, 5 + i % 3, 0 }, {
			Radius = 0.5, Studs = 0.62,
			OnLeg = function(leg)
				if leg == 2 then s:Hop(hand[i], 0.9, 0.22) end
			end,
			OnEnd = function() hand[i] = nil end,
		})
	end
	s:Later(air + s.A.Lie + 2, function() s.Hands[no] = nil end)
end

function Show.On.Pop(s, no, which, n)
	local hand = s.Hands and s.Hands[no]
	local kernel = hand and hand[which]
	if not kernel then return end
	local at = kernel.Ground or kernel.P[2]
	s:End(kernel)
	s:Sound("CornPop", at)
	burst(s, at, n > 0 and 1.35 or 1, s:Served("Forge") and "Golden" or nil) -- (a castle's Forge: roasted as it lands)
	s:Dust(at + UP * 0.5, 3, STEAM, 1.1)
	if n > 0 then s:Spark(at + UP, 4, BUTTER, 1.2) end
end

-- it is gone: so are its kernels
function Show.Cleanup(s)
	for _, hand in pairs(s.Hands or {}) do
		for _, kernel in pairs(hand) do s:End(kernel) end
	end
end

function Show.Step(s, _, now)
	local g = s.Groups
	-- the fire
	g.Fire.CF = CFrame.new(0, 0.08 * s.Scale * sin(now * 13), 0) * ANG(0, rad(5) * sin(now * 7), 0)
	-- somebody keeps the fire: it is as big as the pot is hot
	local heat = s.HeatAt and now - s.HeatAt < 1.5 and s.Heat
	g.Fire.Size = heat and 0.75 + 0.7 * (s.Flame or heat) or 1
	if not s.Plays.Toss then
		-- on the boil: a rattle that comes and goes, the hair bobbing on it
		local boil = heat and 0.2 + 1.5 * heat * heat or 0.35 + 0.65 * math.max(sin(now * 1.7), 0)
		g.Pot.CF = CFrame.new(0, 0.05 * s.Scale * boil * math.abs(sin(now * 17)), 0) * ANG(rad(1.5) * boil * sin(now * 21), rad(7) * sin(now * 0.9), rad(2.6) * boil * sin(now * 19))
		g.Hair.CF = CFrame.new(0, 0.14 * s.Scale * boil * math.abs(sin(now * 9)), 0) * ANG(0, 0, rad(3) * sin(now * 6))
	end
	-- the kernels tremble harder and harder
	if s.Hands and now >= (s.Tremble or 0) then
		s.Tremble = now + 0.16
		for _, hand in pairs(s.Hands) do
			for _, kernel in pairs(hand) do
				if kernel.Leg > 2 and math.random() < 0.45 then s:Hop(kernel, 0.35 + math.random() * 0.4, 0.15) end
			end
		end
	end
	if now >= (s.Ember or 0) then
		s.Ember = now + (heat and 0.5 - 0.35 * heat or 0.5)
		s:Cube(s:Point(nil, math.random() * 2 - 1, 1.2, -1.3), 0.2 * s.Scale, FIRE, 0.7, { V = Vector3.new(math.random() - 0.5, 3.5, math.random() - 0.5), Glow = true })
	end
end

return Show
