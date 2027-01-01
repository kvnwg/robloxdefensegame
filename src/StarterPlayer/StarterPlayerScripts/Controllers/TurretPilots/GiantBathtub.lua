-- Piloting the Giant Bathtub (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): look where you want the flood and tip it over. Then you are
-- the duck on the wave: look left and right to slide along the crest, and hop: you come down ahead of the wave, on their heads, and it picks you
-- up again. On nobody's head: plop. Where the wave runs out the duck dives into the crowd by itself.
-- What the wave does is what the show has (its s.Wave, on the server's clock); where the duck slides and when it hops is this client's own.
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, BLUE = Color3.fromHex("ffffff"), Color3.fromHex("8fdcf7")
local UP = Vector3.new(0, 0.25, 0)
local GOOD = 4 -- so many under it: the ring is gold

local Way = { On = {} }

-- the shower stands right in front of whom you tip it at: its pilot doesn't see it (everybody else does)
local function shower(k, size: number)
	local g = k.S.Groups.Shower
	if g then g.Size = size end
end

function Way.Start(k)
	k.My = { X = 0, Row = 0, Dry = 0, TippedAt = -9 }
end

-- the wave the duck is on (or nearly: it comes over the rim), nil when it is in its tub
local function riding(k)
	local w = k.S.Wave
	return w and k.S.Ridden > 1 and k.Now < w.From + w.Time and w or nil
end

-- where on its way the wave is at `now`: middle of the crest, which way, how wide
local function crest(k, w, now: number)
	local far, wide = PilotMoves.Wave(k.A, w.Far, math.clamp((now - w.From) / w.Time, 0, 1))
	local at, dir = ActPath.At(w.Way, far)
	return at, dir, wide
end
local function lands(k, w, now: number, x: number): Vector3
	local at, dir, wide = crest(k, w, now)
	local p = at + Vector3.new(-dir.Z, 0, dir.X) * PilotMoves.Crest(x, wide) + dir * k.P.Ahead
	return k.S:Ground(p.X, p.Z)
end

local function hop(k)
	local my = k.My
	my.Want, my.Lands = nil, k.Now + k.P.Air
	k:Do("Hop", k.P.Air)
	k:Kick(-1.6, 0, 0.3)
	k:Buzz("Light")
end

function Way.Press(k)
	local my, w = k.My, riding(k)
	if w then
		if k.Now < w.From - 0.1 or k.Now + k.P.Air > w.From + w.Time then
			k:Sound("TubQuack", { Speed = 1.3, Volume = 0.5 })
		elseif my.Lands or k.Now < my.Dry then
			my.Want = k.Now
			k:Sound("TubPop", { Volume = 0.4 })
		else
			hop(k)
		end
	elseif not k.S.Rider and k.Now - my.TippedAt > 0.6 then
		my.TippedAt, my.Row = k.Now, 0
		k:Do("Lean", k.P.Tip)
		k:Kick(1.6, 0, 0.5)
		k:Buzz("PlaceLockSmall")
	else
		k:Sound("TubPop", { Volume = 0.4 })
	end
end

---------------------------------------------------------------- what the server says
function Way.On.Hop(k) return k.Playing end
function Way.On.Stomp(k) return k.Playing end
function Way.On.Tip(k)
	k.My.X, k.My.Lands, k.My.Want, k.My.Dry, k.My.On = 0, nil, nil, 0, false
end
function Way.On.Board(k) k.My.X, k.My.On = 0, false end
function Way.On.Wash(k) k:Kick(0.3) end
function Way.On.Quack(k, _, _, _, high)
	if not high then return end
	k:Word(k.My.Row >= 3 and "CANNONBALL x" .. k.My.Row .. "!" or "CANNONBALL!", k.My.Row >= 3 and C.Gold or WHITE, true)
	k:Kick(-2, 0, 0.4)
end
function Way.On.Squash(k, _, n)
	k:Kick(3.5, 0, -0.8)
	k:Punch(n > 0 and 9 or 4)
	k:Buzz("Burst")
end

-- it is down again
local function down(k, w)
	local my = k.My
	local at = lands(k, w, k.Now, my.X)
	local n = k:Count(at, k.P.Radius)
	my.Lands = nil
	k:Do("Stomp", at, n)
	if n > 0 then
		my.Row += 1
		k:Kick(1.2 + 0.2 * math.min(n, 6), 0, -0.4)
		k:Punch(-2 - 0.4 * math.min(n, 8))
		k:Buzz("PlaceLockSmall")
		k:Word(my.Row > 1 and "QUACK x" .. my.Row .. "!" or "QUACK!", n >= GOOD and C.Gold or WHITE, n >= GOOD)
	else
		my.Row, my.Dry = 0, k.Now + k.P.Plop
		k:Kick(1, 5)
		k:Buzz("Error")
		k:Word("PLOP!", BLUE)
	end
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s = k.P, k.P.Camera, k.My, k.S
	shower(k, 0)
	local w = riding(k)
	local dives = s.Jump and s.Jump.High > 8 and s.Rider
	my.Way = s.Wave and s.Wave.Way or my.Way
	local on = my.Way ~= nil and (w ~= nil and k.Now > w.Lip or dives ~= nil and dives ~= false) -- (no way: it dives from a wave that was over before you got on)
	if on ~= my.On then
		my.On, my.Eye = on, nil
		k:Cut(on and 0.4 or 0.45)
	end
	if not on then
		k:Label(nil)
		s:Spot("Land")
		local dir = PilotMath.Dir(k.Yaw)
		k:Aim(k.Foot + dir * 30)
		-- the way the flood will take, as wide as it gets
		local side = Vector3.new(-dir.Z, 0, dir.X)
		for i = -1, 1, 2 do
			local from, to = k.Foot + dir * 5 + side * (i * k.A.Wide[1] / 2), k.Foot + dir * k.A.Long + side * (i * k.A.Wide[2] / 2)
			s:Beam("Bank" .. i, s:Ground(from.X, from.Z) + UP, s:Ground(to.X, to.Z) + UP, 0.5, 1, BLUE, 0.35)
		end
		return k:Lane(CAM), CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
	end

	s:Beam("Bank-1")
	s:Beam("Bank1")
	local _, dir = ActPath.At(my.Way, 1)
	-- your look slides the duck; it doesn't wander off further than the end of the crest
	local most, off = math.rad(P.Steer), PilotMath.Wrap(k.Yaw - PilotMath.Yaw(dir))
	if math.abs(off) > most then k.Yaw = PilotMath.Wrap(PilotMath.Yaw(dir) + math.clamp(off, -most, most)) end
	k.X, k.Pitch = k.Yaw, math.rad(-24)
	if w and k.Playing then
		k:Label(P.Hop)
		my.X = PilotMoves.Slide(my.X, PilotMath.Dir(k.Yaw), dir, P, dt)
		s.SlideTo = my.X
		if my.Lands and k.Now >= my.Lands then down(k, w) end
		if my.Want and k.Now - my.Want > 0.3 then my.Want = nil end
		if my.Want and not my.Lands and k.Now >= my.Dry and k.Now + P.Air < w.From + w.Time then hop(k) end
		-- where it comes down (or would)
		local when = my.Lands or k.Now + P.Air
		if when < w.From + w.Time then
			local at = lands(k, w, when, my.X)
			local good = k:Count(at, P.Radius) >= GOOD
			s:Spot("Land", at, P.Radius, good and C.Gold or WHITE, good and 0.05 or 0.35, P.Radius - 0.7)
		else
			s:Spot("Land")
		end
	else
		k:Label(nil)
		s:Spot("Land")
	end
	-- the picture: low behind the duck, along with the wave
	local R = CAM.Ride
	local duck = s.Rider and s.Rider.CF and s.Rider.CF.Position or my.Last or k.Foot
	my.Last = duck
	local floor = s:Ground(duck.X, duck.Z).Y
	local at = Vector3.new(duck.X, floor + (duck.Y - floor) * R.Rise, duck.Z)
	my.Eye = my.Eye and my.Eye:Lerp(at, 1 - math.exp(-R.Follow * dt)) or at
	local eye = my.Eye - dir * R.Back + Vector3.new(0, R.Up, 0)
	return CFrame.lookAt(eye, my.Eye + dir * R.Look), R.Fov, my.Eye + Vector3.new(0, 4, 0)
end

function Way.Stop(k)
	local s = k.S
	shower(k, 1)
	s.SlideTo = s.State.Slide or 0
	s:Spot("Land")
	s:Beam("Bank-1")
	s:Beam("Bank1")
	k:Label(nil)
end

return Way
