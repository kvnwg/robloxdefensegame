-- Giant Yo-Yo: the hand flicks, the yo-yo drops over the edge, runs down the wall and out through the crowd, screams on the spot
-- at the end of its string, and climbs all the way back into the hand.
-- From the act (Services.Acts.GiantYoYo): Cast(corners of its way over the ground, seconds down the wall, out, on the spot, back,
--   up the wall); Whack(monsters it just hit).
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local DUST, STAR, GRASS = Color3.fromHex("c9b48e"), Color3.fromHex("ffd23a"), Color3.fromHex("6fae45")
local BUILT = 0.95 -- the yo-yo's radius as built
local LONG = 1     -- a piece of string as built

local Show = { On = {} }

-- where on its way over the ground (0 to 1 of it), and the way it looks there
local function along(way, far, k)
	local left = far * k
	for i = 2, #way do
		local d = way[i] - way[i - 1]
		local l = d.Magnitude
		if left <= l or i == #way then return way[i - 1] + d * math.clamp(left / math.max(l, 1e-3), 0, 1), d end
		left -= l
	end
	return way[1], Vector3.zAxis
end

-- the string from the finger to the yo-yo, by way of the points it bends round
local function string_(s, points)
	for i = 1, 3 do
		local a, b = points[math.min(i, #points)], points[math.min(i + 1, #points)]
		s:Reach("String" .. i, a, b, LONG)
	end
end

function Show.On.Cast(s, way, down, out, sleep, back, up)
	local g = s.Groups
	local r = s.A.Radius
	local far = 0
	for i = 2, #way do far += (way[i] - way[i - 1]).Magnitude end
	local lip = Vector3.new(way[1].X, s:Point(nil, 0, 1.6, 0).Y, way[1].Z)
	local foot = way[1] + UP * r
	-- the edge of the wall, which the string bends round (the act lets the yo-yo down 1 stud and 0.7 of its radius clear of it)
	local base = s:Point(nil, 0, 0, 0)
	local off = Vector3.new(way[1].X - base.X, 0, way[1].Z - base.Z)
	local edge = base + UP * 0.2 + (off.Magnitude > 0.1 and off.Unit or Vector3.zAxis) * math.max(off.Magnitude - 0.7 * r - 0.8, 0)
	local function bend(finger, at)
		local out, to = Vector3.new(edge.X - finger.X, 0, edge.Z - finger.Z).Magnitude, Vector3.new(at.X - finger.X, 0, at.Z - finger.Z).Magnitude
		local free = to <= out or finger.Y + (at.Y - finger.Y) * out / to >= edge.Y -- (nothing in its way: straight)
		return free and { finger, at } or { finger, edge, at }
	end
	local whole = down + out + sleep + back + up
	local small = BUILT * s.Scale
	local spun, last, landed, slept = 0, nil, false, false
	s:Sound("YoYoDrop")
	s:Play("Cast", whole, function(k)
		local t = k * whole
		-- the hand: up, a flick down, then it bobs with the string and pulls at the end
		local flick = t < 0.2 and sin(t / 0.2 * math.pi) * -0.6 or t < 0.45 and sin((t - 0.2) / 0.25 * math.pi) or 0
		local pull = math.clamp((t - down - out - sleep) / 0.2, 0, 1) * math.clamp((whole - t) / 0.2, 0, 1)
		g.Arm.CF = ANG(rad(-12) * flick + rad(14) * pull, 0, 0)
		g.Hand.CF = ANG(rad(-34) * flick + rad(20) * pull + rad(3) * sin(t * 30) * (t > down and 1 or 0), 0, 0)
		local finger = s:Point("Hand", 0, 3.9, -1.62)
		local hang = finger - UP * 1.8 * s.Scale
		local at, dir, size = nil, -Vector3.zAxis, r / small
		if t < down or t >= whole - up then
			-- over the lip and down the wall, or the same way back up
			local u = t < down and t / down or (whole - t) / up
			local first = math.min(0.16 / (t < down and down or up), 0.6)
			if u < first then
				local e = u / first
				at = hang:Lerp(lip, e) + UP * (1.2 * sin(e * math.pi))
				size = 1 + (size - 1) * e
			else
				local e = (u - first) / (1 - first)
				at = lip:Lerp(foot, t < down and e * e or e)
			end
			local d = way[2] and way[2] - way[1] or dir
			dir = Vector3.new(d.X, 0, d.Z)
		else
			local u = t - down
			local e = u < out and u / out or u < out + sleep and 1 or 1 - (u - out - sleep) / back
			local p, d = along(way, far, math.clamp(e, 0, 1))
			at, dir = p + UP * r, Vector3.new(d.X, 0, d.Z)
			if not landed then
				landed = true
				s:Sound("YoYoHit", foot, { Volume = 1.3 })
				s:Dust(way[1], 5, DUST, 1.3)
			end
			if u >= out and u < out + sleep then
				-- it digs in: grass and dust fly off it all round
				at += UP * 0.12 * sin(u * 60)
				if not slept then
					slept = true
					s:Sound("YoYoSpin", at)
					s:Ring(p, s.A.Throw, sleep, STAR, 1)
				end
				if s.At >= (s.Dig or 0) then
					s.Dig = s.At + 0.07
					local a = math.random() * 6.28
					s:Cube(p + UP * 0.4, 0.4, math.random() < 0.6 and GRASS or DUST, 0.5, { V = Vector3.new(math.cos(a) * 12, 9, math.sin(a) * 12), G = 40, Spin = 1 })
				end
			elseif s.At >= (s.Dig or 0) then
				s.Dig = s.At + 0.12
				s:Dust(p, 1, DUST, 1)
			end
		end
		-- it turns with the way it rolls, and like mad on the spot
		if last then spun += (at - last).Magnitude / r * (t < whole - up - back and 1 or -1) end
		if t > down + out and t < down + out + sleep then spun += 0.6 end
		last = at
		if dir.Magnitude < 0.05 then dir = -Vector3.zAxis end
		s:Put("YoYo", CFrame.lookAt(at, at + dir) * ANG(-spun, 0, 0))
		g.YoYo.Size = size
		string_(s, bend(finger, at))
	end, function()
		s:Put("YoYo")
		g.YoYo.Size = 1
		g.Arm.CF, g.Hand.CF = CFrame.identity, CFrame.identity
		s:Sound("YoYoCatch")
	end)
end

function Show.On.Whack(s, monsters)
	for i, m in ipairs(monsters) do
		local p = m and m.Parent and m.PrimaryPart and m.PrimaryPart.Position
		if p and i <= 3 then
			if i == 1 then s:Sound("YoYoHit", p) end
			s:Burst(p + UP, { STAR }, 2, { Speed = 12, Size = 0.35, Life = 0.45 })
		end
	end
end

function Show.Step(s, _, now)
	if s.Plays.Cast then return end
	-- little ups and downs on a short string
	local g = s.Groups
	local bob = math.abs(sin(now * 2.6))
	g.Arm.CF = ANG(rad(3) * sin(now * 1.3), 0, rad(3) * sin(now * 1.1))
	g.Hand.CF = ANG(rad(-9) * (1 - bob), 0, 0)
	local finger = s:Point("Hand", 0, 3.9, -1.62)
	local at = finger - UP * (0.9 + 1.5 * bob) * s.Scale
	s:Put("YoYo", CFrame.lookAt(at, at + (s.Groups.Head.World or s.Hitbox.CFrame).LookVector) * ANG(now * 9, 0, 0))
	string_(s, { finger, at })
end

return Show
