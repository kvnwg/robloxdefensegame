-- Piloting the Baby Volcano (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): a baby that has to burp. Every click is a pat on its back.
-- Each puts some air into it and air leaks out all the time, so pat fast: it gets fatter, the cracks light up one by one from the pot to the
-- brim, and the ring where it will come down gets wider. Stop, or fill it to the brim, and it burps. One pat is only a hiccup.
-- The pats and the air are here at once (Util.PilotTricks, as on the server); where the lava comes down the server says.
local RS = game:GetService("ReplicatedStorage")
local PilotTricks = require(RS.Shared.Util.PilotTricks)
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local LAVA = Color3.fromHex("ff7a2f")
local WAIT = 0.6 -- seconds it holds its breath at most, till the server says where

local Way = { On = {} }

function Way.Start(k)
	k.Glide = nil
	-- Gas = the air in it; Hold = { Air, Till }: it has stopped and the burp is on its way; Air = as shown
	k.My = { Gas = PilotTricks.Gas(k.Now), Air = 0, Side = 1 }
	k.S.Mine = true
end

function Way.Press(k)
	local my = k.My
	PilotTricks.Pat(my.Gas, k.Now, k.P)
	my.Side = -my.Side
	local air = my.Hold and my.Hold.Air or my.Gas.Air
	k:Do("Pat", air)
	k:Kick(0.35 + 0.5 * air, my.Side * (0.25 + 0.5 * air))
	k:Buzz("PlaceTick")
end

---------------------------------------------------------------- what the server says
function Way.On.Pat() return true end

function Way.On.Burp(k, points, swell, _, _, big)
	local my = k.My
	if not k.Playing then return end
	local air = my.Hold and my.Hold.Air or my.Gas.Air
	my.Hold = { Air = air, Till = k.S.At + swell }
	my.Gas.Air, my.Gas.Rest = 0, k.S.At + k.P.Pause
	k.S:Later(swell, function()
		if big then
			k:Word("BUUUURP!", C.Gold, true)
			k:Buzz("Burst")
		elseif #points > k.P.Globs + k.P.GlobsMore * k.P.Hic + 0.5 then
			k:Word("BURP!", C.Gold)
			k:Buzz("Knock")
		else
			k:Word("HIC!", C.Text)
			k:Buzz("Light")
		end
		k:Kick(-1 - 4 * air, 0, 0.3 + 1.1 * air)
		k:Punch(3 + 13 * air)
	end)
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, k.P.Camera, k.My, k.S, k.Now
	local cf = PilotAim.Glide(k, dt)
	local air = PilotTricks.GasStep(my.Gas, now, P, P.Stop)
	if air then my.Hold = { Air = air, Till = now + WAIT } end
	if my.Hold and now >= my.Hold.Till then my.Hold = nil end
	air = my.Hold and my.Hold.Air or my.Gas.Air
	my.Air += (air - my.Air) * (1 - math.exp(-(air < my.Air and 30 or 16) * dt))
	s.Air = my.Air
	k:Aim(k.Foot + PilotMath.Dir(PilotMath.Yaw(Vector3.new(k.X, 0, k.Y)) + math.rad(P.Face)) * 20)
	-- where it comes down
	local full = my.Air > 0.93
	local r = k.A.Splash + PilotTricks.GasWide(my.Air, P)
	s:Spot("Aim", k.Spot, r, full and C.Gold or LAVA, full and 0.05 or 0.45 - 0.25 * my.Air, r - (0.32 + 0.3 * my.Air) * PilotAim.Thick(k, cf, k.Spot))
	s:Spot("Mid", k.Spot, 0.6 * PilotAim.Thick(k, cf, k.Spot), full and C.Gold or LAVA, 0.1)
	return cf, CAM.Fov - 7 * my.Air, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
end

function Way.Stop(k)
	k.S:Spot("Aim")
	k.S:Spot("Mid")
	k.S.Mine, k.S.Air = nil, 0
end

return Way
