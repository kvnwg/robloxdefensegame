-- Piloting the Rewind Clock (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): time is a slider. Slide right and the long hand mows round a dial as
-- wide as the lane; each numeral it passes stands up: time saved. Slide left and time runs back for as long as you slide: the numerals lie down again, and
-- everybody it struck walks backwards the way they came, and is struck again. Turn back when most of them are struck, before the first step off the dial
-- at the castle. No button.
-- The hand and its clicks are here at once, with the same maths as on the server (Util.PilotMoves Clock); who walks back, and the damage, are the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local MINT, LATE = Color3.fromHex("5dffe0"), Color3.fromHex("ff6a5a")
local UP = Vector3.yAxis

local Way = { On = {} }

local function wrap(a: number): number return (a + 180) % 360 - 180 end

function Way.Start(k)
	-- L = the long hand (Util.PilotMoves Clock), Paid = where it struck last, Hand = k.Yaw as the last frame left it, Look = which way the picture looks, Mid = the middle of it,
	-- Top = the numerals when it turned round, Walk = how many walked back since
	local s = k.S
	local a = s.Dial and ((s.Hand and s.Hand.A) or s.To or 0) % 360 or 0
	k.My = { L = { A = a, V = 0, To = a, Zero = a }, Paid = a, Look = k.Yaw, Mid = nil, Top = 0, Walk = {}, Word = 0 }
	k.Yaw = PilotMath.Wrap(-math.rad(a))
	k.My.Hand = k.Yaw
end

---------------------------------------------------------------- what the server says
function Way.On.Wind(k, a, _, saved)
	if not k.Playing then return end
	-- (mine is a moment ahead of the server's: only if it is far off)
	local L = k.My.L
	local off = wrap(a - L.A)
	if math.abs(off) > 75 then
		L.A += off
		L.To += off
		L.Zero = L.A - saved
		k.My.Paid = L.A
	end
	return true
end

function Way.On.Walk(k, list)
	for _, m in ipairs(list) do k.My.Walk[m] = true end
end

---------------------------------------------------------------- every frame
-- who it passed since it struck last
local function strike(k, L)
	local my, s, A = k.My, k.S, k.A
	local from, to = my.Paid, L.A
	my.Paid = to
	local lo, wide, list = math.min(from, to), math.abs(to - from), {}
	for _, m in ipairs(k:Monsters()) do
		local at = s.Dial:PointToObjectSpace(m.Position)
		local r = math.sqrt(at.X * at.X + at.Z * at.Z)
		if r < A.Dial + 1 and r > A.Hub then
			local a = (math.deg(math.atan2(at.X, -at.Z)) - lo) % 360
			if a < wide or (a - 180) % 360 < wide and r < A.Dial * A.Short + 1 then table.insert(list, m.Model) end
		end
	end
	if #list == 0 then return end
	k.Show.Struck(s, list, to < from)
	k:Kick(math.min(0.12 * #list, 0.9), math.sign(to - from) * math.min(0.2 * #list, 1.3))
	k:Buzz(#list >= 5 and "PlaceLockSmall" or "PlaceTick")
end

local function words(k, L, saved)
	local my, now = k.My, k.Now
	if saved > 357 and not my.Full then
		my.Full = true
		k:Word("TURN IT BACK!", C.Gold)
		k:Buzz("PlaceLock")
	elseif saved < 330 then my.Full = false end
	if L.V < -40 and not my.Back then
		my.Back, my.Top, my.Walk = true, saved, {}
		k:Punch(-7)
		k:Kick(0, 2.4, 0.7)
		k:Buzz("Burst")
	elseif my.Back and (L.V > 15 or saved < 1) then
		my.Back = false
		local n = 0
		for _ in pairs(my.Walk) do n += 1 end
		if my.Top - saved > 85 then
			if n >= 3 then k:Word(("ONCE MORE! x%d"):format(n), MINT, n >= 8) elseif now > my.Word then
				my.Word = now + 3
				k:Word("TOO LATE!", LATE)
			end
		end
	end
end

function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, PilotAim.Cam(k), k.My, k.S, k.Now
	local L = my.L
	-- your hand: right is on, left is back
	local turn = math.deg(PilotMath.Wrap(my.Hand - k.Yaw)) * P.Turn
	local was = L.To
	PilotMoves.Clock(L, L.A + math.clamp(was + turn - L.A, -179, 179), dt, P.Hand)
	if not s.Dial then L.Zero = L.A end
	k.Yaw, k.Pitch = PilotMath.Wrap(-math.rad(L.To)), 0
	my.Hand, k.X = k.Yaw, k.Yaw
	local saved = L.A - L.Zero
	if k.Playing then
		s.Mine = s.Mine or {}
		s.Mine.A, s.Mine.V, s.Mine.Saved = L.A, L.V, saved
		if s.Dial then
			if math.abs(L.A - my.Paid) >= P.Slice then strike(k, L) end
			words(k, L, saved)
			k:Aim(s.Dial.Position)
		end
	elseif s.Mine then
		k.Show.Leave(s, L.A % 360)
	else
		-- (it goes by itself: from there you take over)
		local a = (s.To or 0) % 360
		L.A, L.V, L.To, L.Zero, my.Paid = a, 0, a, a, a
		k.Yaw = PilotMath.Wrap(-math.rad(a))
		my.Hand = k.Yaw
	end
	-- the picture: from up high behind the clock, down on the dial
	local mid = s.Dial and s.Dial.Position or k.Foot + PilotMath.Dir(my.Look) * 34
	my.Mid = my.Mid and my.Mid:Lerp(mid, 1 - math.exp(-CAM.Turn * dt)) or mid
	local off = my.Mid - k.Foot
	if off.X * off.X + off.Z * off.Z > 64 then my.Look = PilotMath.Yaw(off) end
	local dir = PilotMath.Dir(my.Look)
	-- (it comes along with the dial, but never so far that your clock isn't in it)
	k.Spot = my.Mid
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local eye = k.Foot + dir * (math.max(off.Magnitude - CAM.Out, 0) * 0.7 - CAM.Back) + side * CAM.Side + UP * CAM.Up
	return CFrame.lookAt(eye, my.Mid - dir * CAM.Near + side * CAM.Off), CAM.Fov, k.Foot + UP * (5 * k.Scale)
end

function Way.Stop(k)
	local s = k.S
	if s.Mine then k.Show.Leave(s, k.My.L.A % 360) end
end

return Way
