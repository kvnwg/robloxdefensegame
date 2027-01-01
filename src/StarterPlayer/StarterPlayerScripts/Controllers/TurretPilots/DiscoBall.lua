-- Piloting the Disco Ball (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you're the DJ. The ball flies where you point, and a ring runs out
-- from under it with every beat: tap just as it meets the eight lamps. On the beat a lamp lights up and everybody under the ball gets the flash;
-- eight, and the beat drops: they all dance, and for a bar every tap is right. Beside the beat the record screeches and two lamps go out.
-- The ball, the lamps and every tap are here at once, on the beat every client hears; whom it burns and who dances is the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local BPS = require(RS.Shared.Data.TurretShow).Held.BeatsPerSecond
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, PINK, BLUE = Color3.fromHex("ffffff"), Color3.fromHex("ff4fa8"), Color3.fromHex("38cfff")

local Way = { On = {} }

function Way.Start(k)
	-- X, Z = the point under the ball (studs from the foot); N = lamps lit; Beat = the last beat I tapped; Party = until when; Told = taps of mine the
	-- server hasn't answered yet
	local at = k.S.State.Ball
	at = typeof(at) == "Vector3" and at or k.Foot
	k.Glide = nil
	k.Round = k.P.Flash + 4 -- (the whole ring of lamps, also when it hangs right in front of the turret)
	local _, n = PilotMoves.OffBeat(k.Now, BPS)
	k.My = { X = at.X - k.Foot.X, Z = at.Z - k.Foot.Z, N = 0, Beat = n, Seen = n, Party = 0, Told = 0 }
	k.S.MyLamps = 0
end

local function lamps(k, n: number)
	k.My.N = math.max(n, 0)
	k.S.MyLamps = k.My.N
end

function Way.Press(k)
	local P, my = k.P, k.My
	local off, n = PilotMoves.OffBeat(k.Now, BPS)
	my.Told += 1
	my.ToldAt = k.Now
	if k.Now < my.Party then
		k:Do("Tap", 0, true)
		k:Kick(0.5, (math.random() - 0.5) * 2.4, -0.1)
		k:Buzz("Light")
		return
	end
	if math.abs(off) > P.Good or n <= my.Beat then
		lamps(k, my.N - P.Scratch)
		k:Do("Tap", my.N, false)
		k:Word(n <= my.Beat and "TOO MANY!" or off < 0 and "EARLY!" or "LATE!", WHITE)
		k:Kick(0, 2.5, 0.1)
		k:Buzz("Jam")
		return
	end
	my.Beat = n
	lamps(k, my.N + 1)
	k:Do("Tap", my.N, true)
	k:Kick(0.6 + 0.12 * my.N, 0, -0.1)
	k:Punch(-1.5 - 0.3 * my.N)
	k:Buzz(my.N >= 6 and "PlaceLock" or "PlaceLockSmall")
	if my.N >= P.Lamps then
		lamps(k, 0)
		my.Party = k.Now + P.Party / BPS
		k:Word("DROP IT!", C.Gold, true)
		k:Punch(-8)
		k:Kick(2.5, 0, -0.8)
		k:Buzz("Burst")
	elseif my.N == 4 then
		k:Word("GROOVY!", BLUE)
	elseif math.abs(off) <= P.Sharp and my.N == 6 then
		k:Word("ON FIRE!", PINK)
	end
end

---------------------------------------------------------------- what the server says
function Way.On.Tap(k, n, good)
	local my = k.My
	if my.Told <= 0 or not k.Playing then return end
	my.Told -= 1
	-- (its count is the one that counts)
	if my.Told == 0 and k.Now >= my.Party and good then lamps(k, n >= k.P.Lamps and 0 or n) end
	return true
end

function Way.On.Drop(k)
	if k.Playing then k:Kick(3, 0, -0.6) end
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, PilotAim.Cam(k), k.My, k.S, k.Now
	local cf = PilotAim.Glide(k, dt)
	PilotMoves.Follow(my, k.X, k.Y, dt, P.Fly, P.Soft)
	local floor = s:Ground(k.Foot.X + my.X, k.Foot.Z + my.Z)
	if k.Playing then
		s.Mine = floor + Vector3.new(0, k.A.Hang, 0)
		k:Aim(floor)
	else
		s.Mine = nil
	end
	if my.Told > 0 and now - my.ToldAt > 1 then my.Told = 0 end
	-- a beat nobody tapped
	local over = math.floor((now - P.Good) * BPS)
	if over > my.Seen then
		my.Seen = over
		if my.Beat < over and now >= my.Party and my.N > 0 and k.Playing then lamps(k, my.N - P.Miss) end
	end
	-- the beat: a ring that runs out to the lamps, and is there just on it
	local far = PilotAim.Thick(k, cf, floor)
	if k.Playing and now >= my.Party then
		local part = now * BPS % 1
		local off, n = PilotMoves.OffBeat(now, BPS)
		local r = math.max(P.Flash * part, 0.8)
		local hit = math.abs(off) <= P.Good and n > my.Beat
		s:Spot("Beat", floor, r + 0.3 * far, hit and C.Gold or WHITE, hit and 0 or 0.25, math.max(r - 0.3 * far, 0.1), true)
		s:Spot("Edge", floor, P.Flash + 0.14 * far, WHITE, 0.45, P.Flash - 0.14 * far, true)
	else
		s:Spot("Beat")
		s:Spot("Edge")
	end
	s:Spot("Dot", k.Spot, 0.4 * far, WHITE, 0.1, nil, true)
	return cf, CAM.Fov, k.Foot + Vector3.new(0, 4 * k.Scale, 0)
end

function Way.Stop(k)
	local s = k.S
	s.Mine, s.MyLamps = nil, nil
	s:Spot("Beat")
	s:Spot("Edge")
	s:Spot("Dot")
end

return Way
