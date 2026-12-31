-- Giant Toaster: the lever goes down, it squats and shakes, then hops as two slices shoot out. They come down on their edge and
-- roll on through the crowd like wheels, on fire and just as angry, and fall to crumbs.
-- From the act (Services.Acts.GiantToaster): Push(seconds until they pop); Pop(from, seconds in the air, how high, the way each
--   slice rolls (from, to, from, to), seconds they roll).
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local CRUST, BREAD = Color3.fromHex("9a5a26"), Color3.fromHex("f0c878")
local INK, RED, FIRE, FLAME = Color3.fromHex("2b2a33"), Color3.fromHex("ff5226"), Color3.fromHex("ff8a2b"), Color3.fromHex("ffd23a")
local SMOKE = Color3.fromHex("6b6470")
local SLICE = 1 -- the prop's radius as built

local Show = { On = {}, Props = {} }

-- a slice of toast looking to -Z and +Z, its edge on fire
function Show.Props.Toast(k)
	k:Box(nil, "Crust", 0, -0.1, 0, 1.55, 1.6, 0.36, CRUST)
	k:Box(nil, "Ear", 0, 0.5, 0, 1.8, 0.6, 0.36, CRUST)
	k:Box(nil, "Crumb", 0, 0.05, 0, 1.3, 1.3, 0.46, BREAD)
	k:Mirror(function(s)
		k:Box(nil, "Eye", s * 0.32, 0.2, 0, 0.22, 0.26, 0.52, INK)
		k:Box(nil, "Brow", s * 0.34, 0.44, 0, 0.46, 0.12, 0.54, INK, { rz = s * 20 })
		k:Box(nil, "Flame", s * 1, 0.3, 0, 0.55, 0.55, 0.5, RED, { glow = true, rz = 45 })
		k:Box(nil, "Flame", s * 0.5, 0.95, 0, 0.6, 0.6, 0.44, FLAME, { glow = true, rz = 30 })
		k:Box(nil, "Flame", s * 0.8, -0.8, 0, 0.5, 0.5, 0.44, s > 0 and FIRE or FLAME, { glow = true, rz = 45 })
	end)
	k:Box(nil, "Mouth", 0, -0.3, 0, 0.6, 0.13, 0.52, INK)
	k:Box(nil, "Flame", 0, 1.15, 0, 0.7, 0.7, 0.5, RED, { glow = true, rz = 45 })
end

function Show.On.Push(s, wind)
	local g = s.Groups
	s:Sound("ToastLever")
	s:Play("Push", wind, function(k)
		local u = math.min(k * 3, 1)
		g.Lever.CF = CFrame.new(0, -1.3 * s.Scale * u, 0)
		for i = 1, 2 do g["T" .. i].CF = CFrame.new(0, -1.1 * s.Scale * u, 0) end
		-- it squats and strains
		g.Body.CF = CFrame.new(0, -0.12 * s.Scale * u, 0) * ANG(0, 0, rad(3.5) * sin(k * 40) * k)
	end)
end

function Show.On.Pop(s, from, air, high, ways, roll)
	local g = s.Groups
	s:Stop("Push")
	s:Sound("ToastPop")
	s:Dust(from, 5, SMOKE, 1.2)
	s:Play("Hop", 0.5, function(k)
		g.Body.CF = CFrame.new(0, 1.1 * s.Scale * 4 * k * (1 - k), 0) * ANG(rad(-14) * sin(k * 3.14), 0, 0)
		g.Lever.CF = CFrame.new(0, -1.3 * s.Scale * math.max(1 - k * 5, 0), 0)
	end)
	for i = 1, 2 do
		local t = g["T" .. i]
		t.Size = 0
		local a, b = ways[i * 2 - 1], ways[i * 2]
		local way = b - a
		local side = UP:Cross(way.Magnitude > 0.1 and way.Unit or Vector3.zAxis)
		local slot = s:Point("Body", 0, 4.2, i == 1 and -0.42 or 0.42)
		local trail
		local toast = s:Throw("Toast", { slot, a }, { 0, air }, { 0, high }, {
			Radius = SLICE, Way = { a, b }, Roll = roll, Hops = { 3, 0.8 }, Turn = CFrame.lookAt(Vector3.zero, side),
			OnLand = function(at)
				s:Sound("ToastLand", at)
				s:Dust(at, 4, SMOKE, 1)
				s:Burst(at, { FIRE, FLAME }, 3, { Speed = 8, Size = 0.35, Life = 0.5 })
			end,
			OnEnd = function(at)
				s:Burst(at + UP, { CRUST, BREAD }, 5, { Speed = 10, Size = 0.45, Life = 0.7, Ground = at.Y })
				s:Dust(at, 4, SMOKE, 1.2)
				s:Sound("ToastCrumble", at)
			end,
		})
		if toast then
			s:Grow(toast, s.A.Radius)
			-- sparks off its burning edge
			trail = function()
				if toast.Done then return end
				s:Spark(toast.Last + UP * 0.6, 2, FIRE, 1.1)
				s:Cube(toast.Last + UP * 0.4, 0.42, math.random() < 0.5 and FIRE or FLAME, 0.45, { Glow = true, V = UP * 3, Spin = 0.6 })
				s:Later(0.09, trail)
			end
			s:Later(0.05, trail)
		end
	end
	-- two new slices
	s:Later(0.7, function()
		s:Play("Next", 0.35, function(k)
			local up = 1 - (1 - k) ^ 3
			for i = 1, 2 do
				local t = g["T" .. i]
				t.Size = math.max(up, 0.1)
				t.CF = CFrame.new(0, -1.1 * s.Scale * (1 - up), 0)
			end
		end, function()
			for i = 1, 2 do g["T" .. i].Size, g["T" .. i].CF = 1, CFrame.identity end
		end)
	end)
end

function Show.Step(s, _, now)
	if s.Plays.Push or s.Plays.Hop then return end
	-- grumbling: it rattles its slices and shifts its weight
	local g = s.Groups
	g.Lever.CF = CFrame.identity
	g.Body.CF = ANG(0, rad(5) * math.clamp(sin(now * 1.1) * 3, -1, 1), rad(1.6) * sin(now * 9) * math.max(sin(now * 1.7), 0))
	if not s.Plays.Next then
		for i = 1, 2 do g["T" .. i].CF = CFrame.new(0, 0.1 * s.Scale * sin(now * 3 + i * 2), 0) end
	end
end

return Show
