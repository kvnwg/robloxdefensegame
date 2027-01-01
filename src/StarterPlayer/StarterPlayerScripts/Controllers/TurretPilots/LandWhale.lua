-- Piloting the Land Whale (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you are under the lane with it, and see them from below: the lawn is
-- the surface of a sea (TurretFx.WhaleSea), and their feet stand on it. It swims where you look and never stops. Arrows of light run over the surface the
-- way it would jump; line them up with the crowd and tap: out of the ground it comes. Up there you see its shadow glide over them; tap again and it
-- drops on whoever is in it. It swims and flies here with the server's own maths (Util.WhaleDive), at once.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local WhaleDive = require(RS.Shared.Util.WhaleDive)
local PilotAim = require(script.Parent.Parent.PilotAim)
local WhaleSea = require(script.Parent.Parent.TurretFx.WhaleSea)
local UIKit = require(script.Parent.Parent.UIKit)
local RunState = RS:WaitForChild("RunState")
local C = UIKit.T.Color
local V3, UP = Vector3.new, Vector3.yAxis
local WAIT = { Back = 9, Up = 11, Side = 2 } -- the camera until it is yours: over the tub
local PULL, OFF = 0.2, 14 -- of the difference to where the server has it, each time it says so; studs apart: over there at once
local SEES = 80           -- studs from it: whose feet you see

local Way = { On = {} }

function Way.Start(k)
	-- On = it is yours, X, Z, Yaw = where you have it, Since = under since then, Want = when you tapped too soon, Air = how far the camera is up there with it
	k.My = { Air = 0, Was = {}, Look = 0, Feet = {} }
	k.Behind = k.Yaw
end

function Way.Stop(k)
	WhaleSea.Free(k.S)
	local w = k.S.Whale
	if w then
		if w.Mine then w.Free = { At = k.S:Ground(w.Mine.X, w.Mine.Z), Yaw = w.Mine.Yaw, T = k.Now } end
		w.Mine, w.Gold = nil, nil
	end
end

local function leapOf(k)
	local w = k.S.Whale
	return w and w.Leap
end

function Way.Since(k)
	local L = leapOf(k)
	return L and math.max(k.Now - L.T0, 0) or nil
end

local function leap(k)
	local P, my = k.P, k.My
	local dir = PilotMath.Dir(my.Yaw)
	my.Want, my.Flopped = nil, false
	k:Do("Leap", k.S:Ground(my.X + dir.X * P.Run, my.Z + dir.Z * P.Run), my.Yaw, P.Under)
	k:Label("FLOP")
	k:Kick(5, 0, 1.5)
	k:Buzz("PlaceLock")
end

-- where it lies when you drop it now (the server knows where the castle is in the way)
local function lands(k, L, u): Vector3
	if L.Lands then return WhaleDive.At(k.P, L.Lands, u) end
	local far = WhaleDive.Lands(k.P, math.max(u, k.P.Soonest))
	return k.S:Ground(L.Hole.X + L.Dir.X * far, L.Hole.Z + L.Dir.Z * far)
end

local function fall(k, L, u)
	local P = k.P
	k:Do("Fall", lands(k, L, u), L.Yaw, P.Drop)
	k:Kick(-3, 0, -1)
	k:Punch(5)
	k:Buzz("Light")
end

function Way.Press(k)
	local P, my = k.P, k.My
	if not my.On then return end
	local L = leapOf(k)
	if not L then
		if k.Now - my.Since >= P.Ready then
			leap(k)
		else
			my.Want = k.Now
			k:Sound("RollTick", { Volume = 0.4 })
		end
	elseif not L.Fall then
		local u = k.Now - L.T0
		if u >= P.Soonest then fall(k, L, math.min(u, P.Air - P.Drop)) else my.Drop = true end
	end
end

---------------------------------------------------------------- what the server says
function Way.On.Steer(k, at, yaw)
	local my = k.My
	if my.On then return true end
	my.On, my.X, my.Z, my.Yaw, my.Since = true, at.X, at.Z, yaw, k.Now
	k:Cut(0.55)
	return false
end

-- (most: the most of them it could lie on just now; only the server knows where the castle is in the way.)
-- where mine was when the server's was there: the difference goes, a bit at a time
function Way.On.Track(k, at, yaw, most)
	local my, s = k.My, k.S
	my.Most = most
	local L = leapOf(k)
	if L and not L.Sure and k.Now > L.T0 + 0.6 then -- (it never jumped: back under)
		s.Whale.Leap = nil
		my.X, my.Z, my.Yaw, my.Since = at.X, at.Z, yaw, k.Now
		k:Label(nil)
	end
	if not my.On or L then return true end
	local best
	for _, w in ipairs(my.Was) do
		if not best or math.abs(w.T - s.At) < math.abs(best.T - s.At) then best = w end
	end
	if best then
		local dx, dz = at.X - best.X, at.Z - best.Z
		local pull = dx * dx + dz * dz > OFF * OFF and 1 or PULL
		my.X += dx * pull
		my.Z += dz * pull
		for _, w in ipairs(my.Was) do w.X, w.Z = w.X + dx * pull, w.Z + dz * pull end
	end
	return true
end

function Way.On.Leap(k, hole, _, _, lands)
	local L = leapOf(k)
	if L and not L.Fall then
		L.Sure, L.To, L.Lands = true, hole, lands
		return true
	end
	-- (it had to come up for air)
	k.My.Flopped, k.My.Want = false, nil
	k:Label("FLOP")
	k:Word("AIR!", C.Text)
	k:Buzz("PlaceLock")
	k.S:Later(0, function()
		local mine = leapOf(k)
		if mine then mine.Sure, mine.Lands = true, lands end
	end)
	return false
end

function Way.On.Fall(k, mid)
	local L = leapOf(k)
	if not L or not L.Fall then return false end
	L.Fall.Mid = mid -- (not on the castle: it knows better)
	return true
end

function Way.On.Bump(k, _, n)
	if leapOf(k) then return true end
	k:Kick(0.5 * math.min(n, 4), 0, 0)
	k:Buzz("PlaceTick")
	return false
end

function Way.On.Gulp(k, models)
	k:Word(#models > 1 and "GULP! x" .. #models or "GULP!", C.Text)
	k:Buzz("Knock")
	return false
end

local function landed(k, L, n)
	k.My.Flopped = true
	k:Do("Flop", L.Fall.Mid, L.Dir, n)
	k:Kick(n > 0 and 6 or 3, 0, 1.2)
	k:Punch(n > 0 and -7 or -3)
	k:Buzz(n >= 8 and "BigPull" or "Knock")
	k:Label(nil)
end

function Way.On.Flop(k, _, _, n, well)
	if not well then return false end -- (its own last jump, from before you got on)
	local mine = k.My.Flopped
	if n == 0 then
		k:Word("JUST A PUDDLE", C.TextDim)
	elseif well >= 0.85 then
		k:Word("KA-SPLASH!", C.Gold, true)
		k:Sound("RevealPop", { Speed = 0.7 })
	elseif well >= 0.5 then
		k:Word("SPLASH!", C.Text)
	end
	return mine
end

---------------------------------------------------------------- every frame
local function under(k, dt, now)
	local P, my = k.P, k.My
	WhaleDive.Swim(my, k.Yaw, dt, P, now - my.Since, k.Foot.X, k.Foot.Z, k.Range)
	table.insert(my.Was, { T = now, X = my.X, Z = my.Z })
	if #my.Was > 40 then table.remove(my.Was, 1) end
	if my.Want then
		if now - my.Since >= P.Ready then leap(k) elseif now - my.Want > P.Early then my.Want = nil end
	end
end

-- the leap: the hole goes where the server has it, the shadow turns gold, down it comes
local function air(k, L, dt, now)
	local P, A, my = k.P, k.A, k.My
	if L.To then L.Hole = L.Hole:Lerp(L.To, 1 - math.exp(-8 * dt)) end
	local u = now - L.T0
	if not L.Fall then
		if my.Drop and u >= P.Soonest or u >= P.Air - P.Drop then
			my.Drop = nil
			fall(k, L, math.clamp(u, P.Soonest, P.Air - P.Drop))
		end
		L.Shade = lands(k, L, u)
		if now >= my.Look then
			my.Look = now + 0.1
			local list, w = k:Monsters(), k.S.Whale
			local n = WhaleDive.On(list, L.Shade.X, L.Shade.Z, L.Dir.X, L.Dir.Z, A.Long / 2, A.Wide / 2)
			w.Gold = n > 0 and n >= (w.Gold and 0.7 or 0.8) * math.min(my.Most or WhaleDive.Best(list, A.Long / 2, A.Wide / 2), P.Full)
		end
		return
	end
	local v = now - L.Fall.T0 - L.Fall.D
	if v >= 0 and not my.Flopped then
		local at = L.Fall.Mid
		landed(k, L, WhaleDive.On(k:Monsters(), at.X, at.Z, L.Dir.X, L.Dir.Z, A.Long / 2, A.Wide / 2))
	end
	if v >= P.Lie then
		local at = L.Fall.Mid + L.Dir * P.Past
		my.X, my.Z, my.Yaw, my.Since, my.Drop = at.X, at.Z, L.Yaw, now, nil
		table.clear(my.Was)
		k.S.Whale.Leap, k.S.Whale.Gold = nil, nil
	end
end

-- whose feet you see, and which of them are in its way; enough of those, and the lane turns gold
local function feet(k, dir)
	local my, P, A = k.My, k.P, k.A
	local list, all = my.Feet, k:Monsters()
	table.clear(list)
	for _, m in ipairs(all) do
		local x, z = m.Position.X - my.X, m.Position.Z - my.Z
		local far = math.sqrt(x * x + z * z)
		if far < SEES then
			local on, off = x * dir.X + z * dir.Z, math.abs(z * dir.X - x * dir.Z)
			table.insert(list, { At = m.Position, Far = far, Lit = off < A.Wide / 2 and on > P.Run + P.First and on < P.Run + P.First + 66 })
		end
	end
	table.sort(list, function(a, b) return a.Far < b.Far end)
	WhaleSea.Feet(k.S, list)
	if k.Now >= my.Look then
		my.Look = k.Now + 0.1
		local most = 0
		for i = 1, WhaleDive.LANDS do
			local far = P.Run + WhaleDive.Lands(P, WhaleDive.Moment(P, i))
			most = math.max(most, WhaleDive.On(all, my.X + dir.X * far, my.Z + dir.Z * far, dir.X, dir.Z, A.Long / 2, A.Wide / 2))
		end
		local was = my.Good
		my.Good = most > 0 and k.Now - my.Since >= P.Ready and most >= (was and 0.7 or 0.8) * math.min(my.Most or WhaleDive.Best(all, A.Long / 2, A.Wide / 2), P.Full)
		if my.Good and not was then k:Buzz("PlaceTick") end
	end
end

function Way.Step(k, dt)
	local P, my, s, now = k.P, k.My, k.S, k.Now
	local CAM = PilotAim.Cam(k)
	if not my.On then
		local cf = k:Over(WAIT)
		return cf, nil, k.Foot + UP * 6
	end
	local w = s.Whale
	if not w then
		k.Show.On.Steer(s, s:Ground(my.X, my.Z), my.Yaw)
		w = s.Whale
	end
	local L = w.Leap
	if L then air(k, L, dt, now) else under(k, dt, now) end
	L = w.Leap
	w.Mine = { X = my.X, Z = my.Z, Yaw = my.Yaw }
	local ground = s:Ground(my.X, my.Z)
	local at = w.Pos or ground - UP * P.Deep

	-- right behind it, looking up a little; halfway round with your hand already, before all that whale is
	local yaw = L and L.Yaw or my.Yaw
	local want = yaw + 0.55 * PilotMath.Wrap(k.Yaw - yaw)
	k.Behind = PilotMath.Wrap(k.Behind + PilotMath.Wrap(want - k.Behind) * (1 - math.exp(-9 * dt)))
	local dir = PilotMath.Dir(k.Behind)
	local tip = math.rad(CAM.Tip) + (k.Pitch - math.rad(-24)) * 0.3
	local deep = V3(at.X, math.min(at.Y, ground.Y - P.Deep * 0.6), at.Z) - dir * CAM.Back - UP * CAM.Down
	local cf = CFrame.lookAt(deep, deep + dir * math.cos(tip) + UP * math.sin(tip))

	-- out with it: from the side, down on its shadow, until it is under again
	local v = L and L.Fall and now - L.Fall.T0 - L.Fall.D or -1
	local up = L and now > L.T0 - 0.06 and v < P.Lie * 0.6
	my.Air += ((up and 1 or 0) - my.Air) * (1 - math.exp(-(up and 11 or 9) * dt))
	if L then
		local far = L.Fall and L.Fall.Mid or L.Shade or L.Hole
		local side = V3(-L.Dir.Z, 0, L.Dir.X)
		if not L.Side then -- (the side away from the castle: you look at it over the whale)
			L.Side = side:Dot(L.Hole - k.Foot) < 0 and -1 or 1
			my.Eye = nil
		end
		local from = far - L.Dir * CAM.Behind + side * L.Side * CAM.Side + UP * CAM.Above
		local to = far:Lerp(V3(at.X, math.max(at.Y, far.Y), at.Z), 0.32) + L.Dir * 2
		local e = my.Eye and 1 - math.exp(-10 * dt) or 1
		my.Eye = { From = my.Eye and my.Eye.From:Lerp(from, e) or from, To = my.Eye and my.Eye.To:Lerp(to, e) or to }
	end
	if my.Air > 0.004 and my.Eye then cf = cf:Lerp(CFrame.lookAt(my.Eye.From, my.Eye.To), my.Air) end

	-- the sea, only while you are in it
	if cf.Position.Y < ground.Y - 1 then
		WhaleSea.Fill(s, V3(k.Foot.X, ground.Y, k.Foot.Z), RunState:GetAttribute("IsNight") == true)
		local h = PilotMath.Dir(my.Yaw)
		WhaleSea.Way(s, not L and V3(my.X, 0, my.Z) + h * (P.Run + P.First) or nil, h, now % 1000, my.Good)
		feet(k, h)
		WhaleSea.Light(s, cf.Position, dir, now)
	else
		WhaleSea.Fill(s)
	end
	return cf, CAM.Fov, nil
end

return Way
