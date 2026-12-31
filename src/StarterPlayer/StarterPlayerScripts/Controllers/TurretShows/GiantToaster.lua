-- Giant Toaster: the lever goes down, it squats and shakes, then hops as two slices shoot out. They come down on their edge and
-- roll on through the crowd like wheels, on fire and just as angry, and fall to crumbs.
-- From the act (Services.Acts.GiantToaster): Push(seconds until they pop); Pop(from, seconds in the air, how high, the way each
--   slice rolls (from, to, from, to), seconds they roll).
-- With a pilot (Act.Pilot): Down(how much quicker it toasts): the bread goes from white over golden to black where everybody sees it;
--   Toast("Golden" | "Early" | "Late", then as Pop, golden ones in a row): burning slices, floppy white ones or black bricks that go up in
--   smoke. On the pilot's own screen they fly at once, and Show.Redirect sends them where the server says a moment later.
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local CRUST, BREAD = Color3.fromHex("9a5a26"), Color3.fromHex("f0c878")
local INK, RED, FIRE, FLAME = Color3.fromHex("2b2a33"), Color3.fromHex("ff5226"), Color3.fromHex("ff8a2b"), Color3.fromHex("ffd23a")
local SMOKE = Color3.fromHex("6b6470")
local SLICE = 1 -- the prop's radius as built
local SINK = 0.5 -- studs the bread goes down while a pilot toasts it: you have to see its colour
-- the bread at these times of Act.Pilot.Timing: { crust, crumb }
local WHITE = { Color3.fromHex("d8b684"), Color3.fromHex("fff6e4") }
local GOLD = { Color3.fromHex("a35a1e"), Color3.fromHex("ffb52e") }
local BLACK = { Color3.fromHex("1a1517"), Color3.fromHex("352a2a") }
local BONE = Color3.fromHex("f4ead8")
local GLOW = Color3.fromHex("ff8a2b") -- the slots, as in the model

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

-- too early: pale, floppy, sorry
function Show.Props.White(k)
	k:Box(nil, "Crust", 0, -0.1, 0, 1.55, 1.6, 0.36, WHITE[1])
	k:Box(nil, "Ear", 0, 0.5, 0, 1.8, 0.6, 0.36, WHITE[1])
	k:Box(nil, "Crumb", 0, 0.05, 0, 1.3, 1.3, 0.46, WHITE[2])
	k:Mirror(function(s)
		k:Box(nil, "Eye", s * 0.32, 0.12, 0, 0.2, 0.2, 0.52, INK)
		k:Box(nil, "Brow", s * 0.36, 0.42, 0, 0.42, 0.1, 0.54, INK, { rz = s * -24 })
	end)
	k:Box(nil, "Mouth", 0, -0.32, 0, 0.36, 0.2, 0.52, INK)
end

-- too late: a brick of coal
function Show.Props.Black(k)
	k:Box(nil, "Crust", 0, -0.1, 0, 1.55, 1.6, 0.42, BLACK[1])
	k:Box(nil, "Ear", 0, 0.5, 0, 1.8, 0.6, 0.42, BLACK[1])
	k:Box(nil, "Crumb", 0, 0.05, 0, 1.3, 1.3, 0.5, BLACK[2])
	k:Mirror(function(s)
		k:Box(nil, "Ember", s * 0.5, -0.5, 0, 0.3, 0.16, 0.54, RED, { glow = true, rz = s * 30 })
		k:Box(nil, "Cross", s * 0.32, 0.2, 0, 0.36, 0.1, 0.56, BONE, { rz = 45 })
		k:Box(nil, "Cross", s * 0.32, 0.2, 0, 0.36, 0.1, 0.56, BONE, { rz = -45 })
	end)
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

-- the bread in the slots: two new slices come up after a while
local function bread(s, look)
	s:Colour("Crust", look and look[1] or CRUST)
	s:Colour("Ear", look and look[1] or CRUST)
	s:Colour("Crumb", look and look[2] or BREAD)
end

local function refill(s, after, look)
	local g = s.Groups
	s:Later(after, function()
		if s.Plays.Down then return end
		bread(s, look)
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

-- how a slice looks and ends, by how it was toasted
local KINDS = {
	Golden = { Prop = "Toast", Colours = { CRUST, BREAD }, Hops = { 3, 0.8 }, Hop = 1.35 },
	Early = { Prop = "White", Colours = WHITE, Hops = { 2, 0.35 }, Hop = 0.6 },
	Late = { Prop = "Black", Colours = BLACK, Hops = { 1, 0.2 }, Hop = 0.85 },
}

-- two slices shoot out of it (kind nil: by itself)
local function slices(s, kind, from, air, high, ways, roll)
	local g, look = s.Groups, KINDS[kind or "Golden"]
	s:Stop("Push")
	s:Stop("Down")
	s:Stop("Next")
	s:Colour("Glow", GLOW)
	s:Sound("ToastPop", nil, kind and kind ~= "Golden" and { Speed = kind == "Early" and 0.8 or 0.65 } or nil)
	s:Dust(from, 5, SMOKE, 1.2)
	local jump = 1.1 * (kind and look.Hop or 1)
	s:Play("Hop", 0.5, function(k)
		g.Body.CF = CFrame.new(0, jump * s.Scale * 4 * k * (1 - k), 0) * ANG(rad(-14) * sin(k * 3.14), 0, 0)
		g.Lever.CF = CFrame.new(0, -1.3 * s.Scale * math.max(1 - k * 5, 0), 0)
	end)
	s.Slices = {}
	for i = 1, 2 do
		local t = g["T" .. i]
		t.Size = 0
		local a, b = ways[i * 2 - 1], ways[i * 2]
		local way = b - a
		local side = UP:Cross(way.Magnitude > 0.1 and way.Unit or Vector3.zAxis)
		local slot = s:Point("Body", 0, 4.2, i == 1 and -0.42 or 0.42)
		local trail
		local toast = s:Throw(look.Prop, { slot, a }, { 0, air }, { 0, high }, {
			Radius = SLICE, Way = { a, b }, Roll = roll, Hops = look.Hops, Turn = CFrame.lookAt(Vector3.zero, side),
			OnLand = function(at)
				if kind == "Early" then
					s:Sound("TubeFlop", at, { Speed = 1.25 })
					s:Dust(at, 3, WHITE[2], 0.9)
				elseif kind == "Late" then
					s:Sound("ToastCrumble", at, { Speed = 0.7 })
					s:Dust(at + UP, 12, BLACK[2], 2.6)
					s:Dust(at + UP * 2.5, 6, SMOKE, 2)
				else
					s:Sound("ToastLand", at)
					s:Dust(at, 4, SMOKE, 1)
					s:Burst(at, { FIRE, FLAME }, 3, { Speed = 8, Size = 0.35, Life = 0.5 })
				end
			end,
			OnEnd = function(at)
				s:Burst(at + UP, look.Colours, 5, { Speed = 10, Size = 0.45, Life = 0.7, Ground = at.Y })
				if kind == "Early" then return end
				s:Dust(at, 4, SMOKE, 1.2)
				if kind ~= "Late" then s:Sound("ToastCrumble", at) end
			end,
		})
		if toast then
			s.Slices[i] = toast
			s:Grow(toast, s.A.Radius)
			-- sparks off its burning edge, smoke off a black one, nothing off a white one
			trail = function()
				if toast.Done then return end
				if kind == "Late" then
					s:Dust(toast.Last, 2, BLACK[2], 1)
				else
					s:Spark(toast.Last + UP * 0.6, 2, FIRE, 1.1)
					s:Cube(toast.Last + UP * 0.4, 0.42, math.random() < 0.5 and FIRE or FLAME, 0.45, { Glow = true, V = UP * 3, Spin = 0.6 })
				end
				s:Later(0.09, trail)
			end
			if kind ~= "Early" then s:Later(0.05, trail) end
		end
	end
end

function Show.On.Pop(s, from, air, high, ways, roll)
	slices(s, nil, from, air, high, ways, roll)
	refill(s, 0.7)
end

---------------------------------------------------------------- with a pilot
-- how the bread looks after u seconds of toasting
local function toasted(T, u)
	if u < T.From then
		local k = math.clamp((u - T.Early * 0.5) / (T.From - T.Early * 0.5), 0, 1)
		return WHITE[1]:Lerp(GOLD[1], k), WHITE[2]:Lerp(GOLD[2], k)
	end
	local k = math.clamp((u - T.To) / (T.Late - T.To), 0, 1)
	return GOLD[1]:Lerp(BLACK[1], k), GOLD[2]:Lerp(BLACK[2], k)
end

function Show.On.Down(s, quick)
	local g, P = s.Groups, s.A.Pilot
	local T, golden, step, smoke = P.Timing, false, -1, 0
	s:Stop("Push")
	s:Stop("Hop")
	s:Stop("Next")
	s:Sound("ToastLever")
	for i = 1, 2 do g["T" .. i].Size = 1 end
	s:Play("Down", P.Burnt / quick, function(k)
		local u = k * P.Burnt -- seconds of toasting
		local down = math.min(u / quick / 0.07, 1)
		g.Lever.CF = CFrame.new(0, -1.3 * s.Scale * down, 0)
		local rattle = u < T.From and 0.5 or u < T.To and 0.25 or 1.6
		for i = 1, 2 do g["T" .. i].CF = CFrame.new(0, (-SINK * down + 0.05 * rattle * sin(u * 46 + i * 2)) * s.Scale, 0) end
		-- squashed at once, then it strains; golden: it stands still for once
		local squash = math.max(1 - u / quick / 0.16, 0)
		g.Body.CF = CFrame.new(0, (-0.12 - 0.3 * squash) * s.Scale * down, 0) * ANG(0, 0, rad(2.2) * rattle * sin(u * 38))
		local n = math.floor(u * 14)
		if n ~= step then
			step = n
			local crust, crumb = toasted(T, u)
			s:Colour("Crust", crust)
			s:Colour("Ear", crust)
			s:Colour("Crumb", crumb)
			s:Colour("Glow", u < T.From and GLOW:Lerp(FLAME, u / T.From) or u < T.To and Color3.fromHex("fff2b0") or RED)
		end
		if u >= T.From and not golden then
			golden = true
			s:Sound("ToastDing")
			for i = 1, 2 do
				local slot = "T" .. i
				s:Spark(s:Point(slot, 0, 4.7, i == 1 and -0.42 or 0.42), 6, FLAME, 1.3)
			end
		end
		if u >= T.To and u >= smoke then
			smoke = u + 0.09
			s:Dust(s:Point("Body", 0, 4.5, 0), 2, u > T.Late and BLACK[2] or SMOKE, 0.9 + (u - T.To))
		end
	end, function()
		-- (what became of it got lost on the way here)
		g.Body.CF, g.Lever.CF = CFrame.identity, CFrame.identity
		s:Colour("Glow", GLOW)
		refill(s, 0, WHITE)
	end)
end

function Show.On.Toast(s, kind, from, air, high, ways, roll)
	slices(s, kind, from, air, high, ways, roll)
	refill(s, 0.22, WHITE)
	if kind == "Late" then -- it coughs
		for i = 1, 3 do
			s:Later(0.35 + i * 0.22, function()
				if s.Plays.Down then return end
				s:Dust(s:Point("Body", 0, 4.3, 0), 3, SMOKE, 1.1)
				s:Play("Hop", 0.16, function(k) s.Groups.Body.CF = CFrame.new(0, 0.3 * s.Scale * sin(k * 3.14), 0) * ANG(rad(9) * sin(k * 3.14), 0, 0) end)
			end)
		end
	end
end

-- the slices in the air go where the server sends them (at the time s.At)
function Show.Redirect(s, from, air, high, ways, roll)
	for i, toast in pairs(s.Slices or {}) do
		local a, b = ways[i * 2 - 1], ways[i * 2]
		s:Redirect(toast, { from, a }, { 0, air }, { 0, high }, { Way = { a, b }, Roll = roll })
	end
end

function Show.Step(s, _, now)
	if s.Plays.Push or s.Plays.Hop or s.Plays.Down then return end
	-- grumbling: it rattles its slices and shifts its weight
	local g = s.Groups
	g.Lever.CF = CFrame.identity
	g.Body.CF = ANG(0, rad(5) * math.clamp(sin(now * 1.1) * 3, -1, 1), rad(1.6) * sin(now * 9) * math.max(sin(now * 1.7), 0))
	if not s.Plays.Next then
		for i = 1, 2 do g["T" .. i].CF = CFrame.new(0, 0.1 * s.Scale * sin(now * 3 + i * 2), 0) end
	end
end

return Show
