-- Piloting the Rock Goat (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): bowling. Hold: he backs up, and a ring runs out over the
-- lane, the longer the further, the bigger the boulder will be. Let go: he charges, it flies there and rolls on through the crowd.
-- So it isn't about a moment on a clock but about where they are now: let go when the ring lies just in front of them (it turns gold).
-- The boulder leaves the moment you let go; the server says a moment later where to exactly, and it bends over there.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE = Color3.fromHex("ffffff")
local GOOD = 4 -- monsters in its way: worth letting go

local Way = { On = {} }

function Way.Start(k)
	k.Run, k.Gold, k.Ready, k.Backs = 0, false, 0, 0
end

-- a boulder with so much of a run-up: where it lands, its radius, how far round it hurts there, where it stops
local function plan(k, u: number)
	local P = k.P
	local dir = PilotMath.Dir(k.Yaw)
	local far = P.Near + (k.Range - P.Near) * u
	local x, z = k.Foot.X + dir.X * far, k.Foot.Z + dir.Z * far
	local at = k.S:Ground(x, z)
	local r = P.Radius + (P.RadiusMost - P.Radius) * u
	local roll = P.Roll + (P.RollMost - P.Roll) * u
	return at, r, P.Blast + (P.BlastMost - P.Blast) * u, k.S:Ground(x + dir.X * roll, z + dir.Z * roll), dir, roll
end

-- how many it would meet
local function count(k, at: Vector3, r: number, blast: number, dir: Vector3, roll: number): number
	local n = 0
	for _, m in ipairs(k:Monsters()) do
		local dx, dz = m.Position.X - at.X, m.Position.Z - at.Z
		local on = dx * dir.X + dz * dir.Z
		if dx * dx + dz * dz <= (blast + m.R) ^ 2 or on > 0 and on < roll and math.abs(dx * dir.Z - dz * dir.X) <= r + m.R then n += 1 end
	end
	return n
end

function Way.Press(k)
	k.Gold = false
	k.Backs = math.max(k.HeldAt, k.Ready) -- (too soon after the last one: he begins when the next boulder is there)
	k:Do("Back", k.Backs - k.HeldAt)
	k:Kick(0.8, 0, 0.3)
	k:Buzz("PlaceTick")
end

function Way.Release(k, held)
	local A, P = k.A, k.P
	held -= k.Backs - k.HeldAt
	if held < 0 then
		k:Do("Back")
		return
	end
	k.Ready = os.clock() + P.Next
	local u = math.clamp(held / P.RunUp, 0, 1)
	local at, r, _, stop, _, roll = plan(k, u)
	-- the same as the server is about to send (Services.Acts.RockGoat run)
	local from = k.S:Point("Boulder", 0, 0.83, -1.55)
	local flat = Vector3.new(at.X - from.X, 0, at.Z - from.Z).Magnitude
	k:Do("Run", u, from, math.max(flat / A.FlySpeed, A.FlyMin), 3 + flat * 0.12, { at, stop }, 2 * roll / A.RollSpeed, r)
	k.Run = u
	k.S:Later(P.Charge, function() -- horns on stone
		if k.Stopped then return end
		k:Kick(-1.5 - 3.5 * u, (math.random() - 0.5) * 3 * u, -(0.4 + 1.4 * u))
		k:Punch(3 + 8 * u)
		k:Buzz(u > 0.6 and "Burst" or "PlaceLockSmall")
	end)
	if held < P.Pebble then k:Word("PEBBLE", C.TextDim) end
end

---------------------------------------------------------------- what the server says
function Way.On.Back() return true end

function Way.On.Run(k, _, from, air, high, way, roll)
	k.Show.Redirect(k.S, from, air, high, way, roll)
	return true
end

function Way.On.Thump(k, _, n)
	k:Kick(0.6 + 1.6 * k.Run * math.min(n / 3, 1), 0, 0.2)
	k:Buzz(n > 0 and "PlaceLockSmall" or "Light")
end

function Way.On.Rolled(k, n)
	if n >= k.P.Full then
		k:Word("STRIKE!", C.Gold, true)
		k:Sound("RevealPop", { Speed = 0.9 })
	elseif n >= 5 then
		k:Word(n .. " DOWN!", C.Gold)
	elseif n == 0 and k.Run * k.P.RunUp >= k.P.Pebble then
		k:Word("BAAA?", C.TextDim)
	end
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM = k.P, k.P.Camera
	local u = 0
	if k.Held then
		local held = math.max(os.clock() - k.Backs, 0)
		u = math.clamp(held / P.RunUp, 0, 1)
		if held >= P.RunUp + P.Wait then k:Let() end -- (his legs give in)
	end
	k:Aim(k.Foot + PilotMath.Dir(k.Yaw) * 30)
	-- the ring, and the way it rolls on from there
	local at, r, blast, stop, dir, roll = plan(k, u)
	local n = count(k, at, r, blast, dir, roll)
	local gold = k.Held and n >= GOOD
	if gold and not k.Gold then
		k:Sound("AssembleTick", { Volume = 0.8, Speed = 1.2 })
		k:Buzz("Light")
	end
	k.Gold = gold
	local far = 1 + (at - k.Foot).Magnitude / 40
	local colour = gold and C.Gold or WHITE
	k.S:Spot("Land", at, blast, colour, k.Held and (gold and 0.1 or 0.3) or 0.6, blast - 0.35 * far)
	local up = Vector3.new(0, 0.25, 0)
	k.S:Beam("RollsOn", at + dir * blast + up, stop + up, 1.1 * far, 0.3, colour, k.Held and 0.35 or 0.7)
	-- the picture: from behind him, further back the longer the run-up
	k.Lean = (k.Lean or 0) + ((k.Held and u or 0) - (k.Lean or 0)) * (1 - math.exp(-(k.Held and 8 or 14) * dt))
	local s = k.Scale
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local eye = k.Foot - dir * ((CAM.Back + CAM.Pull * k.Lean) * s) + right * (CAM.Side * s) + Vector3.new(0, CAM.Up * s, 0)
	local far = k.Foot + dir * CAM.Ahead + right * (CAM.Side * s * 0.3)
	local look = k.S:Ground(far.X, far.Z) -- (the lane, not the sky over it, however high he stands)
	local cf = CFrame.lookAt(eye, look) * CFrame.Angles((k.Pitch - math.rad(-24)) * 0.5, 0, 0)
	return cf, CAM.Fov + CAM.FovRun * k.Lean, k.Foot + Vector3.new(0, 5 * s, 0)
end

function Way.Stop(k)
	k.Stopped = true
	k.S:Spot("Land")
	k.S:Beam("RollsOn")
end

return Way
