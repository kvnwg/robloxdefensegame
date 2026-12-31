-- Rock Goat: rears up on its hind legs, comes down and headbutts the boulder off its ledge; the boulder hops and rolls away
-- and falls apart at the end. A new one pops up. In between it chews.
--   Butt(points, times, arcs): the boulder's way (Util.ShowMath.Path). times[1] = when the horns hit it (the wind-up, about
--   0.35 s); points[1] = where it lies then (its middle), the others where it touches the ground.
local GREY = { Color3.fromHex("b3afa6"), Color3.fromHex("8d8a82"), Color3.fromHex("bfbab0") }
local DUST = Color3.fromHex("cfc6b4")
local ANG, rad = CFrame.Angles, math.rad

local Show = { On = {}, Props = {} }

function Show.Props.Boulder(k)
	k:Lump(nil, "Boulder", 0, 0, 0, 1.35, k.C.Stone)
end

-- up on the hind legs (0 to 1), and how far the horns are down (0 to 1)
local function pose(s, up: number, down: number)
	local g = s.Groups
	g.Body.CF = ANG(rad(34) * up - rad(7) * down, 0, 0) * CFrame.new(0, 0, -0.28 * s.Scale * down)
	g.Fore.CF = ANG(rad(-62) * up, 0, 0)
	g.Neck.CF = ANG(rad(16) * up - rad(48) * down, 0, 0)
end

function Show.On.Butt(s, points, times, arcs)
	local wind = times[1]
	local all = wind + 0.4
	local hit = false
	s:Sound("GoatSnort")
	s:Play("Butt", all, function(k)
		local t = k * all
		if t < wind then
			local u = t / wind
			-- up in the first two thirds, then down on it
			local up = u < 0.65 and 1 - (1 - u / 0.65) ^ 2 or 1 - ((u - 0.65) / 0.35) ^ 2
			pose(s, up, u > 0.65 and ((u - 0.65) / 0.35) ^ 2 or 0)
		else
			if not hit then
				hit = true
				s.Groups.Boulder.Size = 0
				s:Sound("GoatButt", points[1])
				s:Dust(points[1], 4, DUST, 0.8)
			end
			local u = (t - wind) / 0.4
			pose(s, 0, (1 - u) ^ 2)
		end
	end)
	s:Throw("Boulder", points, times, arcs, {
		Radius = 0.62,
		OnLeg = function(i, at)
			if i < 2 then return end
			s:Dust(at, 4, DUST, 1)
			s:Burst(at, GREY, 2, { Speed = 9, Size = 0.3, Life = 0.6 })
			s:Sound("StoneBounce", at, { Speed = 1 + i * 0.06 })
		end,
		OnEnd = function(at)
			s:Burst(at, GREY, 8, { Speed = 13, Size = 0.5 })
			s:Dust(at, 6, DUST, 1.2)
			s:Sound("StoneBreak", at)
		end,
	})
	-- the next stone
	s:Later(wind + 0.55, function()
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
	if s.Plays.Butt then return end
	-- chewing, and a look round now and then
	local g = s.Groups
	g.Body.CF = CFrame.identity
	g.Fore.CF = CFrame.identity
	g.Neck.CF = ANG(rad(2.5) * math.sin(now * 7), rad(14) * math.clamp(math.sin(now * 0.9) * 3, -1, 1), rad(3) * math.sin(now * 3.5))
end

return Show
