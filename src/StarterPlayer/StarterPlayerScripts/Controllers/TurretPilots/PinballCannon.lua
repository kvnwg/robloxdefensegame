-- Piloting the Pinball Cannon (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): the lane is a pinball table, you have its two flippers, one for each
-- hand. The ball rolls along a flipper to its tip, and a line shows where it goes if you flip now: gold when it points at the most of them. Keep it
-- up there: five flips in a row, and there are three balls.
-- A flip is here at once (Util.PinTable, as on the server); where the ball bounces to up there the server says.
local RS = game:GetService("ReplicatedStorage")
local Piloting = require(RS.Shared.Data.Piloting)
local PinTable = require(RS.Shared.Util.PinTable)
local PilotAim = require(script.Parent.Parent.PilotAim)
local PilotMath = require(RS.Shared.Util.PilotMath)
local PinLane = require(script.Parent.Parent.TurretFx.PinLane)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, GOLD = Color3.fromHex("ffffff"), Color3.fromHex("ffd83a")
local OOPS = { "TILT!", "OOPS!", "WHOOPS!", "PLOP!" }
local MARKS = 6    -- so many of those it would hit get a ring
local SHOW = 0.45  -- seconds before the ball is on a flipper that its line comes

local Way = { On = {} }

function Way.Start(k)
	k.My = { X = 0, Pressed = -9, Want = {}, Lost = 0 }
end

-- how long the table has been there: which moment of the ball you see when you press
function Way.Since(k)
	local L = k.S.Lane
	return L and k.Now - L.T0 or nil
end

---------------------------------------------------------------- the buttons
local function sent(k, n)
	if n == 0 then return end
	k:Kick(1.6, 0, -0.35)
	k:Punch(3)
	k:Buzz("Burst")
end

function Way.Press(k, side)
	local my = k.My
	my.Pressed = os.clock()
	if not k.S.Lane then return end
	k:Do("Flap", side)
	k:Kick(0.5, side == 1 and 0.7 or -0.7)
	k:Buzz("PlaceTick")
	local n = PinLane.Send(k.S, side)
	if n == 0 then my.Want[side] = k.Now else sent(k, n) end
end

---------------------------------------------------------------- what the server says
function Way.On.Table(k, at, yaw)
	if at then
		k.Yaw, k.Pitch = yaw, 0
		k:Cut(k.S.Lane and 0.35 or 0.55)
	elseif k.S.Lane then k:Cut(0.6) end
end

function Way.On.Flap(k) return true end -- (yours have slapped already)

function Way.On.Pin(k, _, _, _, _, _, _, _, row)
	local L = k.S.Lane
	if L and row > L.Row and row % k.P.Multi == 0 then
		local n = 0
		for _ in pairs(L.Balls) do n += 1 end
		if n <= 1 then
			k:Word("MULTIBALL!", C.Gold, true)
			k:Sound("PinFull")
			k:Punch(-5)
		end
	end
end

---------------------------------------------------------------- every frame
local function noLine(s)
	s:Rope("PinAim")
	for i = 0, MARKS do s:Spot("PinAt" .. i) end
end

-- where the ball goes if you flip now, and whom it hits on its way
local hits = {}
local function line(k, L)
	local s, now = k.S, k.Now
	local b, side, u, wait = PinLane.Next(s, now)
	if not b or wait > SHOW then
		noLine(s)
		return
	end
	local list, near = k:Monsters(), k.P.Near
	local F = b.Fall
	if k.My.For ~= F then -- (what the best is from here to the tip)
		k.My.For, k.My.Best = F, 1
		for i = 0, 8 do
			local at = F.U + (1 - F.U) * i / 8
			local x, v = PinTable.On(L.T, side, at)
			k.My.Best = math.max(k.My.Best, (PinTable.Meets(L.T, PinTable.Way(L.T, x, v, PinTable.Aim(side, at)), list, near)))
		end
	end
	local x, v = PinTable.On(L.T, side, u)
	local way = PinTable.Way(L.T, x, v, PinTable.Aim(side, u))
	table.clear(hits)
	local n = PinTable.Meets(L.T, way, list, near, hits)
	local good = n >= 2 and n >= 0.85 * (k.My.Best or 1)
	local points = {}
	for i, p in ipairs(way) do points[i] = PinTable.World(L.T, p[1], p[2]) - Vector3.new(0, i == 1 and 0 or PinTable.High - 0.8, 0) end
	local soon = 1 - wait / SHOW -- (it grows as the ball comes near)
	points[1] = points[1]:Lerp(points[2], 0.06)
	for i = 2, #points do points[i] = points[1]:Lerp(points[i], 0.25 + 0.75 * soon) end
	s:Rope("PinAim", points, good and 1.5 or 0.8, good and 1 or 0.45, good and GOLD or WHITE, true)
	local to = points[#points]
	s:Spot("PinAt0", s:Ground(to.X, to.Z), good and 2.4 or 1.8, good and GOLD or WHITE, 0.05, good and 1 or 0.9)
	for i = 1, MARKS do
		local m = wait == 0 and hits[i]
		if m then s:Spot("PinAt" .. i, s:Ground(m.Position.X, m.Position.Z), m.R + 1.1, good and GOLD or WHITE, 0.1, m.R + 0.5) else s:Spot("PinAt" .. i) end
	end
end

function Way.Step(k, dt)
	local my, P, CAM, s, now = k.My, k.P, PilotAim.Cam(k), k.S, k.Now
	local L = s.Lane
	if not L or L.Down then
		noLine(s)
		return k:Over(CAM.Out), CAM.Fov + 6, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
	end
	-- (watching it come down is playing too)
	if os.clock() - my.Pressed < P.Patience + Piloting.Idle then k.MovedAt = math.max(k.MovedAt, os.clock() - Piloting.Idle + 0.5) end
	-- pressed a moment before the ball was there: now
	for side = 1, 2 do
		local want = my.Want[side]
		if want then
			if now - want > P.Early then my.Want[side] = nil else
				local n = PinLane.Send(s, side)
				if n > 0 then
					my.Want[side] = nil
					sent(k, n)
				end
			end
		end
	end
	if L.LostAt and L.LostAt ~= my.LostAt then
		my.LostAt = L.LostAt
		my.Lost = my.Lost % #OOPS + 1
		k:Word(OOPS[my.Lost], C.Text)
		k:Kick(-1.2, 3)
	end
	-- the table stays; point well past the side of it and it lies there
	local off = PilotMath.Wrap(k.Yaw - L.T.Yaw)
	if math.abs(off) < math.rad(P.Turn) then off *= math.exp(-3 * dt) end
	k.Yaw, k.Pitch = PilotMath.Wrap(L.T.Yaw + math.clamp(off, -1.2, 1.2)), 0
	-- it leans with the ball
	local b = PinLane.Next(s, now)
	local want = 0
	if b and b.Pos then want = math.clamp((PinTable.Local(L.T, b.Pos)), -16, 16) end
	my.X += (want - my.X) * (1 - math.exp(-3.5 * dt))
	line(k, L)
	local T, x = L.T, my.X * CAM.Lean
	local dir = PilotMath.Dir(T.Yaw + off * CAM.Turn)
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local H = CAM.Tall
	local h = math.clamp((k.Foot.Y - T.At.Y - H.From) / (H.To - H.From), 0, 1)
	local eye = T.At - dir * (CAM.Back + (H.Back - CAM.Back) * h) + side * x + Vector3.new(0, CAM.Up + (H.Up - CAM.Up) * h, 0)
	return CFrame.lookAt(eye, T.At + dir * (CAM.Far + (H.Far - CAM.Far) * h) + side * x * 0.6), CAM.Fov + (H.Fov - CAM.Fov) * h, T.At + dir * 6 + Vector3.new(0, 5, 0)
end

function Way.Stop(k)
	noLine(k.S)
end

return Way
