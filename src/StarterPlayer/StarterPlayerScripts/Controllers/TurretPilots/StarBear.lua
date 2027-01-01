-- Piloting the Star Bear (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you turn the night sky. An old drawing of a bear hangs in it, and in front of it a
-- heap of stars, some near, some far away: seen from just one side each of them sits on its place. Your hand turns the heap like a globe; every star that finds its
-- place rings, and lines join them up. When it looks like a bear, press: out it jumps, as big as your drawing is good. A ring on the lane shows how big
-- that is now. Pressed with the stars in a heap, something about the bear is wrong. Three good ones in a row: the Great Bear.
-- The sky turns here at once (Util.StarTurn); the server says where the next right side is, and where a bear would land.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local StarTurn = require(RS.Shared.Util.StarTurn)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local UP = Vector3.yAxis
local WHITE, GOLD = Color3.fromHex("ffffff"), Color3.fromHex("ffcf33")
local NORTH = PilotMath.Yaw(Vector3.new(0, 0, -1)) -- (your hand moves the pointer as on a screen: x right, y down, whichever way the picture looks)
local WRONG = { "HIS HEAD'S ON WRONG!", "WRONG WAY UP!", "BACKWARDS?!" } -- (Act.Pilot.Jokes)

local Way = { On = {} }

function Way.Start(k)
	-- Look = where the picture looks; Land = where a bear would come down; Up = when the sky is there; Row = good ones so far
	k.My = { Look = k.Yaw, Row = 0, Lit = 0, Dip = 0, Down = 0, Size = 0 }
end

function Way.Stop(k)
	local n = k.S.Atlas
	if n then n.Mine, n.Tx, n.Ty = nil, n.X, n.Y end
	k.S:Spot("Aim")
end

local function sky(k)
	local n = k.S.Atlas
	return n and not n.Shut and n.U and k.Now >= k.My.Up and n or nil
end

function Way.Press(k)
	local n, P, my = sky(k), k.P, k.My
	if not n or not my.Land then return end
	local _, _, off = StarTurn.Off(k.X, k.Y, n)
	local well = StarTurn.Well(off, P)
	local good = well >= P.Gold
	my.Row = good and my.Row + 1 or 0
	local great = my.Row >= P.Row
	if great then my.Row = 0 end
	local joke = well <= 0 and n.No % P.Jokes + 1 or 0
	local size = StarTurn.Size(well, great, P)
	my.Mine = n.No
	k:Do("Bear", my.Land, -PilotMath.Dir(my.Look), size, well, great, joke)
	my.Down, my.Joke = k.Now + P.Come + 0.25, joke
	k:Kick(good and 2 or 0.8, 0, 0.5)
	k:Buzz(good and "PlaceLockSmall" or "PlaceTick")
	if good then k:Sound("RevealPop", { Speed = great and 0.75 or 1 }) end
end

---------------------------------------------------------------- what the server says
function Way.On.Sky(k, dir, no, _, _, row, land)
	local my = k.My
	my.Land, my.Row, my.To = land, row, PilotMath.Yaw(dir) + math.rad(PilotAim.Cam(k).Left)
	my.Up = k.S.At
	if not my.First then
		my.First, my.Up, my.Look = no, k.S.At + k.P.First, my.To
		k:Cut(0.6)
	end
	my.Lit = 0
	return false
end
function Way.On.Turn(k, _, _, land)
	k.My.Land = land
	return true
end
-- (it stands where the server says; the jump is on already)
function Way.On.Bear(k, at, dir)
	local b = k.S.Bear
	if not b or not b.Come or not k.My.Mine then return false end
	k.My.Mine = nil
	b.Come.To, b.Dir = at, dir
	return true
end
function Way.On.Landed(k, at, n, size, well, great)
	local P, over = k.P, at + UP * (16 * size + 8)
	local much = math.min(n / P.Full, 1)
	k:Kick(-1.5 - 3.5 * much * size, 0, -0.5 - size)
	k:Punch(2 + 5 * much * size)
	k:Buzz(size > 1 and "Burst" or "Knock")
	if n == 0 then
		k:Word("HELLO? ANYBODY?", C.TextDim, false, over)
	elseif great then
		k:Word("THE GREAT BEAR! x" .. n, GOLD, true, over)
	elseif well >= P.Gold then
		k:Word("BIG BEAR! x" .. n, GOLD, true, over)
	elseif well > 0 then
		k:Word((well > 0.45 and "A BEAR! x" or "LITTLE BEAR! x") .. n, C.Text, false, over)
	else
		k:Word(WRONG[k.My.Joke or 1] or WRONG[1], C.TextDim, false, over)
	end
	return true
end

---------------------------------------------------------------- every frame
-- your hand turns the heap
local function hand(k)
	if not k.Glide then
		k.Glide = { X = 0, Z = 0, Look = NORTH }
		k.Yaw, k.Pitch = NORTH, 0
	end
	PilotAim.Hand(k, NORTH)
	local G = k.Glide
	local far, most = math.sqrt(G.X * G.X + G.Z * G.Z), k.P.Hand * StarTurn.Stud
	if far > most then
		G.X, G.Z = G.X * most / far, G.Z * most / far
		k:Point(G.X, G.Z)
	end
end

function Way.Step(k, dt)
	local P, CAM, my, s = k.P, PilotAim.Cam(k), k.My, k.S
	hand(k)
	if my.To then my.Look = PilotMath.Wrap(my.Look + PilotMath.Wrap(my.To - my.Look) * (1 - math.exp(-CAM.Turn * dt))) end
	local n = s.Atlas
	if n then n.Mine, n.X, n.Y = true, k.X, k.Y end
	local low = k.Now < my.Down and 1 or 0 -- (down with the bear, and up again to the next sky)
	my.Dip += (low - my.Dip) * (1 - math.exp(-(low == 1 and 7 or 4) * dt))
	local dir, tip = PilotMath.Dir(my.Look), math.rad(CAM.Tip + CAM.Dip * my.Dip)
	local eye = k.Foot - dir * CAM.Back + UP * CAM.Up
	local cf = CFrame.lookAt(eye, eye + dir * math.cos(tip) - UP * math.sin(tip))
	if n then n.Eye = eye end
	local land = my.Land
	if land then k:Aim(land + UP * 30) end
	k.Spot = land
	-- (once it has landed you see them through it)
	local b = s.Bear
	if b and b.A and b.P then
		local far = (b.P + UP * 12 * (b.Grow or 1) - eye).Magnitude
		b.A.Clear.R = b.Come and k.Now < b.Come.T0 + b.Come.D + 0.3 and 1 or far * 1.2
	end
	-- how big a bear it would be now
	local up = sky(k)
	if up and land then
		local _, _, off = StarTurn.Off(k.X, k.Y, up)
		local well = StarTurn.Well(off, P)
		local lit = StarTurn.Sitting(off, up.No, P)
		if lit > my.Lit then k:Buzz("PlaceTick") end
		my.Lit = lit
		my.At = my.At and my.At:Lerp(land, 1 - math.exp(-8 * dt)) or land
		my.Size += (StarTurn.Size(well, well >= P.Gold and my.Row >= P.Row - 1, P) - my.Size) * (1 - math.exp(-12 * dt))
		local r, gold = P.Radius * my.Size, well >= P.Gold
		local far = PilotAim.Thick(k, cf, my.At)
		s:Spot("Aim", s:Ground(my.At.X, my.At.Z), r, gold and GOLD or WHITE, gold and 0.05 or 0.25, r - (gold and 0.9 or 0.5) * far, true)
	else
		s:Spot("Aim")
		my.At, my.Size = nil, P.Small
	end
	return cf, CAM.Fov, land and land + UP * 8 or k.Foot + dir * 30
end

return Way
