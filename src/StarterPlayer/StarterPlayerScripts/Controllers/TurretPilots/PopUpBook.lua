-- Piloting the Pop-Up Book (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you are the finger that reads. The page's word stands on it in letters as
-- tall as houses, in a winding row through the crowd: push one, and it falls flat on them and knocks over the next, and that the next, up to a sharp corner.
-- When the whole word lies, the one it names jumps out where your finger is, and the next word stands up. No button.
-- The letters fall here the moment you touch them, with the same maths as on the server (Util.PilotMoves); the damage is the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local UP = Vector3.yAxis
local WHITE = Color3.fromHex("ffffff")

local SHOUT = { Shark = "CHOMP!", Ship = "FIRE!", Knight = "CHARGE!", Volcano = "KABOOM!", Dino = "STOMP!", Wolf = "HUFF! PUFF!" }

local Way = { On = {} }

function Way.Start(k)
	k.Glide = nil
	-- F = the finger (studs from the foot), List = the letters for PilotMoves.Poke, Of = the word they belong to, Mid and Look = what the camera looks at
	k.My = { F = nil, List = nil, Of = nil, Told = 0, Sure = {} }
end

---------------------------------------------------------------- what the server says
function Way.On.Finger(k) return k.Playing end
function Way.On.Word(k)
	k.My.Told += 1
	if k.My.Told <= 2 then k:Word("PUSH THEM OVER!", C.Gold) end
	return false
end
local function jumps(k)
	if k.Playing then
		k:Word(SHOUT[k.S.State.Page] or "!", C.Gold, true)
		k:Punch(7)
		k:Kick(-1.6, 0, 0.5)
		k:Buzz("Burst")
	end
	return false
end
Way.On.Leap, Way.On.Charge, Way.On.Volley, Way.On.Blow = jumps, jumps, jumps, jumps

---------------------------------------------------------------- every frame
-- the letters that stand, as the server has them
local function letters(k)
	local my, w = k.My, k.S.Abc
	if my.Of ~= w then
		my.Of, my.List = w, w and {}
		for i, l in ipairs(w and w.List or {}) do my.List[i] = { X = l.P.X - k.Foot.X, Z = l.P.Z - k.Foot.Z, Down = l.Fall ~= nil } end
	end
	for i, l in ipairs(w and w.List or {}) do
		-- (one you knocked over and the server says nothing of: it stands up again)
		if l.Fall and not l.Sure and l.Mine and k.Now - l.Mine > 0.8 then l.Fall, l.D, l.Mine, l.Lay, l.T0 = nil, nil, nil, nil, k.Now end
		my.List[i].Down = l.Fall ~= nil
	end
	return my.List
end

function Way.Step(k, dt)
	local P, my, s, now = k.P, k.My, k.S, k.Now
	PilotAim.Glide(k, dt)
	local CAM, b = PilotAim.Cam(k), s.Book
	-- over the book, looking down on it
	local look = b and Vector3.new(b.CF.LookVector.X, 0, b.CF.LookVector.Z).Unit or PilotMath.Dir(k.Glide.Look)
	local mid = b and b.Mid.Position or Vector3.new(k.Foot.X, k.Spot.Y, k.Foot.Z) + look * 26
	local go = 1 - math.exp(-5 * dt)
	my.Mid = my.Mid and my.Mid:Lerp(mid, go) or mid
	my.Look = my.Look and my.Look:Lerp(look, go) or look
	local dir = Vector3.new(my.Look.X, 0, my.Look.Z).Unit
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local base = my.Mid - dir * (s.A.Deep / 2)
	local eye = Vector3.new(base.X, math.max(my.Mid.Y + CAM.Up, k.Foot.Y + 14), base.Z) - dir * CAM.Back
	local cf = CFrame.lookAt(eye, my.Mid - dir * CAM.Near) - side * CAM.Off
	k.Far = nil
	local focus = my.Mid
	local F = my.F
	if not F then
		F = { X = k.Glide.X, Z = k.Glide.Z }
		my.F = F
	end
	PilotMoves.Follow(F, k.Glide.X, k.Glide.Z, dt, P.Fly, P.Soft)
	local at = s:Ground(k.Foot.X + F.X, k.Foot.Z + F.Z)
	if b and b.Up then at = Vector3.new(at.X, math.max(b.Up, at.Y), at.Z) end
	if not k.Playing then -- (it goes on by itself)
		s.Mine = nil
		return cf, CAM.Fov, focus
	end
	s.Mine = at
	k:Aim(at + UP * 4)
	local list = letters(k)
	if list and now > my.Of.T0 + 0.1 then
		local i, dx, dz = PilotMoves.Poke(list, F, F.X, F.Z, P.Letters)
		if i then
			local falls = PilotMoves.Topple(list, i, dx, dz, P.Letters)
			local left = 0
			for _, l in ipairs(list) do if not l.Down then left += 1 end end
			for n, f in ipairs(falls) do
				local l = my.Of.List[f[1]]
				l.Fall, l.D, l.No, l.Mine = now + (n - 1) * P.Letters.Next, Vector3.new(f[2], 0, f[3]), n, now
				my.Of.Last = l
			end
			s.Jab = now
			k:Sound("BookPop", { Speed = 1.5, Volume = 0.5 })
			k:Kick(0.5, dx * side.X + dz * side.Z > 0 and 0.8 or -0.8)
			k:Buzz("PlaceLockSmall")
			if left == #falls then
				k:Word(s.State.Page:upper() .. "!", C.Gold)
			else
				k:Word(#falls > 1 and ("x%d"):format(#falls) or "ONLY ONE!", WHITE)
			end
		end
	end
	return cf, CAM.Fov, focus
end

function Way.Stop(k)
	k.S.Mine = nil
end

return Way
