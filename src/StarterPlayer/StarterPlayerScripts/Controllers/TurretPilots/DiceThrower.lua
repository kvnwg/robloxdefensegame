-- Piloting the Dice Thrower (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): hold, and you shake the cup; let go, and the die flies where you
-- point and rolls over once. Then your own big hand is beside it, on the side you point from: a tap, and that side comes up. A card shows which number
-- that would be; who knows that two opposite sides make seven is quicker. Three pushes, and never for long: then it goes off, once for every dot. A six
-- goes off at once.
-- The die rolls here at once, with the same maths as on the server (Util.DieRoll); how it comes down the server has said before (State Roll).
local RS = game:GetService("ReplicatedStorage")
local DieRoll = require(RS.Shared.Util.DieRoll)
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotAim = require(script.Parent.Parent.PilotAim)
local BigDie = require(script.Parent.Parent.TurretFx.BigDie)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, HOT = Color3.new(1, 1, 1), Color3.fromHex("ff5a4a")
local WORDS = { "ONE...", "TWO", "THREE", "FOUR!", "FIVE!", "SIX!" }
local WARN = 0.45 -- seconds before it goes off: the ring blinks

local Way = { On = {} }

function Way.Start(k)
	k.Glide = nil
	k.My = { Key = 0, Mine = {}, Zoom = 0 }
	k.S.Mine = true
end

-- the die that can still be pushed
local function lies(k)
	local L = k.My.L
	return L and k.Now <= DieRoll.Over(L, k.P) and L or nil
end

---------------------------------------------------------------- what the server says (of your own throw you know already)
function Way.On.Shake() return true end
function Way.On.Toss(k, no, x, z, top, north)
	local my = k.My
	local key = my.Wait
	if not key then return false end
	my.Wait = nil
	my.Mine[no] = key
	local d = k.S.Dice[key]
	if d and (d.L.Top ~= top or d.L.North ~= north) then DieRoll.Fix(d.L, top, north) end
	return true
end
function Way.On.Tip(k, no) return k.My.Mine[no] ~= nil end
function Way.On.Go(k, no, top)
	local key = k.My.Mine[no]
	if not key then return false end
	k:Do("Go", key, top)
	return true
end
function Way.On.Boom(k, no, at, i, n)
	local key = k.My.Mine[no]
	if not key then return false end
	k:Do("Boom", key, at, i, n)
	k:Kick(-0.25 - 0.1 * i, (i % 2 * 2 - 1) * 0.35, 0.15 * i)
	if i == 1 then k:Buzz("PlaceLockSmall") elseif i == 6 then
		k:Punch(8)
		k:Buzz("Burst")
	end
	return true
end

---------------------------------------------------------------- the button
function Way.Since(k)
	local L = k.My.L
	return L and k.Now - L.T0 or nil
end

function Way.Press(k)
	local my, L = k.My, lies(k)
	if L then
		local side = DieRoll.Side(L, k.Now, k.Glide.X, k.Glide.Z)
		my.Push, my.PushSide = k.Now, side
		if DieRoll.Push(L, k.P, side, k.Now) then
			k:Sound("TubeSlap", { Speed = 0.8 })
			k:Kick(0.4, side == 2 and -0.7 or side == 4 and 0.7 or 0)
			k:Buzz("PlaceTick")
		else k:Sound("DiceRattle", { Speed = 0.8 }) end -- (it only wobbles)
		return
	end
	my.Down = true
	k:Do("Shake", true)
end

function Way.Release(k)
	local my, P, s = k.My, k.P, k.S
	if not my.Down then return end
	my.Down = false
	local top, north = s.Show.Next(s)
	local L = DieRoll.New(P, k.Glide.X, k.Glide.Z, top, north, k.Now, k.A.Size * k.Scale * P.Big)
	my.Key += 1
	my.L, my.Wait, my.Said, my.Last = L, "mine" .. my.Key, nil, nil
	k:Do("Toss", my.Wait, 0, 0, 1, 2, L)
	my.D = s.Dice[my.Wait]
	if my.D then
		my.D.OnThud = function(hard)
			k:Kick(hard and -1.3 or -0.5, 0, hard and 0.7 or 0.2)
			k:Buzz(hard and "PlaceLock" or "PlaceTick")
		end
	end
	k:Punch(4)
	k:Kick(0.9, 0, 0.6)
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, PilotAim.Cam(k), k.My, k.S, k.Now
	local L = lies(k)
	local moved = k.Glide and Vector3.new(k.Glide.X, 0, k.Glide.Z)
	local cf = PilotAim.Glide(k, dt)
	local focus = k.Foot + Vector3.new(0, 5 * k.Scale, 0)
	local d = my.D
	local down = L and d and now > L.T0 + L.Air * 0.55
	k.Lies = down and now > L.T0 + L.Air and d or nil
	if not down then
		if not (L and d) then -- where it will lie
			local at = s:Ground(k.Foot.X + k.Glide.X, k.Foot.Z + k.Glide.Z)
			local thick = 0.3 * PilotAim.Thick(k, cf, at)
			local size = k.A.Size * k.Scale * P.Big
			local col = k.Playing and k.Held and C.Gold or WHITE
			s:Spot("Aim", at, size * 0.62, col, k.Held and 0.1 or 0.35, size * 0.62 - thick)
			s:Spot("Far", at, k.A.Reach, col, 0.6, k.A.Reach - thick * 0.7)
			k:Aim(at + Vector3.new(0, 2, 0))
		else
			s:Spot("Aim")
			s:Spot("Far")
		end
		my.Last = nil
	else
		-- your hand stays beside it, and goes with it
		local x, z = DieRoll.At(L, now)
		local dir = PilotMath.Dir(L.Yaw)
		if not my.Last then
			k.Glide.X, k.Glide.Z = x - dir.X * P.Hand * 0.8, z - dir.Z * P.Hand * 0.8
		else
			k.Glide.X += x - my.Last.X
			k.Glide.Z += z - my.Last.Z
		end
		my.Last = { X = x, Z = z }
		local ox, oz = k.Glide.X - x, k.Glide.Z - z
		local far = math.sqrt(ox * ox + oz * oz)
		if far > P.Hand then k.Glide.X, k.Glide.Z = x + ox * P.Hand / far, z + oz * P.Hand / far end
		k:Point(k.Glide.X, k.Glide.Z)
	end
	-- the number that would come up, and how long it still waits
	local over = my.L and DieRoll.Over(my.L, P)
	if k.Lies and k.Playing then
		local tip = L.Tips[#L.Tips]
		local can = tip.Top ~= 6 and #L.Tips - P.Rolls < P.Tips
		local side = my.Push and now - my.Push < 0.2 and my.PushSide or DieRoll.Side(L, now, k.Glide.X, k.Glide.Z)
		BigDie.Hand(s, d, side, now, my.Push)
		BigDie.Card(s, d, can and now >= tip.At + 0.12 and DieRoll.Can(L, P, side) and DieRoll.Sides(tip.Top, tip.North)[side] or nil, now)
		local from = tip.End
		local left = math.clamp((over - now) / math.max(over - from, 0.01), 0, 1)
		local at = s:Ground(k.Foot.X + my.Last.X, k.Foot.Z + my.Last.Z)
		local r = L.Size * 0.95
		local hot = over - now < WARN and now * 10 % 1 < 0.5
		s:Spot("Aim", at, r, hot and HOT or C.Gold, 0.1, math.max(r - 0.35 * PilotAim.Thick(k, cf, at), 0) * left)
		s:Spot("Far")
		k:Label(can and "PUSH" or nil, can)
	else
		if k.Playing or not my.L then BigDie.Hand(s) end
		BigDie.Card(s)
		k:Label(nil)
	end
	-- it counts: said here at once, the bangs are the server's
	if my.L and now > over and not my.Said then
		my.Said = true
		local n = DieRoll.Top(my.L)
		k:Word(WORDS[n], n >= 5 and C.Gold or n == 1 and Color3.fromHex("c9c4d2") or WHITE, n == 6, d and d.At + Vector3.new(0, L and 6 or 7, 0) or nil)
		if n == 6 then
			k:Punch(6)
			k:Sound("DiceAgain", { Speed = 1.1 })
		end
	end
	-- the camera goes there with it
	local close = CAM.Die
	-- (it stays for the explosions, unless he shakes the next one already or points somewhere else)
	local want = d and my.L and now > my.L.T0 + my.L.Air * 0.5 and now < over + P.Lead + DieRoll.Top(my.L) * P.Apart + 0.35 and not my.Down and 1 or 0
	if want == 1 and not down and now > over then
		local x, z = DieRoll.At(my.L, now)
		if (k.Glide.X - x) ^ 2 + (k.Glide.Z - z) ^ 2 > close.Leave ^ 2 then want = 0 end
	end
	my.Zoom += (want - my.Zoom) * (1 - math.exp(-close.Soft * dt))
	if want == 1 then k.Far = nil end -- (this camera looks where it wants to itself)
	if my.L and d and my.Zoom > 0.01 then
		local x, z = DieRoll.At(my.L, now)
		my.Cam = my.Cam or { X = x, Z = z }
		local soft = my.Zoom < 0.1 and 1 or 1 - math.exp(-9 * dt)
		my.Cam.X += (x - my.Cam.X) * soft
		my.Cam.Z += (z - my.Cam.Z) * soft
		local mid = Vector3.new(k.Foot.X + my.Cam.X, d.Foot.Y + d.Half, k.Foot.Z + my.Cam.Z)
		local back = PilotMath.Dir(my.L.Yaw - math.rad(P.Skew))
		local e = my.Zoom * close.In
		local eye = cf.Position:Lerp(mid - back * close.Back + Vector3.new(0, close.Up, 0), e)
		local far = (mid - cf.Position).Magnitude
		cf = CFrame.lookAt(eye, (cf.Position + cf.LookVector * far):Lerp(mid + Vector3.new(0, close.Over, 0), math.min(e * 1.25, 1)))
	end
	return cf, CAM.Fov + (close.Fov - CAM.Fov) * my.Zoom, focus
end

function Way.Stop(k)
	local s = k.S
	s:Spot("Aim")
	s:Spot("Far")
	s.Mine = nil
	BigDie.Hand(s)
	BigDie.Card(s)
	if k.My.Down then k:Do("Shake", false) end
end

return Way
