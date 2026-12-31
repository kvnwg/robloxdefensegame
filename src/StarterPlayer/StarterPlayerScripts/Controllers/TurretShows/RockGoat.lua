-- Rock Goat: rears up on its hind legs, comes down and headbutts the boulder off its ledge; the boulder flies, thumps down, hops
-- on over the ground, slower and slower, and falls apart. The next one pops up. In between the goat chews.
-- From the act (Services.Acts.RockGoat): Butt(where it aims, seconds it winds up); Rock(from, seconds in the air, how high,
--   corners of the way it rolls, seconds it rolls: it slows down evenly). Thump isn't needed: the boulder lands by itself.
local RS = game:GetService("ReplicatedStorage")
local ShowMath = require(RS.Shared.Util.ShowMath)
local SAND = { Color3.fromHex("cf9660"), Color3.fromHex("bd834e"), Color3.fromHex("dca873") } -- (as in its model)
local DUST = Color3.fromHex("cfc6b4")
local ANG, rad = CFrame.Angles, math.rad

local Show = { On = {}, Props = {} }

function Show.Props.Boulder(k)
	k:Lump(nil, "Boulder", 0, 0, 0, 1.35, SAND)
end

-- up on the hind legs (0 to 1), and how far the horns are down (0 to 1)
local function pose(s, up: number, down: number)
	local g = s.Groups
	g.Body.CF = ANG(rad(34) * up - rad(7) * down, 0, 0) * CFrame.new(0, 0, -0.28 * s.Scale * down)
	g.Fore.CF = ANG(rad(-62) * up, 0, 0)
	g.Neck.CF = ANG(rad(16) * up - rad(48) * down, 0, 0)
end

function Show.On.Butt(s, _, wind)
	s:Sound("GoatSnort")
	s:Play("Butt", wind, function(u)
		-- up in the first two thirds, then down on it
		local up = u < 0.65 and 1 - (1 - u / 0.65) ^ 2 or 1 - ((u - 0.65) / 0.35) ^ 2
		pose(s, up, u > 0.65 and ((u - 0.65) / 0.35) ^ 2 or 0)
	end)
end

function Show.On.Rock(s, from, air, high, way, roll)
	s:Stop("Butt")
	s.Groups.Boulder.Size = 0
	s:Sound("GoatButt", from)
	s:Dust(from, 4, DUST, 0.8)
	s:Play("After", 0.4, function(k) pose(s, 0, (1 - k) ^ 2) end)
	local points, times = ShowMath.Follow(from, air, way, roll)
	points[1] = s:Point("Boulder", 0, 0.83, -1.55) -- (off its ledge, not out of the goat's mouth)
	local n = 0
	local function lands(at)
		n += 1
		s:Dust(at, n == 1 and 6 or 4, DUST, n == 1 and 1.4 or 1)
		s:Burst(at, SAND, n == 1 and 4 or 2, { Speed = 9, Size = 0.35, Life = 0.6 })
		s:Sound("StoneBounce", at, { Speed = 0.94 + n * 0.06, Volume = 1.15 - n * 0.15 })
	end
	local rock = s:Throw("Boulder", points, times, { 0, high }, {
		Radius = 0.62, Slow = { air, roll }, Hops = { 4, 1.8 }, OnHop = lands,
		OnLeg = function(i, at) if i == 2 then lands(at) end end,
		OnEnd = function(at)
			s:Burst(at, SAND, 8, { Speed = 13, Size = 0.5 })
			s:Dust(at, 6, DUST, 1.2)
			s:Sound("StoneBreak", at)
		end,
	})
	s:Grow(rock, s.A.Radius) -- (as big as it hits: from the ledge it swells in the air, so it reads from far off)
	-- the next stone
	s:Later(0.55, function()
		s:Play("Next", 0.3, function(k)
			local g = s.Groups.Boulder
			g.Size = 0.35 + 0.65 * k
			g.CF = CFrame.new(0, (k - 1) * 0.9 * s.Scale + math.sin(k * math.pi) * 0.35 * s.Scale, 0) * ANG(0, 0, (1 - k) * 2)
		end, function()
			s.Groups.Boulder.Size, s.Groups.Boulder.CF = 1, CFrame.identity
		end)
	end)
end

function Show.Step(s, _, now)
	if s.Plays.Butt or s.Plays.After then return end
	-- chewing, and a look round now and then
	local g = s.Groups
	g.Body.CF = CFrame.identity
	g.Fore.CF = CFrame.identity
	g.Neck.CF = ANG(rad(2.5) * math.sin(now * 7), rad(14) * math.clamp(math.sin(now * 0.9) * 3, -1, 1), rad(3) * math.sin(now * 3.5))
end

return Show
