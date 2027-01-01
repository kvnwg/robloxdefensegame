-- Piloting the Genie Lamp (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): rub it, left, right, left, right. With every stroke the genie
-- shoots up a bit further out of it, and then he holds three wishes out to you: one big round, five small ones, or three close to the castle. Left, middle
-- or right: on the ground you see whom each would get. Gold: none gets more. A click, and it comes true. The one you had last sleeps.
-- Nothing is left to chance here: what you point at is what you get.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, GOLD = Color3.fromHex("ffffff"), Color3.fromHex("ffd35f")

local Way = { On = {} }

function Way.Start(k)
	k.My = { Rubs = 0, Hand = {}, Sleeps = 0, Row = 0, Spots = { {}, {}, {} }, Sums = { 0, 0, 0 }, Next = 0, NextAt = 0, Way = k.Yaw, FarOff = 30, NagAt = 0 }
	PilotMoves.Stroke(k.My.Hand, k.Lever, k.P.Stroke)
end

local function pick(k): number
	return k.Lever < -k.P.Sides and 1 or k.Lever > k.P.Sides and 3 or 2
end

-- as good as the best of those that are awake?
local function fits(k, i: number): number
	local my, best = k.My, 0
	for j = 1, 3 do if j ~= my.Sleeps then best = math.max(best, my.Sums[j]) end end
	return best > 0 and my.Sums[i] / best or 0
end

local function away(k, i: number) -- the wish is gone, and he is back in his lamp
	local my = k.My
	my.Rubs, my.Out, my.Sleeps = 0, nil, i
	k.S.RubTo, k.S.Sleeps, k.S.Pick = 0, i, nil
	k:Label(nil)
end

function Way.Press(k)
	local my, S = k.My, k.S
	if not my.Out then
		-- he isn't out yet: only the lid hops
		k:Sound("ShrinkSqueak", { Speed = 0.8, Volume = 0.5 })
		k:Kick(0.4, 0.5)
		if k.Now >= my.NagAt then
			my.NagAt = k.Now + 2
			k:Word("RUB THE LAMP!", WHITE)
		end
		return
	end
	local i = pick(k)
	if i == my.Sleeps then
		k:Word("SHHH! ASLEEP", WHITE)
		k:Sound("GeniePoof", { Volume = 0.3 })
		k:Kick(0, 1.5)
		k:Buzz("Error")
		return
	end
	local fit = fits(k, i)
	k:Do("Granted", i)
	away(k, i)
	k:Kick(1.6, 0, 0.4)
	k:Punch(-5)
	k:Buzz("Burst")
	my.Row = fit >= k.P.Fits and my.Row + 1 or 0
	if my.Row >= 3 then
		k:Word("MASTER! x" .. my.Row, C.Gold, true)
	elseif my.Row > 0 then
		k:Word("GRANTED!", C.Gold, true)
	elseif fit > k.P.Poor then
		k:Word("GRANTED", WHITE)
	else
		k:Word("IF YOU SAY SO...", WHITE)
	end
end

---------------------------------------------------------------- what the server says
function Way.On.Granted(k, i, _, himself)
	if not k.Playing then return end
	if himself then -- you took too long
		k.My.Row = 0
		k.Show.On.Granted(k.S, i)
		away(k, i)
		k:Word("HE PICKED ONE!", C.Red)
		k:Kick(0, 3)
		k:Buzz("Error")
	end
	return true
end
function Way.On.Offer(k, i)
	if not k.Playing then k.My.Sleeps = i end
	return k.Playing
end
function Way.On.Hit(k, _, _, n)
	k:Punch(3 + math.min(n, 8) * 0.4)
	k:Buzz("PlaceLockSmall")
end

---------------------------------------------------------------- every frame
local function rings(k, i: number?)
	local my, S = k.My, k.S
	local w = i and k.P.Wishes[i]
	local good = i and fits(k, i) >= k.P.Fits
	for n = 1, 5 do
		local s = w and my.Spots[i][n]
		if s then
			local at = S:Ground(s.X, s.Z)
			local r = w.Radius * (1 + 0.03 * math.sin(k.Now * 8 + n))
			S:Spot("Wish" .. n, at, r, good and GOLD or WHITE, good and 0.05 or 0.3, r - (good and 0.6 or 0.4) * (1 + (at - k.Last.Position).Magnitude / 60))
			-- (light falls from the wish to where it would come)
			local hung = S.Three and S.Three[i]
			if hung and hung.CF then
				S:Beam("Wish" .. n, hung.CF.Position, at + Vector3.new(0, 0.5, 0), 0.6, w.Radius * 1.1, good and GOLD or WHITE, 0.78)
			else
				S:Beam("Wish" .. n)
			end
		else
			S:Spot("Wish" .. n)
			S:Beam("Wish" .. n)
		end
	end
end

local function count(k) -- whom each would get: one of the three every tenth of a second
	local my = k.My
	if k.Now < my.NextAt then return end
	my.NextAt, my.Next = k.Now + 0.08, my.Next % 3 + 1
	local w, points, x, z = k.P.Wishes[my.Next], {}, 0, 0
	local all = 0
	for _, m in ipairs(k:Monsters()) do
		local far = Vector3.new(m.Position.X - k.Foot.X, 0, m.Position.Z - k.Foot.Z).Magnitude
		if far <= k.Range then
			x, z, all = x + m.Position.X, z + m.Position.Z, all + 1
			if far <= (w.Reach or k.Range) then table.insert(points, m.Position) end
		end
	end
	my.Spots[my.Next], my.Sums[my.Next] = PilotMoves.Spots(points, w.Radius, w.Count)
	if all > 0 then my.Crowd = Vector3.new(x / all, k.Foot.Y, z / all) end
end

function Way.Step(k, dt)
	local P, CAM, my, S = k.P, k.P.Camera, k.My, k.S
	S.Rag = k.Lever
	local stroke = PilotMoves.Stroke(my.Hand, k.Lever, P.Stroke)
	if not k.Playing then
		my.Rubs, my.Out, my.Row, my.Sleeps = 0, nil, 0, 0
		S.RubTo, S.Pick, S.Sleeps = nil, nil, 0
	else
		S.RubTo = S.RubTo or 0
		if stroke and not my.Out then
			my.Rubs += 1
			S.RubTo, S.RubAt = math.min(my.Rubs / P.Rubs, 1), k.Now
			local lamp = S:Point("Head", 0.6 * my.Hand.Dir, 2.2, 1.6)
			S:Spark(lamp, 5, GOLD, 1.6)
			k:Sound("ShrinkSqueak", { Speed = 0.7 + 0.14 * my.Rubs })
			k:Kick(0.3, my.Hand.Dir * 1.1)
			k:Buzz("Light")
			if my.Rubs >= P.Rubs then
				my.Out = k.Now
				k:Sound("GenieRise")
				k:Kick(1.2, 0, 0.6)
				k:Punch(5)
				k:Buzz("PlaceLockSmall")
			end
		end
	end
	count(k)
	local i = my.Out and pick(k) or nil
	if i ~= my.Pointed then
		my.Pointed = i
		if i then k:Sound("ShrinkClick", { Volume = 0.35, Speed = 1.4 }) k:Buzz("Light") end
		k:Label(i and (i == my.Sleeps and "ZZZ" or P.Wishes[i].Name) or nil)
	end
	S.Pick = i ~= my.Sleeps and i or nil
	rings(k, S.Pick)
	-- the picture: from behind him and to his side, round with him to the crowd
	if my.Crowd then
		local d = my.Crowd - k.Foot
		if d.Magnitude > 4 then
			my.Way += PilotMath.Wrap(PilotMath.Yaw(d) - my.Way) * (1 - math.exp(-2.5 * dt))
			my.FarOff += (math.clamp(d.Magnitude, 20, 46) - my.FarOff) * (1 - math.exp(-2 * dt))
		end
		k:Aim(my.Crowd)
	end
	local dir = PilotMath.Dir(my.Way)
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local eye = k.Foot - dir * (CAM.Back * k.Scale) + right * (CAM.Side * k.Scale) + Vector3.new(0, CAM.Up * k.Scale, 0)
	local see = k.Foot + dir * my.FarOff
	k.Far = S:Ground(see.X, see.Z)
	return CFrame.lookAt(eye, k.Far + right * (CAM.Side * k.Scale * 0.15)), CAM.Fov, k.Foot + Vector3.new(0, 6 * k.Scale, 0)
end

function Way.Stop(k)
	local S = k.S
	S.RubTo, S.Pick, S.Rag = S.State.Rub, nil, nil
	for n = 1, 5 do S:Spot("Wish" .. n) S:Beam("Wish" .. n) end
	k:Label(nil)
end

return Way
