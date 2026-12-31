-- Spring Glove: bobs and weaves in its ring like a boxer. It pulls back, shoots out on its spring as far as it has to, POW, and
-- snaps back shaking.
-- From the act (Services.Acts.SpringGlove): Punch(where to, seconds it pulls back, seconds it shoots out); Pow(where it hit, or
--   false: nobody); Crash(where the monster landed, how many it knocked into).
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local OUT = ANG(rad(-90), 0, 0) -- turns the glove so its knuckles go where a CFrame looks
local BARS, RADIUS, BAR = 14, 0.62, 0.8857 -- of the spring, as in the model: how many, how wide, how long each
local STARS = { Color3.fromHex("ffd23a"), Color3.fromHex("fff3df") }
local DUST = Color3.fromHex("e6dcc6")
local HOLD, BACK = 0.1, 0.32 -- seconds the glove stays out, and takes to come home
local BIG = 1.6           -- how big it is at the end of a punch

local Show = { On = {} }

-- the spring runs from the canvas into the cuff: a square coil
local function spring(s, glove: CFrame, size: number)
	local foot = s:Point("Head", 0, 1.1, 0.2)
	local to = glove.Position
	local way = to - foot
	local far = way.Magnitude
	local at = CFrame.lookAt(foot, to, math.abs(way.Y) > 0.98 * far and Vector3.zAxis or UP)
	local r = RADIUS * s.Scale * size
	local was = foot
	for i = 1, BARS do
		local a = rad(45 + i * 90)
		local p = i == BARS and to or at * Vector3.new(math.cos(a) * r, math.sin(a) * r, -far * i / BARS)
		s:Reach("S" .. i, was, p, BAR)
		s.Groups["S" .. i].Size = size
		was = p
	end
end

function Show.On.Punch(s, to, windup, fly)
	local g = s.Groups
	s:Sound("GloveWind")
	local whole = windup + fly + HOLD + BACK
	local hit
	s:Play("Punch", whole, function(k)
		local t = k * whole
		local home = s:Home("Glove")
		local rest = home.Position
		local look = CFrame.lookAt(rest, to) * OUT
		-- (its cuff stops short, so the knuckles are where they hit)
		local out = to - (to - rest).Unit * 2.4 * s.Scale * BIG
		local size, thin, cf = 1, 1, nil
		if t < windup then
			-- back and down, squeezed
			local u = 1 - (1 - t / windup) ^ 2
			cf = home:Lerp(look, u) * CFrame.new(0, -1.1 * s.Scale * u, 0)
			size = 1 - 0.08 * u
		elseif t < windup + fly + HOLD then
			local u = math.min((t - windup) / fly, 1)
			cf = look.Rotation + rest:Lerp(out, u)
			size = 1 + (BIG - 1) * u
			thin = 1 + 0.5 * u
			if u >= 1 and not hit then
				hit = true
				s:Sound("GlovePow", to)
			end
		else
			local u = (t - windup - fly - HOLD) / BACK
			local e = 1 - (1 - u) ^ 3
			-- past home and shaking
			cf = (look.Rotation + out:Lerp(rest, e)):Lerp(home, e) * ANG(0, 0, rad(16) * sin(u * 22) * (1 - u))
			size = BIG + (1 - BIG) * e
			thin = 1 + 0.5 * (1 - e)
		end
		s:Put("Glove", cf)
		g.Glove.Size = size
		spring(s, cf, thin)
	end, function()
		s:Put("Glove")
		g.Glove.Size = 1
	end)
end

function Show.On.Pow(s, at)
	if not at then return end
	s:Burst(at, STARS, 8, { Speed = 17, Size = 0.42, Life = 0.55 })
	s:Spark(at, 5, STARS[1], 1.2)
	s:Sound("GloveBell")
end

function Show.On.Crash(s, at, n)
	s:Dust(at, 5, DUST, 1.4)
	if n > 1 then s:Ring(at, s.A.Crash, 0.3, DUST, 0.7) end
	s:Sound("GloveCrash", at)
end

function Show.Step(s, _, now)
	if s.Plays.Punch then return end
	-- bobbing and weaving, a jab at the air now and then
	local jab = math.max(sin(now * 1.9) - 0.86, 0) * 7
	s.Groups.Glove.CF = CFrame.new(0.5 * s.Scale * sin(now * 2.6), 0.25 * s.Scale * math.abs(sin(now * 5.2)), -0.5 * s.Scale * jab)
		* ANG(rad(-10) - rad(38) * jab, 0, rad(-14) * sin(now * 2.6))
	spring(s, s:Home("Glove") * s.Groups.Glove.CF, 1)
end

return Show
