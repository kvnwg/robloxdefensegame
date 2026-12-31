-- Piloting the Garden Gnomes (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): statues. They only move when nobody looks, so you say where,
-- hold the button, and two garden gloves go up in front of your eyes. Between the fingers there is dust, and a cloud with hats and mallets
-- sticking out. Sooner or later somebody there turns round ("!"): let go at once, and four gnomes stand there looking at the sky, and the
-- monsters have flowerpots on their heads. Too late and they are caught with the mallet in the air. When somebody turns round is the server's.
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, PINK, RED = Color3.fromHex("ffffff"), Color3.fromHex("ff8fc4"), Color3.fromHex("ff3b30")
local SHUT, OPEN = 16, 13 -- how fast the hands go up and come down

local Way = { On = {} }

function Way.Start(k)
	-- Shut = { From = since when, At, Turn = seconds until somebody turns round (nil: not told yet), Seen = that has happened }; Row = times in a
	-- row; Cover = how far the hands are up; Told = Freezes of mine the server hasn't answered
	k.Glide = nil
	k.My = { Row = 0, Cover = 0, Was = nil }
	k.S.Mine = true
end

function Way.Press(k)
	local P, my = k.P, k.My
	local at = k.Spot or k.Foot
	local come = math.min((at - (my.Was or k.Foot)).Magnitude / P.Run, P.Come)
	my.Shut = { From = k.Now, At = at }
	my.Was = at
	k:Aim(at)
	k:Do("Sneak", at, come, false, my.Row)
	k:Sound("RollWhoosh", { Speed = 1.7, Volume = 0.5 })
	k:Kick(-0.8, 0, 0.2)
	k:Buzz("PlaceTick")
end

function Way.Release(k)
	local P, my = k.P, k.My
	local d = my.Shut
	if not d then return end
	my.Shut = nil
	local late = d.Turn and k.Now - d.From - d.Turn or -1
	local how = late > P.Grace and 2 or late >= 0 and 1 or 0
	local many = 0
	for _, m in ipairs(k:Monsters()) do
		if (Vector3.new(m.Position.X, 0, m.Position.Z) - Vector3.new(d.At.X, 0, d.At.Z)).Magnitude <= P.Reach + m.R then many += 1 end
	end
	k:Do("Freeze", d.At, how, {})
	if how == 1 and many > 0 then
		my.Row = math.min(my.Row + 1, P.Rows)
		k:Word(late <= P.Quick and (my.Row >= P.Rows and "WHO, US?" or "JUST IN TIME!") or "PHEW!", late <= P.Quick and C.Gold or PINK, late <= P.Quick)
		k:Kick(1.2, 0, -0.5)
		k:Punch(-5)
		k:Buzz("BigPull")
	elseif how == 2 then
		my.Row = 0
		k:Word("CAUGHT!", RED, true)
		k:Kick(0, 4, 0.2)
		k:Buzz("Jam")
	else
		if many == 0 then k:Word("NOBODY THERE!", WHITE) end
		k:Kick(0.4, 0, -0.2)
		k:Buzz("Light")
	end
end

---------------------------------------------------------------- what the server says
function Way.On.Sneak(k, _, _, turn, row)
	local my = k.My
	if my.Shut then
		my.Shut.Turn, my.Row = turn, row
		if k.S.Den then k.S.Den.Turn = turn end
	end
	return true
end

function Way.On.Freeze(k, _, how, pots)
	if k.My.Shut then return true end -- (I'm at it again already)
	if #pots > 0 then k:Do("Pots", pots) end
	if how ~= 1 then k.My.Row = how == 2 and 0 or k.My.Row end
	return true
end

function Way.On.Whack(k, hits)
	if not k.My.Shut then return true end
	k:Kick(0, (math.random() - 0.5) * 0.7, 0)
	if #hits > 0 then k:Buzz("Light") end
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local CAM, my, s, now = PilotAim.Cam(k), k.My, k.S, k.Now
	local d = my.Shut
	if d and k.Glide then -- (eyes shut: your hand moves nothing)
		k.Yaw, k.Pitch = k.Glide.Look, 0
	end
	local cf = PilotAim.Glide(k, dt)
	if d then
		local t = now - d.From
		if d.Turn and t >= d.Turn and not d.Seen then
			d.Seen = true
			k:Kick(0, 0, -0.25)
			k:Buzz("Hit")
		end
		if d.Turn and t > d.Turn + k.P.Grace then k:Let() end -- (your hands come down by themselves)
	end
	my.Cover += ((my.Shut and 1 or 0) - my.Cover) * (1 - math.exp(-(my.Shut and SHUT or OPEN) * dt))
	s.Cover = my.Cover
	local far = PilotAim.Thick(k, cf, k.Spot)
	if k.Playing and not my.Shut then
		local r = k.P.Reach + k.P.Wider * my.Row
		s:Spot("Aim", k.Spot, r, C.Gold, 0.1, r - 0.4 * far, true)
		s:Spot("Dot", k.Spot, 0.4 * far, WHITE, 0.1, nil, true)
		k:Aim(k.Spot)
	else
		s:Spot("Aim")
		s:Spot("Dot")
	end
	return cf, CAM.Fov, k.Foot + Vector3.new(0, 4 * k.Scale, 0)
end

function Way.Stop(k)
	local s = k.S
	s.Mine, s.Cover = nil, nil
	s:Spot("Aim")
	s:Spot("Dot")
end

return Way
