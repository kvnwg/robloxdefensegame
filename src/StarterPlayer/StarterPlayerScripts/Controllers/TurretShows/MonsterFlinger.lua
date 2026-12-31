-- The Monster Flinger: the trunk shoots out as long as it needs to be, grabs a real monster (s:Carry), and round and round it goes over
-- the elephant's head, faster and faster, hat and ears flying; then it lets go. The monster comes down flat in the crowd, bowls on
-- through it on its back in a wake of dust, and gets up at the end. What is too heavy gets slapped, left and right.
-- From the act (Services.Acts.MonsterFlinger): Reach(monster or false, where, seconds till the trunk is there); Fling(monster, from, where
--   it comes down, where the skid ends, how big, seconds in all); Crash(where, how wide, hits); Slap(monster or false, where, seconds,
--   the last one?); Miss(). With a pilot: Whirl(monster or false, from where, seconds at most, yaw it points at first); Toss(monster, where it
--   comes down, where the skid ends, how big, seconds in the air, seconds it skids, 0 to 1 of the speed, yaw); World(monster, where it comes
--   down, seconds in all, seconds it falls, yaw).
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local HIDE, SNOUT = Color3.fromHex("8ea6cf"), Color3.fromHex("f4a3b4")
local EARTH = { Color3.fromHex("8a6a44"), Color3.fromHex("a5834f"), Color3.fromHex("7fae4a") }
local MUD = Color3.fromHex("6e4b26")
local DUST = Color3.fromHex("e6dcc4")
local STARS = { Color3.fromHex("ffd84f"), Color3.fromHex("fff3b8") }
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local TURNS = 2.4   -- times round
local ROUND = 5.2   -- studs from the middle (at the model's size)
local OVER = 2.6    -- studs over its head
local BACK = 0.3    -- seconds the trunk takes home
local TAU = 2 * math.pi

local Show = { On = {}, Props = {} }

function Show.Props.Snout(k)
	k:Lump(nil, "SnoutTip", 0, 0, 0, 1.1, { SNOUT, SNOUT })
end

local function root(s) return s:Point("Skull", 0, 4.65, -1.35) end

-- the long trunk from its face to a point; up: how high it bows
local function trunk(s, to, up)
	local g = s.Groups
	g.Trunk.Size, g.Trunk2.Size = 0, 0
	local from = root(s)
	local p = {}
	for i = 0, 7 do
		local k = i / 7
		p[i + 1] = from:Lerp(to, k) + V3(0, 4 * up * k * (1 - k), 0)
	end
	s.Far = to
	s:Rope("Trunk", p, 0.95 * s.Scale, 0.6 * s.Scale, HIDE)
	if not s.Nose then s.Nose = s:Actor("Snout", 0.85) end
	if s.Nose then s.Nose.CF = CFrame.lookAt(to, to + (to - from) + V3(0, 1e-3, 0)) end
end

local function away(s)
	s:Rope("Trunk")
	s:Free(s.Nose)
	s.Nose = nil
end

local function home(s)
	s:Stop("Out")
	local from = s.Far
	if not from then return end
	s.Far = nil
	s:Play("In", BACK, function(k)
		local to = s:Point("Skull", 0, 3.7, -2.9)
		trunk(s, from:Lerp(to, 1 - (1 - k) ^ 2) + V3(0, 1.5 * sin(k * math.pi), 0), 1.5 * (1 - k))
	end, function()
		away(s)
		s.Far = nil
		s:Play("Pop", 0.25, function(k)
			local f = k * (1.6 - 0.6 * k)
			s.Groups.Trunk.Size, s.Groups.Trunk2.Size = f, f
		end, function() s.Groups.Trunk.Size, s.Groups.Trunk2.Size = 1, 1 end)
	end)
end

function Show.Setup(s) s.Lean, s.Till = 0, 0 end

local function where(m, at)
	return m and m.Parent and m.PrimaryPart and m.PrimaryPart.Position or at
end

function Show.On.Reach(s, m, at, seconds)
	s:Stop("In")
	s:Stop("Pop")
	s:Sound("FlingGrab")
	s.Till = s.At + seconds + 0.5 -- (no word after that: it goes home)
	local from = s:Point("Trunk2", 0, 3.7, -2.9)
	s:Play("Out", seconds, function(k)
		trunk(s, from:Lerp(where(m, at), k * k * (3 - 2 * k)), 1.8 * sin(k * math.pi))
		s.Lean = -k
	end)
end

function Show.On.Fling(s, m, from, down, ends, big, seconds)
	s:Stop("Out")
	s:Stop("In")
	local slide = math.min(s.A.Slide, seconds * 0.25)
	local fly = math.min(s.A.Fly, seconds * 0.3)
	local whirl = seconds - slide - fly
	s.Till = s.At + seconds + 0.5
	local size = s.Scale
	local mid = s:Point(nil, 0, 5.6, 0) + V3(0, OVER * size, 0)
	local flat = V3(down.X - mid.X, 0, down.Z - mid.Z)
	flat = flat.Magnitude > 0.5 and flat.Unit or V3(0, 0, -1)
	local last = math.atan2(-flat.X, flat.Z) -- the angle at which it flies off that way
	local r = ROUND * size
	local function round(t) -- where it is on its way round, and the angle
		local k = t / whirl
		local a = last - TURNS * 2 * math.pi * (1 - k ^ 1.6)
		local out = r * (0.75 + 0.25 * k)
		return mid + V3(math.cos(a) * out, sin(a * 1 + 0.6) * 0.7 * size, sin(a) * out), a
	end
	local go = round(whirl)
	s:Burst(from, EARTH, 5, { Speed = 9, Size = 0.4 })
	for i = 1, 3 do
		s:Later(whirl * ((i - 0.6) / TURNS / 1.15) ^ 0.625, function() s:Sound("FlingWhirl", nil, { Speed = 0.8 + 0.15 * i }) end)
	end
	s:Carry(m, seconds, function(_, t, h)
		if t < whirl then
			local p, a = round(t)
			local up = math.min(t / 0.22, 1)
			up = up * up * (3 - 2 * up)
			-- held by its boots, head outwards
			return CF(from:Lerp(p, up)) * ANG(0, -a - math.pi / 2, 0) * ANG(rad(-90) * up, 0, 0) * CF(0, 0.3 * h.Size * up, 0)
		end
		local lie = down + V3(0, 0.55 * h.Size, 0)
		local look = CFrame.lookAt(Vector3.zero, flat)
		if t < whirl + fly then -- flat through the air, turning like a screw
			local f = (t - whirl) / fly
			local p = go:Lerp(lie, f) + V3(0, 1.6 * 4 * f * (1 - f), 0)
			return CF(p) * look * ANG(rad(-90), 0, 0) * ANG(0, f * 9, 0)
		end
		local f = math.min((t - whirl - fly) / slide, 1)
		local e = 1 - (1 - f) ^ 1.7
		local p = lie:Lerp(ends + V3(0, 0.55 * h.Size, 0), e) + V3(0, 1.1 * math.abs(sin(f * math.pi * 2)) * (1 - f), 0)
		return CF(p) * ANG(0, e * 9, 0) * look * ANG(rad(-90), 0, 0)
	end)
	s:Play("Whirl", whirl, function(k)
		local p, a = round(k * whirl)
		local up = math.min(k * whirl / 0.22, 1)
		trunk(s, from:Lerp(p, up), 1.7 * size)
		-- it leans against the pull, and rises off its seat
		s.Whirl, s.Angle = up, a
		s.Lean = 0
	end, function()
		s.Whirl = nil
		s:Sound("FlingThrow", go)
		s:Play("Throw", 0.45, function(k) s.Lean = -1.7 * sin(math.min(k * 1.6, 1) * math.pi / 2) * (1 - k) end, function() s.Lean = 0 end)
		home(s)
	end)
	-- the skid ploughs up the lane
	for i = 1, 4 do
		s:Later(whirl + fly + slide * i / 5, function()
			local e = 1 - (1 - i / 5) ^ 1.7
			local p = down:Lerp(ends, e)
			s:Dust(p, 3, DUST, 1.3 * big)
			s:Burst(p + V3(0, 0.4, 0), EARTH, 3, { Speed = 11, Size = 0.6, Ground = p.Y })
			local name = "Furrow" .. i
			s:Play(name, 1.3, function(k) s:Spot(name, p + V3(0, 0.08, 0), 2.1 * big, MUD, 0.25 + 0.75 * k * k) end, function() s:Spot(name) end)
		end)
	end
end

---------------------------------------------------------------- piloted: round and round until it is let go
-- the angle its hand is at `t` seconds after it began, and where that is
local function hand(s, h, t)
	local P = s.A.Pilot
	local turns = PilotMoves.Turns(t, P.Once, P.Twice)
	local a = math.pi - h.Yaw + TAU * turns
	local size = s.Scale
	local out = ROUND * size * (0.75 + 0.3 * math.min(turns / 2, 1))
	return s:Point(nil, 0, 5.6, 0) + V3(math.cos(a) * out, (OVER + sin(a + 0.6) * 0.7) * size, sin(a) * out), a, turns
end

-- what the trunk holds (m: false = nobody, it goes round alone) is whirled for `seconds` at most. s.Swing = what goes on
function Show.Whirl(s, m, from, seconds, yaw)
	s:Stop("Out")
	s:Stop("In")
	s:Stop("Pop")
	local h = { M = m or nil, From = from, T0 = s.At, Yaw = yaw, Rung = 0 }
	s.Swing = h
	s.Till = s.At + seconds + 1.5
	s:Burst(from, EARTH, 5, { Speed = 9, Size = 0.4 })
	if m then
		s:Carry(m, seconds + 2, function(_, t, held)
			local go = h.Go
			if go then return Show.Flies(h, go, h.T0 + t, held) end
			local p, a = hand(s, h, t)
			local up = math.min(t / 0.16, 1)
			up = up * up * (3 - 2 * up)
			return CF(from:Lerp(p, up)) * ANG(0, -a - math.pi / 2, 0) * ANG(rad(-90) * up, 0, 0) * CF(0, 0.3 * held.Size * up, 0)
		end)
	end
	s:Play("Whirl", seconds + 1.5, function()
		local t = s.At - h.T0
		local p, a, turns = hand(s, h, t)
		trunk(s, from:Lerp(p, math.min(t / 0.16, 1)), 1.7 * s.Scale)
		s.Whirl, s.Angle, s.Lean = math.min(t / 0.16, 1), a, 0
		-- a whoosh every time it comes by
		if turns * 2 > h.Rung then
			h.Rung += 1
			s:Sound("FlingWhirl", nil, { Speed = 0.8 + 0.12 * h.Rung })
		end
	end, function() Show.Drop(s) end)
	return h
end

-- where the thrown one is at server time `now`
function Show.Flies(h, go, now, held)
	local t = now - go.T
	local flat = go.Flat
	local look = CFrame.lookAt(Vector3.zero, flat)
	if go.World then -- up and away behind the horizon, and down out of the sky
		if t < go.Seconds - go.World then
			if t > 0.45 then return nil end
			return CF(go.From + flat * 170 * t + V3(0, 90 * t, 0)) * look * ANG(rad(-90), 0, 0) * ANG(0, t * 22, 0)
		end
		local f = math.min((t - go.Seconds + go.World) / go.World, 1)
		return CF(go.Down + V3(0, 0.6 * held.Size + 60 * (1 - f), 0)) * ANG(rad(180), 0, 0) * ANG(0, f * 5, 0)
	end
	local lie = go.Down + V3(0, 0.55 * held.Size, 0)
	if t < go.Fly then -- flat through the air, turning like a screw
		local f = math.max(t, 0) / go.Fly
		return CF(go.From:Lerp(lie, f) + V3(0, 6.4 * f * (1 - f), 0)) * look * ANG(rad(-90), 0, 0) * ANG(0, f * 9, 0)
	end
	local f = math.min((t - go.Fly) / go.Slide, 1)
	local e = 1 - (1 - f) ^ 1.7
	return CF(lie:Lerp(go.Ends + V3(0, 0.55 * held.Size, 0), e) + V3(0, 1.1 * math.abs(sin(f * math.pi * 2)) * (1 - f), 0)) * ANG(0, e * 9, 0) * look * ANG(rad(-90), 0, 0)
end

-- the trunk lets go (go: how what it held flies, nil: it held nobody)
function Show.Drop(s, go)
	local h = s.Swing
	s.Swing = nil
	s:Stop("Whirl")
	s.Whirl = nil
	s.Till = s.At + 1.2
	if h and go then
		local t = s.At - h.T0
		local from, _, turns = hand(s, h, t)
		go.T, go.From = s.At, h.From:Lerp(from, math.min(t / 0.16, 1))
		h.Go = go
		s:Sound("FlingThrow", go.From, { Speed = 0.8 + 0.15 * turns })
		s:Play("Throw", 0.4, function(k) s.Lean = -1.7 * sin(math.min(k * 1.6, 1) * math.pi / 2) * (1 - k) end, function() s.Lean = 0 end)
	end
	home(s)
	return h
end

-- where it comes down and how it skids on; the lane is ploughed up
function Show.Toss(s, down, ends, big, fly, slide, much, yaw)
	local flat = V3(down.X - s.Hitbox.Position.X, 0, down.Z - s.Hitbox.Position.Z)
	flat = flat.Magnitude > 0.5 and flat.Unit or V3(-sin(yaw), 0, -math.cos(yaw))
	local go = { Flat = flat, Down = down, Ends = ends, Fly = fly, Slide = slide }
	local h = Show.Drop(s, go)
	for i = 1, 4 do
		s:Later(fly + slide * i / 5, function()
			local e = 1 - (1 - i / 5) ^ 1.7
			local p = go.Down:Lerp(go.Ends, e)
			s:Dust(p, 3, DUST, 1.3 * big)
			s:Burst(p + V3(0, 0.4, 0), EARTH, 3, { Speed = 11 + 6 * much, Size = 0.6, Ground = p.Y })
			local name = "Furrow" .. i
			s:Play(name, 1.3, function(k) s:Spot(name, p + V3(0, 0.08, 0), 2.1 * big, MUD, 0.25 + 0.75 * k * k) end, function() s:Spot(name) end)
		end)
	end
	return h, go
end

function Show.World(s, down, seconds, falls, yaw)
	local go = { World = falls, Seconds = seconds, Flat = V3(-sin(yaw), 0, -math.cos(yaw)), Down = down, Ends = down }
	local h = Show.Drop(s, go)
	s:Play("Shrug", 0.8, function(k) s.Shrug = sin(k * math.pi * 4) * (1 - k) end, function() s.Shrug = 0 end)
	return h, go
end

function Show.On.Whirl(s, m, from, seconds, yaw) Show.Whirl(s, m, from, seconds, yaw) end
function Show.On.Toss(s, _, ...) Show.Toss(s, ...) end
function Show.On.World(s, _, ...) Show.World(s, ...) end

function Show.On.Crash(s, at, wide, n)
	local first = wide > 0.75 * s.A.Blast * s.A.Small
	s:Burst(at + V3(0, 0.6, 0), first and EARTH or STARS, first and 18 or math.min(4 + n, 9), { Speed = first and 21 or 14, Size = first and 0.95 or 0.6, Ground = at.Y })
	s:Dust(at, first and 8 or 4, DUST, first and 2.6 or 1.6)
	if first then
		s:Ring(at, wide, 0.35, DUST, 1.5)
		s:Sound("FlingLand", at)
	elseif n > 1 then
		s:Play("Cheer", 0.7, function(k) s.Cheer = sin(k * math.pi) end, function() s.Cheer = 0 end)
	end
end

function Show.On.Slap(s, m, at, seconds, final)
	s:Stop("Out")
	s:Stop("In")
	s:Stop("Whirl")
	s.Swing, s.Whirl = nil, nil
	s.Side = -(s.Side or 1)
	local side = s.Side
	s.Till = s.At + seconds + 0.5
	local start = s.Far or root(s)
	local hit = false
	s:Play("Slap", seconds, function(k)
		local to = where(m, at)
		local from = root(s)
		local flat = V3(to.X - from.X, 0, to.Z - from.Z)
		flat = flat.Magnitude > 0.5 and flat.Unit or V3(0, 0, -1)
		local out = V3(-flat.Z, 0, flat.X) * side
		local wide = to + out * 9 + V3(0, 5, 0) -- winds up out there, and round it comes
		if k < 0.45 then
			local e = sin(k / 0.45 * math.pi / 2)
			trunk(s, start:Lerp(wide, e), 2)
		else
			local e = math.min((k - 0.45) / 0.18, 1)
			trunk(s, wide:Lerp(to + out * 3 + V3(0, 1.8, 0), e * e), 2 - e)
			if e >= 1 and not hit then
				hit = true
				s:Sound("FlingLand", to, { Speed = 1.5, Volume = 0.7 })
				s:Burst(to + out * 2.6 + V3(0, 1.8, 0), STARS, 8, { Speed = 14, Size = 0.5 })
			end
		end
		s.Lean = -0.6 * sin(k * math.pi)
	end, function()
		s.Lean = 0
		if final then home(s) end
	end)
end

function Show.On.Miss(s)
	home(s)
	s:Play("Shrug", 0.8, function(k) s.Shrug = sin(k * math.pi * 4) * (1 - k) end, function() s.Shrug = 0 end)
end

function Show.Step(s, dt, now)
	local g = s.Groups
	if s.Far and now > s.Till and not s.Plays.In then home(s) end
	local w = s.Whirl or 0
	local a = s.Angle or 0
	local cheer, shrug = s.Cheer or 0, s.Shrug or 0
	-- round with it: the whole elephant circles its hips against the pull
	local turn = s.Hitbox.CFrame.Rotation:Inverse() * V3(math.cos(a), 0, sin(a))
	g.Head.CF = CF(0, (0.25 * math.abs(sin(now * 14)) * w + 0.5 * cheer) * s.Scale, 0) * ANG(rad(-13) * turn.Z * w + rad(11) * s.Lean, 0, rad(13) * turn.X * w + rad(2) * sin(now * 1.5))
	g.Skull.CF = ANG(rad(14) * w + rad(15) * s.Lean + rad(3) * sin(now * 1.9), rad(20) * shrug + rad(6) * sin(now * 0.7), rad(16) * turn.X * w)
	-- the ears: a lazy flap, wild when it throws
	local wild = math.max(w, cheer)
	s.Beat = (s.Beat or 0) + dt * (3 + 22 * wild)
	local flap = sin(s.Beat) * (0.2 + 0.3 * wild) - 0.1
	g.EarL.CF, g.EarR.CF = ANG(0, -flap, 0), ANG(0, flap, 0)
	g.Hat.CF = CF(0, (0.7 * cheer + 0.35 * w * math.abs(sin(now * 14))) * s.Scale, 0) * ANG(0, now * 9 * w % (2 * math.pi), rad(12) * cheer)
	-- its front legs paddle
	local paddle = 0.12 * sin(now * 2.2) + 0.5 * wild * sin(now * 19)
	g.ArmL.CF, g.ArmR.CF = ANG(paddle + 0.5 * cheer, 0, 0), ANG(-paddle + 0.5 * cheer, 0, 0)
	g.Tail.CF = ANG(0, rad(28) * sin(now * (3 + 14 * wild)), 0)
	if not s.Far then
		g.Trunk.CF, g.Trunk2.CF = ANG(rad(6) * sin(now * 1.4), 0, rad(8) * sin(now * 1.1)), ANG(rad(16) * sin(now * 1.4 + 0.8), 0, 0)
	end
end

function Show.Cleanup(s) away(s) end

return Show
