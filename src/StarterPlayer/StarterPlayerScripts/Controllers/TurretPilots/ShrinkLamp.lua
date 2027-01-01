-- Piloting the Shrink Lamp (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): a ring round them. Press in the middle of the crowd, pull: the
-- light opens as wide as you pull. It turns gold when it fits: as many as there are, and as little grass as can be. Let go: ZAP, the ring snaps shut
-- and everybody in it is tiny. Who is tiny already goes flat.
-- The ring, its colour and the zap are here at once, with the same maths as on the server (Util.PilotMoves.Hoop); the damage is the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE = Color3.fromHex("ffffff")
local OVER = Vector3.new(0, 9, 0)
local LOOK = 0.12 -- seconds from one look at who would be in it to the next

local Way = { On = {} }

function Way.Start(k)
	k.Glide = nil
	k.My = { NextAt = 0, Most = 0, Best = 0, Good = 0, N = 0, Row = 0, Tick = 0 }
end

local function fit(k, at, r: number)
	local P, my, points = k.P, k.My, {}
	for i, m in ipairs(k:Monsters()) do
		if i > 90 then break end
		points[i] = m.Position
	end
	if k.Now >= my.NextAt then
		my.NextAt = k.Now + LOOK
		my.Most, _, _, my.Best = PilotMoves.BestHoop(points, P)
	end
	local n, f = PilotMoves.Hoop(points, at.X, at.Z, r, P)
	my.N, my.Good = n, my.Most > 0 and math.clamp((f / my.Most - P.Poor) / (P.Fits - P.Poor), 0, 1) or 0
end

local function wide(k): number
	local at, P = k.My.At, k.P
	return math.clamp(Vector3.new(k.Spot.X - at.X, 0, k.Spot.Z - at.Z).Magnitude, P.Least, P.Wide)
end

function Way.Press(k)
	if not k.Spot then return end
	local my = k.My
	my.At, my.Tick, my.Gold, my.Said = k.Spot, k.P.Least, false, nil
	k:Sound("ShrinkClick", { Speed = 1.2 })
	k:Kick(0.4, 0, 0.1)
	k:Buzz("PlaceTick")
end

function Way.Release(k)
	local my, P = k.My, k.P
	local at = my.At
	if not at then return end
	local r = wide(k)
	fit(k, at, r)
	my.At, my.R = nil, r
	k:Do("Zap", at, r, my.N, my.Good, false)
	local much = my.N > 0 and 0.35 + 0.65 * my.Good or 0
	k:Kick(-0.8 - 2.6 * much, 0, -0.2 - 0.6 * much)
	k:Punch(2 + 7 * much)
	k:Buzz(my.Good >= 1 and "Burst" or my.N > 0 and "PlaceLockSmall" or "Error")
	my.Wider = r > my.Best
end

---------------------------------------------------------------- what the server says
function Way.On.Zap(k, at, r, n, good, boss, flat)
	if not k.Playing then return end
	k.Show.Flat(k.S, flat) -- (only the server knows who)
	local my, over = k.My, at + OVER
	my.Row = good >= 1 and my.Row + 1 or 0
	if n == 0 then
		k:Word("NOBODY IN IT", C.TextDim, false, over)
	elseif boss then
		k:Word("MINI BOSS!", C.Gold, true, over)
		k:Sound("RevealPop", { Speed = 1.2 })
	elseif my.Row >= 3 then
		k:Word("MICROSCOPIC! x" .. n, C.Gold, true, over)
		k:Sound("RevealPop", { Speed = 1 + 0.06 * math.min(my.Row, 6) })
	elseif good >= 1 then
		k:Word("PERFECT FIT! x" .. n, C.Gold, true, over)
	elseif good < 0.45 then
		k:Word(my.Wider and "TOO WIDE" or "TOO SMALL", WHITE, false, over)
	else
		k:Word("x" .. n, WHITE, false, over)
	end
	return true
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, s, my = k.P, k.P.Camera, k.S, k.My
	local cf = PilotAim.Glide(k, dt)
	if my.At and not k.Playing then my.At = nil end -- (it fights by itself again)
	k.Still = my.At ~= nil -- (the picture doesn't turn while you pull)
	local at, r = my.At or k.Spot, my.At and wide(k) or P.Dim
	k:Aim(at)
	if my.At then
		fit(k, at, r)
		-- a click for every stud, higher and higher, and a ding when it fits
		local tick = math.floor(r)
		if tick ~= my.Tick then
			my.Tick = tick
			k:Sound("AssembleTick", { Volume = 0.6, Speed = 0.7 + 0.07 * tick })
		end
		local gold = my.Good >= 1
		if gold and not my.Gold then
			k:Sound("ShrinkPop", { Speed = 1.5, Volume = 0.6 })
			k:Buzz("Light")
		end
		my.Gold = gold
		-- how many are in it
		if my.N ~= my.Said and k.Now >= (my.SayAt or 0) then
			my.Said, my.SayAt = my.N, k.Now + 0.1
			k:Word(tostring(my.N), gold and C.Gold or WHITE, gold, at + OVER)
		end
	end
	s.Hoop = { At = at, R = r, Good = my.At and my.Good or 0, Pull = my.At ~= nil, N = my.N, To = k.Spot }
	return cf, CAM.Fov - (my.At and 2.5 * (r - P.Least) / (P.Wide - P.Least) or 0), k.Foot + Vector3.new(0, 5 * k.Scale, 0)
end

function Way.Stop(k)
	k.S.Hoop = nil
end

return Way
