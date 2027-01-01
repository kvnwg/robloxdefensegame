-- Piloting the Wanted Poster (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you look over the sheriff's shoulder into the crowd (the
-- poster stands where you are: you don't see it). One of
-- them has just put on a black hat and a mask. Find it and shoot before it shoots: then both guns go off. Every other shot is a shot too,
-- so you never wait. The longer it takes you, the less the bandit can keep still; in the end it draws and shoots the sheriff's hat off.
local UIKit = require(script.Parent.Parent.UIKit)
local PilotAim = require(script.Parent.Parent.PilotAim)
local C = UIKit.T.Color
local WHITE = Color3.fromHex("ffffff")

local Way = { On = {} }

function Way.Start(k)
	k.My = { ShotAt = 0, Gun = 1, Row = 0 }
end

local function board(k, size: number)
	for _, name in ipairs({ "Board", "Mug", "Look" }) do
		local g = k.S.Groups[name]
		if g then g.Size = size end
	end
end

-- who a bullet would find now: the bandit first, as on the server (Services.Acts.WantedPoster)
local function target(k)
	local P, my = k.P, k.My
	local best, far, bandit = nil, nil, nil
	for _, m in ipairs(k:Monsters()) do
		local root = m.Model.PrimaryPart
		if root then
			local d = Vector3.new(root.Position.X - k.Spot.X, 0, root.Position.Z - k.Spot.Z).Magnitude - m.R
			if d <= P.Grab then
				if m.Model == my.Bandit then bandit = m end
				if not far or d < far then best, far = m, d end
			end
		end
	end
	return bandit or best, bandit ~= nil
end

function Way.Press(k)
	local my, now = k.My, os.clock()
	if now < my.ShotAt or not k.Spot then return end
	my.ShotAt = now + k.P.Every
	local m, bandit = target(k)
	k:Aim(m and m.Position or k.Spot)
	my.Gun = 3 - my.Gun
	k:Do("Shot", my.Gun, { m and m.Model or k.Spot })
	k:Kick(-0.8, my.Gun == 1 and 0.5 or -0.5, -0.25)
	k:Buzz("PlaceTick")
	if not bandit then return end
	local took = k.Now - my.At
	my.Bandit = nil
	k.Show.Caught(k.S, m.Model)
	my.Row = took < 2 and my.Row + 1 or 0
	local over = m.Position + Vector3.new(0, 7, 0)
	if my.Row >= 3 then
		k:Word("SHERIFF! x" .. my.Row, C.Gold, true, over)
	elseif took < 1.2 then
		k:Word("QUICK DRAW!", C.Gold, true, over)
	else
		k:Word("GOTCHA!", C.Gold, false, over)
	end
	k:Kick(-2.4, 0, -0.8)
	k:Punch(-7)
	k:Buzz("Burst")
end

---------------------------------------------------------------- what the server says
function Way.On.Mask(k, m, _)
	k.My.Bandit, k.My.At = m or nil, k.Now
	return false
end

function Way.On.Shot(k, _, list)
	if not k.Playing then return end
	k.Show.Bounce(k.S, list)
	return true
end

function Way.On.Gotcha(k)
	k.My.Bandit = nil
	k:Kick(-1, 0, -0.4)
end

function Way.On.Drew(k)
	k.My.Bandit, k.My.Row = nil, 0
	if not k.Playing then return end
	k:Word("TOO SLOW!", C.Red)
	k:Kick(3, 4)
	k:Buzz("Error")
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local my = k.My
	board(k, 0)
	local sheriff = k.S:Point(nil, -0.8, 0, -0.62)
	local cf = PilotAim.Look(k, 0, Vector3.new(sheriff.X, k.Foot.Y, sheriff.Z))
	k.Far = nil
	k:Aim(k.Spot)
	-- the ring lies round who the bullet would find
	local m = target(k)
	local at = m and k.S:Ground(m.Position.X, m.Position.Z) or k.Spot
	my.Ring = my.Ring and my.Ring:Lerp(at, 1 - math.exp(-24 * dt)) or at
	local r = m and m.R + 0.9 or k.P.Grab * 0.7
	my.Wide = (my.Wide or r) + (r - (my.Wide or r)) * (1 - math.exp(-18 * dt))
	local thick = 0.32 * PilotAim.Thick(k, cf, my.Ring)
	k.S:Spot("Aim", my.Ring, my.Wide, WHITE, m and 0.05 or 0.35, my.Wide - thick)
	return cf, PilotAim.Cam(k).Fov, sheriff + Vector3.new(0, 4 * k.Scale, 0)
end

function Way.Stop(k)
	k.S:Spot("Aim")
	board(k, 1)
end

return Way
