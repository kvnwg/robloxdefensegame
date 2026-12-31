-- Popcorn Pot: it squats, hops and spits a handful of golden kernels. They lie at the monsters' feet, trembling, until each in turn
-- swells into a big white popcorn that jumps up and falls apart.
-- From the act (Services.Acts.PopcornPot): Toss(handful, seconds in the air, where each lands); Pop(handful, which, monsters hit).
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local CREAM, BUTTER = Color3.fromHex("fff6dc"), Color3.fromHex("ffe28a")
local GOLD, AMBER, STEAM = Color3.fromHex("ffc02e"), Color3.fromHex("e08a1c"), Color3.fromHex("f4efe6")
local FIRE = Color3.fromHex("ff8a2b")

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
	local a = math.random() * 6.28
	local off = Vector3.new(math.cos(a), 0, math.sin(a)) * 2.2
	local puff = s:Throw("Puff", { at + UP * 0.4, at + off }, { 0, 0.62 }, { 0, 3.4 }, {
		Radius = 1, Studs = 0.7,
		OnEnd = function(p)
			s:Burst(p + UP * 0.6, { CREAM, BUTTER }, 3, { Speed = 7, Size = 0.4, Life = 0.45, Ground = p.Y })
		end,
	})
	s:Grow(puff, n > 0 and 1.35 or 1)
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
	if not s.Plays.Toss then
		-- on the boil: a rattle that comes and goes, the hair bobbing on it
		local boil = 0.35 + 0.65 * math.max(sin(now * 1.7), 0)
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
		s.Ember = now + 0.5
		s:Cube(s:Point(nil, math.random() * 2 - 1, 1.2, -1.3), 0.2 * s.Scale, FIRE, 0.7, { V = Vector3.new(math.random() - 0.5, 3.5, math.random() - 0.5), Glow = true })
	end
end

return Show
