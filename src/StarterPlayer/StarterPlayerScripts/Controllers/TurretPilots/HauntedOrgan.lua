-- Piloting the Haunted Organ (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): the lane is your keyboard. Seven keys as wide as the lane lie
-- one behind the other in front of the organ, and its gloves run over them where your hand goes: away from you the low notes, big slow ghosts, close by the
-- high ones, small and quick. Every key you come over plays, no button, no beat. A good one lights a pipe; with all seven lit, sweep over the whole
-- keyboard in one go: the chorus. A key nobody stands on is sour.
-- The keys and their ghosts are here at once, with the same maths as on the server (Util.PilotMoves); the pipes, the chorus and the damage are the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, SOUR = Color3.fromHex("ffffff"), Color3.fromHex("c9d6a4")
local UP = Vector3.yAxis

local Way = { On = {} }

function Way.Start(k)
	-- F = where the hands are on the keyboard (0 = its near end, 7 = its far end), At = the key they are on (1 = the nearest), Played = { [key] = when },
	-- Sour = sour ones in a row, Full = all pipes were lit, Hits = monsters the chorus rode through
	k.My = { F = 3.5, At = nil, Played = {}, Sour = 0, Full = false, Word = 0, Hits = 0 }
	k.Glide = { X = 0, Z = 0, Look = k.Yaw, Far = 40 } -- (where the hands are, studs from the foot)
end

-- studs out, for a place on the keyboard
local function out(k, f: number): number
	local E, i = k.P.Edges, math.clamp(math.floor(f) + 1, 1, 7)
	return (E[i] + (E[i + 1] - E[i]) * (f - i + 1)) * k.Range / k.A.Range
end

local function play(k, i: number)
	local P, my, s = k.P, k.My, k.S
	my.Played[i] = k.Now
	local long, u = k.Range / k.A.Range, (i - 1) / 6
	local list = PilotMoves.OnSlab(k:Monsters(), k.Foot.X, k.Foot.Z, k.Yaw, P.Edges[i] * long, P.Edges[i + 1] * long, P.Half[1] + (P.Half[2] - P.Half[1]) * u)
	local sour = #list == 0
	k:Do("Strike", k.Yaw, { sour and i - 8 or 8 - i })
	k:Kick(0.25 + 0.45 * u, (math.random() - 0.5) * 0.7, -0.04)
	if sour then
		my.Sour += 1
		if my.Sour >= 2 and k.Now > my.Word then
			my.Word = k.Now + 3
			k:Word("SOUR!", SOUR)
			k:Buzz("Jam")
		end
		return
	end
	my.Sour = 0
	k:Buzz(u > 0.5 and "PlaceLockSmall" or "PlaceTick")
	s:Later(P.Rise[1] + (P.Rise[2] - P.Rise[1]) * u, function()
		for n = 1, math.min(#list, 6) do
			local root = list[n].Model.Parent and list[n].Model.PrimaryPart
			if root then s:Spark(root.Position + UP * 1.5, 3, WHITE, 1.6) end
		end
	end)
end

---------------------------------------------------------------- what the server says
function Way.On.Strike(k) return k.Playing end

function Way.On.Chorus(k)
	if not k.Playing then return end
	local my = k.My
	my.Full, my.Hits, my.Ride = false, 0, k.Now
	k:Word("GLISSANDO!", C.Gold, true)
	k:Punch(-9)
	k:Kick(2.6, 0, -0.9)
	k:Buzz("Burst")
end

function Way.On.Hit(k, list)
	k.My.Hits += #list
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, PilotAim.Cam(k), k.My, k.S, k.Now
	local up = k.Pitch
	k.Pitch = 0
	my.F = math.clamp(my.F + up * P.Stroke, 0.02, 6.98)
	local far, dir = out(k, my.F), PilotMath.Dir(k.Yaw)
	local G = k.Glide
	G.X, G.Z, G.Look, G.Far = dir.X * far, dir.Z * far, k.Yaw, far
	k.Spot = s:Ground(k.Foot.X + G.X, k.Foot.Z + G.Z)
	k:Point(G.X, G.Z)
	if k.Playing then
		s.Mine = s.Mine or {}
		s.Mine.Yaw, s.Mine.Far = k.Yaw, far
		k:Aim(k.Spot)
		local i = PilotMoves.Key(P.Edges, far * k.A.Range / k.Range)
		if my.At == i then
			if now - (my.Played[i] or 0) >= P.Again[1] + (P.Again[2] - P.Again[1]) * (i - 1) / 6 then play(k, i) end
		else
			local was = my.At or i
			local step = i > was and 1 or -1
			my.At = i
			if was == i then play(k, i) else for j = was + step, i, step do play(k, j) end end
		end
		local full = (tonumber(s.State.Air) or 0) >= P.Pipes
		if full and not my.Full then
			k:Word("SWEEP THEM ALL!", C.Gold)
			k:Buzz("PlaceLock")
		end
		my.Full = full
		if my.Ride and now - my.Ride > P.Wait + k.A.ChorusLong / k.A.ChorusSpeed * 0.8 then
			my.Ride = nil
			if my.Hits >= 8 then k:Word(("BRAVO! x%d"):format(my.Hits), C.Gold, true) end
		end
	else
		s.Mine, my.At = nil, nil
	end
	local side = Vector3.new(-dir.Z, 0, dir.X) * (CAM.Side * k.Scale)
	local eye = k.Foot - dir * (CAM.Back * k.Scale) + side + UP * (CAM.Up * k.Scale)
	local at = k.Foot + dir * CAM.Ahead
	return CFrame.lookAt(eye, s:Ground(at.X, at.Z) - side * 0.5), CAM.Fov, k.Foot + UP * (4 * k.Scale)
end

function Way.Stop(k)
	k.S.Mine, k.Glide = nil, nil
end

return Way
