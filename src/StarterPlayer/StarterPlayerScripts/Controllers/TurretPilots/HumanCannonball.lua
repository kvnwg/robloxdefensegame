-- Piloting the Human Cannonball (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you are the shot. The ring is where you come down; click:
-- BOOM. In the air you still steer, and every click is a somersault: the more, the better, but one you don't finish ends on your belly. The bungee
-- on your belt has you back in the barrel. Your own body flies at once (Controllers.HumanShotFx Mine); where it comes down, and what that does to
-- them, is the server's (Services.HumanShot, Services.Acts.HumanCannonball).
local Players = game:GetService("Players")
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local RideMath = require(game:GetService("ReplicatedStorage").Shared.Util.RideMath)
local PilotAim = require(script.Parent.Parent.PilotAim)
local HumanShotFx = require(script.Parent.Parent.HumanShotFx)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, MUD = Color3.fromHex("ffffff"), Color3.fromHex("c99a63")
local FLIPS = { "FLIP!", "DOUBLE!", "TRIPLE!", "QUADRUPLE!" }

local Way = { On = {} }

function Way.Start(k)
	-- Ride = the flight I began, Ready = when the barrel can fire again, Want = when I clicked too soon, Air = how far the camera is out there with me (0 to 1), Eye = where it was
	k.Glide = nil
	k.My = { Ready = k.Now + 0.1, Air = 0 }
end

function Way.Stop(k)
	for _, name in ipairs({ "Land", "Late" }) do k.S:Spot(name) end
end

local function mine() return HumanShotFx.Of(Players.LocalPlayer.UserId) end
-- in the air, or about to be
local function flying(k)
	local r = k.My.Ride
	return r and mine() == r and not r.Seat and k.Now < r.At + r.S and r or nil
end

function Way.Press(k)
	local P, my = k.P, k.My
	local r = flying(k)
	if r then
		local last = r.Flips[#r.Flips]
		if last and k.Now < last + P.Flip * 0.85 then
			k:Sound("RollTick", { Volume = 0.5 })
			return
		end
		table.insert(r.Flips, last and math.max(k.Now, last + P.Flip) or k.Now)
		local n = #r.Flips
		k:Sound("TubeFlop", { Speed = 1 + 0.18 * n, Volume = 0.45 })
		k:Kick(-1.2, 0, 0)
		k:Buzz("Light")
		return
	end
	if mine() or k.Now < my.Ready then
		my.Want = k.Now
		k:Sound("RollTick", { Volume = 0.4 })
		return
	end
	my.Want = nil
	local far = math.sqrt(k.X * k.X + k.Y * k.Y)
	local s = RideMath.Lasts(far, k.Range, P.Air)
	my.Ride = HumanShotFx.Mine(s, RideMath.Lasts(far, k.Range, P.High), k.Spot, P.Flip)
	if not my.Ride then return end
	my.Shown = true
	my.Land = { X = k.Spot.X, Z = k.Spot.Z }
	my.Down, my.Home = false, false
	k:Aim(k.Spot)
	k:Do("Boom", s)
	k:Kick(-5, 0, 2.2)
	k:Punch(9)
	k:Buzz("Burst")
	k:Label("FLIP")
end

---------------------------------------------------------------- what the server says
function Way.On.Boom(k) return k.My.Ride ~= nil and k.My.Shown end
function Way.On.Slam(k) return k.My.Down end
function Way.On.Home() return true end -- (I plopped into it myself)

function Way.On.Cough(k)
	HumanShotFx.Never()
	k:Word("NO ROOM!", C.Text)
	k:Buzz("Jam")
end

local function landed(k, r)
	local clean, n = RideMath.Clean(r.Flips, r.Flip, r.At + r.S), #r.Flips
	k.My.Down = true
	k:Do("Slam", r.To - Vector3.new(0, r.Up, 0), k.A.You, n, clean)
	k:Label(nil)
	if clean then
		k:Kick(4 + n, 0, 0.8)
		k:Punch(-3 - n)
		k:Buzz(n >= 3 and "BigPull" or "Knock")
		k:Word(n == 0 and "SLAM!" or FLIPS[math.min(n, #FLIPS)], n >= 3 and C.Gold or C.Text, n >= 2)
	else
		k:Kick(2, 7, 0.4)
		k:Buzz("Jam")
		k:Word("BELLY FLOP!", MUD, true)
	end
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, my, s, now = k.P, k.My, k.S, k.Now
	local CAM = PilotAim.Cam(k)
	local cf = PilotAim.Glide(k, dt)
	if my.Want and not mine() and now >= my.Ready then
		if now - my.Want < P.Early then Way.Press(k) end
		my.Want = nil
	end
	local r, up = mine(), my.Ride and my.Ride.Up or 3
	if r and r.Flips and not r.Seat and not my.Ride then -- (the server was quicker than I thought: that one is mine as well)
		r.Mine, r.Flips = true, table.clone(r.Flips)
		my.Ride, my.Land, my.Down, my.Home, my.Want, my.Shown, up = r, { X = r.To.X, Z = r.To.Z }, nil, nil, nil, nil, r.Up
		k:Kick(-5, 0, 2.2)
		k:Buzz("Burst")
		k:Label("FLIP")
	end
	if r ~= my.Ride then r = nil end
	if r and not r.Seat then
		if now < r.At + r.S then
			-- the landing goes after your hand, as on the server
			if r.At + r.S - now > P.Lock then
				PilotMoves.Follow(my.Land, k.Spot.X, k.Spot.Z, dt, P.Speed, 3)
				local at = s:Ground(my.Land.X, my.Land.Z)
				r.To = Vector3.new(at.X, at.Y + up, at.Z)
			end
		elseif not my.Down then
			landed(k, r)
		end
	elseif r and not my.Home then
		my.Home = true
		k:Sound("JackBoing", { Speed = 1.25, Volume = 0.5 })
	elseif not r and my.Ride then
		-- in the barrel again
		if my.Home then
			k:Kick(1.6, 0, 0.7)
			k:Buzz("PlaceLockSmall")
			k:Do("Home")
			my.Ready = now + P.Load
		else
			my.Ready = now + 0.3 -- (it never happened)
			k:Label(nil)
		end
		my.Ride = nil
	end
	-- the ring: gold while there is time for one more somersault, red when there isn't
	local air = flying(k)
	local at = r and not r.Seat and r.To - Vector3.new(0, up, 0) or k.Spot
	local more = not air or air.At + air.S - math.max(now, (air.Flips[#air.Flips] or 0) + P.Flip) >= P.Flip
	local wide = k.A.You * (1 + 0.02 * math.sin(now * 7))
	local thick = PilotAim.Thick(k, k.Last or cf, at)
	s:Spot("Land", at, wide, more and C.Gold or C.Red, air and 0.1 or 0.25, wide - 0.55 * thick, true)
	s:Spot("Late", at, 0.9 * thick, WHITE, 0.15, 0.35 * thick, true)
	if not r then k:Aim(k.Spot) end
	-- the camera: over the cannon; in the air it comes along behind and over you, so you see yourself, the ring and them
	local go = r and not (r.Seat and now > r.At + r.S * 0.35) and 1 or 0
	my.Air += (go - my.Air) * (1 - math.exp(-(go == 1 and 3.4 or 6) * dt))
	if my.Air < 0.01 then return cf, CAM.Fov, k.Spot end
	if go == 1 then k.Far = nil end -- (this camera looks where it wants to itself)
	if r then
		local body = r.Root.Position
		local way = Vector3.new(at.X - k.Foot.X, 0, at.Z - k.Foot.Z)
		way = way.Magnitude > 1 and way.Unit or -Vector3.zAxis
		my.Eye = CFrame.lookAt(body - way * CAM.Away + Vector3.new(-way.Z, 0, way.X) * CAM.Side * 0.5 + Vector3.new(0, CAM.Over, 0), at:Lerp(body, CAM.See2))
	end
	return my.Eye and cf:Lerp(my.Eye, my.Air * CAM.With) or cf, CAM.Fov, nil
end

return Way
