-- Piloting the Copycat (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): first you choose. You see your own castle; the cat flies over to the
-- turret you point at, holds a golden frame round it and measures it with its brush. A press: it dashes home, whirls round its foot in a storm of paint, and the
-- picture gets up. From then on you play that one, its own way, its camera, its keys (the kit changes over: TurretPilots.<that one>); E chooses again.
-- With no turret of yours to paint, you pull its strokes over the lane yourself: hold where one begins, let go where it ends; every fourth is the bucket.
-- Who can be painted: Util.Motif, the same rule as the server's.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local Motif = require(RS.Shared.Util.Motif)
local PilotMath = require(RS.Shared.Util.PilotMath)
local Shared = require(RS.Shared.Data.Piloting).Camera
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local V3, UP = Vector3.new, Vector3.yAxis
local PALE, PINK = Color3.fromHex("fff6ea"), Color3.fromHex("ff3f9b")
local INKS = { Color3.fromHex("ff3f9b"), Color3.fromHex("18b4f2"), Color3.fromHex("ffcb1f") }
local VIOLET = Color3.fromHex("8a4cf0")
local GREAT = 0.85 -- so good is a masterpiece (the server's number: nearly as many as the best stroke there is would get, and many)
local REST = 0.12 -- seconds your hand is still: what it slides over to is the turret it points at

local Way = { On = {} }

-- your turrets it could paint: { X, Y, Z (its foot), R, Item, Size }
local function motifs(k)
	local list = {}
	local placed = workspace:FindFirstChild("Placed")
	for _, m in ipairs(placed and placed:GetChildren() or list) do
		local hb = m ~= k.Model and m:GetAttribute("Act") and m:GetAttribute("Owner") == Players.LocalPlayer.UserId and m.PrimaryPart
		local item = hb and ItemCatalog.ById[m:GetAttribute("ItemId") or ""]
		if item and Motif.Can(item, k.A) then
			local p = hb.Position - V3(0, hb.Size.Y / 2, 0)
			if (p - k.Foot).Magnitude <= k.P.Reach then
				table.insert(list, { X = p.X, Y = p.Y, Z = p.Z, At = p, R = math.max(hb.Size.X, hb.Size.Z) / 2, Item = item, Size = hb.Size })
			end
		end
	end
	return list
end

function Way.Start(k)
	k.Round, k.Still = nil, nil
	k.My = { List = motifs(k), LookAt = 0, No = 0 }
	local my = k.My
	-- the first one it looks at: the one it is a picture of, or the nearest
	local is = k.S.Model:GetAttribute("Copy")
	local best, far
	for _, e in ipairs(my.List) do
		local d = (e.At - k.Foot).Magnitude - (e.Item.Id == is and 1e3 or 0)
		if not best or d < far then best, far = e, d end
	end
	if best then
		k.Glide = { X = best.X - k.Foot.X, Z = best.Z - k.Foot.Z, Look = k.Yaw, Far = 0 }
		k.Pitch = 0
	end
end

function Way.Stop(k)
	local s = k.S
	for i = 1, 12 do s:Spot("Motif" .. i) end
	s:Spot("Brush")
	s:Free(k.My.Band)
	s.Hand = nil
end

function Way.Press(k)
	local my = k.My
	if my.Eye then
		-- a splash of paint into the frame: that one
		local at = my.Eye.At + UP * my.Eye.Size.Y * 0.6
		k.S:Burst(at, INKS, 22, { Speed = 20, Size = 0.8, Up = 1.2, Life = 0.7 })
		k.S:Ring(my.Eye.At, my.Eye.R * 2.4, 0.3, PINK, 1.4)
		k:Sound("CopycatSplash", { Volume = 0.6, Speed = 1.3 })
		k:Kick(1.5, 0, 0.5)
		k:Punch(-4)
		k:Buzz("PlaceLock")
	elseif k.Spot then
		my.From = k.Spot
		k:Sound("CopycatDab")
		k:Buzz("PlaceTick")
	end
end

function Way.Release(k)
	local my = k.My
	if not my.From then return end
	my.From = nil
	k:Sound("CopycatFly", { Speed = 1.2 })
	k:Kick(-1.2, 0, 0)
	k:Buzz("Light")
end

---------------------------------------------------------------- what the server says
function Way.On.Eye(k) -- (it is over there already)
	return not k.Turning
end

-- (which stroke is next: the bucket comes after the last one)
local function say(k, at: Vector3, after: number, n: number?, well: number?, best: string)
	if not n then return end
	k.S:Later(after, function()
		if k.My.ByHand == nil then return end
		at += UP * 7
		if n == 0 then
			k:Word("OOPS", PALE, false, at)
			k:Buzz("Error")
		elseif (well or 0) >= GREAT then
			k:Word(best .. " x" .. n, C.Gold, true, at)
			k:Buzz("Reward")
			k:Punch(3)
		else k:Word("x" .. n, C.Text, false, at) end
	end)
end
function Way.On.Stroke(k, no, from, to, lead, sweep, n, well)
	k.My.No = no
	say(k, from:Lerp(to, 0.5), lead + sweep, n, well, "MASTERPIECE!")
end
function Way.On.Bucket(k, at, fall, n, well)
	k.My.No = 0
	say(k, at, fall, n, well, "SPLASH!")
end

---------------------------------------------------------------- choosing
local function camera(k)
	local P = k.P.Castle
	return workspace.CurrentCamera.ViewportSize.Y < Shared.SmallScreen and P.Small or P
end

local function choose(k, dt): (CFrame, number, Vector3)
	local my, G, P = k.My, k.Glide, camera(k)
	local right, up = -PilotMath.Wrap(k.Yaw - G.Look), k.Pitch
	local dir = PilotMath.Dir(G.Look)
	local side = V3(-dir.Z, 0, dir.X)
	local move = side * (right * k.P.Glide[1]) + dir * (up * k.P.Glide[2])
	k.Yaw, k.Pitch = G.Look, 0
	G.X, G.Z = G.X + move.X, G.Z + move.Z
	if move.Magnitude > 0.05 then my.MovedAt = k.Now end
	-- the whole castle: its middle and how far it goes
	local x0, x1, z0, z1, high = k.Foot.X, k.Foot.X, k.Foot.Z, k.Foot.Z, k.Foot.Y
	for _, e in ipairs(my.List) do
		x0, x1, z0, z1, high = math.min(x0, e.X), math.max(x1, e.X), math.min(z0, e.Z), math.max(z1, e.Z), math.max(high, e.Y)
	end
	G.X = math.clamp(G.X, x0 - k.Foot.X - 4, x1 - k.Foot.X + 4)
	G.Z = math.clamp(G.Z, z0 - k.Foot.Z - 4, z1 - k.Foot.Z + 4)
	local i = Motif.Near(my.List, k.Foot.X + G.X, k.Foot.Z + G.Z)
	local e = my.List[i]
	if k.Now - (my.MovedAt or 0) > REST then -- (so that the next nudge starts from there)
		local a = 1 - math.exp(-P.Pull * dt)
		G.X, G.Z = G.X + (e.X - k.Foot.X - G.X) * a, G.Z + (e.Z - k.Foot.Z - G.Z) * a
	end
	k:Point(e.X - k.Foot.X, e.Z - k.Foot.Z)
	k.Spot = e.At
	if not my.Eye or my.Eye.At ~= e.At then
		local first = my.Eye == nil
		my.Eye = e
		k:Do("Eye", e.At, e.Size)
		k:Word(string.upper(e.Item.Name), C.Text, false, e.At - dir * (e.R + 4)) -- (at its foot: nothing else is there)
		if not first then k:Buzz("PlaceTick") end
	end
	my.Eye = e
	for n = 1, 12 do
		local o = my.List[n]
		if o then k.S:Spot("Motif" .. n, o.At, (o.R + 1.3) * (o == e and 1.15 + 0.05 * math.sin(k.Now * 6) or 1), o == e and C.Gold or PALE, o == e and 0.1 or 0.5, o.R + 0.5, true) end
	end
	-- the camera: behind your castle and over it, nearer to the one you point at
	local half = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) / 2
	local mid = V3((x0 + x1) / 2, high, (z0 + z1) / 2):Lerp(e.At, P.Half) + UP * e.Size.Y * 0.5
	my.Mid = my.Mid and my.Mid:Lerp(mid, 1 - math.exp(-P.Follow * dt)) or mid
	local far = math.clamp(half * P.Far[1] + 24, P.Far[2], P.Far[3])
	local steep = math.rad(P.Steep)
	local eye = my.Mid - dir * far * math.cos(steep) + UP * far * math.sin(steep)
	-- (a tower behind your castle: it goes up over it until it sees the one you point at)
	return CFrame.lookAt(eye, my.Mid - dir * far * P.Low), P.Fov, e.At - dir * e.R + UP * e.Size.Y
end

-- it paints: at its foot, the cat whirling round it
local function painting(k): (CFrame, number, Vector3)
	local E, f = k.P.Easel, k.Scale
	if k.My.Whirl ~= k.Turning then
		k.My.Whirl = k.Turning
		k:Cut(E.Over)
		k:Do("Eye")
		for i = 1, 12 do k.S:Spot("Motif" .. i) end
	end
	local dir = PilotMath.Dir(k.Glide and k.Glide.Look or k.Yaw)
	local eye = k.Foot - dir * E.Back * f + V3(-dir.Z, 0, dir.X) * E.Side * f + UP * E.Up * f
	return CFrame.lookAt(eye, k.Foot + UP * E.Look * f), E.Fov, k.Foot + UP * 4 * f
end

---------------------------------------------------------------- pulling its strokes
local function byHand(k, dt): (CFrame, number, Vector3)
	local my, s, P = k.My, k.S, k.P
	if my.Eye then
		my.Eye, k.Glide = nil, nil
		k:Do("Eye")
		for i = 1, 12 do s:Spot("Motif" .. i) end
		k:Cut(0.4)
	end
	local G = k.Glide
	k.Still = G and math.clamp((math.sqrt(G.X * G.X + G.Z * G.Z) - 8) / 24, 0, 1) or 1 -- (at your feet: the picture doesn't spin round)
	k.Round = P.Round
	local cf = PilotAim.Glide(k, dt)
	local spot = k.Spot
	local pail = my.No >= #k.A.Strokes
	local colour = pail and VIOLET or INKS[my.No % #INKS + 1]
	s.Hand = s.Hand or {}
	s.Hand.At, s.Hand.Down = spot, my.From ~= nil
	s:Spot("Brush", spot, pail and k.A.Splash or k.A.Wide / 2, colour, 0.35, (pail and k.A.Splash or k.A.Wide / 2) - 0.9, true)
	k:Label(pail and "BUCKET" or "PAINT", pail)
	if my.From and not pail then
		my.Band = my.Band or s:Actor("Band", 1 / k.Scale)
		local ax, az, bx, bz = Motif.Stroke(P, my.From.X, my.From.Z, spot.X, spot.Z, k.Foot.X, k.Foot.Z)
		if my.Band then
			s:Colour("Band", colour, my.Band)
			local a, b = V3(ax, spot.Y + 0.15, az), V3(bx, spot.Y + 0.15, bz)
			my.Band.Stretch = V3(1, 1, (b - a).Magnitude)
			my.Band.Size = 1
			my.Band.CF = CFrame.lookAt(a, b)
		end
	elseif my.Band then
		s:Free(my.Band)
		my.Band = nil
	end
	return cf, P.Camera.Fov, k.Foot + UP * 4 * k.Scale
end

function Way.Step(k, dt)
	local my = k.My
	if k.Turning then return painting(k) end
	if k.Now >= my.LookAt then
		my.LookAt = k.Now + k.P.Look
		my.List = motifs(k)
	end
	if #my.List > 0 then
		if not k.Glide or not my.Eye and my.ByHand then k.Glide = { X = my.List[1].X - k.Foot.X, Z = my.List[1].Z - k.Foot.Z, Look = k.Glide and k.Glide.Look or k.Yaw, Far = 0 } end
		if my.ByHand then
			my.ByHand, k.S.Hand = nil, nil
			k.S:Spot("Brush")
			k:Cut(0.4)
		end
		k:Label(nil, true)
		return choose(k, dt)
	end
	my.ByHand = true
	return byHand(k, dt)
end

return Way
