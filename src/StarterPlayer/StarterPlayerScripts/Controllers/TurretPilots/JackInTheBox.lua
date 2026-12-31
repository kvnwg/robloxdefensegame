-- Piloting the Jack-in-the-Box (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you are the handle. Draw circles with the mouse, a
-- thumb or a stick, any size, either way round (shaking it to and fro turns it too): the handle goes round with your hand and plays the tune, as
-- fast as you turn, and every note stings somebody. POP lets him out; so does the end of the tune, and a handle that stands still. The more
-- of the tune, the bigger he is.
-- The handle, the notes and the pop are here at once; whom a note flies at and where he lands is what the server says.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE = Color3.fromHex("ffffff")
local TAU = math.pi * 2

local Way = { On = {} }

function Way.Start(k)
	k.My = {
		X = 0, Y = 0,              -- your hand, off the middle of the circles it draws
		Dir = 1, Want = 0,         -- which way round; turns your hand made that the handle hasn't yet
		Spin = 0,                  -- the handle, turns
		Total = 0, Turn = 0,       -- turns of the tune: since you got on, since the last pop
		Next = 1, Out = 0,         -- the note that is due; he is out until then
		Look = k.Yaw, Goal = nil,  -- which way you look; where he would land
		Wide = k.P.Radius[1], Told = 0, Pull = 0,
	}
	k.My.Beats = PilotMoves.Beats(k.S.A.Tune)
	k.My.Spin = (k.S.Angle or 0) / 360
end

local function played(k): number
	return math.clamp((k.My.Next - 2) / (k.S.A.PopAt - 2), 0, 1)
end

-- out he comes (told: the server says so; else it hears about it from the same turns)
local function pop(k, at, r, much)
	local P, my = k.P, k.My
	my.Turn, my.Next, my.Out, my.Want = 0, 1, k.Now + P.Out, 0
	k.S.At = k.Now
	k.Show.Pop(k.S, at, r, k.S.A.Jump, much, P.Yell, P.Home)
	k:Kick(3 + 3 * much, 0, 0.5 + 0.9 * much)
	k:Punch(5 + 11 * much)
	k:Buzz(much > 0.6 and "Burst" or "Knock")
	my.Boo = { At = k.Now + k.S.A.Jump, Much = much, Where = at, Wide = r }
end

local function mine(k)
	local P, my = k.P, k.My
	local much = played(k)
	local at = my.Goal or k.S:Ground(k.Foot.X, k.Foot.Z) + PilotMath.Dir(my.Look) * 14
	my.Told = k.Now + 1.5
	pop(k, at, P.Radius[1] + (P.Radius[2] - P.Radius[1]) * much, much)
end

function Way.Press(k)
	local my = k.My
	if k.Now >= my.Out and my.Next > 1 then
		mine(k)
	else -- (he is out, or nothing is in the spring yet: it only rattles)
		k.S.At, k.S.Beat = k.Now, k.Now
		k:Sound("JackShut", { Speed = 1.7 })
		k:Kick(0.8, 1.5)
	end
end

---------------------------------------------------------------- what the server says
function Way.On.Note(k, which, at, fly)
	if not k.Playing then return false end -- (it plays by itself)
	k.Show.Toss(k.S, which, at, fly)
	return true
end

function Way.On.Track(k, at)
	k.My.Goal = at or nil
	return true
end

function Way.On.Pop(k, at, r, _, much)
	if not k.Playing and k.My.Next == 1 and k.Now >= k.My.Told then return false end
	if k.Now < k.My.Told then k.My.Told = 0 else pop(k, at, r, much) end
	return true
end

---------------------------------------------------------------- every frame
-- how far your hand went round since the last frame, in turns. Its circles have no middle: what it did lately is where it is, and that
-- drifts back to nothing by itself.
local function round(k, dt): number
	local H, my = k.P.Hand, k.My
	local dx, dy = -PilotMath.Wrap(k.Yaw - my.Look), k.Pitch
	k.Yaw, k.Pitch = my.Look, 0
	local stay = math.exp(-H.Slow * dt)
	local x, y = my.X * stay + dx, my.Y * stay + dy / 0.75
	local was, far = math.sqrt(my.X * my.X + my.Y * my.Y), math.sqrt(x * x + y * y)
	local a, b = math.atan2(my.Y, my.X), math.atan2(y, x)
	my.X, my.Y = x, y
	if was < H.Least or far < H.Least or math.abs(dx) + math.abs(dy) < 1e-4 then return 0 end
	local d = PilotMath.Wrap(b - a)
	if math.abs(d) > 2.2 then return 0.5 end -- (straight across: shaking it)
	my.Pull = math.clamp(my.Pull * math.exp(-6 * dt) - d, -1, 1)
	if math.abs(my.Pull) > 0.5 then my.Dir = math.sign(my.Pull) end
	return math.abs(d) / TAU
end

function Way.Step(k, dt)
	local P, CAM, my, s = k.P, PilotAim.Cam(k), k.My, k.S
	s.At = k.Now
	-- the handle after your hand
	my.Want = math.min(my.Want + round(k, dt), 0.7)
	local on = math.min(my.Want, P.Fast * dt, my.Want * math.min(28 * dt, 1) + 0.01 * dt)
	my.Want -= on
	my.Spin += on * my.Dir
	if k.Playing then
		s.Hand, s.Angle = true, my.Spin * 360
	elseif s.Hand then -- (it plays by itself again)
		s.Hand, s.Turns = nil, my.Spin * 4
		my.Turn, my.Next = 0, 1
	else
		my.Spin = (s.Angle or 0) / 360
	end
	local rest = k.Now >= my.Out
	if rest and on > 0 then
		my.Turn += on
		my.Total += on
		while my.Turn * P.Eighths > my.Beats[my.Next] do
			if my.Next >= s.A.PopAt then
				mine(k) -- "Pop!"
				break
			end
			k.Show.Chime(s, my.Next)
			k:Kick(-0.25 - 0.55 * played(k), my.Next % 2 == 0 and 0.5 or -0.5)
			k:Buzz("PlaceTick")
			my.Next += 1
		end
	end
	k:Point(PilotMoves.Round(my.Total * P.Studs), 0)
	my.Grip = (my.Grip or 1) + (P.Handle - (my.Grip or 1)) * math.min(6 * dt, 1)
	s.Groups.Crank.Size = my.Grip
	-- where he would land, and how wide: bigger with every note
	local much = played(k)
	local goal = my.Goal
	if goal then
		my.At = my.At and my.At:Lerp(goal, 1 - math.exp(-6 * dt)) or goal
		k:Aim(my.At)
	end
	-- you look at them, from behind the handle
	local to = my.At and my.At - k.Foot or PilotMath.Dir(my.Look) * 20
	my.Look = PilotMath.Wrap(my.Look + PilotMath.Wrap(PilotMath.Yaw(to) - my.Look) * (1 - math.exp(-CAM.Turn * dt)))
	k.Yaw = my.Look
	local dir = PilotMath.Dir(my.Look)
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local eye = k.Foot - dir * CAM.Back * k.Scale + right * CAM.Side * k.Scale + Vector3.new(0, CAM.Up * k.Scale, 0)
	-- (it looks at a place between the box and them: the box stays beside the crowd, clear of the buttons, from the ground and from a tower)
	local see = k.Foot + dir * math.max(Vector3.new(to.X, 0, to.Z).Magnitude, 12) * CAM.See + right * CAM.Side * CAM.Aside * k.Scale
	local floor = my.At and my.At.Y or k.Foot.Y
	my.Floor = my.Floor and my.Floor + (floor - my.Floor) * (1 - math.exp(-4 * dt)) or floor
	local cf = CFrame.lookAt(eye, Vector3.new(see.X, k.Foot.Y + (my.Floor - k.Foot.Y) * CAM.See, see.Z))
	if my.At and goal and rest and k.Playing then
		local want = P.Radius[1] + (P.Radius[2] - P.Radius[1]) * much
		my.Wide += (want - my.Wide) * (1 - math.exp(-14 * dt))
		local beat = math.max(1 - (k.Now - (s.Beat or 0)) / 0.18, 0)
		local r = my.Wide * (1 + 0.07 * beat)
		s:Spot("Aim", my.At, r, much > 0.8 and C.Gold or WHITE, 0.45 - 0.35 * much, r - (0.3 + 0.35 * much) * PilotAim.Thick(k, cf, my.At), true)
	else
		s:Spot("Aim")
		my.Wide = P.Radius[1]
	end
	-- BOO
	local boo = my.Boo
	if boo and k.Now >= boo.At then
		my.Boo = nil
		k:Kick(-2 - 3 * boo.Much, 0, -0.4)
		if boo.Much >= 0.99 then
			k:Word("POP!", C.Gold, true)
			k:Sound("RevealPop", { Speed = 0.9 })
		elseif boo.Much > 0.45 then
			k:Word("BOO!", C.Gold)
		else
			k:Word("peep", C.TextDim)
		end
	end
	return cf, CAM.Fov, k.Foot + Vector3.new(0, 4.5 * k.Scale, 0)
end

function Way.Stop(k)
	k.S.Groups.Crank.Size = 1
	k.S:Spot("Aim")
	if k.S.Hand then k.S.Hand, k.S.Turns = nil, k.My.Spin * 4 end
end

return Way
