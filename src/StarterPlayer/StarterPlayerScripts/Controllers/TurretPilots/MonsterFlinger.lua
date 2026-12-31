-- Piloting the Monster Flinger (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): throwing the hammer. Press and hold: the trunk grabs
-- the big one you look at and round it goes, faster and faster, and with it a line over the ground: the way it would fly just now. Let go as the
-- line comes over the crowd. Once round is good, twice round is wide and far, and quick to miss; after that the elephant is dizzy and lets
-- go by itself. Nobody that way: your monster goes round the world.
-- The trunk, the whirl, the line and the throw are here at once; whom it took and whom it hit comes from the server.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE, MUD = Color3.fromHex("ffffff"), Color3.fromHex("d8b48a")
local TAU = math.pi * 2

local Way = { On = {} }

function Way.Start(k)
	-- Reach = the trunk is on its way since; Swing = { H (Show.Whirl), From, Most, Yaw } it goes round; Down = what comes down, and when
	k.My = { Lift = 0, Rush = 0, Ring = 0 }
end

-- those that can be hit, and the one that would be grabbed
local function others(k, not_)
	local list = {}
	for _, m in ipairs(k:Monsters()) do
		if m.Model ~= not_ and not m.Model:GetAttribute("GoneKind") then table.insert(list, m) end
	end
	return list
end
local function biggest(k)
	local best, bestV
	for _, m in ipairs(others(k)) do
		local d = math.sqrt((m.Position.X - k.Spot.X) ^ 2 + (m.Position.Z - k.Spot.Z) ^ 2)
		if d <= k.P.Snap and not m.Model:GetAttribute("IsBoss") then
			local v = math.clamp(m.R / k.A.Normal, k.A.Small, k.A.Big) * 100 - d
			if v > (bestV or -math.huge) then best, bestV = m, v end
		end
	end
	return best
end

-- how it stands after so many seconds: the way it points, 0 to 1 of the speed, how wide it would hit
local function stand(k, sw, now: number)
	local P = k.P
	local turns = PilotMoves.Turns(now - sw.From, P.Once, P.Twice)
	local much = math.min(turns / 2, 1)
	local wide = k.A.Blast * (sw.Size or 1) * (P.Wide[1] + (P.Wide[2] - P.Wide[1]) * much)
	return PilotMath.Wrap(sw.Yaw - TAU * turns), much, wide, turns
end

local function fling(k, dizzy: boolean?)
	local P, my = k.P, k.My
	local sw = my.Swing
	my.Swing = nil
	local yaw, much, wide = stand(k, sw, k.Now)
	my.Flung = { Yaw = yaw, At = k.Now }
	if dizzy then k:Word("DIZZY!", MUD) end
	if not sw.H.M then return end -- (the trunk alone: the server says whom it slaps)
	local x, z, n = PilotMoves.Thickest(others(k, sw.H.M), k.Foot.X, k.Foot.Z, yaw, math.rad(P.Aim), k.Range, wide * 0.8)
	k.S.At = k.Now
	k:Buzz("Knock")
	if x then
		local down = k.S:Ground(x, z)
		local way = Vector3.new(x - k.Foot.X, 0, z - k.Foot.Z)
		way = way.Magnitude > 1 and way.Unit or PilotMath.Dir(yaw)
		local ends = down + way * (P.Skid[1] + (P.Skid[2] - P.Skid[1]) * much)
		local _, go = k.Show.Toss(k.S, down, k.S:Ground(ends.X, ends.Z), sw.Size or 1, P.Fly, P.Slide, much, yaw)
		my.Down = { At = k.Now + P.Fly, Go = go, Wide = wide, N = n, Much = much }
		k:Kick(-3 - 3 * much, 0, -0.4)
	else
		local _, go = k.Show.World(k.S, k.S:Ground(sw.H.From.X, sw.H.From.Z), P.World + 0.7, P.World, yaw)
		my.Down = { Go = go }
		if not dizzy then k:Word("WRONG WAY!", MUD) end
		k:Kick(2, 4, 0)
	end
end

function Way.Press(k)
	local my = k.My
	if my.Swing or my.Reach or not k.Spot then return end
	local m = biggest(k)
	my.Reach, my.Early = k.Now, nil
	k:Do("Reach", m and m.Model or false, m and m.Position or k.Spot, k.P.Grab)
	k:Kick(-1, 0, 0.2)
	k:Buzz("PlaceTick")
end

function Way.Release(k)
	local my = k.My
	if my.Swing and k.Now - my.Swing.From >= k.P.Least then fling(k) elseif my.Reach then my.Early = true end
end

---------------------------------------------------------------- what the server says
function Way.On.Reach(k) return k.Playing end

function Way.On.Whirl(k, m, from, seconds, yaw)
	local my = k.My
	my.Reach = nil
	local R = m and tonumber(m:GetAttribute("Radius"))
	my.Swing = { H = k.Show.Whirl(k.S, m, from, seconds, yaw), From = k.S.At, Most = seconds, Yaw = yaw,
		Size = R and math.clamp(R / k.A.Normal, k.A.Small, k.A.Big) or 1 }
	k:Kick(-1.6, 0, 0.3)
	k:Buzz("Light")
	return true
end

-- (mine flies already: now it goes where the server saw it come down)
function Way.On.Toss(k, _, down, ends, big, fly, slide, much, yaw)
	local my = k.My
	if my.Swing then
		my.Swing = nil
		my.Down = nil
		return false
	end
	local go = my.Down and my.Down.Go
	if not go then return true end
	if go.World then go.World, go.Fly, go.Slide = nil, fly, slide end
	go.Down, go.Ends = down, ends
	return true
end

function Way.On.World(k)
	local my = k.My
	if my.Swing then
		my.Swing = nil
		return false
	end
	return true
end

function Way.On.Crash(k, at, wide, n)
	local my = k.My
	local told = my.Told
	if not told then return false end
	told.N += n
	if not told.First then -- (where it came down: mine was shown when mine came down)
		told.First = true
		return told.Shown
	end
	my.Told = nil
	if told.N >= k.P.Good and told.Much > 0.75 then
		k:Word("STRIKE!", C.Gold, true)
		k:Sound("RevealPop", { Speed = 0.8 })
	elseif told.N >= k.P.Good then
		k:Word("BOWLED OVER!", C.Gold)
	elseif told.N == 0 then
		k:Word("GUTTER!", C.TextDim)
	end
	return false
end

function Way.On.Slap(k)
	local my = k.My
	my.Swing, my.Reach = nil, nil
	k:Kick(3, 0, -0.5)
	k:Buzz("PlaceLock")
	if k.Playing then k:Word("SLAP!", C.Gold) end
end

function Way.On.Miss(k) k.My.Reach = nil end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, PilotAim.Cam(k), k.My, k.S, k.Now
	local sw = my.Swing
	if my.Reach and now - my.Reach > 1 then my.Reach = nil end -- (what became of it got lost)
	if sw then
		if my.Early and now - sw.From >= P.Least or not k.Held and now - sw.From > 0.5 then
			my.Early = nil
			fling(k)
		elseif now - sw.From >= sw.Most then
			fling(k, true)
		end
		sw = my.Swing
	end
	my.Lift += ((sw and 1 or 0) - my.Lift) * (1 - math.exp(-5 * dt))
	local cf = PilotAim.Look(k, CAM.Lift * my.Lift)
	local far = PilotAim.Thick(k, cf, k.Spot)
	local rush = 0
	if sw then
		local yaw, much, wide, turns = stand(k, sw, now)
		rush = 0.3 + 0.7 * much
		local dir = PilotMath.Dir(yaw)
		k:Point(dir.X * k.Range * 0.5, dir.Z * k.Range * 0.5)
		-- the line: where it points, and whom that finds
		local x, z, n = PilotMoves.Thickest(others(k, sw.H.M), k.Foot.X, k.Foot.Z, yaw, math.rad(P.Aim), k.Range, wide * 0.8)
		local good = x ~= nil
		if good and not sw.Good then
			k:Sound("AssembleTick", { Volume = 0.9, Speed = 1 + 0.25 * math.floor(turns + 0.5) })
			k:Buzz("PlaceTick")
		end
		sw.Good = good
		local base = k.S:Ground(k.Foot.X, k.Foot.Z) + Vector3.new(0, 0.6, 0)
		-- (an arrow: a shaft and a head)
		local tip, w, colour, clear = k.Range * 0.72, 1.5 + 1.2 * much, good and C.Gold or WHITE, good and 0.1 or 0.4
		s:Beam("Way", base + dir * 4, base + dir * tip, w * 0.6, w, colour, clear)
		s:Beam("Tip", base + dir * tip, base + dir * (tip + 4 * w), w * 3.2, 0.05, colour, clear)
		if x then
			local at = s:Ground(x, z)
			s:Spot("Aim", at, wide, n >= P.Good * 0.6 and C.Gold or WHITE, 0.1, wide - 0.5 * far, true)
		else
			s:Spot("Aim")
		end
		-- (it pulls at you with every turn)
		k.KickR += math.sin(yaw) * 14 * much * dt
	else
		s:Beam("Way")
		s:Beam("Tip")
		s:Spot("Aim")
		if my.Flung and now - my.Flung.At < 0.15 then -- (the word about the button may come a moment after the next one about the pointer)
			local dir = PilotMath.Dir(my.Flung.Yaw)
			k:Point(dir.X * k.Range * 0.5, dir.Z * k.Range * 0.5)
		end
		local m = k.Playing and not my.Reach and biggest(k)
		if m then
			s:Spot("Who", s:Ground(m.Position.X, m.Position.Z), m.R * 1.5 + 0.4, C.Gold, 0.15, m.R * 1.5 + 0.4 - 0.35 * far, true)
		else
			s:Spot("Who", k.Spot, 2.2, WHITE, 0.45, 2.2 - 0.3 * far, true)
		end
		if not my.Reach then k:Aim(k.Spot) end
	end
	if sw or my.Reach then s:Spot("Who") end
	my.Rush += (rush - my.Rush) * (1 - math.exp(-7 * dt))
	-- mine is down
	local down = my.Down
	if down and down.At and now >= down.At then
		my.Down = nil
		my.Told = { N = 0, Much = down.Much, Shown = true }
		s.At = now
		k.Show.On.Crash(s, down.Go.Down, down.Wide, down.N)
		local hit = math.clamp(down.N / P.Good, 0, 1) * (0.4 + 0.6 * down.Much)
		k:Kick(-1.5 - 3 * hit, 0, 0.3 + 0.8 * hit)
		k:Punch(4 + 8 * hit)
		k:Buzz(hit > 0.6 and "Burst" or "PlaceLock")
	end
	return cf, CAM.Fov + 8 * my.Rush, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
end

function Way.Stop(k)
	local s, my = k.S, k.My
	s:Beam("Way")
	s:Beam("Tip")
	s:Spot("Aim")
	s:Spot("Who")
	if my.Swing then
		-- (the server lets go too, and its word will come)
		my.Swing = nil
	end
end

return Way
