-- Piloting the Moon Winch (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you dribble the moon like a ball. It bounces where you point, slow
-- and heavy; slam it just when it hangs at the top (a ring closes on the other one and both turn gold) and the next bounce goes higher. After three of them the
-- whole moon goes up, and lands. Too soon or too late: it is cross with you and begins again with a small one. Left alone it bounces by itself.
-- It bounces here with the maths of the server (Util.PilotMoves), on this client's own clock: the server gets how long after lift-off you pressed.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local UIKit = require(script.Parent.Parent.UIKit)
local PilotAim = require(script.Parent.Parent.PilotAim)
local C = UIKit.T.Color
local WHITE, GOLD = Color3.fromHex("ffffff"), Color3.fromHex("ffcf33")
local OVER = Vector3.new(0, 9, 0)

local Way = { On = {} }
local view -- (below)

function Way.Start(k)
	k.My = { Look = k.Yaw }
end

local function ball(k)
	local B = k.S.Ball
	return B and B.Own and B or nil
end
local function isBig(k, B) return B.N == #k.P.Tops end
local function full(k) return k.A.Radius * (k.S.State.Night and k.A.Night or 1) end
local function wide(k, B) return isBig(k, B) and full(k) + 1.5 or k.P.Radius end

function Way.Since(k)
	local B = ball(k)
	return B and math.max(k.Now - B.T0, 0) or nil
end

function Way.Press(k)
	local B, P = ball(k), k.P
	if not B or B.Slam or k.Now < B.T0 then return end
	local well = PilotMoves.OnTop(k.Now - B.T0, B.Up, P)
	local big = isBig(k, B)
	B.Soon = k.Now - B.T0 < B.Up
	k:Do("Slam", B.At, big and P.SlamBig or P.Slam, well)
	k:Kick(well == 1 and 1.6 or 0.5, 0, big and 1.6 or 0.5)
	k:Buzz("PlaceTick")
end

-- it is down (here; the server's word comes a moment later)
local function thud(k, B)
	local P = k.P
	local big, well = isBig(k, B), B.Slam and B.Slam.Well
	local at = k.S:Ground(B.X, B.Z)
	local n = k:Count(at, wide(k, B))
	local next = big and 1 or well == 1 and B.N + 1 or (not well or well > 0.5) and B.N or 1
	k:Do("Thud", at, n, next, well, big)
	local much = math.min(n / (big and P.FullBig or P.Full), 1)
	if big then
		k:Kick(-5, 0, -2)
		k:Punch(10 + 6 * much)
		k:Buzz("Burst")
		k:Word(n > 0 and (well == 1 and "MOONFALL! x" or "OUCH! x") .. n or "HELLO? ANYBODY?", n > 0 and GOLD or C.TextDim, n > 0, at + OVER * 2.4)
	elseif not well then
		k:Kick(-0.5)
	elseif well == 1 then
		k:Kick(-1.6 - 1.4 * much, 0, -0.5)
		k:Punch(3 + 3 * much)
		k:Buzz("PlaceLockSmall")
		if next == #P.Tops then
			k:Word("FULL MOON!", GOLD, true)
			k:Sound("RevealPop", { Speed = 0.8 })
		else
			k:Word(n > 0 and "SLAM! x" .. n or "HIGHER!", n >= P.Full * 0.6 and GOLD or WHITE, false, at + OVER)
		end
	else
		k:Kick(0.6, B.Soon and 3 or -3)
		k:Buzz("Error")
		k:Word(B.Soon and "TOO SOON!" or "TOO LATE!", C.TextDim, false, at + OVER)
	end
	k.My.Told = { N = next, At = k.Now }
end

---------------------------------------------------------------- what the server says
function Way.On.Ball(k, at, seconds)
	if not at then return false end
	k.Show.On.Ball(k.S, at, seconds)
	local B = k.S.Ball
	B.Own, B.X, B.Z = true, at.X, at.Z
	B.Eye = function() return k.My.From end -- (it looks at you)
	B.Where = function() return k.S:Ground(B.X, B.Z) end
	k:Kick(-1.5, 0, -0.6)
	return true
end
function Way.On.Drift(k) return ball(k) ~= nil end
function Way.On.Slam(k) return ball(k) ~= nil end
function Way.On.Thud(k, _, _, next)
	local B, told = ball(k), k.My.Told
	if not B then return false end
	-- (it counts the same; when a message took too long it knows better)
	if told and told.N ~= next and B.N == told.N and not B.Slam then
		k.Show.Bounce(k.S, next, B.T0 - k.Now)
	end
	return true
end

---------------------------------------------------------------- every frame
-- beside the castle, behind the place it lands on
function view(k, at: Vector3, high: number, dt: number): CFrame
	local CAM, my = PilotAim.Cam(k), k.My
	local dir = PilotMath.Dir(my.Look + math.rad(CAM.Aside))
	my.Eye = my.Eye and my.Eye:Lerp(at, 1 - math.exp(-CAM.Follow * dt)) or at
	my.High = (my.High or 0) + (high - (my.High or 0)) * (1 - math.exp(-2.5 * dt))
	local eye = my.Eye - dir * (CAM.Back + CAM.Away * my.High) + Vector3.new(0, CAM.Up, 0)
	my.From = eye
	return CFrame.lookAt(eye, my.Eye + Vector3.new(0, CAM.Look + CAM.Rise * my.High, 0))
end

function Way.Step(k, dt)
	local P, CAM, s = k.P, PilotAim.Cam(k), k.S
	local B = ball(k)
	local my = k.My
	PilotAim.Hand(k, my.Look + math.rad(CAM.Aside), B and isBig(k, B) and full(k) * P.NearBig or P.Near)
	my.Look = PilotMath.Wrap(my.Look + PilotMath.Wrap(PilotMath.Yaw(Vector3.new(k.X, 0, k.Y)) - my.Look) * (1 - math.exp(-CAM.Turn * dt)))
	local x, z = k.Spot.X, k.Spot.Z
	if not B then
		s:Spot("Aim", s:Ground(x, z), P.Radius, WHITE, 0.3, P.Radius - 0.6)
		s:Spot("Beat")
		k:Aim(k.Spot)
		local cf = view(k, k.Spot, P.Tops[1], dt)
		return cf, CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
	end
	if B.Slam then
		if k.Now >= B.Slam.T0 + B.Slam.For then thud(k, B) end
	elseif k.Now >= B.T0 then
		PilotMoves.Follow(B, x, z, dt, P.Speed, P.Soft)
		if k.Now >= B.T0 + 2 * B.Up then thud(k, B) end
	end
	local at = s:Ground(B.X, B.Z)
	k:Aim(B.Pos or at)
	local cf = view(k, at, P.Tops[B.N], dt)
	-- where it lands, and the ring that closes on it until it is at the top
	local r = wide(k, B)
	local t = k.Now - B.T0
	local off = t - B.Up
	local gold = not B.Slam and math.abs(off) <= P.Gold
	local thick = 0.4 * PilotAim.Thick(k, cf, at)
	s:Spot("Aim", at, r, (gold or B.Slam and B.Slam.Well == 1) and GOLD or WHITE, 0.05, r - thick * (gold and 2 or 1))
	if not B.Slam and t > 0 and off < P.Gold then
		local far = r * (1 + 1.1 * math.clamp(-off / B.Up, 0, 1))
		s:Spot("Beat", at, far, gold and GOLD or WHITE, gold and 0 or 0.45, far - thick * (gold and 1 or 0.6))
	else
		s:Spot("Beat")
	end
	return cf, CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
end

function Way.Stop(k)
	local s = k.S
	s:Spot("Aim")
	s:Spot("Beat")
	local B = ball(k)
	if B then
		s.At = workspace:GetServerTimeNow()
		k.Show.On.Ball(s)
	end
end

return Way
