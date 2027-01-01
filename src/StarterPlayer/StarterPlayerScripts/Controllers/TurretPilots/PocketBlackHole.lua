-- Piloting the Pocket Black Hole (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): a star lies in an elastic beside it. Hold, pull it back and let go: the hole
-- pulls at it, so it doesn't go straight, it goes round, and round, through everybody there, and falls in at last. The dots show where it would go and the number how many it would hit
-- (gold: hardly any better way); a small moon bends every round its own way. Pulled straight back it goes straight in: IT ATE IT! Too hard, and it is off: BYE BYE!
-- After three good ones the hole has had too much: the Big Bang.
-- The way is the server's own sum (Util.StarOrbit), so the star leaves at once; where the hole goes, and whom it swallows, the server says.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local StarOrbit = require(RS.Shared.Util.StarOrbit)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local V3, UP = Vector3.new, Vector3.yAxis
local GOLD, GOLD2 = Color3.fromHex("ffd35f"), Color3.fromHex("ffe58a")
local LOOKS = 0.06 -- seconds from one look at the way it would go to the next
local NOD = 1.5    -- studs it goes with your hand while nobody pulls
local BEST = 0.5   -- and from one look for the best way to the next

local Way = { On = {} }

function Way.Start(k)
	-- Look = where the picture looks, Hole = and at what; Down: the elastic is pulled; N = how many it would hit, Best = the best way does; Hit = how many it has hit now
	k.My = { Look = k.Yaw, N = 0, Best = 0, Hit = 0, BestAt = 0, LookAt = 0, Near = 0 }
end

function Way.Stop(k)
	local g = k.S.Sling
	if g then g.Mine, g.Way, g.Gold = nil, nil, nil end
	k:Label(nil)
end

local function places(g) return { Hole = g.At, From = g.From, Moon = g.Moon } end

local function pull(k)
	local my = k.My
	my.Down, my.N, my.Gold, my.LookAt, my.BestAt = true, 0, false, 0, 0
	k.Glide.X, k.Glide.Z = 0, 0
	k:Sound("AssembleTick", { Volume = 0.6, Speed = 0.8 })
	k:Buzz("PlaceTick")
end

function Way.Press(k)
	local g, my = k.S.Sling, k.My
	if g and not my.Down and not g.Shot and k.Now >= g.Up then pull(k) end
end

function Way.Release(k)
	local g, my, P = k.S.Sling, k.My, k.P
	if not my.Down then return end
	my.Down = nil
	k:Label(nil)
	if not g then return end
	g.Way, g.Gold = nil, nil
	local px, pz, hard = StarOrbit.Pull(k.X, k.Y, P)
	if hard * P.Pull < P.Least then
		g.Px, g.Pz = 0, 0
		return
	end
	k:Do("Fling", px, pz)
	my.Hit, my.Had, my.Far, my.Mine = 0, {}, 0, k.Now
	k:Kick(-0.6 - 1.6 * hard, 0, -1.2 * hard)
	k:Punch(3 * hard)
	k:Buzz("PlaceLockSmall")
end

---------------------------------------------------------------- what the server says
function Way.On.Sling(k, hole, _, _, _, _, meals)
	local my = k.My
	local d = V3(hole.X - k.Foot.X, 0, hole.Z - k.Foot.Z)
	my.To, my.Hole = d.Magnitude > 1 and PilotMath.Yaw(d) or k.Yaw, hole
	my.Meals, my.Down = meals, nil
	if not my.At then
		my.At, my.Look = hole, my.To
		k:Cut(0.6)
	end
	return false
end
function Way.On.Pull() return true end
function Way.On.Fling(k)
	local my = k.My
	if my.Mine and k.Now - my.Mine < 1.5 then -- (it left here at once)
		my.Mine = nil
		return true
	end
	my.Hit, my.Had, my.Far, my.Down = 0, {}, 0, nil
	k:Label(nil)
	return false
end
function Way.On.Gulp(k, _, _, _, _, meals, n, how, well)
	local o, good = k.S.Trip, well >= k.P.Gold
	local at = (o and o.Over or k.Foot) + UP * 12
	if how == "Eaten" then
		k:Word("IT ATE IT!", C.TextDim, false, at)
	elseif n == 0 then
		k:Word("STILL HUNGRY!", C.TextDim, false, at)
	else
		k:Word((good and (meals > 1 and "MORE! x" or "DELICIOUS! x") or "YUM! x") .. n, good and GOLD or C.Text, good, at)
	end
	k:Kick(-1 - (good and 1.5 or 0), 0, -0.8)
	k:Punch(good and 4 or 2)
	k:Buzz(good and "Burst" or "Knock")
	return false
end
function Way.On.Belch(k)
	k:Kick(1.2, 0, 0.6)
	k:Buzz("Knock")
	return false
end
function Way.On.Away(k)
	local c = k.S.Comet
	if c and c.At then k:Word("BYE BYE!", C.TextDim, false, c.At + UP * 6) end
	k:Buzz("Error")
	return false
end
function Way.On.Star(k)
	k:Kick(-2, 0, -0.5)
	k:Buzz("Knock")
	return false
end
function Way.On.Swell(k, seconds)
	k.My.Swell = k.Now + seconds
	return false
end
function Way.On.Bang(k, n)
	local my = k.My
	my.Swell = nil
	k:Word("BIG BANG! x" .. n, GOLD, true, (my.Hole or k.Foot) + UP * 16)
	k:Kick(-6, 0, -3)
	k:Punch(13)
	k:Buzz("Burst")
	return false
end

---------------------------------------------------------------- every frame
-- the way it would go, and how many it would hit
local function aim(k, g)
	local my, P = k.My, k.P
	local px, pz, hard = StarOrbit.Pull(k.X, k.Y, P)
	g.Px, g.Pz = px, pz
	if k.Now < my.LookAt then return end
	my.LookAt = k.Now + LOOKS
	if hard * P.Pull < P.Least then
		g.Way, g.Gold, my.N, my.Gold = nil, nil, 0, false
		k:Label(nil)
		return
	end
	local S, list = places(g), k:Monsters()
	if k.Now >= my.BestAt then
		my.BestAt = k.Now + BEST
		my.Best = StarOrbit.Best(list, S, P)
	end
	local way, how = StarOrbit.Way(S, px, pz, P)
	local n = how == "In" and #StarOrbit.Hits(list, way, P) or 0
	local gold = n > 1 and n >= P.Gold * P.Good * my.Best
	if gold and not my.Gold then
		k:Sound("AssembleTick", { Volume = 0.9, Speed = 1.3 })
		k:Buzz("Light")
	elseif n ~= my.N then
		k:Sound("RollTick", { Volume = 0.3, Speed = 0.9 + 0.02 * n })
	end
	my.N, my.Gold, g.Way, g.Gold = n, gold, way, gold
	k:Label(how == "Off" and "TOO HARD" or "x" .. n)
end

-- it goes through them: one tick each, higher and higher
local function hits(k, c)
	local my, r = k.My, k.P.Wide
	if not my.Had or not c.At then return end
	for _, m in ipairs(k:Monsters()) do
		if not my.Had[m.Model] and (m.Position.X - c.At.X) ^ 2 + (m.Position.Z - c.At.Z) ^ 2 < (r + m.R + 1) ^ 2 then
			my.Had[m.Model] = true
			my.Hit += 1
			if my.Hit % 2 == 1 then k:Sound("RollTick", { Volume = 0.5, Speed = 1 + 0.035 * math.min(my.Hit, 30) }) end
			if my.Hit % 3 == 1 then k.S:Spark(m.Position + UP, 2, GOLD2, 1.6) end
			k:Buzz("Light")
		end
	end
end

function Way.Step(k, dt)
	local P, CAM, my, s = k.P, PilotAim.Cam(k), k.My, k.S
	local g, c = s.Sling, s.Comet
	if my.To then my.Look = PilotMath.Wrap(my.Look + PilotMath.Wrap(my.To - my.Look) * (1 - math.exp(-CAM.Turn * dt))) end
	-- your hand: how far the star is pulled back. Nobody pulls: it only nods where your hand goes
	PilotAim.Hand(k, my.Look)
	local G = k.Glide
	if k.Held and g and not my.Down and not g.Shot and k.Now >= g.Up then pull(k) end -- (pressed before it lay there)
	if my.Down and g then
		G.X, G.Z = StarOrbit.Pull(G.X, G.Z, P)
	else
		local far = math.sqrt(G.X * G.X + G.Z * G.Z)
		if far > NOD then G.X, G.Z = G.X * NOD / far, G.Z * NOD / far end
	end
	k:Point(G.X, G.Z)
	if g then
		g.Mine = true
		if my.Down then aim(k, g) elseif not g.Shot then g.Px, g.Pz = G.X, G.Z end
	end
	if c then hits(k, c) end
	-- the picture: the hole in the middle, the elastic on this side of it
	local dir = PilotMath.Dir(my.Look)
	if my.Hole then my.At = my.At:Lerp(my.Hole, 1 - math.exp(-CAM.Turn * dt)) end
	local at = my.At or k.Foot + dir * 40
	k.Spot = at
	k:Aim(at + UP * P.High)
	local near = (c and 0.12 or 0) + (my.Swell and 0.2 or 0)
	my.Near += (near - my.Near) * (1 - math.exp(-3 * dt))
	local see = at - dir * CAM.Short * (1 - my.Near * 2)
	local eye = see - dir * CAM.Back * (1 - my.Near) + UP * CAM.Up * (1 - my.Near)
	if c and c.At then see = see:Lerp(V3(c.At.X, see.Y, c.At.Z), 0.1) end -- (and it goes with the star a little)
	return CFrame.lookAt(eye, see), CAM.Fov, at
end

return Way
