--!nocheck
-- robot.luau: a robot that pilots a turret its own way (docs/design-review/piloting/PLAN.md): what a player's hands would do, for the bench,
-- pilot_tests and the films. A brain looks at the real server's monsters and says where it wants the pointer and whether it holds the button.
--   local Robot = require("./robot")
--   local think = Robot.Brain(W, obj, "Idle" | "Average" | "Perfect", seed) ; think(now, dt) -> { X, Y, Down } or nil (hands in the lap)
--   local r = Robot.On(W, obj, how, { Lag = 0.06, Seed }) -> gets on (without ManningService); r.Step(dt), r.Off(), r.Pilot
-- Average = a player who is all right at it: reacts late, aims a bit off, times it so-so.
local Robot = {}
local SEND = 1 / 20

-- the same luck every time
local function dice(seed)
	local s = (seed * 7919 + 17) % 2147483647
	return { NextNumber = function()
		s = s * 48271 % 2147483647
		return s / 2147483647
	end }
end

-- the middle of the thickest spot (r studs) among monsters, and how many are there
local function thick(list, r, skip)
	local best, bx, bz = 0, nil, nil
	for i = 1, #list, math.max(1, #list // 40) do
		local a = list[i]
		if not (skip and skip[a]) then
			local n, x, z = 0, 0, 0
			for _, b in ipairs(list) do
				if not (skip and skip[b]) then
					local dx, dz = b.Position.X - a.Position.X, b.Position.Z - a.Position.Z
					if dx * dx + dz * dz <= r * r then n, x, z = n + 1, x + b.Position.X, z + b.Position.Z end
				end
			end
			if n > best then best, bx, bz = n, x / n, z / n end
		end
	end
	return bx, bz, best
end

local Brains = {}

function Brains.SnowballRoller(W, obj, how, rng)
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local perfect = how == "Perfect"
	local yaw, look, burstAt, press, best = nil, 0, 0, false, 0
	local ballNo
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local ball = t.Steered
		local P = t.A.Pilot
		local list = t:Seen()
		if not yaw then yaw = M.Yaw(t.Front) end
		if ball and ball.No ~= ballNo then
			ballNo, best = ball.No, 0
			burstAt = now + (perfect and 60 or 2.4 + 2.2 * rng:NextNumber())
		end
		if now >= look then
			look = now + (perfect and 0.06 or 0.35)
			local x, z = ball and ball.X or t.Foot.X, ball and ball.Z or t.Foot.Z
			local near = {}
			for _, m in ipairs(list) do if not (ball and ball.Hit[m]) then table.insert(near, m) end end
			local bx, bz, n = nil, nil, 0
			if ball and perfect then
				-- the thickest spot for its way there
				local score = 0
				for i = 1, #near, math.max(1, #near // 30) do
					local a, k = near[i], 0
					for _, b in ipairs(near) do if (b.Position - a.Position).Magnitude < 6 then k += 1 end end
					local d = math.sqrt((a.Position.X - x) ^ 2 + (a.Position.Z - z) ^ 2)
					local s = k / (8 + d)
					if s > score then score, bx, bz, n = s, a.Position.X, a.Position.Z, k end
				end
			else
				bx, bz, n = thick(near, 7)
			end
			if bx then yaw = M.Yaw(W.V3(bx - x, 0, bz - z)) + (perfect and 0 or 0.35 * (rng:NextNumber() - 0.5) * 2) end
		end
		press = false
		if ball and now >= ball.From + 0.3 then
			local wide = t.A.Burst + t.A.BurstGrow * ball.Picked
			local n = #ball.In
			for _, m in ipairs(list) do
				local dx, dz = m.Position.X - ball.X, m.Position.Z - ball.Z
				if dx * dx + dz * dz <= wide * wide then n += 1 end
			end
			best = math.max(best, n)
			if perfect then press = n >= math.min(P.Full + 2, #list) and n > 0 or n >= P.Full * 0.75 and n < best - 1 else press = now >= burstAt end
		end
		return { X = M.Wrap(yaw), Y = 0, Down = press }
	end
end

-- teases the cat with the dot, back and forth over the crowd, then holds it still on the thick of them
function Brains.GiantCat(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, look, at, stay, patience = 0, 0, 0, nil, nil, 1
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, C = t.A.Pilot, t.Cat
		local list = t:Seen()
		if #list == 0 and not C then return nil end
		local cx, cz = thick(list, 9)
		if not cx then cx, cz = t.Foot.X + t.Front.X * 24, t.Foot.Z + t.Front.Z * 24 end
		cx, cz = cx - t.Foot.X, cz - t.Foot.Z
		local ready = C and C.Do == "Run" and C.Tease >= (perfect and 0.98 or patience)
		if ready then
			if not stay then
				local off = perfect and 0 or 7
				stay = { cx + off * (rng:NextNumber() - 0.5), cz + off * (rng:NextNumber() - 0.5) }
			end
			return { X = stay[1], Y = stay[2], Down = false }
		end
		if stay then
			stay, look = nil, 0
			patience = 0.45 + 0.6 * rng:NextNumber()
		end
		if C and (C.Do == "Wiggle" or C.Do == "Air") then return { X = x, Y = z, Down = false } end
		-- round and across
		if now >= look then
			look = now + (perfect and 0.22 or 0.4)
			local r = perfect and 9 or 12
			local a = rng:NextNumber() * 6.28
			x, z = cx + math.cos(a) * r, cz + math.sin(a) * r * 0.7
		end
		return { X = x, Y = z, Down = false }
	end
end

-- pats as fast as it can and points at the thickest of them; the average one is slower and stops too soon now and then
function Brains.BabyVolcano(W, obj, how, rng)
	local perfect = how == "Perfect"
	local down, nextAt, rest, look, x, z, stopAt = false, 0, 0, 0, 0, 0, 1
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local C = t.Gas
		if #t:Seen() == 0 then return down and { X = x, Y = z, Down = false } or nil end
		if now >= look then
			look = now + (perfect and 0.15 or 0.5)
			local cx, cz = thick(t:Seen(), 11)
			local off = perfect and 0 or 8
			x, z = cx - t.Foot.X + off * (rng:NextNumber() - 0.5), cz - t.Foot.Z + off * (rng:NextNumber() - 0.5)
		end
		if C and now < C.Rest then rest = math.max(rest, C.Rest) stopAt = perfect and 1 or 0.45 + 0.8 * rng:NextNumber() end
		if C and C.Air >= stopAt then rest = math.max(rest, now + 0.6) end
		if now >= nextAt and (now >= rest or down) then
			down = not down
			nextAt = now + (perfect and 0.075 or 0.08 + 0.05 * rng:NextNumber())
		end
		return { X = x, Y = z, Down = down }
	end
end

function Brains.GiantToaster(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, look, down, till = nil, nil, 0, false, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		if now >= look then
			look = now + (perfect and 0.1 or 0.5)
			local bx, bz = thick(t:Seen(), 7)
			if bx then
				local off = perfect and 0 or 7
				x, z = bx - t.Foot.X + off * (rng:NextNumber() - 0.5), bz - t.Foot.Z + off * (rng:NextNumber() - 0.5)
			end
		end
		if not x then return nil end
		if now >= till then
			down = not down
			local T, q = t.A.Pilot.Timing, 1 + t.A.Pilot.Quick * math.min(t.Row or 0, t.A.Pilot.QuickMost)
			local mid = (T.From + T.To) / 2 / q
			if down then till = now + (perfect and mid or math.max(0.2, mid + 0.3 * (rng:NextNumber() + rng:NextNumber() - 1)))
			else till = now + (perfect and 0.12 or 0.2 + 0.35 * rng:NextNumber()) end
		end
		return { X = x, Y = z, Down = down }
	end
end

function Brains.TubeMan(W, obj, how, rng)
	local perfect = how == "Perfect"
	local side, turnAt = 1, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		if now >= turnAt then
			side = -side
			local P = t.A.Pilot
			local man = W.Turret.Kit.Manned(obj)
			local skill = man and man.Pilot and man.Pilot.Skill or 0
			local swing = P.Swing + (P.SwingQuick - P.Swing) * skill
			turnAt = now + swing + (perfect and 0.1 or -0.12 + 0.75 * rng:NextNumber())
		end
		return { X = side, Y = 0, Down = false }
	end
end

-- casts at the crowd, waits till it hangs high, puts it down where most of them are
function Brains.TheFisherman(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, look, down, till, long = nil, nil, 0, false, 0, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, line = t.A.Pilot, t.Fishing
		local hangs = line and line.From and not line.Heavy
		if now >= look then
			look = now + (perfect and 0.06 or 0.45)
			local near = {}
			for _, m in ipairs(t:Seen()) do
				if not m.Gone and (not hangs or (m.Position.X - line.Ox) ^ 2 + (m.Position.Z - line.Oz) ^ 2 < (P.Reach + 4) ^ 2) then table.insert(near, m) end
			end
			local bx, bz = thick(near, P.BlastHigh * 0.8)
			if bx then
				local off = perfect and 0 or 12
				x, z = bx - t.Foot.X + off * (rng:NextNumber() - 0.5), bz - t.Foot.Z + off * (rng:NextNumber() - 0.5)
			end
		end
		if not x then return nil end
		if not down then
			if now >= till then
				down, till = true, now + 0.5
				long = perfect and P.Rise + 0.1 or 0.35 + 0.9 * rng:NextNumber()
			end
		elseif hangs and now - line.From >= long or now >= till and (not line or line.Heavy and line.Tugs >= P.Tugs) then
			down, till = false, now + (perfect and 0.1 or 0.15 + 0.35 * rng:NextNumber())
		end
		return { X = x, Y = z, Down = down }
	end
end

-- round and round; pops when many stand there and the tune is long enough
function Brains.JackInTheBox(W, obj, how, rng)
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local turned, speed, vary, down, stop, early = 0, 0, 0, false, 0, 0
	return function(now, dt)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, wind = t.A.Pilot, t.Wind
		if now >= vary then
			vary = now + 0.7
			speed = perfect and P.Fast or 1.3 + 0.9 * rng:NextNumber()
			if not perfect and rng:NextNumber() < 0.08 then stop = now + 0.9 end -- (lost for a moment)
			early = rng:NextNumber()
		end
		local on = now >= stop
		if on and not (wind and now < wind.Out) then turned += speed * (dt or 1 / 30) end
		down = not perfect and on and wind ~= nil and wind.Next > 12 and early < 0.12
		return { X = M.Round(turned * P.Studs), Y = 0, Down = down, Round = on and speed or 0 }
	end
end

-- sweeps from one bunch of monsters that aren't stung yet to the next
function Brains.HornetHive(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, gx, gz, look = nil, nil, 0, 0, 0
	return function(now, dt)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		dt = dt or 1 / 30
		local F = t.Flight
		local mx, mz = F and F.X or 0, F and F.Z or 0
		if now >= look then
			look = now + (perfect and 0.08 or 0.3 + 0.25 * rng:NextNumber())
			local best, bx, bz = 0, nil, nil
			local list = t:Seen()
			for i = 1, #list, math.max(1, #list // 40) do
				local a = list[i]
				if not F or (F.Stung[a] or 0) <= now + 0.1 then
					local n = 0
					for _, b in ipairs(list) do
						if (not F or (F.Stung[b] or 0) <= now + 0.1) and (b.Position.X - a.Position.X) ^ 2 + (b.Position.Z - a.Position.Z) ^ 2 < 25 then n += 1 end
					end
					local far = math.sqrt((a.Position.X - t.Foot.X - mx) ^ 2 + (a.Position.Z - t.Foot.Z - mz) ^ 2)
					local s = n / (6 + far)
					if s > best then best, bx, bz = s, a.Position.X - t.Foot.X, a.Position.Z - t.Foot.Z end
				end
			end
			if bx then
				local off = perfect and 0 or 6
				gx, gz = bx + off * (rng:NextNumber() - 0.5), bz + off * (rng:NextNumber() - 0.5)
				-- (on through them, not up to them)
				local d = math.max(math.sqrt((gx - mx) ^ 2 + (gz - mz) ^ 2), 1)
				gx, gz = gx + (gx - mx) / d * 3, gz + (gz - mz) / d * 3
				if not x then x, z = gx, gz end
			end
		end
		if not x then return nil end
		-- a hand goes only so fast
		local far = math.sqrt((gx - x) ^ 2 + (gz - z) ^ 2)
		local go = math.min((perfect and 85 or 32) * dt, far)
		if far > 1e-3 then x, z = x + (gx - x) / far * go, z + (gz - z) / far * go end
		return { X = x, Y = z, Down = false }
	end
end

-- a click a tongue, at the thickest bunch he hasn't just had; full: at the thickest crowd he can reach; and again as he lands
function Brains.FrogKing(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, look, down, nextClick, aimed, bounced = nil, nil, 0, false, 0, nil, nil
	local function click(now, wait) down, nextClick = true, now + wait end
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local A, P, J = t.A, t.A.Pilot, t.Jump
		local full = t.Eaten >= A.Belly - 0.01
		local kind = J and "Jump" .. J.N or full and "Full" or "Snap"
		if now >= look or kind ~= aimed then
			look, aimed = now + (perfect and 0.06 or 0.4), kind
			local near = {}
			for _, m in ipairs(t:Seen()) do
				local mx, mz = m.Position.X - t.Foot.X, m.Position.Z - t.Foot.Z
				local ok = not m.Gone
				if J then ok = ok and (mx - J.X) ^ 2 + (mz - J.Z) ^ 2 < P.Far ^ 2
				elseif full then ok = ok and mx * mx + mz * mz < (A.Leap + 4) ^ 2
				else ok = ok and (t.Had[m] or 0) <= now and m.Radius <= A.Gulp end
				if ok then table.insert(near, m) end
			end
			if #near == 0 then near = t:Seen() end
			local bx, bz = thick(near, (J or full) and A.Flop * 0.8 or P.Sticky * 0.8)
			if bx then
				local off = perfect and 0 or (J or full) and 8 or 4.5
				x, z = bx - t.Foot.X + off * (rng:NextNumber() - 0.5), bz - t.Foot.Z + off * (rng:NextNumber() - 0.5)
			end
		end
		if not x then return nil end
		if down then
			down = false
		elseif J then
			if bounced ~= J.Lands and now >= J.Lands + (perfect and -0.03 or -0.2 + 0.45 * rng:NextNumber()) then
				bounced = J.Lands
				if perfect or rng:NextNumber() < 0.6 then click(now, 0.2) end
			end
		elseif now >= nextClick and now >= (t.Busy or 0) then
			click(now, perfect and P.Every or P.Every + 0.05 + 0.4 * rng:NextNumber())
		end
		return { X = x, Y = z, Down = down }
	end
end

function Robot.Brain(W, obj, how, seed)
	if how == "Idle" then return function() return nil end end
	return assert(Brains[obj.Item.Id], "no robot can pilot " .. obj.Item.Id)(W, obj, how, dice(seed or 1))
end

-- Its hands on the real remotes: the pointer at most 20 times a second, the button as it goes down and up, all of it Lag seconds late.
function Robot.Hands(W, player, think, lag)
	local remotes = W.Remotes
	local n, last, wire, was, downAt = 0, nil, {}, false, 0
	local nextSend = 0
	return function(now, dt)
		local h = think(now, dt)
		if h then
			if h.Down ~= was then
				was = h.Down
				n += 1
				if was then downAt = now end
				table.insert(wire, { At = now + lag, Name = "ManButton", was, n, h.X, h.Y, not was and now - downAt or nil })
			end
			if now >= nextSend and (not last or last.X ~= h.X or last.Y ~= h.Y) then
				nextSend, last = now + SEND, h
				n += 1
				table.insert(wire, { At = now + lag, Name = "ManPilot", n, h.X, h.Y })
			end
		end
		while wire[1] and wire[1].At <= now do
			local e = table.remove(wire, 1)
			remotes[e.Name].OnServerEvent:Fire(player, table.unpack(e, 1, 5))
		end
	end
end

function Robot.On(W, obj, how, o)
	o = o or {}
	local Pilots = W.req("ServerScriptService/Services/PilotService")
	if not W.PilotsOn then
		W.PilotsOn = true
		Pilots:Init()
	end
	local m = { Player = obj.Owner, Obj = obj, Firing = false, FireRateMult = 1.5, DamageMult = 1.5, Pick = function() return nil, nil end }
	obj.Owner:SetAttribute("ManningRange", W.Turret:RangeOf(obj)) -- (as ManningService does)
	Pilots:Begin(m)
	assert(m.Pilot, obj.Item.Id .. " can't be piloted")
	W.Turret:SetManned(obj, m)
	local hands = Robot.Hands(W, obj.Owner, Robot.Brain(W, obj, how, o.Seed), o.Lag or 0.06)
	return {
		Pilot = m.Pilot, Man = m,
		Step = function(dt) hands(W.Clock(), dt) end,
		Off = function()
			W.Turret:SetManned(obj, nil)
			Pilots:End(m)
		end,
	}
end

return Robot
