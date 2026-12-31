-- Piloting the Giant Yo-Yo (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): a flail. Hold: it goes out to your ring and hangs on it by its
-- string. The ring moved round and round swings it wider and faster; fast (its trail turns gold) it mows them down. Let go: it is pulled home through
-- whoever stands in between. It spins only so long (the string blinks red), then it runs down and has to be dragged home.
-- It swings here with the maths the server swings it with (Util.PilotMath.Whirl), at once; when the server's was nowhere near, it is pulled over.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE = Color3.fromHex("ffffff")
local OFF, PULL = 5, 0.3 -- studs beside where mine has been lately: over to the server's by so much, each time it says so
local OVER = Vector3.new(0, 9, 0)

local Way = { On = {} }

function Way.Start(k)
	k.Yo, k.Fresh = nil, false
end

local function yank(k, dead: boolean, n: number?)
	local yo, P = k.Yo, k.P
	if not yo or yo.Home then return end
	yo.Home = true
	local at = Vector3.new(yo.X, yo.Y, yo.Z)
	local far = (yo.Foot - at).Magnitude
	local secs = math.max(dead and math.min(far / P.Drags, P.Bring) or far / P.Pull, 0.06)
	k:Do("Yank", at, yo.Foot, secs, 0.12 + math.max(k.Foot.Y + 1.6 * k.Scale - yo.Foot.Y, 0) / k.A.Wall, dead)
	if dead then
		k:Word("OUT OF SPIN", C.TextDim, false, at + OVER)
		k:Kick(1.2, 2)
		k:Buzz("Error")
		return
	end
	-- whom it takes along on its way
	if not n then
		n = 0
		local dir = far > 0.1 and (yo.Foot - at) / far or Vector3.zAxis
		for _, m in ipairs(k:Monsters()) do
			local on = math.clamp((m.Position - at):Dot(dir), 0, far)
			local off = m.Position - (at + dir * on)
			if off.X * off.X + off.Z * off.Z <= (P.Radius + P.Reach + m.R) ^ 2 then n += 1 end
		end
	end
	local much = math.clamp(n / P.Full, 0, 1)
	k:Kick(-1.5 - 2.5 * much, 0, -0.4 - 0.8 * much)
	k:Punch(-3 - 5 * much)
	k:Buzz(much >= 1 and "Burst" or "PlaceLockSmall")
	if n >= P.Full then
		k:Word("WALK THE DOG! x" .. n, C.Gold, true, at + OVER)
		k:Sound("RevealPop", { Speed = 0.95 })
	elseif n >= 2 then
		k:Word("YANK! x" .. n, WHITE, false, at + OVER)
	end
end

function Way.Press(k)
	k.Fresh = true -- (still on its way home: it goes out again from there)
	if k.Yo then
		k:Sound("AssembleTick", { Volume = 0.6 })
	else
		k:Do("Flick")
		k:Kick(1.2, 0, 0.2)
	end
	k:Buzz("PlaceTick")
end

function Way.Release(k)
	local yo = k.Yo
	if yo and k.Now >= yo.From + 0.15 then yank(k, false) end -- (sooner: as soon as it is out there)
end

---------------------------------------------------------------- what the server says
function Way.On.Fling(k, foot, down)
	if not k.Playing then return end
	local F = k.Show.On.Fling(k.S, foot, down)
	local yo = { Foot = foot, X = foot.X, Y = foot.Y, Z = foot.Z, VX = 0, VZ = 0, From = k.Now + down, Hit = {}, Was = {}, Show = F, Speed = 0 }
	F.Where = function() return Vector3.new(yo.X, yo.Y, yo.Z), Vector3.new(yo.VX, 0, yo.VZ) end
	k.Yo, k.Fresh = yo, false
	return true
end

function Way.On.Swing(k, at)
	local yo = k.Yo
	if not yo then return end
	if yo.Home then return true end
	local best, bx, bz = math.huge, 0, 0
	for _, w in ipairs(yo.Was) do
		local dx, dz = at.X - w.X, at.Z - w.Z
		if dx * dx + dz * dz < best then best, bx, bz = dx * dx + dz * dz, dx, dz end
	end
	if best > OFF * OFF and best < math.huge then yo.X, yo.Z = yo.X + bx * PULL, yo.Z + bz * PULL end
	return true
end

function Way.On.Yank(k, _, _, _, _, dead, n)
	local yo = k.Yo
	if not yo then return end
	yank(k, dead, n) -- (mine is on its way already, or the server says that it has run down)
	return true
end

function Way.On.Whack(k)
	return k.Yo ~= nil -- (you have seen that already)
end

---------------------------------------------------------------- every frame
-- whom it runs into: seen and felt at once
local function strike(k, yo)
	local P, at = k.P, Vector3.new(yo.X, yo.Y, yo.Z)
	local hit = {}
	for _, m in ipairs(k:Monsters()) do
		local dx, dz = m.Position.X - at.X, m.Position.Z - at.Z
		if dx * dx + dz * dz <= (P.Radius + P.Reach + m.R) ^ 2 and k.Now >= (yo.Hit[m.Model] or 0) then
			yo.Hit[m.Model] = k.Now + P.Again
			table.insert(hit, m.Model)
		end
	end
	if #hit == 0 then return end
	k.Show.On.Whack(k.S, hit)
	local hard = math.min(yo.Speed / P.Fast, 1.4)
	k:Kick(0.3 * hard, (yo.VX * math.cos(k.Yaw) - yo.VZ * math.sin(k.Yaw)) * -0.012, 0)
	if hard >= 1 then k:Buzz("Light") end
end

function Way.Step(k, dt)
	local P, CAM, yo = k.P, k.P.Camera, k.Yo
	local cf = PilotAim.Glide(k, dt) -- (a picture that stands still and a ring that goes where your hand goes: round and round doesn't turn your head)

	if yo and not k.S.Fling then -- (it is back in the hand)
		k.Yo, yo = nil, nil
		if k.Fresh and k.Held then
			k:Do("Flick")
			k:Kick(1.2, 0, 0.2)
		end
	end
	if yo and not yo.Home and k.Now >= yo.From then
		PilotMath.Whirl(yo, k.Spot.X, k.Spot.Z, dt, P.Swing, function(x, z, dx, dz, max)
			return k:Wall(x, yo.Y + 1, z, dx, dz, max, P.Radius)
		end)
		yo.Y = k.S:Ground(yo.X, yo.Z).Y
		yo.Speed = math.sqrt(yo.VX * yo.VX + yo.VZ * yo.VZ)
		table.insert(yo.Was, { X = yo.X, Z = yo.Z })
		if #yo.Was > 24 then table.remove(yo.Was, 1) end
		strike(k, yo)
		-- fast for a while
		if yo.Speed >= P.Fast then
			yo.Since = yo.Since or k.Now
			if not yo.Told and k.Now - yo.Since >= P.Whirl then
				yo.Told = true
				k:Word("WHIRL!", C.Gold, false, Vector3.new(yo.X, yo.Y, yo.Z) + OVER)
				k:Sound("YoYoSpin", { Speed = 1.3 })
				k:Punch(4)
			end
		elseif yo.Speed < P.Fast * 0.6 then
			yo.Since = nil
		end
		if not k.Held and k.Now >= yo.From + 0.15 then yank(k, false) end
	end
	k:Aim(yo and Vector3.new(yo.X, yo.Y, yo.Z) or k.Spot)
	local far = 1 + (k.Spot - cf.Position).Magnitude / 40
	k.S:Spot("Aim", k.Spot, 1.9, WHITE, 0.05, 1.9 - 0.4 * far)
	return cf, CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
end

function Way.Stop(k)
	k.S:Spot("Aim")
	if k.S.Fling then k.S.Fling.Where = nil end
end

return Way
