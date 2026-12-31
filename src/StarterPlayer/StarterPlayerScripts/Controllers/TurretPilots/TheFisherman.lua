-- Piloting the Fisherman (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): pick one up and put it down on the others. Press with the
-- ring on somebody and hold on: the hook flies out, it bites, and the monster hangs on your line, higher and higher, kicking, wherever you
-- swing the ring. Let go over the thick of them. Hold on too long and it slips off; nobody at the ring: an old boot.
-- What hangs on the line follows your hand here at once (Util.PilotMoves, as on the server) and falls the moment you let go.
local RS = game:GetService("ReplicatedStorage")
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, SHADE = Color3.fromHex("ffffff"), Color3.fromHex("1b2430")

local Way = { On = {} }

function Way.Start(k)
	k.My = { Lift = 0 } -- Line = what is out: { At, Since } the hook on its way, { H, From, Till } a catch
	k.Spot = nil
end

local function count(k, x: number, z: number, r: number): number
	local n = 0
	for _, m in ipairs(k:Monsters()) do
		local dx, dz = m.Position.X - x, m.Position.Z - z
		if dx * dx + dz * dz <= (r + m.R) ^ 2 and not m.Model:GetAttribute("GoneKind") then n += 1 end
	end
	return n
end

local function wide(P, up: number): number
	return P.BlastLow + (P.BlastHigh - P.BlastLow) * up
end

function Way.Press(k)
	if k.My.Line or not k.Spot then return end
	k.My.Line = { At = k.Spot, Since = k.Now }
	k:Do("Cast", false, k.Spot, k.P.Cast)
	k:Kick(-1.2, 0, 0.2)
	k:Buzz("PlaceTick")
end

-- off the hook, here and now; what it hits is shown when it is down
local function letGo(k, slipped: boolean)
	local P, line = k.P, k.My.Line
	k.My.Line = nil
	local up = math.clamp((k.Now - line.From) / P.Rise, 0, 1)
	local falls = P.Fall * math.sqrt(0.15 + 0.85 * up)
	local at, r = k.S:Ground(line.X, line.Z), wide(P, up)
	k.S.At = k.Now
	k.Show.Fall(k.S, line.H, at, falls)
	k:Kick(1.4, 0, -0.3)
	k:Buzz("Light")
	k.My.Down = { At = k.Now + falls, Where = at, Wide = r, Up = up, N = count(k, at.X, at.Z, r), Slipped = slipped }
end

function Way.Release(k)
	local line = k.My.Line
	if line and line.H and k.Now - line.From >= k.P.Least then letGo(k, false) end
end

---------------------------------------------------------------- what the server says
function Way.On.Cast() return true end

function Way.On.Hang(k, m, from, seconds)
	local line = { X = from.X, Z = from.Z, Ox = from.X, Oz = from.Z, From = k.S.At, Till = k.S.At + seconds }
	line.H = k.Show.Hoist(k.S, m, from, seconds, function() return Vector3.new(line.X, line.H and line.H.Floor or from.Y, line.Z) end)
	line.H.Own = true
	k.My.Line = line
	k:Kick(-2.2, 0, 0.35)
	k:Punch(-3)
	k:Buzz("Knock")
	return true
end

function Way.On.Track() return true end

function Way.On.Let(k)
	if k.My.Line and k.My.Line.H then letGo(k, true) end -- (the line there gave way before mine did)
	return true
end

function Way.On.Drop(k, _, _, n)
	-- (mine is down already; how many it really was)
	if not k.My.Told then return false end -- (one he had on the line before you got on)
	k.My.Told = nil
	local up = k.My.Fell or 0
	if n >= k.P.Good and up > 0.8 then
		k:Word("WHOPPER!", C.Gold, true)
		k:Sound("RevealPop", { Speed = 0.85 })
	elseif n >= 3 then
		k:Word("NICE CATCH!", C.Gold)
	elseif up < 0.45 then
		k:Word("PLOP", C.TextDim)
	elseif n == 0 then
		k:Word("SPLAT", C.TextDim)
	end
	return true
end

function Way.On.Boot(k)
	k.My.Line = nil
	k:Word("OLD BOOT!", Color3.fromHex("d8b48a"))
	k:Kick(1.8, 3, 0.2)
	k:Buzz("Light")
end

function Way.On.Tug(k, _, _, seconds, last)
	k.My.Line = not last and { Since = k.Now + seconds, Heavy = true } or nil
	k:Kick(2.4, (math.random() - 0.5) * 4, -0.5)
	k:Buzz("PlaceLockSmall")
	if last then k:Word("TOO HEAVY!", C.Gold) end
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, line = k.P, k.P.Camera, k.My.Line
	local hangs = line ~= nil and line.H ~= nil
	k.My.Lift += ((hangs and 1 or 0) - k.My.Lift) * (1 - math.exp(-5 * dt))
	local cf = PilotAim.Look(k, CAM.Lift * k.My.Lift) -- (further back while something hangs up there)
	local spot = k.Spot
	local far = PilotAim.Thick(k, cf, spot)
	if hangs then
		PilotMoves.Follow(line, spot.X, spot.Z, dt, P.Carry, P.Soft, P.Reach)
		local at = k.S:Ground(line.X, line.Z)
		k:Aim(at)
		local up = math.clamp((k.Now - line.From) / P.Rise, 0, 1)
		local r = wide(P, up)
		local n = count(k, at.X, at.Z, r)
		local good = n >= P.Good
		if good and not line.Good then
			k:Sound("AssembleTick", { Volume = 0.8, Speed = 1.2 })
			k:Buzz("Light")
		end
		line.Good = good
		-- whom it would land on, and its shadow; the ring shakes as the line gives way
		local left = line.Till - k.Now
		local shake = left < 0.45 and 0.35 * math.sin(k.Now * 60) or 0
		k.S:Spot("Aim", at, r + shake, good and C.Gold or WHITE, good and 0.1 or 0.35, r + shake - (good and 0.55 or 0.32) * far, true)
		k.S:Spot("Shade", at, 1.7, SHADE, 0.45)
		-- (a thread straight down: that is where it falls)
		if line.H.At then k.S:Beam("Plumb", line.H.At - Vector3.new(0, 3, 0), at, 0.16 * far, 0.16 * far, WHITE, 0.45) end
		if left <= 0 or not k.Held and k.Now - line.From >= P.Least then letGo(k, k.Held) end
	else
		k.S:Spot("Shade")
		k.S:Beam("Plumb")
		if line and k.Now - line.Since > 1.2 then k.My.Line = nil end -- (what became of it got lost on the way here)
		k:Aim(line and line.At or spot)
		local bites = count(k, spot.X, spot.Z, P.Snap * 0.8) > 0
		k.S:Spot("Aim", spot, P.Snap, bites and not line and C.Gold or WHITE, bites and 0.2 or 0.5, P.Snap - 0.32 * far, true)
	end
	local down = k.My.Down
	if down and k.Now >= down.At then -- (mine is down)
		k.My.Down, k.My.Told, k.My.Fell = nil, true, down.Up
		k.S.At = k.Now
		k.Show.On.Drop(k.S, down.Where, down.Wide, down.N)
		local much = math.clamp(down.N / P.Good, 0, 1) * (0.3 + 0.7 * down.Up)
		k:Kick(-1.5 - 3.5 * much, 0, 0.3 + 0.9 * much)
		k:Punch(3 + 9 * much)
		k:Buzz(much > 0.6 and "Burst" or "PlaceLockSmall")
	end
	return cf, CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
end

function Way.Stop(k)
	k.S:Spot("Aim")
	k.S:Spot("Shade")
	k.S:Beam("Plumb")
	-- (one that still hangs there: the server lets it down, its show goes on)
	local line = k.My.Line
	if line and line.H and not line.H.Fall then
		k.S.At = k.Now
		k.Show.Fall(k.S, line.H, k.S:Ground(line.X, line.Z), k.P.Fall)
	end
	k.My.Line = nil
end

return Way
