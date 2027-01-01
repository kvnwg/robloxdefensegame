-- Piloting the Chicken Coop (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): a pen. Hold and draw a line of corn over the lane, straight across
-- it or right round them. Let go: the hens tear along it and leave an egg at every grain. Let the crowd wade in, press again: the eggs go off one after
-- another, and you are already drawing the next line. Not pressed, they go off by themselves.
-- The line, the hens and the bang are here at once, with the same maths as on the server (Util.PilotMath.Draw); the damage is the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local CORN, WHITE = Color3.fromHex("ffc62e"), Color3.fromHex("ffffff")
local OVER = Vector3.new(0, 9, 0)

local Way = { On = {} }

function Way.Start(k)
	k.Glide = nil
	k.Drawn, k.Wants, k.Line = nil, nil, nil
end

-- how many are at these points
local function near(k, eggs): number
	local n, r = 0, k.P.Radius
	for _, m in ipairs(k:Monsters()) do
		for _, at in ipairs(eggs) do
			local dx, dz = m.Position.X - at.X, m.Position.Z - at.Z
			if dx * dx + dz * dz <= (r + m.R) ^ 2 then
				n += 1
				break
			end
		end
	end
	return n
end

local function crack(k)
	local L, P = k.Line, k.P
	k.Line = nil
	if not L then return end
	local n = near(k, L.Eggs)
	k:Do("Crack", n, P.Chain)
	local much = math.min(n / P.Full, 1)
	k.Shake, k.Much = os.clock() + #L.Eggs * P.Chain, much
	k:Kick(-1.2 - 2 * much, 0, -0.3 - 0.6 * much)
	k:Punch(2 + 7 * much)
	k:Buzz(n >= P.Good and "Burst" or "PlaceLockSmall")
end

local function rush(k)
	local P, eggs = k.P, {}
	for i, at in ipairs(k.Wants) do eggs[i] = k.S:Ground(at.X, at.Z) end
	k.Wants = nil
	local along = (#eggs - 1) * P.Gap / P.Run
	k.Line = { Eggs = eggs, Laid = os.clock() + P.Out + along }
	k.Line.Ends = k.Line.Laid + P.Wait
	k.S.Drawing = nil
	k:Do("Rush", eggs, P.Out, along)
	k:Kick(1.4, 0, 0.35)
	k:Buzz("PlaceTick")
end

function Way.Press(k)
	local L = k.Line
	if L and k.Now >= L.Laid then crack(k) end
	k.Wants = nil
	if not k.Spot then return end
	k.Drawn = { { X = k.Spot.X, Z = k.Spot.Z } }
	k:Sound("HenPeck", { Speed = 0.7 })
	k:Buzz("PlaceTick")
end

function Way.Release(k)
	local D = k.Drawn
	k.Drawn, k.S.Drawing = nil, nil
	if not D or #D < 2 then
		k.Show.Corn(k.S)
		return
	end
	k.Wants = D
	if not k.Line and not k.S.Line then rush(k) end
end

---------------------------------------------------------------- what the server says
function Way.On.Rush(k) return k.Playing end

function Way.On.Crack(k, n)
	if not k.Playing then return end
	if k.Line and k.Now >= k.Line.Laid - 0.2 then crack(k) end -- (there a moment sooner)
	local at = k.Mid
	if n >= k.P.Full then
		k:Word("SCRAMBLED! x" .. n, C.Gold, true, at)
		k:Sound("RevealPop", { Speed = 0.9 })
	elseif n >= k.P.Good then
		k:Word("BOOM! x" .. n, C.Gold, true, at)
	elseif n > 0 then
		k:Word("x" .. n, WHITE, false, at)
	else
		k:Word("OMELETTE", C.TextDim, false, at)
	end
	return true
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, s = k.P, k.P.Camera, k.S
	-- (what you draw and where the eggs lie stay in the picture)
	k.Still = k.Drawn and 0.3 or nil
	k.Also = k.Drawn and k.S:Ground(k.Drawn[1].X, k.Drawn[1].Z) or k.Line and k.Line.Eggs[math.ceil(#k.Line.Eggs / 2)] or nil
	local cf = PilotAim.Glide(k, dt)
	k:Aim(k.Spot)
	local L, far = k.Line, PilotAim.Thick(k, cf, k.Spot)
	if L then k.Mid = L.Eggs[math.ceil(#L.Eggs / 2)] + OVER end
	-- the line you draw
	if k.Drawn then
		local n = PilotMath.Draw(k.Drawn, k.Spot.X, k.Spot.Z, P, function(x, z, dx, dz, max)
			return k:Wall(x, k.Spot.Y + 1, z, dx, dz, max, 0.5)
		end)
		if n > 0 then
			k:Sound("AssembleTick", { Volume = 0.8, Speed = 0.8 + 0.07 * #k.Drawn })
			if #k.Drawn >= P.Most then k:Buzz("Light") end
		end
	end
	local D = k.Drawn or k.Wants
	s.Drawing = D ~= nil or nil
	if D then
		local list = {}
		for i, at in ipairs(D) do list[i] = s:Ground(at.X, at.Z) end
		if k.Drawn and #D < P.Most then table.insert(list, k.Spot) end
		k.Show.Corn(s, list, 1, 0.4 * far)
	end
	-- they go off by themselves, or because the next line waits for the hens
	if L and (k.Now >= L.Ends or k.Wants and k.Now >= L.Laid) then crack(k) end
	if k.Wants and not k.Line and k.Now >= (k.Shake or 0) then rush(k) end
	-- a bang after another
	if k.Shake and k.Now < k.Shake then
		if k.Now >= (k.Jolt or 0) then
			k.Jolt = k.Now + P.Chain * 2
			k:Kick(-0.5 * k.Much - 0.1, (math.random() - 0.5) * 3 * k.Much, 0)
		end
	end
	local ready = L and k.Now >= L.Laid and not k.Held
	k:Label(ready and P.Boom or P.Keys.Button)
	local n = ready and near(k, L.Eggs) or 0
	s:Spot("Aim", k.Spot, 1.7, (ready and n >= P.Good or k.Held) and CORN or WHITE, 0.05, 1.7 - 0.4 * far)
	return cf, CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
end

function Way.Stop(k)
	k.S:Spot("Aim")
	k.S.Drawing = nil
	k.Show.Corn(k.S)
end

return Way
