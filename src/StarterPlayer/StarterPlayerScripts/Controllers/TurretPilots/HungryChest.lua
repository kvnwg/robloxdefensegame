-- Piloting the Hungry Chest (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you sit in its mouth and look out between the teeth. Three gold
-- coins on the rim: a press throws one to your ring, and whoever is near it comes for it, then for the next one nearer to you, and at last in.
-- A tooth begins to shine for every few that are in. When the coins are out (or with the ring pulled back to its teeth) a press shuts it: CHOMP.
-- The coins and the bite are here at once (Util.PilotTricks, as on the server); who was in it the server says, while it is shut.
local RS = game:GetService("ReplicatedStorage")
local Piloting = require(RS.Shared.Data.Piloting)
local PilotTricks = require(RS.Shared.Util.PilotTricks)
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotAim = require(script.Parent.Parent.PilotAim)
local ChestMaw = require(script.Parent.Parent.TurretFx.ChestMaw)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, GOLD = Color3.fromHex("ffffff"), Color3.fromHex("ffd83a")
local GUMS, TIPS, OVER, AWAY = 5, 1.95, 7.5, 3.5 -- the upper teeth: studs before your eyes; how high they hang when it is open; how far down they come;
                                               -- how far up they are while it chews (you look at its lid from above then)
local LINE = Vector3.new(0, 0.6, 0) -- the way they will go: a gold line from coin to coin, that much over the ground
local BLINK = { 0.1, 0.17, 0.3 } -- seconds after the press: the teeth are down, go up again, are gone

local Way = { On = {} }

function Way.Start(k)
	k.Glide = nil
	-- Maw = { At, Yaw, Coins } once it lies there; Open = when it can do the next thing; Want = a press that waits
	k.My = { Open = 0, X = nil, Z = nil, Look = k.Yaw, In = 0, Full = 1 }
	k.S.Mine = true
end

---------------------------------------------------------------- the button
local function act(k, now)
	local my, P = k.My, k.P
	my.Want = nil
	local M = my.Maw
	if PilotTricks.Bite(#M.Coins, my.In, k.Spot.X - M.At.X, k.Spot.Z - M.At.Z, P) then
		M.Coins = {}
		my.Open, my.BitAt = now + P.Chew, now
		k:Do("Bite")
		k:Kick(-5, 0, 0.4)
		k:Punch(-7)
		k:Buzz("Burst")
	else
		table.insert(M.Coins, { X = k.Spot.X, Z = k.Spot.Z, Down = now + P.Toss, Ends = now + P.Toss + P.Lies })
		k:Do("Coin", k.Spot, P.Toss)
		k:Kick(0.9, -0.8)
		k:Buzz("PlaceTick")
	end
end

function Way.Press(k)
	local my = k.My
	if not my.Maw then return end
	if k.Now >= my.Open then act(k, k.Now) else my.Want = true end
end

---------------------------------------------------------------- what the server says
function Way.On.Maw(k, at, yaw)
	local my = k.My
	if not at then
		if my.Maw then
			my.Maw, k.Glide = nil, nil
			k.Yaw, k.Pitch = my.Look, 0
			k:Cut(0.6)
		end
		return
	end
	local new = not my.Maw
	my.Maw = { At = at, Yaw = yaw, Coins = my.Maw and my.Maw.Coins or {} }
	my.Look = yaw
	if new then
		my.Open = k.S.At + k.P.Rise
		k:Cut(0.55)
	else k:Cut(0.3) end
end

-- (it was here at once; if the server saw it otherwise, somebody had just run in or out, it is right)
function Way.On.Coin(k, to, toss, n)
	local M = k.My.Maw
	if M and #M.Coins < n then table.insert(M.Coins, { X = to.X, Z = to.Z, Down = k.S.At + toss, Ends = k.S.At + toss + k.P.Lies }) end
	return k.Playing
end

function Way.On.Ripe(k, on)
	k:Buzz(on and "PlaceTick" or "Error")
end

function Way.On.Snap(k, at, _, _, _, _, n)
	local M = k.My.Maw
	if not k.Playing or not M or (at - M.At).Magnitude > 1 then return end
	local my, now = k.My, k.S.At
	if now - (my.BitAt or -9) > k.P.Chew * 0.8 then M.Coins, my.Open, my.BitAt = {}, now + k.P.Chew, now end
	k:Punch(3 + 9 * math.min(n / k.My.Full, 1))
	if n >= math.max(k.My.Full, 6) then
		k:Word("MOUTHFUL!", C.Gold, true)
	elseif n >= 4 then
		k:Word("CHOMP!", C.Gold)
	elseif n == 0 then
		k:Word("OW, MY TONGUE!", C.Text)
	end
end

---------------------------------------------------------------- every frame
local function gums(k, cf)
	local my = k.My
	my.Gums = my.Gums or k.S:Actor("Gums", 1)
	if not my.Gums then return end
	local t, y = k.Now - (my.BitAt or -9), 0
	if t < BLINK[1] then y = -OVER * (t / BLINK[1]) ^ 2
	elseif t < BLINK[2] then y = -OVER
	elseif t < BLINK[3] then y = -OVER + (OVER + AWAY) * (t - BLINK[2]) / (BLINK[3] - BLINK[2])
	else y = AWAY * math.clamp((k.P.Chew - t) / 0.15, 0, 1) end
	-- (the more are in it, the lower they hang; when it can hardly wait any more they come down a bit and tremble)
	local water = t > k.P.Chew and math.min(my.In / my.Full, 1) or 0
	local ripe = k.S.Maw and k.S.Maw.Ripe
	my.Ripe = my.Ripe or 0
	my.Ripe += ((ripe and t > k.P.Chew and 1 or 0) - my.Ripe) * 0.25
	y -= 0.35 * water + 0.55 * my.Ripe + 0.08 * my.Ripe * math.sin(k.Now * 41)
	my.Gums.Size = 1
	my.Gums.CF = cf * CFrame.new(0, TIPS + y + 0.05 * math.sin(k.Now * 1.7), -GUMS)
end

-- until its mouth is there: over the chest's shoulder
local function outside(k, dt)
	k:Label()
	for _, name in ipairs({ "Aim", "Reach" }) do k.S:Spot(name) end
	for i = 0, k.P.Coins do k.S:Rope("Trail" .. i) end
	if k.My.Gums then
		k.S:Free(k.My.Gums)
		k.My.Gums = nil
	end
	k.My.X = nil
	local cf = PilotAim.Glide(k, dt)
	k.S:Spot("Aim", k.Spot, 2, C.Gold, 0.2, 1.4)
	return cf, k.P.Camera.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
end

function Way.Step(k, dt)
	local my, P, CAM, s, now = k.My, k.P, k.P.Camera, k.S, k.Now
	local M = my.Maw
	if not M or not s.Maw then return outside(k, dt) end
	-- your hand moves the ring over the lane
	local dir = PilotMath.Dir(my.Look)
	if not my.X then
		my.X, my.Z = M.At.X + dir.X * 24, M.At.Z + dir.Z * 24
	else
		local right, up = -PilotMath.Wrap(k.Yaw - my.Look) * P.Glide[1], k.Pitch * P.Glide[2]
		my.X += -dir.Z * right + dir.X * up
		my.Z += dir.X * right + dir.Z * up
	end
	-- (always in the picture: seen from your eyes never further to a side than Ring, nor nearer than Near; you look out of a mouth)
	local ex, ez = M.At.X - dir.X * CAM.Back, M.At.Z - dir.Z * CAM.Back
	local ahead = (my.X - ex) * dir.X + (my.Z - ez) * dir.Z
	local aside = (my.Z - ez) * dir.X - (my.X - ex) * dir.Z
	ahead = math.max(ahead, CAM.Back + CAM.Near)
	aside = math.clamp(aside, -ahead * math.tan(math.rad(CAM.Ring)), ahead * math.tan(math.rad(CAM.Ring)))
	my.X, my.Z = ex + dir.X * ahead - dir.Z * aside, ez + dir.Z * ahead + dir.X * aside
	local x, z = my.X - k.Foot.X, my.Z - k.Foot.Z
	local far = math.sqrt(x * x + z * z)
	if far > k.Range then x, z = x * k.Range / far, z * k.Range / far end
	my.X, my.Z = k.Foot.X + x, k.Foot.Z + z
	k.Spot = s:Ground(my.X, my.Z)
	k:Point(x, z)
	local fx, fz = my.X - M.At.X, my.Z - M.At.Z
	if fx * fx + fz * fz > 100 then
		local off, loose = PilotMath.Wrap(PilotMath.Yaw(Vector3.new(fx, 0, fz)) - my.Look), math.rad(CAM.Loose)
		if math.abs(off) > loose then my.Look = PilotMath.Wrap(my.Look + (off - math.sign(off) * loose) * (1 - math.exp(-CAM.Turn * dt))) end
	end
	-- (you can't look into its lid: point past the side and it lies that way)
	local side, most = PilotMath.Wrap(my.Look - M.Yaw), math.rad(CAM.Sides)
	if math.abs(side) > most then my.Look = PilotMath.Wrap(M.Yaw + math.sign(side) * most) end
	k.Yaw, k.Pitch = my.Look, 0
	dir = PilotMath.Dir(my.Look)
	k:Aim(k.Spot)
	-- the coins, and what a press does now
	for i = #M.Coins, 1, -1 do if now >= M.Coins[i].Ends then table.remove(M.Coins, i) end end
	local last = M.Coins[#M.Coins]
	if last and now < last.Down + P.Patience then k.MovedAt = math.max(k.MovedAt, os.clock() - Piloting.Idle + 0.5) end -- (waiting for them to come is playing too)
	-- how many are in it: its teeth
	local n = now >= my.Open and k:Count(M.At, k.A.Bite) or 0
	my.Full = math.max(PilotTricks.Mouthful(k:Count(M.At, P.Lure.Of), P), 3)
	s.Maw.In = n / my.Full * ChestMaw.Teeth
	if n > my.In and now >= my.Open then k:Sound("AssembleTick", { Volume = 0.6, Speed = 0.9 + 0.07 * math.min(n, 14) })
	elseif n < my.In and now >= my.Open then k:Sound("AssembleTick", { Volume = 0.5, Speed = 0.6 }) end -- (that one has had enough, and climbs out)
	my.In = n
	if my.Want and now >= my.Open then act(k, now) end
	local bite = PilotTricks.Bite(#M.Coins, n, fx, fz, P)
	k:Label(bite and "BITE" or nil)
	-- (up and back while it chews: you see the whole lid hop, and them waiting in front of it)
	local shut = now - (my.BitAt or -9)
	my.Lift = my.Lift or 0
	my.Lift += ((shut > BLINK[1] and shut < P.Chew - 0.2 and 1 or 0) - my.Lift) * (1 - math.exp(-(shut < BLINK[2] and 60 or 13) * dt))
	local eye = M.At - dir * (CAM.Back + CAM.Away[1] * my.Lift) + Vector3.new(0, CAM.Up + CAM.Away[2] * my.Lift, 0)
	local cf = CFrame.lookAt(eye, Vector3.new(M.At.X, k.Spot.Y, M.At.Z) + dir * CAM.Far)
	local thick = PilotAim.Thick(k, cf, k.Spot)
	-- the ring, how far it draws them from, and the way they will go
	if bite then
		s:Spot("Aim")
		s:Spot("Reach")
	else
		s:Spot("Aim", k.Spot, 1.7, GOLD, 0.05, 1.7 - 0.35 * thick)
		s:Spot("Reach", k.Spot, P.Lure.R, WHITE, 0.6, P.Lure.R - 0.22 * thick)
	end
	local function trail(name, ax, az)
		local bx, bz = PilotTricks.Trail(ax, az, M, now, P)
		if not bx then s:Rope(name) return end
		local a, b = s:Ground(ax, az), s:Ground(bx, bz)
		if bx == M.At.X and bz == M.At.Z then -- (as far as its teeth)
			local way = Vector3.new(a.X - b.X, 0, a.Z - b.Z)
			if way.Magnitude < k.A.Bite + 2 then s:Rope(name) return end
			b += way.Unit * (k.A.Bite + 1)
		end
		s:Rope(name, { a + LINE, a:Lerp(b, 0.5) + LINE * 2, b + LINE * 3 }, 0.5, 0.5, GOLD, true)
	end
	if bite then s:Rope("Trail0") else trail("Trail0", my.X, my.Z) end
	for i = 1, P.Coins do
		local c = M.Coins[i]
		if c then trail("Trail" .. i, c.X, c.Z) else s:Rope("Trail" .. i) end
	end
	-- its upper teeth, over your eyes; they come down with the bite
	gums(k, cf)
	return cf, CAM.Fov - 5 * math.min(n / my.Full, 1), M.At + Vector3.new(0, 4, 0)
end

function Way.Stop(k)
	local s, my = k.S, k.My
	for _, name in ipairs({ "Aim", "Reach" }) do s:Spot(name) end
	for i = 0, k.P.Coins do s:Rope("Trail" .. i) end
	if my.Gums then s:Free(my.Gums) end
	if s.Maw then s.Maw.In = 0 end
	s.Mine = nil
end

return Way
