-- Piloting the Giant Toaster (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): hold the lever down, watch the bread, let go while
-- it is golden. The active reload of a shooter: wait for it, NOW. You look out over the toaster's back; a ring on the ground shows where the
-- toast comes down, and closes as the bread toasts: white, gold (let go!), dark.
-- The slices fly the moment you let go, to where the ring is; the server says a moment later who is really there, and they bend over to it.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, COAL = Color3.fromHex("ffffff"), Color3.fromHex("2a2022")
local WIDE, TIGHT = 8, 3.4 -- the ring: wide open, and closed (golden)
local ROW = { [3] = "ON A ROLL!", [6] = "TOAST MASTER!", [10] = "BREADSTORM!" }

local Way = { On = {} }

function Way.Start(k)
	k.Row = 0
	k.Spot = nil
end

local function quick(k): number
	return 1 + k.P.Quick * math.min(k.Row, k.P.QuickMost)
end

-- where on the ground the middle of the picture is, never past its range
local function aim(k, eye: Vector3, look: Vector3): Vector3
	local x, z
	local floor = k.Spot and k.Spot.Y or k.S:Ground(k.Foot.X, k.Foot.Z).Y
	if look.Y < -0.01 then
		local far = (eye.Y - floor) / -look.Y
		x, z = eye.X + look.X * far - k.Foot.X, eye.Z + look.Z * far - k.Foot.Z
	else
		x, z = look.X * 1e3, look.Z * 1e3
	end
	local far = math.sqrt(x * x + z * z)
	if far > k.Range then x, z = x * k.Range / far, z * k.Range / far end
	return k.S:Ground(k.Foot.X + x, k.Foot.Z + z)
end

function Way.Press(k)
	k.Quick = quick(k)
	k.Ding = false
	k:Do("Down", k.Quick)
	k:Kick(-1.6, 0, 0.25)
	k:Buzz("PlaceTick")
end

function Way.Release(k, held)
	local A, P = k.A, k.P
	local kind = PilotMath.Timing(held, P.Timing, k.Quick or 1)
	local golden = kind == "Golden"
	k.Row = golden and k.Row + 1 or 0
	-- the same throw the server is about to send (Services.Acts.GiantToaster send)
	local from = k.S:Point("Body", 0, 4.4, 0)
	local to = k.Spot or k.S:Floor(0, 15)
	local off = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local dir = off.Magnitude > 0.5 and off.Unit or PilotMath.Dir(k.Yaw)
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local air = math.max(off.Magnitude / A.FlySpeed, A.FlyMin)
	local roll = golden and P.Roll or kind == "Early" and P.Flop or 1
	local far, ways = math.max(off.Magnitude - roll * 0.35, 2), {}
	for i = -1, 1, 2 do
		local at = from + dir * far + side * (i * A.Apart / 2)
		table.insert(ways, k.S:Ground(at.X, at.Z))
		table.insert(ways, k.S:Ground(at.X + dir.X * roll, at.Z + dir.Z * roll))
	end
	k:Do("Toast", kind, from, air, 5 + off.Magnitude * 0.12, ways, roll / A.RollSpeed)
	if golden then
		local much = math.min(k.Row / P.QuickMost, 1)
		k:Kick(3 + 2 * much, 0, 0.7 + 0.5 * much)
		k:Punch(6 + 6 * much)
		k:Buzz("PlaceLockSmall")
		k:Sound("RevealPop", { Volume = 0.7, Speed = 1 + 0.05 * math.min(k.Row, 10) })
		k:Word(ROW[k.Row] or "GOLDEN!", C.Gold, ROW[k.Row] ~= nil)
	elseif kind == "Early" then
		k:Kick(0.8)
		k:Buzz("Light")
		k:Word("TOO PALE", Color3.fromHex("fff6e4"))
	else
		k:Kick(1.5, 3, 0.3)
		k:Buzz("Light")
		k:Word("BURNT!", C.Red)
	end
end

-- the server's own throw: bend mine over to it
function Way.On.Toast(k, _, from, air, high, ways, roll)
	k.Show.Redirect(k.S, from, air, high, ways, roll)
	return true
end

function Way.On.Down() return true end

function Way.Step(k)
	local P, CAM = k.P, k.P.Camera
	local dir = PilotMath.Dir(k.Yaw)
	-- past its left side: the middle, where the ring is, stays free
	local eye = k.Foot - dir * (CAM.Back * k.Scale) + Vector3.new(-dir.Z, 0, dir.X) * (CAM.Side * k.Scale) + Vector3.new(0, CAM.Up * k.Scale, 0)
	local look = CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(k.Pitch, 0, 0)
	local cf = look.Rotation + eye
	-- the ring: where you look, on the ground
	k.Spot = aim(k, eye, cf.LookVector)
	k:Point(k.Spot.X - k.Foot.X, k.Spot.Z - k.Foot.Z)
	k:Aim(k.Spot)
	local far = 1 + (k.Spot - eye).Magnitude / 40 -- (far off it is drawn thicker)
	local r, colour, see, thick = WIDE, WHITE, 0.35, 0.3 * far
	if k.Held then
		local u = (os.clock() - k.HeldAt) * (k.Quick or 1)
		local T = P.Timing
		if u >= P.Burnt then
			k:Let()
		elseif u < T.From then
			local close = u / T.From
			r, see = WIDE + (TIGHT - WIDE) * close, 0.3 - 0.2 * close
		elseif u <= T.To then
			if not k.Ding then
				k.Ding = true
				k:Punch(-3)
				k:Buzz("Knock")
			end
			r, colour, see, thick = TIGHT + 0.25 * math.sin(u * 40), C.Gold, 0, 0.6 * far
		else
			local k2 = math.clamp((u - T.To) / (T.Late - T.To), 0, 1)
			r, colour, see, thick = TIGHT + 1.2 * k2, C.Gold:Lerp(COAL, 0.4 + 0.6 * k2), 0.1, 0.45 * far
		end
	end
	k.S:Spot("Aim", k.Spot, r, colour, see, r - thick)
	return cf, CAM.Fov, k.Foot + Vector3.new(0, 4.5 * k.Scale, 0)
end

function Way.Stop(k)
	k.S:Spot("Aim")
end

return Way
