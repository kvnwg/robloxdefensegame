-- Piloting the Giant Cat (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you hold a laser pointer. She is down in the lane and goes for the
-- dot: she gallops after it, runs past, skids round and swats whoever is in the way. The longer it teases her the wilder she gets, ears back,
-- eyes as big as plates; hold it still on the thick of them and she wiggles her behind and jumps on it with everything she has. No button.
-- Where she runs and when she jumps is worked out here at once, with the same maths as on the server (Util.PilotTricks).
local RS = game:GetService("ReplicatedStorage")
local PilotTricks = require(RS.Shared.Util.PilotTricks)
local PilotAim = require(script.Parent.Parent.PilotAim)
local CatRun = require(script.Parent.Parent.TurretFx.CatRun)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local V3 = Vector3.new
local RED = Color3.fromHex("ff2436")

local Way = { On = {} }

function Way.Start(k)
	k.Glide = nil
	k.My = { Paw = 0, Side = 1 } -- Cat = Util.PilotTricks' cat, nil while she is on her cushion
	k.S.Mine = true
end

local function count(k, at: Vector3, r: number): number
	local n = 0
	for _, m in ipairs(k:Monsters()) do
		local dx, dz = m.Position.X - at.X, m.Position.Z - at.Z
		if dx * dx + dz * dz <= (r + m.R) ^ 2 then n += 1 end
	end
	return n
end

---------------------------------------------------------------- what the server says
function Way.On.Out(k, at, yaw, seconds)
	k.My.Cat = PilotTricks.Cat(at.X - k.Foot.X, at.Z - k.Foot.Z, yaw, k.S.At, k.S.At + seconds)
	k:Buzz("Light")
end

-- (hers is where mine is, or a little behind it; quite somewhere else: mine goes there)
function Way.On.Track(k, at)
	local cat = k.My.Cat
	if cat and cat.Do == "Run" then
		local dx, dz = at.X - k.Foot.X - cat.X, at.Z - k.Foot.Z - cat.Z
		local far = math.sqrt(dx * dx + dz * dz)
		if far > 9 then cat.X, cat.Z = cat.X + dx * (1 - 9 / far), cat.Z + dz * (1 - 9 / far) end
	end
	return true
end

function Way.On.Bat() return true end

function Way.On.Pounce(k, _, to, wiggle, air, _, yaw)
	local cat = k.My.Cat
	if not cat or cat.Do ~= "Run" then return true end
	-- (she had made up her mind there and not here)
	cat.Do, cat.Since, cat.Till, cat.Fly, cat.Tease = "Wiggle", k.S.At, k.S.At + wiggle, air, 0
	cat.ToX, cat.ToZ, cat.ToYaw, cat.VX, cat.VZ, cat.Skid, cat.Force = to.X - k.Foot.X, to.Z - k.Foot.Z, yaw, 0, 0, 0, cat.Force or 0.3
	return false
end

function Way.On.Home(k) k.My.Cat = nil end

---------------------------------------------------------------- every frame
local function landed(k, cat, at)
	local P = k.P
	local n = count(k, at, PilotTricks.CatWide(cat, P))
	local much = math.clamp(n / P.Good, 0, 1) * (0.4 + 0.6 * cat.Force)
	k:Kick(-1.5 - 3.5 * much, 0, 0.4 + 0.9 * much)
	k:Punch(3 + 8 * much)
	k:Buzz(much > 0.55 and "Burst" or "PlaceLockSmall")
	if n >= P.Good and cat.Force > 0.7 then
		k:Word("FLATTENED!", C.Gold, true)
		k:Sound("RevealPop", { Speed = 0.85 })
	elseif n >= 4 then
		k:Word("POUNCE!", C.Gold)
	elseif n == 0 then
		k:Word("MEOW?", C.TextDim)
	end
end

function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, k.P.Camera, k.My, k.S, k.Now
	local cf = PilotAim.Glide(k, dt)
	local dot, cat = k.Spot, my.Cat
	s.At = now
	local R = s.Cat
	if cat and R then
		local new = PilotTricks.CatStep(cat, k.Glide.X, k.Glide.Z, now, dt, P, function(x, z, dx, dz, max)
			return k:Wall(k.Foot.X + x, k.S:Ground(k.Foot.X + x, k.Foot.Z + z).Y + 1, k.Foot.Z + z, dx, dz, max, P.Body)
		end)
		local at = s:Ground(k.Foot.X + cat.X, k.Foot.Z + cat.Z)
		R.Dot = dot
		if new == "Wiggle" then
			k:Do("Pounce", at, s:Ground(k.Foot.X + cat.ToX, k.Foot.Z + cat.ToZ), P.Wiggle, cat.Fly, PilotTricks.CatWide(cat, P), cat.ToYaw)
			k:Punch(-5 - 6 * cat.Force)
			k:Buzz("Light")
		elseif new == "Lie" then
			landed(k, cat, at)
		end
		if cat.Do == "Run" then
			if R.Do == "Lie" then R.Do, R.T0 = "Run", now end
			if R.Do == "Run" then
				R.At, R.Yaw, R.Skid, R.Tease = at, cat.Yaw, cat.Skid, cat.Tease
				R.Speed = math.sqrt(cat.VX * cat.VX + cat.VZ * cat.VZ)
				if now >= my.Paw then
					local hit = at + CFrame.Angles(0, cat.Yaw, 0).LookVector * P.Ahead
					if count(k, hit, P.Reach) > 0 then
						my.Paw, my.Side = now + P.Paws, -my.Side
						k:Do("Bat", hit, my.Side)
						k:Kick(0.35, my.Side * 0.5)
						k:Buzz("PlaceTick")
					end
				end
			end
			-- she can hardly stand it: hold still now
			if cat.Tease >= 1 and not my.Wild then
				my.Wild = true
				k:Sound("AssembleTick", { Volume = 0.8, Speed = 1.25 })
				k:Buzz("Light")
			end
		else
			my.Wild = false
		end
	end
	k:Aim(dot)
	-- the dot, and round it what she would land on: wider and wider, gold when she can't stand it any more
	CatRun.Laser(s, dot, now)
	if cat and cat.Do == "Run" then
		local r = P.Land + P.LandMore * cat.Tease
		local gold = cat.Tease >= 1
		s:Spot("Aim", dot, r + (gold and 0.25 * math.sin(now * 24) or 0), gold and C.Gold or RED, gold and 0.1 or 0.62 - 0.3 * cat.Tease, r - (gold and 0.5 or 0.3) * PilotAim.Thick(k, cf, dot))
	else
		s:Spot("Aim")
	end
	return cf, CAM.Fov, k.Foot + V3(0, 5 * k.Scale, 0)
end

function Way.Stop(k)
	local s = k.S
	s:Spot("Aim")
	CatRun.Laser(s, nil, k.Now)
	s.Mine, k.My.Cat = nil, nil
end

return Way
