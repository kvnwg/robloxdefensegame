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

-- a bend from a to b that pulls towards c, u = 0 to 1: where, and the way it goes there
local function curve(a: Vector3, c: Vector3, b: Vector3, u: number): (Vector3, Vector3)
	return a:Lerp(c, u):Lerp(c:Lerp(b, u), u), (c - a) * (1 - u) + (b - c) * u
end

-- the spring runs from the canvas into the cuff: a square coil. over = a point it bends towards on its way (nil: straight)
local function spring(s, glove: CFrame, size: number, over: Vector3?)
	local foot = s:Point("Head", 0, 1.1, 0.2)
	local to = glove.Position
	local way = to - foot
	local far = way.Magnitude
	local at = CFrame.lookAt(foot, to, math.abs(way.Y) > 0.98 * far and Vector3.zAxis or UP)
	local r = RADIUS * s.Scale * size
	local was = foot
	for i = 1, BARS do
		local a = rad(45 + i * 90)
		local x, y = math.cos(a) * r, math.sin(a) * r
		local p
		if i == BARS then
			p = to
		elseif over then
			local mid, dir = curve(foot, over, to, i / BARS)
			local side = Vector3.new(way.X, 0, way.Z).Unit:Cross(UP)
			p = mid + side * x + side:Cross(dir.Unit) * y
		else
			p = at * Vector3.new(x, y, -far * i / BARS)
		end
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
	local bob = g.Glove.CF -- (it weaved to somewhere: that goes as it pulls back, or it would punch crooked)
	s:Play("Punch", whole, function(k)
		local t = k * whole
		local home = s:Home("Glove")
		local rest = home.Position
		-- straight at it; from a wall at somebody right under it: out over the edge first, then down on his head
		local flat = Vector3.new(to.X - rest.X, 0, to.Z - rest.Z)
		local steep = flat.Magnitude < 0.1 and 0 or math.clamp((16 - flat.Magnitude) / 5, 0, 1) * math.clamp((rest.Y - to.Y - 5) / 4, 0, 1)
		local start = rest + UP * 1.4 * s.Scale * steep -- (lying down it clears the ropes)
		local over = start:Lerp(to, 0.5):Lerp(Vector3.new(to.X, start.Y, to.Z), steep)
		-- (its cuff stops short, so the knuckles are where they hit)
		local out = to - (to - over).Unit * 2.4 * s.Scale * BIG
		over = start:Lerp(out, 0.5):Lerp(over, steep)
		local function pose(u) -- where the glove is on that way, knuckles first
			local at, dir = curve(start, over, out, u)
			if steep == 0 then return CFrame.lookAt(at, at + dir) * OUT end
			local side = flat.Unit:Cross(UP)
			return CFrame.fromMatrix(at, side, side:Cross(dir.Unit)) * OUT
		end
		local size, thin, cf = 1, 1, nil
		if t < windup then
			-- back and down, squeezed
			local u = 1 - (1 - t / windup) ^ 2
			cf = home:Lerp(pose(0), u) * CFrame.new(0, -1.1 * s.Scale * u, 0)
			size = 1 - 0.08 * u
		elseif t < windup + fly + HOLD then
			local u = math.min((t - windup) / fly, 1)
			cf = pose(u)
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
			cf = pose(1 - e):Lerp(home, e) * ANG(0, 0, rad(16) * sin(u * 22) * (1 - u))
			size = BIG + (1 - BIG) * e
			thin = 1 + 0.5 * (1 - e)
		end
		s:Put("Glove", cf)
		g.Glove.CF = bob:Lerp(CFrame.identity, math.min(t / windup, 1))
		g.Glove.Size = size
		local at = cf.Position
		local under = steep * math.clamp((start.Y - at.Y) / 4, 0, 1)
		spring(s, cf, thin, under > 0 and s:Point("Head", 0, 1.1, 0.2):Lerp(at, 0.5):Lerp(Vector3.new(at.X, start.Y, at.Z), under) or nil)
	end, function()
		s:Put("Glove")
		g.Glove.Size = 1
	end)
end

function Show.On.Pow(s, at)
	if not at then
		s.Whiff = os.clock() -- (nobody there: it comes home dizzy)
		return
	end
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
	local dizzy = s.Whiff and (os.clock() - s.Whiff) / 1.1 or 1
	if dizzy < 1 then -- round and round on its spring
		local a, w = dizzy * 13, 1 - dizzy
		s.Groups.Glove.CF *= CFrame.new(1.1 * s.Scale * w * sin(a), 0, 1.1 * s.Scale * w * math.cos(a)) * ANG(rad(24) * w * math.cos(a), 0, rad(-24) * w * sin(a))
	end
	spring(s, s:Home("Glove") * s.Groups.Glove.CF, 1)
end

return Show
