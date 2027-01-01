-- Piloting the Banana Monkey (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): join the dots. A press throws a banana to your ring; the monkey jumps
-- onto the first one and slides on to every next one, through everybody on the way, as long as there is always another. The next banana has to lie there
-- before he runs out (the ring round him closes); then he sits there dizzy and has to go home.
-- Where he is the show knows (its s.Surf). Your bananas are in the air at once; where he goes the server says.
local UIKit = require(script.Parent.Parent.UIKit)
local PilotMath = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMath)
local C = UIKit.T.Color
local WHITE, BANANA = Color3.fromHex("ffffff"), Color3.fromHex("ffd83d")
local LINE = Vector3.new(0, 0.4, 0)
local OVER = Vector3.new(0, 8, 0)

local Way = { On = {} }

function Way.Start(k)
	k.Ready, k.Mine, k.Row = 0, {}, 0
end

local function mine(k, at: Vector3): boolean
	local now = os.clock()
	for i = #k.Mine, 1, -1 do
		local m = k.Mine[i]
		if (m.At - at).Magnitude < 2 then
			table.remove(k.Mine, i)
			return true
		elseif now > m.Till then
			table.remove(k.Mine, i)
		end
	end
	return false
end

function Way.Press(k)
	local P, S, now = k.P, k.S.Surf, os.clock()
	if not k.Spot then return end
	if now < k.Ready or S and (S.Kind == "Home" or S.Kind == "Sits") then -- he can't yet: he chews on it
		k:Sound("MonkeyMunch", { Volume = 0.5, Speed = 1.2 })
		return
	end
	k.Ready = now + P.Next
	table.insert(k.Mine, { At = k.Spot, Till = now + 1 })
	if S then
		local waiting = k.S.Dots or {}
		if #waiting > P.Ahead then k.S:End(waiting[#waiting].Throw) table.remove(waiting) end
		k:Do("Dot", k.Spot, 0.25)
	else
		k.Row = 0
		k:Do("Leap", P.Leap, k.Spot)
		k:Punch(4)
	end
	k:Kick(0.8, 0, 0.15)
	k:Buzz("PlaceTick")
end

---------------------------------------------------------------- what the server says
function Way.On.Leap(k, _, at)
	if k.Playing then return mine(k, at) end
end

function Way.On.Dot(k, at)
	if k.Playing then return mine(k, at) end
end

function Way.On.Slide(k, n, way, _, out)
	if not k.Playing or out then return end
	k.Row = n
	k:Kick(0.7, (n % 2 == 0 and 1 or -1) * 1.2, 0)
	k:Buzz("Light")
	local over = way[1] + OVER
	if n == k.P.Combo then
		k:Word("SURF'S UP! x" .. n, C.Gold, true, over)
		k:Sound("RevealPop", { Speed = 1 })
		k:Punch(6)
	elseif n >= 2 then
		k:Word("x" .. n, n > k.P.Combo and C.Gold or WHITE, n > k.P.Combo, over)
	end
end

function Way.On.Hits(k, monsters)
	if k.Playing then k:Kick(0.25 + 0.12 * math.min(#monsters, 6), 0, 0) end
end

function Way.On.Home(k, _, _, _, wall)
	if not k.Playing then return end
	if wall then
		k:Word("BONK!", C.Red, true)
		k:Kick(-2.5, 3, -0.5)
	else
		k:Word("DIZZY!", C.TextDim)
	end
	k:Buzz("Error")
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, s = k.P, k.P.Camera, k.S
	local cf = k:Over(CAM)
	k:Point(k.Spot.X - k.Foot.X, k.Spot.Z - k.Foot.Z)
	k:Aim(k.Spot)
	local now = os.clock()
	-- from him to the bananas that wait, and to the ring: the way he will go
	local S = s.Surf
	-- he stays over the gauge, also when he slides past the foot of the turret (not when you have turned your back on him)
	k.Also = nil
	if S then
		local g, dir = s.Groups.Monkey, PilotMath.Dir(k.Yaw)
		local p = g.To and g.To.Position or S.To
		p += dir * math.max((k.Foot - p):Dot(dir) - CAM.Behind, 0)
		k.Also = s:Ground(p.X, p.Z)
	end
	local last = nil
	if S and S.Kind ~= "Home" and S.Kind ~= "Sits" then
		local p = S.Way and s.Groups.Monkey.To and s.Groups.Monkey.To.Position or S.To
		last = s:Ground(p.X, p.Z)
	end
	for i = 1, P.Ahead do
		local d = last and s.Dots and s.Dots[i]
		if d then
			s:Beam("Row" .. i, last + LINE, d.At + LINE, 0.6, 0.6, BANANA, 0.1)
			last = d.At
		else
			s:Beam("Row" .. i)
		end
	end
	if last then
		s:Beam("Next", last + LINE, k.Spot + LINE, 0.4, 0.4, WHITE, 0.35)
	else
		s:Beam("Next")
	end
	-- how long he still slides
	if S and S.Out and last then
		local left = 1 - math.clamp((now - S.T0) / S.Secs, 0, 1)
		local hurry = left < 0.5 and math.floor(now * 14) % 2 == 0
		local r = 2 + 3.5 * left
		s:Spot("Left", last, r + 0.5, hurry and C.Red or BANANA, 0.05, r)
	else
		s:Spot("Left")
	end
	local far = 1 + (k.Spot - cf.Position).Magnitude / 40
	s:Spot("Aim", k.Spot, 2.1, WHITE, 0.05, 2.1 - 0.4 * far)
	-- closer while he is out there, but so that he stays in the picture
	local near = 0
	if S then
		local g = s.Groups.Monkey
		local to = cf:PointToObjectSpace(g.To and g.To.Position or S.To)
		local off = math.deg(math.atan2(math.abs(to.Y), math.max(-to.Z, 0.1))) + CAM.Edge
		near = math.clamp((CAM.Fov - 2 * off) / CAM.Closer, 0, 1)
	end
	k.Near = (k.Near or 0) + (near - (k.Near or 0)) * math.min((near < (k.Near or 0) and 9 or 4) * dt, 1)
	return cf, CAM.Fov - CAM.Closer * k.Near, k.Foot + Vector3.new(0, 4.5 * k.Scale, 0)
end

function Way.Stop(k)
	for i = 1, k.P.Ahead do k.S:Beam("Row" .. i) end
	k.S:Beam("Next")
	k.S:Spot("Left")
	k.S:Spot("Aim")
end

return Way
