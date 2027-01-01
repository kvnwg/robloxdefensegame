-- Piloting Instant Replay (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you are behind the camera. Hold: it films, and whoever stays in the
-- picture for a moment is on film (a red dot over the head); pan too fast and it is blurry. Let go: cut! The clapperboard shuts and they are run over by
-- themselves. After three good takes it's a wrap: THE END falls out of the sky where you point.
-- The picture moves with the server's own maths (Util.PilotMoves); the dots are counted here, the takes by the server.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local UIKit = require(script.Parent.Parent.UIKit)
local PilotAim = require(script.Parent.Parent.PilotAim)
local C = UIKit.T.Color
local WHITE, GOLD = Color3.fromHex("ffffff"), Color3.fromHex("ffcf33")
local UP = Vector3.yAxis

local Way = { On = {} }

function Way.Start(k)
	local x, z = PilotMoves.Clear(k.Foot, k.Foot.X + k.X, k.Foot.Z + k.Y, k.P.Near)
	k.My = { Look = k.Yaw, Zoom = 0, T = { X = x, Z = z, Ox = k.Foot.X, Oz = k.Foot.Z } }
	k:Do("Frame", k.S:Ground(x, z), false)
end

local function roll(k)
	local my, cam = k.My, k.S.Cam
	my.Film = { T0 = k.Now, In = {}, N = 0 }
	for _, e in pairs(cam.Dots) do e.Till = e.Till or k.Now end
	k:Do("Frame", cam.To, true)
	k:Kick(-1, 0, 0.3)
	k:Buzz("PlaceTick")
end

local function cut(k)
	local my = k.My
	my.Film, my.Cut, my.Next = nil, nil, k.Now + k.P.Clap
	k:Do("Clap", k.S.Cam.To)
	k:Kick(1.4, 0, -0.3)
	k:Buzz("PlaceLockSmall")
end

function Way.Press(k)
	local my = k.My
	my.Cut = nil
	if not my.Film and k.Now >= (my.Next or 0) then roll(k) else k:Buzz("Light") end
end
function Way.Release(k)
	local my = k.My
	if not my.Film then return end
	if k.Now >= my.Film.T0 + k.P.Least then cut(k) else my.Cut = true end
end

---------------------------------------------------------------- what the server says
function Way.On.Frame() return true end -- (you hold it)
local WORDS = { [0] = "NOBODY IN IT!", "BLURRY!", "CUT! x%d", "TAKE %d! x%d" }
function Way.On.Take(k, at, kind, n, good)
	if not k.Playing then return false end
	local P = k.P
	if kind == 3 and good >= P.Takes then
		local E = P.The
		k.My.Next = k.Now + E.Wait + E.Fall + E.Top
		k.My.Wrap, k.My.End = k.My.Next + 0.7, nil
		if k.My.Film then
			k.My.Film, k.My.Cut = nil, nil
			k:Do("Frame", k.S.Cam.To, false)
		end
		k:Word("IT'S A WRAP!", GOLD, true)
	elseif kind == 3 then k:Word(string.format(WORDS[3], good, n), GOLD, true)
	elseif kind == 2 then k:Word(string.format(WORDS[2], n), WHITE)
	else k:Word(WORDS[kind], C.TextDim) end
	if kind == 3 then k:Sound("RevealPop", { Speed = 0.85 + 0.12 * good }) end
	if n > 0 then k.S:Later(P.Lead + P.Next * math.min(n, P.Echoes), function()
		if k.Stopped then return end
		k:Kick(-1.2 - 0.06 * n, 0, -0.5)
		k:Buzz("Burst")
	end) end
	return false
end
function Way.On.End(k, at)
	local E = k.P.The
	for i = 1, 3 do k.S:Later(E.Fall + E.Next * (i - 1), function() if not k.Stopped then k:Kick(-1.4, (i - 2) * 1.2, -0.4) k:Buzz("Light") end end) end
	k.S:Later(E.Fall + E.Top, function()
		if k.Stopped then return end
		k:Kick(-5, 0, -2)
		k:Punch(9)
		k:Buzz("Burst")
	end)
	return false
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s = k.P, PilotAim.Cam(k), k.My, k.S
	local T = my.T
	PilotAim.Hand(k, my.Look, P.Near)
	local off = PilotMath.Wrap(PilotMath.Yaw(Vector3.new(k.X, 0, k.Y)) - my.Look)
	local loose = math.rad(CAM.Loose)
	if math.abs(off) > loose then my.Look = PilotMath.Wrap(my.Look + (off - math.sign(off) * loose) * (1 - math.exp(-CAM.Turn * dt))) end
	local dir = PilotMath.Dir(my.Look)
	PilotMoves.Follow(T, k.Spot.X, k.Spot.Z, dt, P.Speed, P.Soft, k.Range)
	local at = s:Ground(T.X, T.Z)
	k:Aim(at)
	if not s.Cam or s.Cam.Till then k:Do("Frame", at, my.Film ~= nil) end
	s.Cam.To = at
	-- who is on film
	local film = my.Film
	if film then
		for _, m in ipairs(k:Monsters()) do
			local dx, dz = m.Position.X - at.X, m.Position.Z - at.Z
			local was = film.In[m.Model] or 0
			if was < P.Still and dx * dx + dz * dz > (P.Frame + m.R) ^ 2 then film.In[m.Model] = nil -- (from the start)
			elseif was < P.Still then
				film.In[m.Model] = was + dt
				if was + dt >= P.Still then
					film.N += 1
					k:Do("Dot", m.Model)
					if k.Now >= (my.Tick or 0) then
						my.Tick = k.Now + 0.05
						k:Sound("PlayBlock", { Volume = 0.22, Speed = 1.5 + 0.03 * math.min(film.N, 30) })
						k:Buzz("Light")
					end
				end
			end
		end
		if k.Now >= film.T0 + P.Roll or my.Cut and k.Now >= film.T0 + P.Least then cut(k) end
	elseif k.Held and k.Now >= (my.Next or 0) then roll(k) end
	film = my.Film
	k:Label(film and P.Cut or nil)
	my.Zoom += ((film and 1 or 0) - my.Zoom) * (1 - math.exp(-5 * dt))

	-- the crane: it goes along with the picture, and away from it for THE END
	my.Floor = (my.Floor or at.Y) + (at.Y - (my.Floor or at.Y)) * (1 - math.exp(-6 * dt))
	my.Wide = (my.Wide or 0) + ((k.Now < (my.Wrap or 0) and 1 or 0) - (my.Wide or 0)) * (1 - math.exp(-5 * dt))
	local mid, E, w = Vector3.new(at.X, my.Floor, at.Z), CAM.The, my.Wide
	if s.Fin then my.End = s.Fin.At end -- (it looks at the letters, wherever you point meanwhile)
	if my.End then mid = mid:Lerp(Vector3.new(my.End.X, my.Floor, my.End.Z), w) end
	local high = math.max(E.Up, k.Foot.Y - my.Floor + E.Up * 0.75)
	local eye = mid + UP * (CAM.Up + (high - CAM.Up) * w) - dir * (CAM.Back + (E.Back - CAM.Back) * w)
	local cf = CFrame.lookAt(eye, mid + UP * E.Look * w) * CFrame.Angles(-math.rad(CAM.Raise), 0, 0)
	if film then
		k:Meter(math.clamp(1 - (k.Now - film.T0) / P.Roll, 0, 1), 0, 0, at + Vector3.new(-dir.Z, 0, dir.X) * (P.Frame + 3) + UP * 3)
	else
		k:Meter(nil)
	end
	return cf, CAM.Fov - CAM.Zoom * my.Zoom, at
end

function Way.Stop(k)
	k.Stopped = true
	if k.S.Cam then k.S.Cam.Till = k.S.At end
	k:Label(nil)
	k:Meter(nil)
end

return Way
