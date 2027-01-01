-- Piloting the Weather Jar (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): the cloud is your pointer, and it has three tempers. Hold: hail pours down
-- and melts into puddles, and the cloud gets thinner. A tap: lightning, and it runs on through the puddles and everybody in them. A swipe: it blows them
-- the way you swiped (back into the water, if you can), and has breathed in again. Then from the front.
-- All of it is here at once, with the same maths as on the server (Util.PilotMoves); the puddles and the damage are the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local UP = Vector3.yAxis
local WHITE, ICE = Color3.fromHex("ffffff"), Color3.fromHex("9fe4ff")

local Way = { On = {} }

function Way.Start(k)
	k.Glide = nil
	-- F = where the cloud is (studs from the foot), Water = how full it is, Down = when the button went down, Hand = for PilotMoves.Swipe
	k.My = { F = nil, Water = 1, Hand = {}, Blew = 0, Zapped = 0, Beat = 0, Told = {} }
end

-- a hint the first two times
local function hint(k, word: string)
	local told = k.My.Told
	told[word] = (told[word] or 0) + 1
	if told[word] <= 2 then k:Word(word, C.Gold) end
end

---------------------------------------------------------------- what the server says
function Way.On.Over(k) return k.Playing end
function Way.On.Zap(k, _, points, _, n)
	if not k.Playing then return false end
	if n == 0 then
		k:Word(#points > 0 and "JUST A PUDDLE!" or "JUST A FLASH!", C.TextDim)
	elseif n >= 8 then
		k:Word(("KABOOM! x%d"):format(n), C.Gold, n >= 14)
		k:Buzz("Burst")
	else
		k:Word("ZAP!", WHITE)
	end
	return k.Now - k.My.Zapped < 0.6
end
function Way.On.Gust(k, _, _, n)
	if not k.Playing then return false end
	k:Word(n > 0 and "WHOOOSH!" or "FRESH AIR!", ICE)
	k.My.Water = 1
	return k.Now - k.My.Blew < 0.6
end

---------------------------------------------------------------- the button
function Way.Press(k)
	local my = k.My
	my.Down = k.Now
	k.S.Charge = k.Now
	k:Sound("WeatherBreath", { Speed = 1.7, Volume = 0.3 })
end

function Way.Release(k, held)
	local my, P, s = k.My, k.P, k.S
	my.Down, my.Hand, s.Charge = nil, {}, nil
	if held >= P.Tap or k.Now - my.Zapped < P.Again or not my.F then return end
	my.Zapped = k.Now
	local at = s:Ground(k.Foot.X + my.F.X, k.Foot.Z + my.F.Z)
	local points, through = {}, false
	for _, w in pairs(s.Wet or {}) do
		if not w.Hot and k.Now < w.Till - 1 then
			table.insert(points, w.At)
			if (w.At.X - at.X) ^ 2 + (w.At.Z - at.Z) ^ 2 <= (P.Puddle.R + P.Strikes * 0.5) ^ 2 then through = true end
		end
	end
	if not through then points = {} end
	local mobs = {}
	for _, m in ipairs(k:Monsters()) do
		for i = 0, #points do
			local q = points[i] or at
			if (m.Position.X - q.X) ^ 2 + (m.Position.Z - q.Z) ^ 2 <= ((i == 0 and P.Strikes or P.Puddle.R) + m.R) ^ 2 then
				table.insert(mobs, m.Model)
				break
			end
		end
	end
	k:Do("Zap", at, points, mobs, #mobs)
	k:Punch(#mobs >= 8 and 9 or 4)
	k:Kick(#mobs >= 8 and -2.4 or -1, 0, 0.6)
	k:Buzz("PlaceLock")
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, my, s, now = k.P, k.My, k.S, k.Now
	PilotAim.Glide(k, dt)
	local CAM, G = PilotAim.Cam(k), k.Glide
	local dir = PilotMath.Dir(G.Look)
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local mid = Vector3.new(k.Foot.X, k.Spot.Y, k.Foot.Z) + dir * (G.Far - CAM.Near) - side * CAM.Off + UP * CAM.Lift
	local cf = CFrame.lookAt(k.Foot - dir * CAM.Back + side * CAM.Side + UP * CAM.Up, mid)
	k.Far = nil
	local focus = k.Foot + Vector3.new(0, 5 * k.Scale, 0)
	local F = my.F
	if not F then
		F = { X = k.Glide.X, Z = k.Glide.Z }
		my.F = F
	end
	PilotMoves.Follow(F, k.Glide.X, k.Glide.Z, dt, P.Fly, P.Soft)
	local at = s:Ground(k.Foot.X + F.X, k.Foot.Z + F.Z)
	if not k.Playing then -- (it goes on by itself)
		s.Mine, s.Pours, s.Charge, my.Down = nil, nil, nil, nil
		s:Spot("Aim")
		k:Label()
		return cf, CAM.Fov, focus
	end
	k:Aim(at + UP * 6)
	-- what is in it
	local pours = k.Held and my.Down ~= nil and now - my.Down >= P.Tap and my.Water > 0
	if pours then
		my.Water = math.max(my.Water - dt / P.Pours, 0)
		s.Charge = nil
		if my.Water == 0 then
			k:Sound("WeatherCork", { Speed = 0.6 })
			hint(k, "NOW SWIPE!")
		end
		if now >= my.Beat then
			my.Beat = now + 0.25
			if k:Count(at, P.Wide) > 0 then
				k:Kick(0.25, (math.random() - 0.5) * 0.5)
				k:Buzz("PlaceTick")
			end
		end
	elseif not k.Held then
		my.Water = math.min(my.Water + dt / P.Fills, 1)
		local x, z, dx, dz = PilotMoves.Swipe(my.Hand, k.X, k.Y, now, P.Swipe, P.Swipe.Sure)
		if x and my.Water <= P.Gust.Under and now - my.Blew >= P.Gust.Again then
			my.Blew, my.Water = now, 1
			local G = P.Gust
			k:Do("Gust", s:Ground(k.Foot.X + x, k.Foot.Z + z), s:Ground(k.Foot.X + k.X + dx * G.Long, k.Foot.Z + k.Y + dz * G.Long), 0)
			k:Kick(-0.8, (dx > 0 and -1 or 1) * 1.6, 0.5)
			k:Punch(5)
			k:Buzz("PlaceLockSmall")
		end
	end
	s.Mine, s.Pours, s.Water = at, pours, my.Water
	-- enough of them in the water: the button's other word
	if now >= (my.Count or 0) then
		my.Count = now + 0.15
		local n, all = 0, 0
		for _, m in ipairs(k:Monsters()) do
			local off = (m.Position.X - at.X) ^ 2 + (m.Position.Z - at.Z) ^ 2
			if off < 45 * 45 then all += 1 end
			for _, w in pairs(s.Wet or {}) do
				if not w.Hot and now < w.Till - 1 and (m.Position.X - w.At.X) ^ 2 + (m.Position.Z - w.At.Z) ^ 2 <= (P.Puddle.R + m.R) ^ 2 then n += 1 break end
			end
		end
		my.Ready = n >= math.clamp(all * 0.4, 4, 10)
		if my.Ready and not pours then hint(k, "TAP!") end
	end
	if my.Ready and not pours then k:Label("LIGHTNING", true) else k:Label() end
	local thick = 0.35 * PilotAim.Thick(k, cf, at)
	s:Spot("Aim", at, P.Wide, my.Ready and C.Gold or WHITE, k.Held and 0.05 or 0.3, P.Wide - thick)
	return cf, CAM.Fov, focus
end

function Way.Stop(k)
	local s = k.S
	s.Mine, s.Pours, s.Charge = nil, nil, nil
	s:Spot("Aim")
end

return Way
