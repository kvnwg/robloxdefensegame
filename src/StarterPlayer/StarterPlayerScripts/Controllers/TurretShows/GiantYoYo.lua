-- Giant Yo-Yo: the hand flicks, the yo-yo drops over the edge, runs down the wall and out through the crowd, screams on the spot
-- at the end of its string, and climbs all the way back into the hand.
-- Piloted (Act.Pilot) it goes round and round over the ground like a flail, a trail behind it that turns gold when it is fast.
-- From the act (Services.Acts.GiantYoYo): Fling(where it lands, seconds), Swing(where it is, speed), Yank(from, to, seconds, seconds up, run down?, how many),
--   Flick() (its pilot's own client: the hand, at once); Cast(corners of its way over the ground, seconds down the wall, out, on the spot, back,
--   up the wall); Whack(monsters it just hit).
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local DUST, STAR, GRASS = Color3.fromHex("c9b48e"), Color3.fromHex("ffd23a"), Color3.fromHex("6fae45")
local BUILT = 0.95 -- the yo-yo's radius as built
local LONG = 1     -- a piece of string as built

local Show = { On = {} }

-- Where the string bends: the edge of what it stands on, towards a place `clear` studs outside of it.
local function lipOf(s, foot: Vector3, clear: number): Vector3
	local base = s:Point(nil, 0, 0, 0)
	local off = Vector3.new(foot.X - base.X, 0, foot.Z - base.Z)
	return base + UP * 0.2 + (off.Magnitude > 0.1 and off.Unit or Vector3.zAxis) * math.max(off.Magnitude - clear, 0)
end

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

-- finger, the edge it bends round when it has to, the yo-yo
local function bend(edge: Vector3, finger: Vector3, at: Vector3)
	local out, to = Vector3.new(edge.X - finger.X, 0, edge.Z - finger.Z).Magnitude, Vector3.new(at.X - finger.X, 0, at.Z - finger.Z).Magnitude
	local free = to <= out or finger.Y + (at.Y - finger.Y) * out / to >= edge.Y -- (nothing in its way: straight)
	return free and { finger, at } or { finger, edge, at }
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
	local edge = lipOf(s, way[1], 0.7 * r + 0.8)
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
		string_(s, bend(edge, finger, at))
	end, function()
		s:Put("YoYo")
		g.YoYo.Size = 1
		g.Arm.CF, g.Hand.CF = CFrame.identity, CFrame.identity
		s:Sound("YoYoCatch")
	end)
end

---------------------------------------------------------------- piloted: a flail (Act.Pilot)
-- s.Fling = { Foot, Down, T0 (its throw), At, V, T1 (where it was and how fast at that moment), Home (it is on its way back since), ... }. Its pilot's own
-- client says where it is: s.Fling.Where() -> place, speed.
local GOLD, RED, CREAM = Color3.fromHex("ffd23a"), Color3.fromHex("ff4b3e"), Color3.fromHex("fff3d6")

function Show.On.Flick(s)
	s.FlickAt = os.clock()
	if s.Plays.Cast then -- (it was out by itself)
		s:Stop("Cast")
		s:Put("YoYo")
	end
	s:Sound("YoYoDrop")
end

function Show.On.Fling(s, foot, down)
	local now = os.clock()
	if now - (s.FlickAt or 0) > 0.4 then Show.On.Flick(s) end
	s.Fling = { Foot = foot, Down = down, T0 = now, At = foot, V = Vector3.zero, T1 = now + down, Trail = {}, Spun = 0 }
	return s.Fling
end

function Show.On.Swing(s, at, v)
	local F = s.Fling
	if not F then F = Show.On.Fling(s, at, 0) end -- (it was out already when you came)
	F.At, F.V, F.T1 = at, v, os.clock()
end

function Show.On.Yank(s, at, foot, secs, up, dead)
	local F = s.Fling or Show.On.Fling(s, foot, 0)
	F.Home, F.Start, F.Foot, F.Secs, F.Up, F.Dead = os.clock(), F.Last or at, foot, secs, up, dead
	if dead then
		s:Sound("YoYoSpin", at, { Speed = 0.6 })
	else
		s:Sound("YoYoDrop", at, { Speed = 1.35, Volume = 1.3 })
		s:Ring(at, 4, 0.2, STAR, 1)
	end
end

local function paint(s, colour)
	if s.Strung ~= colour then
		s.Strung = colour
		s:Colour("String", colour)
	end
end

local function over(s)
	s.Fling = nil
	s:Rope("Trail")
	paint(s, CREAM)
	s:Put("YoYo")
	local g = s.Groups
	g.YoYo.Size, g.Arm.CF, g.Hand.CF = 1, CFrame.identity, CFrame.identity
end

local function swing(s, F, now)
	local g, P = s.Groups, s.A.Pilot
	local dt = math.clamp(now - (F.Was or now), 0, 0.1)
	F.Was = now
	local r = P.Radius
	local small = BUILT * s.Scale
	local flick = math.clamp((now - (s.FlickAt or F.T0)) / 0.45, 0, 1)
	local finger = s:Point("Hand", 0, 3.9, -1.62)
	local at, v, size = nil, F.V, r / small
	local lip = Vector3.new(F.Foot.X, s:Point(nil, 0, 1.6, 0).Y, F.Foot.Z)
	local wall = nil -- 0 at the top of the wall, 1 at its foot
	if not F.Home and now < F.T0 + F.Down then
		wall = (now - F.T0) / F.Down
	elseif F.Home and now >= F.Home + F.Secs then
		wall = 1 - (now - F.Home - F.Secs) / F.Up
		if wall <= 0 then
			over(s)
			s:Sound("YoYoCatch")
			return
		end
	end
	if wall then
		local hang = finger - UP * 1.8 * s.Scale
		if wall < 0.35 then
			local e = wall / 0.35
			at = hang:Lerp(lip, e) + UP * (1.2 * sin(e * math.pi))
			size = 1 + (size - 1) * e
		else
			local e = (wall - 0.35) / 0.65
			at = lip:Lerp(F.Foot + UP * r, F.Home and e or e * e)
		end
		s:Rope("Trail")
	elseif F.Home then
		local e = (now - F.Home) / F.Secs
		local p = F.Start:Lerp(F.Foot, e)
		v = (F.Foot - F.Start) / F.Secs
		at = p + UP * (r + (F.Dead and math.abs(sin(e * F.Secs * 9)) * 1.6 or 1.5 * sin(e * math.pi)))
	else
		if F.Where then
			at, v = F.Where()
		else -- on from where it was, and gently over to where it is
			at = F.At + F.V * math.min(now - F.T1, 0.2)
			at = F.Last and F.Last:Lerp(at, 1 - math.exp(-30 * dt)) or at
		end
		at = Vector3.new(at.X, s:Ground(at.X, at.Z).Y + r, at.Z)
	end
	if not wall then
		if not F.Landed then
			F.Landed = true
			s:Sound("YoYoHit", F.Foot, { Volume = 1.3 })
			s:Dust(F.Foot, 5, DUST, 1.4)
		end
		local speed = v.Magnitude
		local fast = speed >= P.Fast
		local ends = not F.Home and F.T0 + F.Down + P.Last - now or 9
		local weak = F.Dead or ends < P.Warn
		paint(s, weak and (F.Dead or math.floor(now * 12) % 2 == 0) and RED or fast and GOLD or CREAM)
		if weak and not F.Home then at += Vector3.new(sin(now * 47), 0, sin(now * 39)) * 0.35 end
		if now >= (F.Mark or 0) then
			F.Mark = now + 0.03
			table.insert(F.Trail, 1, at)
			if #F.Trail > 11 then table.remove(F.Trail) end
		end
		F.Trail[1] = at
		if #F.Trail > 2 and not F.Dead then s:Rope("Trail", table.clone(F.Trail), r * (fast and 1.5 or 0.7), 0.1, fast and GOLD or CREAM, fast) else s:Rope("Trail") end
		F.Spun += (speed / r + 14) * dt
		if now >= (F.Dig or 0) then
			F.Dig = now + (fast and 0.06 or 0.14)
			local p = at - UP * (r - 0.4)
			s:Dust(p, 1, DUST, fast and 1.4 or 1)
			if fast then s:Cube(p, 0.45, math.random() < 0.6 and GRASS or DUST, 0.5, { V = -v * 0.25 + UP * 11, G = 40, Spin = 1 }) end
		end
		F.Last = at - UP * r
	else
		F.Spun += 28 * dt
	end
	-- it stands on edge along its way and leans into the bend
	local flat = Vector3.new(v.X, 0, v.Z)
	local dir = flat.Magnitude > 3 and flat.Unit or F.Dir or Vector3.new(at.X - finger.X, 0, at.Z - finger.Z).Unit
	local turn = F.Dir and F.Dir:Cross(dir).Y or 0
	F.Lean = (F.Lean or 0) + (math.clamp(turn * 0.1 / math.max(dt, 0.005), -0.9, 0.9) - (F.Lean or 0)) * math.min(15 * dt, 1)
	F.Dir = dir
	s:Put("YoYo", CFrame.lookAt(at, at + dir) * ANG(0, 0, F.Lean) * ANG(-F.Spun, 0, 0))
	g.YoYo.Size = size
	-- the hand pulls where it goes
	local back = F.Home and 1 or 0
	local f = flick < 1 and sin(flick * math.pi) or 0
	g.Arm.CF = ANG(rad(-14) * f + rad(24) * back, 0, rad(10) * sin(now * 6) * (1 - back))
	g.Hand.CF = ANG(rad(-40) * f + rad(30) * back, 0, rad(12) * sin(now * 6 + 0.6) * (1 - back))
	string_(s, bend(lipOf(s, wall and F.Foot or at, wall and P.Radius + 1.1 or (at - F.Foot).Magnitude + P.Radius + 1.1), finger, at))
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
	if s.Fling then return swing(s, s.Fling, now) end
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

function Show.Cleanup(s)
	s:Rope("Trail")
end

return Show
