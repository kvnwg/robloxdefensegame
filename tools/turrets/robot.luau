--!nocheck
-- robot.luau: a robot that pilots a turret its own way (docs/design-review/piloting/PLAN.md): what a player's hands would do, for the bench,
-- pilot_tests and the films. A brain looks at the real server's monsters and says where it wants the pointer and whether it holds the button.
--   local Robot = require("./robot")
--   local think = Robot.Brain(W, obj, "Idle" | "Average" | "Perfect", seed) ; think(now, dt) -> { X, Y, Down, Since } or nil (hands in the lap)
--     (two buttons: { X, Y, Left, Right, Since } instead of Down)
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

-- lays its coins from the thickest of them to the mouth, one after another, waits until they are in and bites
function Brains.HungryChest(W, obj, how, rng)
	local Tricks = W.req("ReplicatedStorage/Shared/Util/PilotTricks")
	local perfect = how == "Perfect"
	local down, nextAt, x, z, most, mostAt, aimed = false, 0, 0, -30, 0, 0, nil
	local full, late = 0.6, 1.5 -- (the average hand shuts it when about so many of the teeth shine, and not at the best moment)
	return function(now)
		local t = W.Acts:Get(obj)
		local P = t and t.Item.Act.Pilot
		if not t then return nil end
		local M, list = t.Maw, t:Seen()
		if down then
			down = false
			return { X = x, Y = z, Down = false }
		end
		if #list == 0 then most = 0 return nil end
		if not M then
			x, z = thick(list, 10)
			x, z = x - t.Foot.X, z - t.Foot.Z
			return { X = x + rng:NextNumber(), Y = z, Down = false }
		end
		if now < M.Open or now < nextAt then return { X = x, Y = z, Down = false } end
		local n = #t:Near(M.At, t.A.Bite)
		if n > most or #M.Coins == 0 then most, mostAt = n, now end
		local first = nil -- (who has been in there longest)
		for _, since in pairs(M.In) do first = math.min(first or since, since) end
		local laid = #M.Coins
		local c = laid >= P.Coins and (perfect and first and now - first > P.Ripe or not perfect and (n >= Tricks.Mouthful(#t:Near(M.At, P.Lure.Of), P) * full and first and now - first > late or n > 0 and n < most - 2) or now > M.Coins[laid].Down + 3)
		if laid >= P.Coins then aimed = nil end -- (that was the last one: another press would shut it)
		if aimed then -- (the ring is there: now)
			if now < aimed then return { X = x, Y = z, Down = false } end
			aimed, down = nil, true
			nextAt = now + (perfect and 0.05 or 0.25)
		elseif laid < P.Coins then
			-- from the crowd to the mouth
			-- (those it looks at first; a trail has one direction)
			local aside, front = {}, 0
			for _, m in ipairs(list) do
				local yaw = math.atan2(-(m.Position.X - M.At.X), -(m.Position.Z - M.At.Z))
				if math.cos(yaw - M.Yaw) < 0.6 then aside[m] = true else front += 1 end
			end
			local cx, cz = thick(list, 12, (laid > 0 or front > #list / 5) and front > 0 and aside or nil)
			local wx, wz = cx - t.Foot.X, cz - t.Foot.Z
			if laid == 0 and math.cos(math.atan2(-wx, -wz) - M.Yaw) < 0.75 then -- (it lies where I point)
				local w = 38 / math.sqrt(wx * wx + wz * wz + 1)
				x, z = wx * w, wz * w
				return { X = x, Y = z, Down = false }
			end
			local dx, dz = cx - M.At.X, cz - M.At.Z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < 6 then dx, dz, d = -math.sin(M.Yaw) * 30, -math.cos(M.Yaw) * 30, 30 end
			local step = math.clamp(d / (P.Coins + 0.6), t.A.Bite + 2, P.Lure.R - 2)
			local far = math.max(math.min(d, step * (P.Coins - laid)), t.A.Bite + 2)
			local off = perfect and 0 or 9
			x = M.At.X + dx / d * far - t.Foot.X + off * (rng:NextNumber() - 0.5)
			z = M.At.Z + dz / d * far - t.Foot.Z + off * (rng:NextNumber() - 0.5)
			aimed = now + (perfect and 0.17 or 0.25)
		elseif c then
			most, full, late = 0, 0.4 + 0.45 * rng:NextNumber(), 0.6 + 2.6 * rng:NextNumber()
			nextAt = now + 0.2
			down = true
		end
		return { X = x, Y = z, Down = down }
	end
end

-- watches the ball roll along the flipper and flips when it points at the most of them; the average one is early or late, or asleep
function Brains.PinballCannon(W, obj, how, rng)
	local Table = W.req("ReplicatedStorage/Shared/Util/PinTable")
	local perfect = how == "Perfect"
	local plan, down, yaw, since = {}, { 0, 0 }, nil, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local C, P, list = t.Pin, t.A.Pilot, t:Seen()
		if not C then
			if #list == 0 then return nil end
			local x, z = thick(list, 14)
			yaw = math.atan2(-(x - t.Foot.X), -(z - t.Foot.Z)) + 0.02 * rng:NextNumber()
			return { X = yaw, Y = 0, Left = now % 0.5 < 0.1, Right = false } -- (a flip, and the table comes)
		end
		-- (hardly anybody on this side: the table over there)
		local x, z = thick(list, 14)
		if x then
			local want = math.atan2(-(x - t.Foot.X), -(z - t.Foot.Z))
			if math.cos(want - C.T.Yaw) >= math.cos(math.rad(P.Turn + 12)) then since, yaw = now, C.T.Yaw elseif now - since > 1.5 and #C.Balls == 0 then yaw = want end
		end
		for _, b in ipairs(C.Balls) do
			local F = b.Fall
			local s = now - b.Drop
			if F.On and s >= F.On and s <= F.Off then
				local mine = plan[F]
				-- (the perfect one looks at the line all the way)
				if not mine or perfect then
					local _, _, _, now_ = Table.At(C.T, F, s)
					local from = mine and now_ or F.U
					local best, at = -1, 0.5
					for i = 0, 10 do
						local u = from + (1 - from) * i / 11.5
						local bx, bv = Table.On(C.T, F.Side, u)
						local n = Table.Meets(C.T, Table.Way(C.T, bx, bv, Table.Aim(F.Side, u)), list, P.Near)
						if n > best then best, at = n, u end
					end
					if not perfect then
						at = math.clamp(at + 0.5 * (rng:NextNumber() - 0.5), F.U + 0.05, 0.97)
						if rng:NextNumber() < 0.14 then at = 9 end
					end
					mine = at
					plan[F] = at
				end
				local _, _, _, u = Table.At(C.T, F, s)
				if u and u >= mine then down[F.Side] = now + 0.09 end
			end
		end
		return { X = yaw or C.T.Yaw, Y = 0, Left = now < down[1], Right = now < down[2], Since = now - C.T0 }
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

-- backs up until the ring lies at the near edge of the thickest crowd
function Brains.RockGoat(W, obj, how, rng)
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local perfect = how == "Perfect"
	local yaw, look, down, till, hold = nil, 0, false, 0, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P = t.A.Pilot
		if now >= look then
			look = now + (perfect and 0.1 or 0.4)
			-- the way with the most of them on it: far ones get a bigger boulder
			local list, best = t:Seen(), 0
			for i = 1, #list, math.max(1, #list // 24) do
				local a = list[i].Position
				local dx, dz = a.X - t.Foot.X, a.Z - t.Foot.Z
				local d = math.sqrt(dx * dx + dz * dz)
				local u = math.clamp((d - 2 - P.Near) / (t.Range - P.Near), 0, 1)
				if d > 1 then
					local n, r, roll = 0, P.Radius + (P.RadiusMost - P.Radius) * u, P.Roll + (P.RollMost - P.Roll) * u
					for _, b in ipairs(list) do
						local ex, ez = b.Position.X - t.Foot.X, b.Position.Z - t.Foot.Z
						local on, off = (ex * dx + ez * dz) / d, math.abs(ex * dz - ez * dx) / d
						if on > d - 3 and on < d + roll and off < r + b.Radius then n += 1 end
					end
					if n > best then
						best, hold = n, u * P.RunUp
						yaw = M.Yaw(W.V3(dx, 0, dz)) + (perfect and 0 or 0.3 * (rng:NextNumber() - 0.5))
						if not perfect then hold += 0.7 * (rng:NextNumber() - 0.5) end
					end
				end
			end
		end
		if not yaw then return nil end
		if down then
			if now >= till + math.max(hold, 0.1) then down, till = false, now + P.Next + (perfect and 0.05 or 0.1 + 0.4 * rng:NextNumber()) end
		elseif now >= till then
			down, till = true, now
		end
		return { X = yaw, Y = 0, Down = down }
	end
end

-- pool: which one to hit, and on which side of it, so that it flies into the thickest of the others
function Brains.SpringGlove(W, obj, how, rng)
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local perfect = how == "Perfect"
	local yaw, look, nextAt, upAt = nil, 0, 0, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P = t.A.Pilot
		if now >= look then
			look = now + (perfect and 0.05 or 0.45)
			local list, best = t:Seen(), -1
			-- (an average one just goes for the crowd: the side it hits them on is luck)
			local x, z = nil, nil
			if not perfect then x, z = thick(list, 7) end
			if x then yaw = M.Yaw(W.V3(x - t.Foot.X, 0, z - t.Foot.Z)) end
			for i = 1, perfect and #list or 0, math.max(1, #list // 20) do
				local a = list[i]
				local dx, dz = a.Position.X - t.Foot.X, a.Position.Z - t.Foot.Z
				local d = math.sqrt(dx * dx + dz * dz)
				for s = -0.8, 0.8, 0.4 do
					local want = M.Yaw(W.V3(dx, 0, dz)) + math.atan2(s * a.Radius, math.max(d, 1))
					local dir = M.Dir(want)
					local m, side = M.First(list, t.Foot.X, t.Foot.Z, dir, t.Range, P.Slack)
					if m then
						local way, n = M.Carom(dir, side, P.Side), 0
						local far = m.Radius >= P.Heavy and 0 or P.Throw
						local x, z = m.Position.X + way.X * far, m.Position.Z + way.Z * far
						if far == 0 then n = 3 end
						for _, b in ipairs(list) do
							if b ~= m and (b.Position.X - x) ^ 2 + (b.Position.Z - z) ^ 2 <= (P.Crash + b.Radius) ^ 2 then n += 1 end
						end
						if n > best then best, yaw = n, want end
					end
				end
			end
			if yaw and not perfect then yaw += 0.35 * (rng:NextNumber() - 0.5) end
		end
		if not yaw then return nil end
		if now >= nextAt and #t:Seen() > 0 then
			nextAt, upAt = now + P.Next + (perfect and 0.02 or 0.35 * rng:NextNumber()), now + 0.08
		end
		return { X = yaw, Y = 0, Down = now < upAt }
	end
end

-- greed: the trap goes where they are about to be; an average one lets go too soon or too late
function Brains.Mousetrap(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, look, down, since, best, hold, nextAt = nil, nil, 0, false, 0, 0, 0, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P = t.A.Pilot
		if now >= look and not down then
			look = now + (perfect and 0.1 or 0.4)
			local bx, bz = thick(t:Seen(), P.Radius + 1)
			if bx then
				local off = perfect and 0 or 11
				x, z = bx - t.Foot.X + off * (rng:NextNumber() - 0.5), bz - t.Foot.Z + off * (rng:NextNumber() - 0.5)
			end
		end
		if not x then return nil end
		if down then
			local trap = t.Trap and t.Trap.By and t.Trap
			local n = trap and now >= trap.Down and #t:Near(trap.At, P.Radius) or 0
			best = math.max(best, n)
			local enough = n >= P.Full or trap and trap.Cheese < 0.12 or n < best
			if perfect and (now - since > 0.35 and enough or now - since > 1.5) or not perfect and now - since > hold then
				down, nextAt = false, now + (perfect and 0.1 or 0.2 + 0.4 * rng:NextNumber())
			end
		elseif now >= nextAt and #t:Seen() > 0 then
			down, since, best, hold = true, now, 0, 0.3 + 1.8 * rng:NextNumber()
		end
		return { X = x, Y = z, Down = down }
	end
end

-- a tower of logs: a press as the one on the hook comes past the middle; an average one is up to 0.15 s off
function Brains.LogRoller(W, obj, how, rng)
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local perfect = how == "Perfect"
	local yaw, look, upAt, hung, at = nil, 0, 0, nil, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P = t.A.Pilot
		if now >= look then
			look = now + (perfect and 0.15 or 0.5)
			local x, z = thick(t:Seen(), 8)
			if x then yaw = M.Yaw(W.V3(x - t.Foot.X, 0, z - t.Foot.Z)) + (perfect and 0 or 0.3 * (rng:NextNumber() - 0.5)) end
		end
		if not yaw then return nil end
		if not t.Hung then return { X = yaw, Y = 0, Down = now % 1 < 0.1 } end -- (the first press wakes the crane)
		if t.Hung ~= hung then
			hung = t.Hung
			local n = #t.Pile + 1
			local round = P.Swing[1] + (P.Swing[2] - P.Swing[1]) * (n - 1) / (P.Logs - 1)
			at = round * (perfect and 0.25 or 0.25 + (rng:NextNumber() < 0.4 and 0.5 or 0)) + (perfect and 0.01 or 0.16) * (rng:NextNumber() + rng:NextNumber() - 1)
		end
		local since = now - t.Hung
		if not t.Goes and since >= at and now > upAt then upAt = now + 0.08 end
		return { X = yaw, Y = 0, Down = now < upAt, Since = since }
	end
end

-- keeps the fire: lets go when it is hot enough; an average one is late both ways and doesn't always follow the crowd
function Brains.PopcornPot(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, look, down, nextAt, lo, hi = nil, nil, 0, false, 0, 0.63, 0.7
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P = t.A.Pilot
		if now >= look then
			look = now + (perfect and 0.12 or 0.6)
			local bx, bz = thick(t:Seen(), 6)
			if bx then
				local off = perfect and 0 or 7
				x, z = bx - t.Foot.X + off * (rng:NextNumber() - 0.5), bz - t.Foot.Z + off * (rng:NextNumber() - 0.5)
			end
		end
		if not x then return nil end
		local heat = t.Heat or P.After
		if now >= nextAt and (down and heat > hi or not down and heat < lo) then
			down, nextAt = not down, now + (perfect and 0.05 or 0.25)
			if not perfect then lo, hi = 0.35 + 0.35 * rng:NextNumber(), 0.62 + 0.28 * rng:NextNumber() end
		end
		return { X = x, Y = z, Down = down }
	end
end

-- joins the dots: the next banana where most of them are on the way there; an average one looks at few places and is late now and then
function Brains.BananaMonkey(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, nextAt, down, had, late = nil, nil, 0, false, nil, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, S = t.A.Pilot, t.Surf
		if down then
			down, nextAt = false, now + (perfect and 0.15 or 0.25)
		elseif now >= nextAt then
			local from
			if not S then
				local bx, bz = thick(t:Seen(), P.Splat + 1)
				if bx then x, z, down = bx - t.Foot.X, bz - t.Foot.Z, true end
			elseif S.Phase ~= "Home" and #S.Queue == 0 then
				if had ~= S.N .. S.Phase then had, late = S.N .. S.Phase, now + (perfect and 0 or (S.Phase == "Out" and 0.9 or 0.35) * rng:NextNumber()) end
				if S.Phase == "Out" and now >= late or S.Phase ~= "Out" and S.Till - now < (perfect and 0.3 or 0.1) and now >= late then
					from = S.Way and S.Phase ~= "Out" and S.Way[#S.Way] or S.At
				end
			end
			if from then
				local best = -1
				for i = 1, perfect and 32 or 5 do
					local a, r = rng:NextNumber() * 6.28, 9 + 9 * rng:NextNumber()
					local to = from + W.V3(math.cos(a) * r, 0, math.sin(a) * r)
					local n = (to - t.Foot).Magnitude < t.Range and (t.Range > 0) and #t:Along(from, to, P.Wide) or -1
					if n > best then best, x, z, down = n, to.X - t.Foot.X, to.Z - t.Foot.Z, true end
				end
			end
		end
		if not x then return nil end
		return { X = x, Y = z, Down = down }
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
-- Dice Thrower: shakes a moment, throws into the thickest crowd; then pushes the best side it can see up (the perfect one knows that two opposite sides
-- make seven, and finds the shortest way to a six; the average one looks at what faces it, and pushes once or twice)
function Brains.DiceThrower(W, obj, how, rng)
	local DieRoll = W.req("ReplicatedStorage/Shared/Util/DieRoll")
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local perfect = how == "Perfect"
	local x, z, upAt, downAt, L0, look, side, off = nil, nil, nil, 0, nil, 0, nil, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local C, list = t.Toss, t:Seen()
		local P = t.Item.Act.Pilot
		local L = C and C.L
		if L and now <= DieRoll.Over(L, P) then
			local rest = DieRoll.Rest(L)
			if L ~= L0 then L0, look, side = L, rest + (perfect and -0.12 or 0.18 + 0.25 * rng:NextNumber()), nil end
			local cx, cz = DieRoll.At(L, now)
			local d = M.Dir(L.Yaw)
			local function hand(n) -- where the hand is for that side
				local a, b = n == 1 and 1 or n == 3 and -1 or 0, n == 2 and 1 or n == 4 and -1 or 0
				return cx + (d.X * a - d.Z * b) * 5, cz + (d.Z * a + d.X * b) * 5
			end
			if now < look then
				local hx, hz = hand(3)
				return { X = hx, Y = hz, Down = false, Since = now - L.T0 }
			end
			local b = L.Tips[#L.Tips]
			local sides = DieRoll.Sides(b.Top, b.North)
			if not side then
				local best = perfect and -1 or b.Top
				for n = 1, 4 do
					local worth = DieRoll.Can(L, P, n) and sides[n] or -9
					if perfect and worth > 0 and worth < 6 and #L.Tips - P.Rolls < P.Tips - 1 then -- (one more push from there)
						local tt, nn = DieRoll.After(b.Top, b.North, n)
						for _, w in ipairs(DieRoll.Sides(tt, nn)) do worth = math.max(worth, w - 0.5) end
					end
					if not perfect and (n == 1 or n == (P.Skew > 0 and 2 or 4)) then worth = 0 end -- (it doesn't see those)
					if worth > best then best, side = worth, n end
				end
				downAt = now + (perfect and 0.05 or 0.16)
				if not perfect and (b.Top >= 5 or rng:NextNumber() < 0.12) then side = nil look = now + 9 return { X = x, Y = z, Down = false, Since = now - L.T0 } end
			end
			if not side then return { X = x, Y = z, Down = false, Since = now - L.T0 } end
			local hx, hz = hand(side)
			local down = now >= downAt
			if down then look, side = math.max(now, rest) + P.Tip + (perfect and -0.08 or 0.22 + 0.2 * rng:NextNumber()), nil end
			return { X = hx, Y = hz, Down = down, Since = now - L.T0 }
		end
		if #list == 0 then return nil end
		if not upAt then
			x, z = thick(list, 11)
			local wide = perfect and 0 or 7
			x, z = x - t.Foot.X + wide * (rng:NextNumber() - 0.5), z - t.Foot.Z + wide * (rng:NextNumber() - 0.5)
			upAt = now + (perfect and 0.3 or 0.45 + 0.3 * rng:NextNumber())
		end
		if now >= upAt then
			upAt = nil
			return { X = x, Y = z, Down = false, Since = L and now - L.T0 or nil }
		end
		return { X = x, Y = z, Down = now > upAt - (perfect and 0.2 or 0.3), Since = L and now - L.T0 or nil }
	end
end

-- Party Cake: over the nearest ones that have no hat yet, while it holds; lets go when the stack is empty (the average one: when it thinks so)
function Brains.PartyCake(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, gx, gz, look, down, wait, quit = nil, nil, 0, 0, 0, false, 0, nil
	return function(now, dt)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		dt = dt or 1 / 30
		local C, list = t.Party, t:Seen()
		if #list == 0 and not down then return nil end
		if not C then
			local hx, hz = thick(list, 9)
			x, z = hx - t.Foot.X, hz - t.Foot.Z
			return { X = x, Y = z, Down = false }
		end
		local P, L = t.Item.Act.Pilot, C.L
		if now >= look then
			look = now + (perfect and 0.05 or 0.22 + 0.2 * rng:NextNumber())
			local best, bx, bz = -math.huge, nil, nil
			for i = 1, #list, math.max(1, #list // 50) do
				local a = list[i]
				if (L.On[a] or 0) < (a.Data.IsBoss and P.Wears.Boss or a.Elite and P.Wears.Elite or 1) then
					local n = 0
					for _, b in ipairs(list) do
						if not L.On[b] and (b.Position.X - a.Position.X) ^ 2 + (b.Position.Z - a.Position.Z) ^ 2 < 36 then n += 1 end
					end
					local s = math.min(n, 5) / (5 + math.sqrt((a.Position.X - t.Foot.X - (x or 0)) ^ 2 + (a.Position.Z - t.Foot.Z - (z or 0)) ^ 2))
					if s > best then best, bx, bz = s, a.Position.X - t.Foot.X, a.Position.Z - t.Foot.Z end
				end
			end
			if bx then
				local off = perfect and 0 or 6
				gx, gz = bx + off * (rng:NextNumber() - 0.5), bz + off * (rng:NextNumber() - 0.5)
				if not x then x, z = gx, gz end
			end
			C.None = not bx
		end
		if not x then return nil end
		local far = math.sqrt((gx - x) ^ 2 + (gz - z) ^ 2)
		local go = math.min((perfect and 80 or 34) * dt, far)
		if far > 1e-3 then x, z = x + (gx - x) / far * go, z + (gz - z) / far * go end
		if down then
			quit = quit or (perfect and 1 or 0.6 + 0.4 * rng:NextNumber()) * L.N
			local full = #L.Given >= quit
			if full or C.None and #L.Given > 0 or L.First and now > L.First + P.Burn - (perfect and 0.2 or 0.9 * rng:NextNumber()) then
				down, quit = false, nil
				wait = now + (perfect and 0.12 or 0.35)
			end
		elseif now >= wait and #list > 0 then
			down = true
		end
		return { X = x, Y = z, Down = down }
	end
end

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

-- grabs one at the crowd and lets go as the line comes over the thick of the others: the second time round, or the first
function Brains.MonsterFlinger(W, obj, how, rng)
	local M, Math = W.req("ReplicatedStorage/Shared/Util/PilotMoves"), W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local perfect = how == "Perfect"
	local x, z, look, down, till, swing, go = nil, nil, 0, false, 0, nil, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, sw = t.A.Pilot, t.Swing
		if now >= look then
			look = now + (perfect and 0.06 or 0.4)
			local near = {}
			for _, m in ipairs(t:Seen()) do if not m.Gone and (t.Had[m] or 0) <= now then table.insert(near, m) end end
			local bx, bz = thick(#near > 0 and near or t:Seen(), 6)
			if bx then x, z = bx - t.Foot.X, bz - t.Foot.Z end
		end
		if not x then return nil end
		if sw and sw.From then
			if swing ~= sw then
				-- when does the line come by?
				swing = sw
				local list = {}
				for _, m in ipairs(t:Seen()) do if m ~= sw.On and not m.Gone then table.insert(list, m) end end
				local wx, wz = M.Thickest(list, t.Foot.X, t.Foot.Z, 0, math.pi, t.Range, t.A.Blast)
				local want = Math.Yaw(sw.Heavy and sw.Heavy.Position - t.Foot or W.V3((wx or 0) - t.Foot.X, 0, (wz or -20) - t.Foot.Z))
				local passes, was = {}, nil
				for i = 0, sw.Most * 100 do
					local off = Math.Wrap(sw.Yaw - 2 * math.pi * M.Turns(i / 100, P.Once, P.Twice) - want)
					if was and was > 0 and off <= 0 and was < 1 and i / 100 >= P.Least then table.insert(passes, i / 100) end
					was = off
				end
				local n = perfect and #passes or rng:NextNumber() < 0.5 and 1 or #passes
				go = sw.From + (passes[n] or P.Least) + (perfect and 0 or 0.17 * (rng:NextNumber() - 0.5) + 0.02)
			end
			local yaw = sw.Yaw - 2 * math.pi * M.Turns(now - sw.From, P.Once, P.Twice)
			if now >= go then
				if down then down, till = false, now + (perfect and 0.05 or 0.1 + 0.3 * rng:NextNumber()) end
			end
			local d = Math.Dir(yaw)
			return { X = d.X * t.Range * 0.5, Y = d.Z * t.Range * 0.5, Down = down, Look = { x, z } }
		end
		if down and not sw and now >= till then down, till = false, now + 0.1 elseif not down and not sw and now >= till then down, till = true, now + 0.6 end
		return { X = x, Y = z, Down = down }
	end
end

-- sweeps up what lies about, the thickest heap first, then over to the crowd and lets go
function Brains.JunkCannon(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, gx, gz, look, down, enough, most, upAt, aimed = 0, 0, nil, nil, 0, false, 11, 2.4, 0, false
	return function(now, dt)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		dt = dt or 1 / 30
		local P, L = t.A.Pilot, t.Heap
		if not L then return { X = 0.1 * rng:NextNumber(), Y = -20, Down = false } end
		local n = #L.In
		local full = n >= enough or L.First and now - L.First > most
		if now >= look then
			look = now + (perfect and 0.05 or 0.18)
			local list = {}
			if not full then
				for i = 1, P.Pieces do
					if not L[i].In and now >= L[i].From - (perfect and 0.5 or 0) then table.insert(list, { Position = W.V3(L[i].X, 0, L[i].Z) }) end
				end
			end
			aimed = #list == 0 and n > (perfect and 7 or 0) or full
			if aimed then
				list = t:Seen()
				local bx, bz = thick(list, 8)
				if bx then gx, gz = bx - t.Foot.X, bz - t.Foot.Z end
			else
				-- the heap that is worth the way
				local best
				for _, a in ipairs(list) do
					local m = 0
					for _, b in ipairs(list) do if (b.Position - a.Position).Magnitude < P.Nozzle then m += 1 end end
					local far = math.sqrt((a.Position.X - t.Foot.X - x) ^ 2 + (a.Position.Z - t.Foot.Z - z) ^ 2)
					local s = m / (8 + math.max(far - P.Nozzle, 0))
					if s > (best or 0) then best, gx, gz = s, a.Position.X - t.Foot.X, a.Position.Z - t.Foot.Z end
				end
			end
			if gx and not perfect then gx, gz = gx + 4 * (rng:NextNumber() - 0.5), gz + 4 * (rng:NextNumber() - 0.5) end
		end
		if not gx then return nil end
		local far = math.sqrt((gx - x) ^ 2 + (gz - z) ^ 2)
		local go = math.min((perfect and 80 or 38) * dt, far)
		if far > 1e-3 then x, z = x + (gx - x) / far * go, z + (gz - z) / far * go end
		if down and aimed and n > 0 and far < (perfect and 1.5 or 4) and #t:Seen() > 0 then
			down, aimed, look, upAt = false, false, 0, now + (perfect and 0.1 or 0.15 + 0.3 * rng:NextNumber())
			enough, most = perfect and 11 or 4 + math.floor(6 * rng:NextNumber()), perfect and 2.4 or 1.2 + 1.8 * rng:NextNumber()
		elseif not down and now >= upAt then
			down = true
		end
		return { X = x, Y = z, Down = down }
	end
end

-- throws it on as soon as somebody has it, and always to the thickest of those who haven't had it; or a while later, to anybody
function Brains.HotPotato(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, at, down, click, who = nil, nil, nil, false, nil, nil
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, R = t.A.Pilot, t.Rally
		local step = R and R.No .. "." .. R.N or "none"
		if down then
			down = false
			return { X = x, Y = z, Down = false }
		end
		if step ~= at or not who or who.Health <= 0 then
			at, who = step, nil
			local list, fresh = R and t:Near(R.At, P.Reach) or t:Seen(), {}
			for _, m in ipairs(list) do if m.Health > 0 and not (R and (m == R.M or R.Had[m])) then table.insert(fresh, m) end end
			if #fresh == 0 then fresh = list end
			if #fresh > 0 then
				who = fresh[1 + math.floor(rng:NextNumber() * #fresh * 0.999)]
				if perfect then
					local bx, bz = thick(fresh, 9)
					local best
					for _, m in ipairs(fresh) do
						local d = (m.Position.X - bx) ^ 2 + (m.Position.Z - bz) ^ 2
						if d < (best or math.huge) then who, best = m, d end
					end
				end
			end
			click = now + (perfect and 0.14 or 0.28 + 0.55 * rng:NextNumber() + (rng:NextNumber() < 0.08 and 1 or 0))
		end
		if who then
			local off = perfect and 0 or 1.5
			x, z = who.Position.X - t.Foot.X + off * (rng:NextNumber() - 0.5), who.Position.Z - t.Foot.Z + off * (rng:NextNumber() - 0.5)
		end
		if not x then return nil end
		if click and now >= click then down, click = true, not R and now + 0.6 or nil end
		return { X = x, Y = z, Down = down }
	end
end

-- taps on the beat with the light on the thickest place; or a little beside it, and sometimes not at all
function Brains.DiscoBall(W, obj, how, rng)
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local BPS = W.req("ReplicatedStorage/Shared/Data/TurretShow").Held.BeatsPerSecond
	local perfect = how == "Perfect"
	local x, z, look, down, beat, off = nil, nil, 0, false, nil, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P = t.A.Pilot
		if now >= look then
			look = now + (perfect and 0.15 or 0.6)
			local bx, bz = thick(t:Seen(), P.Flash)
			if bx then
				local o = perfect and 0 or 9
				x, z = bx - t.Foot.X + o * (rng:NextNumber() - 0.5), bz - t.Foot.Z + o * (rng:NextNumber() - 0.5)
			end
		end
		if not x then return nil end
		local hear = now + 1e6 -- (the server's time: harness.luau)
		if down then
			down = false
		else
			if not beat then
				local _, n = M.OffBeat(hear, BPS)
				beat = n + 1
			end
			if hear >= beat / BPS + off then
				down = perfect or rng:NextNumber() > 0.1
				beat += 1
				off = perfect and -0.01 or 0.07 * (rng:NextNumber() + rng:NextNumber() + rng:NextNumber() - 1.5) / 0.5
				if hear >= beat / BPS + off then beat = nil end
			end
		end
		return { X = x, Y = z, Down = down }
	end
end

-- runs over the keys: on to the one with the most on it that has rested, and with all pipes lit over the whole keyboard in one go. Average: slower
-- hands, looks up too seldom, doesn't always see that the pipes are lit
-- (swings the storm through them to the next thing; an average hand is late, a bit off, and now and then forgets what it wanted there)
function Brains.TornadoJar(W, obj, how, rng)
	local perfect = how == "Perfect"
	local look, gx, gz, X, Z = 0, 0, 0, nil, nil
	return function(now, dt)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, F, list = t.A.Pilot, t.Storm, t:Seen()
		if not X then X, Z = t.Front.X * 14, t.Front.Z * 14 end
		if #list == 0 then return nil end
		if now >= look then
			look = now + (perfect and 0.06 or 0.42 + 0.3 * rng:NextNumber())
			local bx, bz = thick(list, 8)
			bx, bz = bx - t.Foot.X, bz - t.Foot.Z
			local x, z = F and F.X or X, F and F.Z or Z
			gx, gz = bx, bz
			if F and F.Thing and (perfect or rng:NextNumber() > 0.12) then
				-- (right through the thick of them, if that is on the way)
				local dx, dz = F.Thing.X - x, F.Thing.Z - z
				local far = math.max(math.sqrt(dx * dx + dz * dz), 1e-3)
				local on = ((bx - x) * dx + (bz - z) * dz) / far
				if not (perfect and on > 7 and on < far - 5) then gx, gz = F.Thing.X + dx / far * 5, F.Thing.Z + dz / far * 5 end
			elseif perfect or F and F.Full then
				local dx, dz = bx - x, bz - z
				local far = math.max(math.sqrt(dx * dx + dz * dz), 1e-3)
				gx, gz = bx + dx / far * 6, bz + dz / far * 6
			end
			if not perfect then gx, gz = gx + (rng:NextNumber() - 0.5) * 7, gz + (rng:NextNumber() - 0.5) * 7 end
		end
		local dx, dz = gx - X, gz - Z
		local far = math.sqrt(dx * dx + dz * dz)
		local go = math.min((perfect and 90 or 55) * dt / math.max(far, 1e-3), 1)
		X, Z = X + dx * go, Z + dz * go
		return { X = X + 0.5 * math.sin(now * 3), Y = Z + 0.5 * math.cos(now * 3) }
	end
end

-- the egg: leans against the way it goes over; the dragon: turns to the thick of them, breathes over them, on out and round again
function Brains.DragonEgg(W, obj, how, rng)
	local M, Moves = W.req("ReplicatedStorage/Shared/Util/PilotMath"), W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local L, kick, seen, down, tap = { A = 0, V = 0 }, 0, {}, nil, 0
	local F, want, look, blow, air, off, dry = nil, 0, 0, false, 9, 0, 0
	local function egg(t, now, dt, k)
		local E = t.A.Pilot.Egg
		if k then -- (the real one tips: lean against that)
			if k.My.Down then return { X = 0, Y = 0, Down = false } end
			return { X = perfect and 1.2 * math.sin(now * 1.3) or 5 * math.sin(now * 1.7), Y = 0, Down = not perfect and now % 1.9 < 0.15 }
		end
		if down then
			if now >= down then down, L.A, L.V, kick = nil, 0, 0, now + E.Kicks[1] end
			return { X = L.A * E.Studs, Y = 0, Down = false }
		end
		-- (what it sees is a moment old)
		table.insert(seen, { now, L.A, L.V })
		local late = perfect and 0.1 or 0.3
		while #seen > 1 and seen[2][1] <= now - late do table.remove(seen, 1) end
		local a, v = seen[1][2], seen[1][3]
		local hand = -(perfect and 9 * a + 4.5 * v or 6.5 * a + 2.6 * v) / E.Hand * dt
		if not perfect then hand *= 0.6 + 0.8 * rng:NextNumber() end
		Moves.Balance(L, hand, dt, E)
		if now >= kick then
			kick = now + E.Kicks[1] + (E.Kicks[2] - E.Kicks[1]) * rng:NextNumber()
			L.V += (E.Kick[1] + (E.Kick[2] - E.Kick[1]) * rng:NextNumber()) * (rng:NextNumber() < 0.5 and -1 or 1)
		end
		if math.abs(L.A) >= E.Over then
			L.A = math.sign(L.A) * E.Over * 1.03
			down = now + E.Up
		end
		if not perfect and tap < now then tap = now + 1.4 + 2 * rng:NextNumber() end
		-- (a hand is never quite still)
		return { X = L.A * E.Studs + 0.3 * math.sin(now * 9), Y = 0, Down = not perfect and tap - now < 0.15 }
	end
	return function(now, dt, k)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local list = t:Seen()
		if t.Form == 0 or k and k.My.Egg then
			if #list == 0 then return nil end
			return egg(t, now, dt, k)
		end
		local R, f = t.A.Pilot.Ride, t.A.Forms[t.Form]
		local K = t.K
		if #list == 0 then
			F = nil
			return nil
		end
		local sx, sz = K and K.At and K.At.X - t.Foot.X or 0, K and K.At and K.At.Z - t.Foot.Z or 0
		if not F then
			F = { X = sx, Z = sz, Yaw = M.Yaw(t.Front), Turn = 0 }
			want = F.Yaw
		elseif (F.X - sx) ^ 2 + (F.Z - sz) ^ 2 > 36 and K then
			F.X, F.Z, F.Yaw = sx, sz, M.Yaw(K.Dir)
		end
		if k and k.My.F then F, air = table.clone(k.My.F), k.My.Air end
		local dir = M.Dir(F.Yaw)
		local reach, near = Moves.Dive(F, blow, f.Size, k and 0 or dt, R), R.Near[1] + R.Near[2] * f.Size
		local breath = f.Long / R.Air
		if now >= look then
			look = now + (perfect and 0.05 or 0.3 + 0.3 * rng:NextNumber())
			local bx, bz = thick(list, f.Wide)
			local dx, dz = bx - t.Foot.X - F.X, bz - t.Foot.Z - F.Z
			local far = math.sqrt(dx * dx + dz * dz)
			-- (too near to turn to them: on out first)
			if far > near + 5 or far > 4 and math.abs(M.Wrap(math.atan2(-dx, -dz) - F.Yaw)) < 0.5 then
				want = math.atan2(-dx, -dz)
				if not perfect then want += (rng:NextNumber() - 0.5) * 0.45 end
			end
			-- how many lie under its fire now, and a little farther on
			local n = 0
			for _, m in ipairs(list) do
				local x, z = m.Position.X - t.Foot.X - F.X, m.Position.Z - t.Foot.Z - F.Z
				local on, by = x * dir.X + z * dir.Z, math.abs(x * dir.Z - z * dir.X)
				if by < f.Wide / 2 + m.Radius and on > near and on < reach + (blow and 14 or 6) then n += 1 end
			end
			if n > 0 then dry = now end
			local ripe = air > breath * (perfect and 0.8 or 0.55)
			if not blow and ripe and n >= math.min(3, #list) then
				blow = true
			elseif blow and (now - dry > (perfect and 0.1 or 0.6) or air <= 0) then
				blow = false
			end
		end
		air = blow and math.max(air - dt, 0) or math.min(air + R.Refill * dt, breath)
		Moves.Fly(F, want, dt, blow and R.Swoop or R.Speed, R, t.Range)
		dir = M.Dir(want)
		return { X = F.X, Y = F.Z, Down = blow, Yaw = want }
	end
end

function Brains.HauntedOrgan(W, obj, how, rng)
	local M, Moves = W.req("ReplicatedStorage/Shared/Util/PilotMath"), W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local f, goal, yaw, wantYaw, look, wait, sweep = 3.5, 3.5, nil, nil, 0, 0, nil
	local rested = {}
	return function(now, dt)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P = t.A.Pilot
		local E, k = P.Edges, t.Range / t.A.Range
		if now >= look then
			look = now + (perfect and 0.12 or 0.7)
			local list = t:Seen()
			local far = {}
			for _, m in ipairs(list) do if (m.Position.X - t.Foot.X) ^ 2 + (m.Position.Z - t.Foot.Z) ^ 2 > 144 then table.insert(far, m) end end
			local bx, bz = thick(far, 9)
			if not bx then return nil end
			wantYaw = M.Yaw(W.V3(bx - t.Foot.X, 0, bz - t.Foot.Z)) + (perfect and 0 or 0.16 * (rng:NextNumber() - 0.5))
			yaw = yaw or wantYaw
			if not sweep and now >= wait then
				if t.Desk and t.Desk.Air >= P.Pipes and (perfect or rng:NextNumber() < 0.5) then
					sweep = { f > 3.5 and 6.9 or 0.1, f > 3.5 and 0.1 or 6.9 }
				else
					local best, most = nil, 0
					for i = 1, 7 do
						local n = #Moves.OnSlab(list, t.Foot.X, t.Foot.Z, wantYaw, E[i] * k, E[i + 1] * k, P.Half[1] + (P.Half[2] - P.Half[1]) * (i - 1) / 6)
						n *= (now - (rested[i] or -9) >= P.Fresh and 1 or perfect and 0.1 or 0.3) * (1 - 0.05 * math.abs(i - 0.5 - f)) * (perfect and 1 or 0.6 + 0.8 * rng:NextNumber())
						if n > most then best, most = i, n end
					end
					if best and not perfect and rng:NextNumber() < 0.35 then best = math.clamp(best + (rng:NextNumber() < 0.5 and -1 or 1), 1, 7) end
					goal = best and best - 0.5 or f
					wait = now + (perfect and 0.1 or 0.45)
				end
			end
		end
		if not yaw then return nil end
		yaw = M.Turn(yaw, wantYaw, (perfect and 4 or 2) * dt)
		if sweep then goal = sweep[1] end
		f += math.sign(goal - f) * math.min((perfect and 17 or 10) * dt, math.abs(goal - f))
		if sweep and math.abs(f - goal) < 0.05 then
			table.remove(sweep, 1)
			if #sweep == 0 then sweep = nil end
		end
		local i = math.clamp(math.floor(f) + 1, 1, 7)
		rested[i] = now
		local far = (E[i] + (E[i + 1] - E[i]) * (f - i + 1)) * k
		local d = M.Dir(yaw)
		return { X = d.X * far, Y = d.Z * far }
	end
end

-- turns time on, and back: the perfect hand when the round is full, or the first of those it hit are about to step off the dial; the average one whenever it
-- thinks of it, and not always all the way
function Brains.RewindClock(W, obj, how, rng)
	local perfect = how == "Perfect"
	local back, goal, stop, idle = false, 200, 0, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local L, D, P = t.Desk, t.Dial, t.A.Pilot
		if not L then return { X = -math.rad((t.N or 0) * t.A.Turn + 20), Y = 0 } end
		local saved = L.A - L.Zero
		if back then
			if saved <= (perfect and 0.5 or stop) then
				back = false
				goal = perfect and 352 or 130 + 260 * rng:NextNumber()
				idle = now + (perfect and 0 or 0.35 * rng:NextNumber())
			end
		elseif saved >= math.min(goal, 358) then
			back = true
		elseif perfect and D and saved > 190 then
			local on, going = 0, 0
			for _, m in ipairs(t:Seen()) do
				if L.Struck[m] then
					local d = W.V3(m.Position.X - D.At.X, 0, m.Position.Z - D.At.Z)
					if d.Magnitude > t.A.Dial - 2 then going += 1 else on += 1 end
				end
			end
			back = going > 1 and going > on * 0.3
		elseif goal > 360 and saved > 355 and not perfect then
			goal -= 1.5 -- (and there it goes on turning for a while)
		end
		if back and stop == 0 and not perfect then stop = 1 + 70 * rng:NextNumber() ^ 2 elseif not back then stop = 0 end
		if now < idle then return { X = -math.rad(L.A), Y = 0 } end
		return { X = -math.rad(L.A + (back and -1 or 1) * (perfect and P.Hand.Ahead - 5 or 24)), Y = 0 }
	end
end

-- looks where they are thickest, hands over the eyes, and looks again as soon as somebody there turns round (or a little too early, or too late)
-- hail over the thickest of them, lightning into the puddle, a swipe away from the castle, and again
function Brains.WeatherJar(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, mode, at, look, tx, tz = nil, nil, "Pour", 0, 0, nil, nil
	local ax, az, down = 0, 0, false
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local F, P, list = t.Sky, t.A.Pilot, t:Seen()
		if not x then x, z = t.Front.X * 36, t.Front.Z * 36 end
		if now >= look then
			look = now + (perfect and 0.1 or 0.4)
			local lead = {}
			for _, m in ipairs(list) do table.insert(lead, { Position = m.Position }) end
			local bx, bz = thick(lead, P.Wide)
			if bx then
				ax, az = perfect and 0 or 9 * (rng:NextNumber() - 0.5), perfect and 0 or 9 * (rng:NextNumber() - 0.5)
				tx, tz = bx - t.Foot.X + ax, bz - t.Foot.Z + az
			end
		end
		if tx and not F then x, z, down, mode = tx, tz, false, "Pour" end
		if not tx or not F then return { X = x, Y = z, Down = false } end
		local function go(gx, gz, step)
			local dx, dz = gx - x, gz - z
			local d = math.sqrt(dx * dx + dz * dz)
			local k = math.min(step / math.max(d, 1e-3), 1)
			x, z = x + dx * k, z + dz * k
			return d <= step
		end
		if mode == "Pour" then
			go(tx, tz, perfect and 2 or 1.2)
			local near = (F.X - tx) ^ 2 + (F.Z - tz) ^ 2 < 36
			if down then
				local n = 0
				for _, m in ipairs(list) do
					for _, w in ipairs(F.Wet) do
						if (m.Position.X - t.Foot.X - w.X) ^ 2 + (m.Position.Z - t.Foot.Z - w.Z) ^ 2 < (P.Puddle.R + 1) ^ 2 then n += 1 break end
					end
				end
				local most = math.min(#list * P.Share, P.Most)
				if F.Water <= 0.02 or perfect and now - at > 0.9 and n >= most * 0.95 or not perfect and now - at > 1 + rng:NextNumber() * 8 then down, mode, at = false, "Wait", now end
			elseif near and #list > 0 and F.Water > 0.25 then
				down, at = true, now
			end
		elseif mode == "Wait" then
			if now - at > (perfect and 0.1 or 0.45) then mode, at, down = "Tap", now, true end
		elseif mode == "Tap" then
			if now - at > 0.09 then
				down, at = false, now
				mode = F.Water < P.Gust.Under and "Aim" or "Pour"
			end
		elseif mode == "Aim" then -- (to the castle's side of them)
			local d = math.sqrt(tx * tx + tz * tz)
			local k = math.max(d - 12, 6) / math.max(d, 1)
			if go(tx * k, tz * k, perfect and 1.5 or 1) and now - at > (perfect and 0.12 or 0.6) then mode, at = "Swipe", now end
		elseif mode == "Swipe" then
			local d = math.sqrt(tx * tx + tz * tz)
			go(tx * (d + 26) / d, tz * (d + 26) / d, 7)
			if now - at > 0.24 then mode, at = "Pour", now end
		end
		return { X = x, Y = z, Down = down }
	end
end

-- The word on the book: to the letter that brings down the most, round the others to its far side, and through it. When they lie: where most of them are.
function Brains.PopUpBook(W, obj, how, rng)
	local perfect = how == "Perfect"
	local PilotMoves = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local x, z, plan, think, of = nil, nil, nil, 0, nil
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local F, L, list = t.Story, t.A.Pilot.Letters, t:Seen()
		if not x then x, z = t.Front.X * 30, t.Front.Z * 30 end
		local function go(gx, gz, step, round)
			local dx, dz = gx - x, gz - z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < 1e-3 then return true end
			step = math.min(step, d)
			dx, dz = dx / d, dz / d
			if round then
				for _, l in ipairs(F.List) do
					local ox, oz = x - l.X, z - l.Z
					local o = math.sqrt(ox * ox + oz * oz)
					if not l.Down and o < L.Touch + 2.2 and ox * dx + oz * dz < 0 then -- (round it)
						local s = -oz * dx + ox * dz < 0 and -1 or 1
						dx, dz = -oz / o * s + ox / o * 0.25, ox / o * s + oz / o * 0.25
						break
					end
				end
			end
			x, z = x + dx * step, z + dz * step
			return d <= 1.2
		end
		if not F or not F.List or F.Left == 0 then
			plan = nil
			local lead = {}
			for _, m in ipairs(list) do table.insert(lead, { Position = m.Position }) end
			local bx, bz = thick(lead, 11)
			if bx then go(bx - t.Foot.X, bz - t.Foot.Z, perfect and 2 or 1) end
			if F and F.List ~= of then of, think = F.List, now + (perfect and 0.1 or 0.35) end
			return { X = x + (F and 0 or math.sin(now * 9)), Y = z, Down = false }
		end
		if F.List ~= of then of, plan, think = F.List, nil, now + (perfect and 0.05 or 0.35) end
		if plan and F.List[plan.I].Down then plan, think = nil, now + (perfect and 0 or 0.25) end
		if not plan and now >= think then
			local most, near
			for i, a in ipairs(F.List) do
				if not a.Down then
					for j, b in ipairs(F.List) do
						local dx, dz = b.X - a.X, b.Z - a.Z
						local d = math.sqrt(dx * dx + dz * dz)
						if j == i then dx, dz, d = a.X, a.Z, math.sqrt(a.X * a.X + a.Z * a.Z) end
						if not b.Down and (j == i or d <= L.Tall) then
							dx, dz = dx / d, dz / d
							local n = #PilotMoves.Topple(F.List, i, dx, dz, L) + (perfect and 0 or rng:NextNumber() * 2)
							local far = (a.X - x) ^ 2 + (a.Z - z) ^ 2
							if not most or n > most or n == most and far < near then
								most, near = n, far
								plan = { I = i, DX = dx, DZ = dz }
							end
						end
					end
				end
			end
			if plan and not perfect then
				local a = math.atan2(plan.DZ, plan.DX) + (rng:NextNumber() - 0.5) * 1.1
				plan.DX, plan.DZ = math.cos(a), math.sin(a)
			end
		end
		if plan then
			local l = F.List[plan.I]
			if not plan.At then
				if go(l.X - plan.DX * (L.Touch + 2.4), l.Z - plan.DZ * (L.Touch + 2.4), perfect and 2.6 or 1.8, true) then plan.At = now end
				plan.Since = plan.Since or now
				if now - plan.Since > 1.2 then plan.At = now end
			else
				go(l.X + plan.DX * 3, l.Z + plan.DZ * 3, perfect and 2.6 or 2)
			end
		end
		return { X = x, Y = z, Down = false }
	end
end

function Brains.GardenGnomes(W, obj, how, rng)
	local perfect = how == "Perfect"
	local x, z, shut, from, plan = nil, nil, nil, nil, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, L = t.A.Pilot, t.Den
		if shut then
			local turn = L and L.At and L.Turn or nil
			local out = turn and now - shut >= (plan < 0 and turn * -plan or turn + plan) or now - shut > 3
			if out then shut, from = nil, now + (perfect and 0.3 or 0.5 + 0.5 * rng:NextNumber()) end
			return { X = x, Y = z, Down = not out }
		end
		from = from or now + 0.3
		if now >= from - 0.25 then
			local bx, bz = thick(t:Seen(), P.Reach)
			if bx and (perfect or now < from - 0.2) then
				local o = perfect and 0 or 8
				x, z = bx - t.Foot.X + o * (rng:NextNumber() - 0.5), bz - t.Foot.Z + o * (rng:NextNumber() - 0.5)
			end
		end
		if not x then
			if now >= from then from = nil end
			return nil
		end
		if now >= from then
			shut = now
			local r = rng:NextNumber()
			plan = perfect and 0.22 or r < 0.22 and -(0.45 + 0.5 * rng:NextNumber()) or r > 0.92 and 1 or 0.3 + 0.3 * rng:NextNumber()
			return { X = x, Y = z, Down = true }
		end
		return { X = x, Y = z, Down = false }
	end
end

-- waits a moment for the monster and the colour that make five of a kind; or takes any that do, not always the best, and sometimes the wrong colour
function Brains.PaintPopper(W, obj, how, rng)
	local perfect = how == "Perfect"
	local who, colour, down, from, look, since, again, px, pz = nil, nil, nil, nil, 0, nil, 0, 0, 0
	local function sizes(t, list, m, c)
		local n, open, seen, i = 1, { m }, { [m] = true }, 1
		while open[i] do
			for _, o in ipairs(list) do
				local on = t.Paint[o]
				if on and on.C == c and not seen[o] and ((o.Position - open[i].Position) * W.V3(1, 0, 1)).Magnitude <= t.A.Near + (o.Radius or 0) then
					seen[o] = true
					n += on.N
					table.insert(open, o)
				end
			end
			i += 1
		end
		return n
	end
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P = t.A.Pilot
		local list = t:Seen()
		if #list == 0 then return nil end
		if not who or who.Health <= 0 then
			who, down = nil, nil
			local near, best = {}, 0
			if now < again then return { X = px - t.Foot.X, Y = pz - t.Foot.Z, Down = false } end
			since, again = since or now, now + 0.12
			px, pz = thick(list, 12)
			for _, m in ipairs(list) do if (m.Position.X - px) ^ 2 + (m.Position.Z - pz) ^ 2 < (perfect and 22 or 14) ^ 2 then table.insert(near, m) end end
			if #near == 0 then near = list end
			for i = 1, #near, math.max(1, #near // (perfect and 60 or 6)) do
				for c = 1, t.A.Colours do
					local n = sizes(t, near, near[i], c) + (c == t.Colour and 0.5 or 0) + rng:NextNumber() * (perfect and 0.1 or 5)
					if n > best then who, colour, best = near[i], c, n end
				end
			end
			if perfect and best < 5 and now - since < 0.7 then
				who = nil
				return { X = px - t.Foot.X, Y = pz - t.Foot.Z, Down = false }
			end
			since = nil
			if not perfect and rng:NextNumber() < 0.25 then colour = colour % 3 + 1 end
			from = now + (perfect and 0 or 0.35 + 0.4 * rng:NextNumber())
		end
		local x, z = who.Position.X - t.Foot.X, who.Position.Z - t.Foot.Z
		if now < from then return { X = x, Y = z, Down = false } end
		if not down then
			down = now
			look = ((colour - t.Colour) % t.A.Colours + (perfect and 0.45 or 0.3 + 0.4 * rng:NextNumber())) * P.Turn
		end
		if now - down >= look then
			if perfect then -- (it looks once more who is best now)
				local best = sizes(t, list, who, colour)
				for _, m in ipairs(list) do
					if (m.Position - who.Position).Magnitude < 24 then
						local n = sizes(t, list, m, colour)
						if n > best then x, z, best = m.Position.X - t.Foot.X, m.Position.Z - t.Foot.Z, n end
					end
				end
			end
			who, down, again = nil, nil, now + 0.25
			return { X = x, Y = z, Down = false }
		end
		return { X = x, Y = z, Down = true }
	end
end

-- fires itself at the thickest place as soon as it is back, steers after it, and turns over as often as there is time for; or it aims a bit off,
-- turns over once or twice, and now and then once too often
function Brains.HumanCannonball(W, obj, how, rng)
	local Ride = W.req("ReplicatedStorage/Shared/Util/RideMath")
	local perfect = how == "Perfect"
	local x, z, gx, gz, look = nil, nil, nil, nil, 0
	local off, off2, went, lasts, taps, upAt, wait = 0, 0, nil, 0, {}, 0, 0
	return function(now, dt)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		dt = dt or 1 / 30
		local P = t.A.Pilot
		local trip = t.Air and t.Air.Trip
		if now >= look then
			look = now + (perfect and 0.06 or 0.2)
			local bx, bz = thick(t:Seen(), t.A.You)
			if bx then gx, gz = bx - t.Foot.X + off, bz - t.Foot.Z + off2 end
		end
		if not gx then return { X = 0.1 * rng:NextNumber(), Y = -25, Down = false } end
		if not x then x, z = 0, -25 end
		local far = math.sqrt((gx - x) ^ 2 + (gz - z) ^ 2)
		local go = math.min((perfect and 60 or 26) * dt, far)
		if far > 1e-3 then x, z = x + (gx - x) / far * go, z + (gz - z) / far * go end
		local down = now < upAt
		if went and (now > went + 0.5 and not trip) then
			went, wait = nil, now + (perfect and 0.03 or 0.1 + 0.5 * rng:NextNumber())
		end
		if not went then
			if now >= wait and #t:Seen() > 0 and far < (perfect and 3 or 9) then
				went, lasts = now, Ride.Lasts(math.sqrt(x * x + z * z), t.Range, P.Air)
				local n = math.floor((lasts - 0.12) / (P.Flip + 0.02))
				if not perfect then n = math.min(1 + math.floor(3 * rng:NextNumber()), n + (rng:NextNumber() < 0.35 and 1 or 0)) end
				taps = {}
				local at = perfect and 0.1 or 0.15 + 0.2 * rng:NextNumber()
				for i = 1, n do
					taps[i] = went + at
					at += P.Flip + (perfect and 0.02 or 0.02 + 0.12 * rng:NextNumber())
				end
				off, off2 = perfect and 0 or 9 * (rng:NextNumber() - 0.5), perfect and 0 or 9 * (rng:NextNumber() - 0.5)
				upAt, down = now + 0.05, true
			end
		elseif taps[1] and now >= taps[1] and not down then
			table.remove(taps, 1)
			upAt, down = now + 0.05, true
		end
		return { X = x, Y = z, Down = down }
	end
end

-- a flail: a small circle in the middle of them, about as quick as it swings by itself, and home when they stand in between or it runs down
function Brains.GiantYoYo(W, obj, how, rng)
	local perfect = how == "Perfect"
	local look, cx, cz, since, letAt, wide, quick = 0, nil, nil, 0, 0, 5, 5
	local down = false
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, F = t.A.Pilot, t.Fling
		if now >= look then
			look = now + (perfect and 0.15 or 0.7)
			local bx, bz = thick(t:Seen(), 9)
			if bx then
				bx, bz = bx - t.Foot.X, bz - t.Foot.Z
				if not perfect then bx, bz = bx + 5 * (rng:NextNumber() - 0.5), bz + 5 * (rng:NextNumber() - 0.5) end
				local k = cx and (perfect and 0.4 or 0.5) or 1
				cx, cz = (cx or 0) + (bx - (cx or 0)) * k, (cz or 0) + (bz - (cz or 0)) * k
			end
		end
		if not cx then return nil end
		if not down and not F and now >= since then
			down, since = true, now
			letAt = nil
			wide, quick = perfect and 5 or 2.5 + 2.5 * rng:NextNumber(), perfect and 5.6 or 3.8 + 2.6 * rng:NextNumber()
		elseif down and F and not F.Home and now > F.From then
			letAt = letAt or now + (perfect and P.Last - 0.35 or 2 + 3.4 * rng:NextNumber())
			if now >= letAt or now > F.From + P.Last - 1.2 and perfect and #t:Along(F.At, F.Foot, 7) >= P.Full then down, since = false, now + (perfect and 0.05 or 0.35) end
		elseif down and F and F.Home then
			down, since = false, now + (perfect and 0.05 or 0.5)
		end
		local a = now * quick
		return { X = cx + math.cos(a) * wide, Y = cz + math.sin(a) * wide, Down = down }
	end
end

-- draws a line of corn through the thick of them, where they will be in a second, and presses again when they stand in the eggs
function Brains.ChickenCoop(W, obj, how, rng)
	local perfect = how == "Perfect"
	local a, b, from, till, down, wait = nil, nil, 0, 0, false, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, L = t.A.Pilot, t.Trail
		if down then
			local k = math.clamp((now - from) / (till - from), 0, 1)
			if now >= till + 0.07 then down, wait = false, now + (perfect and 0.3 or 0.5 + 0.9 * rng:NextNumber()) end
			local at = a:Lerp(b, k)
			return { X = at.X - t.Foot.X, Y = at.Z - t.Foot.Z, Down = down }
		end
		if now < wait or t.Want then return a and { X = b.X - t.Foot.X, Y = b.Z - t.Foot.Z, Down = false } or nil end
		if L and not L.Went and now < L.Laid + (perfect and 0.35 or 0.1) then return b and { X = b.X - t.Foot.X, Y = b.Z - t.Foot.Z, Down = false } or nil end
		local list = t:Seen()
		local bx, bz = thick(list, 10)
		if not bx then return nil end
		-- they walk on meanwhile, towards the turret
		local mid = W.V3(bx, 0, bz)
		local on = W.V3(t.Foot.X, 0, t.Foot.Z) - mid
		mid += on.Magnitude > 1 and on.Unit * math.min((perfect and 6 or 3) + 3 * rng:NextNumber(), on.Magnitude * 0.4) or on * 0
		local long = (P.Most - 1) * P.Gap * (perfect and 1 or 0.6 + 0.3 * rng:NextNumber()) / 2
		local best = -1
		for i = 1, perfect and 12 or 2 do
			local w = (i + rng:NextNumber()) / (perfect and 12 or 2) * math.pi
			local d = W.V3(math.cos(w), 0, math.sin(w)) * long
			local n = #t:Along(mid - d, mid + d, 2 * P.Radius)
			if n > best then best, a, b = n, mid - d, mid + d end
		end
		if not perfect then a += W.V3(rng:NextNumber() - 0.5, 0, rng:NextNumber() - 0.5) * 6 end
		down, from, till = true, now + 0.05, now + 0.05 + (perfect and 0.35 or 0.6)
		return { X = a.X - t.Foot.X, Y = a.Z - t.Foot.Z, Down = true }
	end
end

-- fetches the cow, gets going along the longest row it can find from there, and lets go when she would slide through most of them
function Brains.FlyingSaucer(W, obj, how, rng)
	local Flight = W.req("ReplicatedStorage/Shared/Util/SaucerFlight")
	local Act = W.req("ServerScriptService/Services/Acts/FlyingSaucer")
	local perfect = how == "Perfect"
	local x, z, gx, gz, look, down, wants, freeAt, goes = nil, 0, nil, nil, 0, false, 1, 0, nil
	return function(now, dt)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		dt = dt or 1 / 30
		local P, F, list = t.A.Pilot, t.Fly, t:Seen()
		if #list == 0 and not (F and F.Beam) then return nil end
		if not x then x, z = t.Front.X * 30, t.Front.Z * 30 end
		if not F then
			x += rng:NextNumber() - 0.5
			return { X = x, Y = z, Down = false }
		end
		local C = F.Cow
		if now >= look then
			look = now + (perfect and 0.1 or 0.22)
			if down then
				local cow, n = C.Mode == "Up", #F.List
				local r = Flight.Wide(P, n, cow)
				local function worth(f)
					local mid, stop = Act.Pilot.Lands(t, f)
					return Flight.On(list, mid.X, mid.Z, stop.X, stop.Z, r)
				end
				local best, there = P.Good * math.min(Flight.Best(list, r, P), P.Full), worth(F)
				local long = F.Beam and now - F.Beam or 0
				if perfect then
					local top, i0 = nil, goes
					for i = 0, 11 do -- (that way, and letting go a bit later)
						local dx, dz = 45 * math.cos(i * math.pi / 6), 45 * math.sin(i * math.pi / 6)
						local f = { X = F.X, Z = F.Z, VX = F.VX, VZ = F.VZ }
						for k = 1, 9 do
							Flight.Fly(f, f.X + dx, f.Z + dz, 0.12, P)
							local w = worth(f) * (1 - 0.03 * k) * (i == i0 and 1.25 or 1) -- (it sticks to what it is at)
							if w > (top or 0) then top, goes, gx, gz = w, i, F.X + dx - t.Foot.X, F.Z + dz - t.Foot.Z end
						end
					end
				else
					local bx, bz = thick(list, 9)
					if bx then -- (on over them, not to them)
						local dx, dz = bx - F.X, bz - F.Z
						local d = math.max(math.sqrt(dx * dx + dz * dz), 1)
						gx, gz = bx + dx / d * 25 - t.Foot.X, bz + dz / d * 25 - t.Foot.Z
					end
				end
				if F.Beam and long > P.Up + 0.1 and there > 0 and there >= best * (perfect and (long > 2 and 0.6 or long > 1.3 and 0.85 or 0.97) or wants) or long > 3.2 then
					down, freeAt = false, now + (perfect and 0 or 0.1 + 0.15 * rng:NextNumber())
				end
			elseif now >= freeAt then
				gx, gz = C.X - t.Foot.X, C.Z - t.Foot.Z
				if C.Mode == "Grass" and math.sqrt((C.X - F.X) ^ 2 + (C.Z - F.Z) ^ 2) < P.Radius * (perfect and 0.95 or 0.7) then
					down, wants = true, 0.45 + 0.5 * rng:NextNumber()
				end
			end
			if gx and not perfect then gx, gz = gx + 5 * (rng:NextNumber() - 0.5), gz + 5 * (rng:NextNumber() - 0.5) end
		end
		if gx then
			local dx, dz = gx - x, gz - z
			local far = math.sqrt(dx * dx + dz * dz)
			local go = math.min((perfect and 130 or 70) * dt, far)
			if far > 1e-3 then x, z = x + dx / far * go, z + dz / far * go end
		end
		return { X = x, Y = z, Down = down }
	end
end

-- pulls a box open round the thickest of them, and carries them to the bin. Average: its box is beside them by a few studs, and smaller than it could be
function Brains.TheCursor(W, obj, how, rng)
	local Box = W.req("ReplicatedStorage/Shared/Util/CursorBox")
	local perfect = how == "Perfect"
	local x, z, down, goal, waits, size = nil, 0, false, nil, 0, 1
	return function(now, dt)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		dt = dt or 1 / 30
		local A, P, H, list = t.A, t.A.Pilot, t.Hand, t:Seen()
		if #list == 0 and not (H and (H.Load or H.Box)) then return nil end
		if not x then x, z = t.Front.X * 40, t.Front.Z * 40 end
		if not H then
			x += rng:NextNumber() - 0.5
			return { X = x, Y = z, Down = false }
		end
		local speed = perfect and 150 or 85
		if H.Load then
			down, goal = false, { X = H.Load.Bin.X - t.Foot.X, Z = H.Load.Bin.Z - t.Foot.Z }
		elseif H.Box then
			local d = goal and (goal.X - x) ^ 2 + (goal.Z - z) ^ 2 or 0
			if d < 1 then down = false end
		elseif down then -- (the button is on its way)
		elseif now >= waits and now >= H.Busy then
			-- the best place for the box: round one of them
			local best, at, way0 = 0, nil, nil
			for i = 1, #list, math.max(#list // 20, 1) do
				local p = list[i].Position
				local dx, dz = p.X - t.Foot.X, p.Z - t.Foot.Z
				local d = math.sqrt(dx * dx + dz * dz)
				if d > 1 then
					local b = { Mid = p, Way = { X = dx / d, Z = dz / d }, Side = { X = -dz / d, Z = dx / d }, W = A.Wide, D = A.Deep }
					local n = #Box.In(list, b)
					if n > best then best, at, way0 = n, p, b end
				end
			end
			if at then
				local off = perfect and 1 or 7
				size = perfect and 1 or 0.55 + 0.35 * rng:NextNumber()
				local hw, hd = A.Wide / 2 * size, A.Deep / 2 * size
				local ox, oz = at.X - t.Foot.X + off * (rng:NextNumber() - 0.5), at.Z - t.Foot.Z + off * (rng:NextNumber() - 0.5)
				local s = way0.Side
				local w = way0.Way
				local a = { X = ox - s.X * hw + w.X * hd, Z = oz - s.Z * hw + w.Z * hd }
				goal = a
				if (a.X - x) ^ 2 + (a.Z - z) ^ 2 < (perfect and 2 or 9) then
					down = true
					goal = { X = ox + s.X * hw - w.X * hd, Z = oz + s.Z * hw - w.Z * hd }
				end
			end
		end
		if goal then
			local dx, dz = goal.X - x, goal.Z - z
			local far = math.sqrt(dx * dx + dz * dz)
			local go = math.min(math.min(speed, far * (perfect and 12 or 6) + 4) * dt, far)
			if far > 1e-3 then x, z = x + dx / far * go, z + dz / far * go end
		end
		if not H.Box and not H.Load and not down and goal == nil then waits = now + 0.1 end
		return { X = x, Y = z, Down = down }
	end
end

-- pulls the star back until its way goes through as many as it can. Average: takes the best of a few it thought of, and lets go a little off it
function Brains.PocketBlackHole(W, obj, how, rng)
	local Orbit = W.req("ReplicatedStorage/Shared/Util/StarOrbit")
	local perfect = how == "Perfect"
	local x, z, down, goal, goAt, no = 0, 0, false, nil, 0, nil
	return function(now, dt)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		dt = dt or 1 / 30
		local S, P, list = t.Sling, t.A.Pilot, t:Seen()
		if #list == 0 and not (S and S.Down) then return nil end
		if not S or now < S.Up then
			down, goal = false, nil
			return { X = math.sin(now * 3), Y = 0, Down = false }
		end
		if no ~= S then
			no, goal, goAt = S, nil, now + (perfect and 0.1 or 0.25 + 0.3 * rng:NextNumber())
		end
		if now < goAt then return { X = 0, Y = 0, Down = false } end
		if not goal then
			local best
			local a0 = math.atan2(S.From.Z - S.Hole.Z, S.From.X - S.Hole.X)
			for _ = 1, perfect and 70 or 9 do
				local a, far = a0 + (rng:NextNumber() - 0.5) * 3.6, P.Pull * (0.4 + 0.6 * rng:NextNumber())
				local px, pz = math.cos(a) * far, math.sin(a) * far
				local way, ends = Orbit.Way(S, px, pz, P)
				local n = ends == "In" and #Orbit.Hits(list, way, P) or 0
				if n > (best or -1) then best, goal = n, { X = px, Z = pz } end
			end
			local off = perfect and 0.2 or 2
			goal.X += off * (rng:NextNumber() - 0.5)
			goal.Z += off * (rng:NextNumber() - 0.5)
			x, z, down = 0, 0, true
			goal.At = now + (perfect and 0.25 or 0.5)
		end
		local dx, dz = goal.X - x, goal.Z - z
		local far = math.sqrt(dx * dx + dz * dz)
		local go = math.min((perfect and 60 or 30) * dt, far)
		if far > 1e-3 then x, z = x + dx / far * go, z + dz / far * go end
		if far < 0.3 and now > goal.At then down = false end
		return { X = x, Y = z, Down = down }
	end
end

-- turns the sky until it looks like a bear, and presses. Average: lets go a few degrees off it
function Brains.StarBear(W, obj, how, rng)
	local Sky = W.req("ReplicatedStorage/Shared/Util/StarTurn")
	local perfect = how == "Perfect"
	local x, z, no, goAt, near, pressAt = 0, 0, nil, 0, 0, nil
	return function(now, dt)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		dt = dt or 1 / 30
		local S = t.Sky
		if #t:Seen() == 0 and not (S and no == S.No) then return nil end
		if not S then
			x += 0.3 * (rng:NextNumber() - 0.5)
			return { X = x, Y = z, Down = false }
		end
		if S.No ~= no then
			no, pressAt = S.No, nil
			goAt = math.max(now, S.Up) + (perfect and 0.12 or 0.35)
			local a = rng:NextNumber() * 2 * math.pi
			local off = perfect and 1.2 or 2.5 + 7 * rng:NextNumber()
			near = { U = S.U + off * math.cos(a), V = S.V + off * math.sin(a) }
		end
		if now >= goAt then
			local dx, dz = near.U * Sky.Stud - x, -near.V * Sky.Stud - z
			local far = math.sqrt(dx * dx + dz * dz)
			-- (the last bit slowly)
			local go = math.min(math.min((perfect and 130 or 70) * Sky.Stud, far * (perfect and 9 or 4) + 1) * dt, far)
			if far > 0.05 then x, z = x + dx / far * go, z + dz / far * go elseif not pressAt then pressAt = now + (perfect and 0.05 or 0.3 * rng:NextNumber()) end
		end
		return { X = x, Y = z, Down = pressAt ~= nil and now >= pressAt and now < pressAt + 0.1 }
	end
end

function Brains.LandWhale(W, obj, how, rng)
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local Dive = W.req("ReplicatedStorage/Shared/Util/WhaleDive")
	local Act = W.req("ServerScriptService/Services/Acts/LandWhale")
	local perfect = how == "Perfect"
	local yaw, look, downTill, waits, L0, dropAt = nil, 0, 0, nil, nil, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, A, D, list = t.A.Pilot, t.A, t.Dive, t:Seen()
		local long, wide = A.Long / 2, A.Wide / 2
		if #list == 0 and not D then return nil end
		if not yaw then yaw = M.Yaw(t.Front) end
		if not D or not D.On then return { X = yaw + 0.03 * math.sin(now * 9), Y = 0, Down = false } end
		-- how many it would get, out of a hole at x, z that way round, and after how many seconds in the air (the castle pushes it aside;
		-- `since`: seconds until it is out)
		local function worth(x, z, a, since, lands)
			local d = M.Dir(a)
			lands = lands or Act.Pilot.Lands(t, x, z, a)
			local best, at = 0, P.Air - P.Drop
			for u = math.max(P.Soonest, -since), P.Air - P.Drop, 0.12 do
				local mid = Dive.At(P, lands, u)
				local n = Dive.On(list, mid.X, mid.Z, d.X, d.Z, long, wide)
				if n > best then best, at = n, u end
			end
			return best, at
		end
		local L = D.L
		if L then
			waits = nil
			if L.Fall then -- (already looks back to where they are)
				local x, z = thick(list, 14)
				if x then yaw = M.Yaw(W.V3(x - L.Mid.X, 0, z - L.Mid.Z)) end
				return { X = yaw, Y = 0, Down = false }
			end
			local u = now - L.T0
			if L ~= L0 then L0, dropAt = L, nil end
			if u > 0.1 and (perfect or not dropAt) then
				if perfect then
					_, dropAt = worth(0, 0, L.Yaw, -u, L.Lands)
				else
					_, dropAt = worth(0, 0, L.Yaw, -u, L.Lands)
					dropAt += 0.4 * (rng:NextNumber() - 0.5)
				end
			end
			if dropAt and u >= math.max(dropAt, P.Soonest) - (perfect and 0.03 or 0) then downTill = now + 0.09 end
			return { X = yaw, Y = 0, Down = now < downTill, Since = u }
		end
		if #list == 0 then return { X = yaw + 0.03 * math.sin(now * 9), Y = 0, Down = false } end
		local under = now - D.Since
		if now >= look then
			look = now + (perfect and 0.15 or 0.3)
			if perfect then
				local best, bestS = D.Yaw, -1
				for i = 0, 14 do
					local a = D.Yaw + (i + 1) // 2 * (i % 2 == 0 and 0.2 or -0.2)
					local e = M.Dir(a)
					local s = worth(D.X + e.X * P.Run, D.Z + e.Z * P.Run, a, P.Under) * (1 - 0.015 * i)
					if s > bestS then best, bestS = a, s end
				end
				local most = P.Good * math.max(math.min(Act.Pilot.Best(t), P.Full), 1)
				if bestS < 0.75 * most then -- (not from here: on, until there is room to turn, and back to where they are)
					local x, z = thick(list, 14)
					local want = M.Yaw(W.V3(x - D.X, 0, z - D.Z))
					local far, off = math.sqrt((x - D.X) ^ 2 + (z - D.Z) ^ 2), math.abs(M.Wrap(want - D.Yaw))
					best = (far < 14 or far < 40 and off > 1.2 and under > 0.7) and D.Yaw or want
				end
				yaw = best
				local d = M.Dir(D.Yaw)
				local n = worth(D.X + d.X * P.Run, D.Z + d.Z * P.Run, D.Yaw, P.Under)
				if under >= P.Ready and n >= most * (under < 2.2 and 1 or under < 3.5 and 0.85 or 0.5) then
					yaw, downTill = D.Yaw, now + 0.09
				end
			else
				local x, z = thick(list, 11)
				local want = M.Yaw(W.V3(x - D.X, 0, z - D.Z))
				local far = math.sqrt((x - D.X) ^ 2 + (z - D.Z) ^ 2)
				local off = math.abs(M.Wrap(want - D.Yaw))
				yaw = (far < 14 or far < 36 and off > 1.2 and under > 0.8) and D.Yaw or want + 0.3 * (rng:NextNumber() - 0.5)
				local d = M.Dir(D.Yaw)
				-- (the feet in its way light up: nobody leaps when hardly any do)
				if under > 0.5 and far > 14 and far < 58 and off < 0.35 and worth(D.X + d.X * P.Run, D.Z + d.Z * P.Run, D.Yaw, P.Under) >= 0.3 * Act.Pilot.Best(t) then
					waits = waits or now + 0.1 + 0.25 * rng:NextNumber()
				end
			end
		end
		if waits and now >= waits then waits, downTill = nil, now + 0.09 end
		return { X = M.Wrap(yaw + 0.02 * math.sin(now * 5)), Y = 0, Down = now < downTill }
	end
end

-- the bandit in the crowd: a perfect one sees it at once, an average one looks for a while; meanwhile both shoot into the thick of it
function Brains.WantedPoster(W, obj, how, rng)
	local perfect = how == "Perfect"
	local look, x, z, mask, seeAt, nextAt, upAt = 0, nil, nil, nil, 0, 0, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local b = t.Mask
		if b and b ~= mask then
			mask = b
			seeAt = now + (perfect and 0.5 or 1.2 + 2.2 * rng:NextNumber())
		end
		if b and now >= seeAt then
			local p = b.M.Position
			if not x or math.abs(x - p.X) + math.abs(z - p.Z) > 2 then
				x, z = p.X, p.Z -- (the hand is there, the finger a moment later)
				nextAt = math.max(nextAt, now + (perfect and 0.05 or 0.15))
			else
				x, z = p.X, p.Z
			end
		elseif now >= look then
			look = now + (perfect and 0.2 or 0.5)
			local bx, bz = thick(t:Seen(), 8)
			if bx then x, z = bx + (perfect and 0 or 4 * (rng:NextNumber() - 0.5)), bz + (perfect and 0 or 4 * (rng:NextNumber() - 0.5)) end
		end
		if not x then return nil end
		if now >= nextAt and #t:Seen() > 0 then
			nextAt, upAt = now + (perfect and 0.22 or 0.35 + 0.3 * rng:NextNumber()), now + 0.08
		end
		return { X = x - t.Foot.X, Y = z - t.Foot.Z, Down = now < upAt }
	end
end

-- rubs the lamp and takes the wish that gets the most; an average hand is slower and picks what comes to mind now and then
function Brains.GenieLamp(W, obj, how, rng)
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local side, turnAt, choice, tapAt, upAt = 1, 0, nil, 0, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P = t.A.Pilot
		if not t.OutAt then
			choice = nil
			if now >= turnAt then side, turnAt = -side, now + (perfect and 0.13 or 0.17 + 0.14 * rng:NextNumber()) end
			return { X = side * 0.7, Y = 0, Down = false }
		end
		if not choice then
			local best = -1
			for i, w in ipairs(P.Wishes) do
				if i ~= t.Slept then
					local points = {}
					for _, m in ipairs(t:Seen(w.Reach)) do table.insert(points, m.Position) end
					local _, n = M.Spots(points, w.Radius, w.Count)
					if not perfect and rng:NextNumber() < 0.35 then n = rng:NextNumber() * 6 end
					if n > best then best, choice = n, i end
				end
			end
			tapAt = now + (perfect and 0.2 or 0.45 + 0.6 * rng:NextNumber())
		end
		if now >= tapAt then upAt, tapAt = now + 0.08, now + 0.6 end
		return { X = (choice - 2) * 0.8, Y = 0, Down = now < upAt }
	end
end

-- floods the thick of them, slides to where the next hop gets the most and hops as soon as it can; an average hand is slower and wide of it
-- Ghost Train: drives round the thickest of them until the track closes, then on to the next. (It has the train, as the pilot's client does.)
function Brains.GraveDigger(W, obj, how, rng)
	local V = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local look, press, downTill, to, last, many = 0, 0, 0, nil, 0, 1
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, W0 = t.A.Pilot, t.Walk
		if not W0 then return { X = t.Front.X * (22 + now * 2 % 2), Y = t.Front.Z * 22, Down = false } end
		local at, down = W0.At, now < downTill
		local function near(p, r)
			local n = 0
			for _, m in ipairs(t:Seen()) do if (m.Position.X - p.X) ^ 2 + (m.Position.Z - p.Z) ^ 2 <= (r + m.Radius) ^ 2 then n += 1 end end
			return n
		end
		local function off(p) return math.sqrt((p.X - at.X) ^ 2 + (p.Z - at.Z) ^ 2) end
		if now >= look then
			look = now + (perfect and 0.15 or 0.7)
			local points = {}
			for _, m in ipairs(t:Seen()) do table.insert(points, m.Position) end
			local best, worth = nil, -1
			for _, s in ipairs((V.Spots(points, P.Radius, perfect and 3 or 1))) do
				local w = s.N / (1.2 + off(s) / P.Speed)
				if w > worth then best, worth = s, w end
			end
			for _, s in ipairs(t.Stones) do
				if now > s.Ripe - 0.5 then
					local w = (near(s.At, P.Radius) + P.Worth * (perfect and 1 or 0.7)) / (1.2 + off(s.At) / P.Speed)
					if w > worth then best, worth = { X = s.At.X, Z = s.At.Z, N = near(s.At, P.Radius) + P.Worth }, w end
				end
			end
			if best then
				to, many = W.V3(best.X, 0, best.Z), best.N
				if not perfect then to += W.V3(rng:NextNumber() - 0.5, 0, rng:NextNumber() - 0.5) * 13 end
			end
		end
		if to and not down and now >= press then
			local n, grave = near(at, P.Radius), false
			for _, s in ipairs(t.Stones) do grave = grave or now >= s.Ripe and off(s.At) <= P.DigIn - 1 end
			-- (perfect hands wait for the good blow; others hit whoever is there)
			local good = n + (grave and P.Worth or 0) >= many * (perfect and 0.9 or 0.6)
			if good or n > 0 and now - last > (perfect and 2 or 0.9) then
				downTill, last = now + 0.08, now
				press = now + (perfect and P.Next or P.Next + 0.2 + 0.5 * rng:NextNumber())
				down = true
			end
		end
		return { X = (to and to.X or at.X) - t.Foot.X, Y = (to and to.Z or at.Z) - t.Foot.Z, Down = down }
	end
end

function Brains.TwoDoors(W, obj, how, rng)
	local V = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local look, at, there, hand, laps, to, down = 0, nil, 0, nil, 0, nil, false
	local function out(t, v) return { X = v.X - t.Foot.X, Y = v.Z - t.Foot.Z, Down = down } end
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local A, P, G = t.A, t.A.Pilot, t.Trap
		down = false
		if G then
			if G.Lap < laps or G.Lap == 0 then return out(t, G.At) end
			if not to then -- away with them: over the others
				local points = {}
				for _, m in ipairs(t:Seen()) do
					local far = (m.Position - G.At).Magnitude
					if far > P.Over + 3 and far < P.Pull then table.insert(points, m.Position) end
				end
				local best = V.Spots(points, A.Splash, 1)[1]
				to = best and W.V3(best.X, 0, best.Z) or G.At
				if not perfect then to += W.V3(rng:NextNumber() - 0.5, 0, rng:NextNumber() - 0.5) * 12 end
				hand = to
			end
			return out(t, to)
		end
		to = nil
		if now >= look then
			look = now + (perfect and 0.12 or 0.6)
			local points = {}
			for _, m in ipairs(t:Seen()) do if now >= (m.NextTake or 0) then table.insert(points, m.Position) end end
			local best = V.Spots(points, P.Wide, 1)[1]
			at = best and W.V3(best.X, 0, best.Z) or nil
			if at and not perfect then at += W.V3(rng:NextNumber() - 0.5, 0, rng:NextNumber() - 0.5) * 6 end
			if at then
				there = now + (at - (hand or t.Foot + t.Front * 30)).Magnitude / (perfect and 110 or 70)
				hand = at
			end
		end
		if not at then return nil end
		if now >= there and now >= (t.Ready or 0) - 0.02 then
			down = true
			laps = perfect and P.Good or 1 + math.floor(rng:NextNumber() * P.Good)
		end
		return out(t, at)
	end
end

function Brains.SnowGlobe(W, obj, how, rng)
	local V = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local look, at, from, till, way, there, hand = 0, nil, nil, 0, nil, 0, nil
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local A, P = t.A, t.A.Pilot
		if from then
			-- to and fro
			local s = now - from
			if now >= till then from, look = nil, now + (perfect and 0.05 or 0.2 + 0.4 * rng:NextNumber()) end
			local x = (perfect and 5 or 4.4) * math.sin(math.max(s - 0.05, 0) * (perfect and 21 or 12))
			return { X = at.X - t.Foot.X + way.X * x, Y = at.Z - t.Foot.Z + way.Z * x, Down = from ~= nil }
		end
		if now >= look then
			look = now + (perfect and 0.12 or 0.6)
			local points = {}
			for _, m in ipairs(t:Seen()) do table.insert(points, m.Position) end
			local best = V.Spots(points, A.Radius, 1)[1]
			at = best and W.V3(best.X, 0, best.Z) or nil
			if at and not perfect then at += W.V3(rng:NextNumber() - 0.5, 0, rng:NextNumber() - 0.5) * 14 end
			if at then -- (the hand has to get there first)
				there = now + (at - (hand or t.Foot + t.Front * 30)).Magnitude / (perfect and 220 or 110)
				hand = at
			end
		end
		if not at then return nil end
		if now >= there and now >= (t.Ready or 0) - 0.02 and not t.Hand then
			local a = rng:NextNumber() * 2 * math.pi
			way = W.V3(math.cos(a), 0, math.sin(a))
			from, till = now, now + (perfect and 1.1 or 0.8 + 0.8 * rng:NextNumber())
			return { X = at.X - t.Foot.X, Y = at.Z - t.Foot.Z, Down = true }
		end
		return { X = at.X - t.Foot.X, Y = at.Z - t.Foot.Z, Down = false }
	end
end

function Brains.CastleGiant(W, obj, how, rng)
	local V = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local look, best, most, press, side, up, since = 0, nil, 0, 0, 1, { 0, 0 }, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, G = t.A.Pilot, t.Arms
		if not G then return { X = t.Front.X * (26 + now * 2 % 2), Y = t.Front.Z * 26, Left = false, Right = false } end
		local glow = G.Row >= P.Charge
		if now >= look then
			look = now + (perfect and 0.15 or 0.7)
			local points = {}
			for _, m in ipairs(t:Seen()) do table.insert(points, m.Position) end
			local worth = -1
			best, most = nil, 0
			for _, s in ipairs((V.Spots(points, glow and t.A.ClapRadius or P.Radius, perfect and 3 or 1))) do
				local w = s.N / (1 + math.sqrt((s.X - G.X) ^ 2 + (s.Z - G.Z) ^ 2) / P.Speed)
				if w > worth then best, most, worth = s, s.N, w end
			end
			if best and not perfect then best = { X = best.X + (rng:NextNumber() - 0.5) * 10, Z = best.Z + (rng:NextNumber() - 0.5) * 10 } end
		end
		-- the middle of them; a good one sways, so that the fist whose turn it is comes down there
		local to = best and W.V3(best.X, 0, best.Z)
		if to and perfect and not glow then to = V.Beside(t.Foot, { X = best.X, Z = best.Z }, side == 1 and P.Out * 0.7 or -P.Out * 0.7) end
		local function near(p, r)
			local n = 0
			for _, m in ipairs(t:Seen()) do if (m.Position.X - p.X) ^ 2 + (m.Position.Z - p.Z) ^ 2 <= r * r then n += 1 end end
			return n
		end
		if to and now >= press then
			if since == 0 then since = now end
			local late = now - since > (perfect and 0.35 or 0.2)
			if glow then
				if now >= math.max(G.Ready[1], G.Ready[2]) and near(G, t.A.ClapRadius) >= (late and 1 or 0.85 * most) then
					up[1], up[2], since = now + 0.08, now + 0.08, 0
					press = now + P.ClapNext
				end
			else
				local here = near(V.Beside(t.Foot, G, side == 1 and -P.Out or P.Out), P.Radius)
				if here >= (late and 1 or 0.8 * most) then
					if not perfect and rng:NextNumber() < 0.2 then side = 3 - side end -- (the wrong hand now and then)
					up[side], since = now + 0.08, 0
					side = 3 - side
					press = now + (perfect and P.Next / 2 + 0.02 or 0.3 + 0.3 * rng:NextNumber())
				end
			end
		end
		return { X = (to and to.X or G.X) - t.Foot.X, Y = (to and to.Z or G.Z) - t.Foot.Z, Left = now < up[1], Right = now < up[2] }
	end
end

-- dribbles the moon over the thickest of them and slams it at the top; the average one is a little off, and quite off now and then
-- The man and the square that hit the most (who wears the crown is worth a few more); a person takes the second best now and then, and longer over it
function Brains.ChessMaster(W, obj, how, rng)
	local Board, Aim = W.req("ReplicatedStorage/Shared/Util/ChessBoard"), W.req("ReplicatedStorage/Shared/Util/ActAim")
	local perfect = how == "Perfect"
	local plan, wait, last = nil, 0, nil
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local A, way = t.A, t._act.Pilot
		local function out(p, down) last = p return { X = p.X - t.Foot.X, Y = p.Z - t.Foot.Z, Down = down } end
		if plan and plan.Board ~= t.Board then plan = nil end
		if plan then
			if now < plan.Take then return out(plan.From, false) end
			if now < plan.Go then return out(plan.From, true) end
			if now < plan.Till then return out(plan.To, true) end
			plan, wait = nil, now + (perfect and 0.1 or 0.15 + 0.45 * rng:NextNumber()) -- (the server has to have heard of it)
			return out(last, false)
		end
		local seen = t:Seen()
		if not t.Board or not t.Ready or now < t.Busy or now < wait then
			local m = seen[1]
			if t.Board and last then return out(last, false) end
			local d = m and m.Position - t.Foot or t.Front * 25
			d = W.V3(d.X, 0, d.Z).Unit * (24 + now % 1)
			return out(t.Foot + d, false)
		end
		local frame, wall = way.Frame(t), way.Walls(t)
		local list = way.Points(t, frame)
		local king
		for _, p in ipairs(list) do
			if p.M == t.King then king = p end
			if perfect then p.U, p.V = Board.Put(frame, A.Square, Aim.Lead(p.M, 0.6)) end
		end
		local function may(no) return now >= t.Ready[Board.Group[no]] end
		local n, no, to = Board.Best(t.Men, may, wall, list, A, king, perfect and 5 or 2)
		if not no then
			-- (nobody on it: the board goes where they are)
			local m = seen[1]
			local d = m and W.V3(m.Position.X - t.Foot.X, 0, m.Position.Z - t.Foot.Z)
			return m and may(5) and d.Magnitude > 1 and out(t.Foot + d.Unit * math.max(d.Magnitude, 14), false) or last and out(last, false) or nil
		end
		if not perfect and rng:NextNumber() < 0.35 then
			local moves = Board.Moves(t.Men, no, wall)
			if #moves > 0 then to = moves[math.floor(rng:NextNumber() * #moves) + 1] end
		end
		local off = perfect and 0 or 3
		local function at(f, r) return Board.At(frame, A.Square, f, r) + W.V3(off * (rng:NextNumber() - 0.5), 0, off * (rng:NextNumber() - 0.5)) end
		local take = now + (perfect and 0.14 or 0.25)
		plan = { Board = t.Board, From = at(t.Men[no].F, t.Men[no].R), To = at(to.F, to.R), Take = take, Go = take + 0.06, Till = take + (perfect and 0.3 or 0.55) }
		return out(plan.From, false)
	end
end

function Brains.MoonWinch(W, obj, how, rng)
	local V = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local look, to, mark, at, down = 0, nil, nil, 0, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, B = t.A.Pilot, t.Ball
		if now >= look then
			look = now + (perfect and 0.1 or 0.5)
			local points = {}
			for _, m in ipairs(t:Seen()) do table.insert(points, m.Ground) end
			local big = B and B.N == #P.Tops
			local spot = V.Spots(points, big and t.A.Radius or P.Radius, 1)[1]
			if spot then
				local off = perfect and 0 or 9
				to = W.V3(spot.X + off * (rng:NextNumber() - 0.5), 0, spot.Z + off * (rng:NextNumber() - 0.5))
			end
		end
		if not to then return not B and { X = t.Front.X * (30 + now * 2 % 2), Y = t.Front.Z * 30, Down = false } or nil end
		if B and B.T0 ~= mark then
			mark = B.T0
			at = B.T0 + B.Up + (perfect and 0 or (rng:NextNumber() - 0.5) * (rng:NextNumber() < 0.25 and 0.7 or 0.24))
		end
		local since
		if B and not B.Slam and now >= at and at > 0 then
			down, since = now + 0.08, math.max(now - B.T0, 0)
			at = math.huge
		end
		return { X = to.X - t.Foot.X, Y = to.Z - t.Foot.Z, Down = now < down, Since = since }
	end
end

-- throws the ball into the thickest of them, runs there over as many as it can, and throws again
function Brains.BossOnALeash(W, obj, how, rng)
	local V = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local to, via, press, ball = nil, nil, 0, nil
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, D = t.A.Pilot, t.Dog
		if not D then return { X = t.Front.X * 30 + now * 3 % 2, Y = t.Front.Z * 30, Down = false } end
		local function send(at, d) return { X = at.X - t.Foot.X + now % 0.2, Y = at.Z - t.Foot.Z, Down = d == true } end
		if D.Ball then
			-- a way round over those it hasn't had yet, if there is time
			local B = D.Ball
			if ball ~= B then
				ball, via = B, nil
				to = nil
				local best = perfect and 2 or 99
				local time = B.T1 - now - 0.3
				for _, m in ipairs(t:Seen()) do
					local a = math.sqrt((m.Position.X - D.X) ^ 2 + (m.Position.Z - D.Z) ^ 2)
					local b = math.sqrt((m.Position.X - B.At.X) ^ 2 + (m.Position.Z - B.At.Z) ^ 2)
					if b > P.Slam[D.Row + 1] and a > 8 and (a + b) / P.Speed < time then
						local n = #t:Near(m.Position, 7)
						if n > best then best, via = n, m.Position end
					end
				end
			end
			if via and (D.X - via.X) ^ 2 + (D.Z - via.Z) ^ 2 < 64 then via = nil end
			return send(via or B.At)
		end
		if now < (D.Gone or 0) or now < D.Busy then return send(D.At) end
		if not to then
			local points = {}
			for _, m in ipairs(t:Seen()) do
				if (m.Position.X - t.Foot.X) ^ 2 + (m.Position.Z - t.Foot.Z) ^ 2 < (t.A.Chain - P.Slack) ^ 2 then table.insert(points, m.Position) end
			end
			if #points == 0 then return send(t.Foot + t.Front * 40) end
			local spots = V.Spots(points, P.Slam[D.Row + 1], 3)
			for _, s in ipairs(spots) do
				local far = math.sqrt((s.X - D.X) ^ 2 + (s.Z - D.Z) ^ 2)
				if far > P.Far + 2 and far < P.Lead and (not to or s.N > to.N) then to = s end
			end
			if not to then -- (it stands in the thick of them: out to one side, and back in the next time)
				local s = spots[1]
				local dx, dz = s.X - D.X, s.Z - D.Z
				local far = math.sqrt(dx * dx + dz * dz)
				if far < 0.5 then dx, dz, far = t.Front.X, t.Front.Z, 1 end
				local go = math.clamp(far, P.Far + 4, P.Lead - 4)
				to = { X = D.X + dx / far * go, Z = D.Z + dz / far * go, N = 0 }
			end
			if not perfect then to = { X = to.X + 14 * (rng:NextNumber() - 0.5), Z = to.Z + 14 * (rng:NextNumber() - 0.5), N = to.N } end
			press = now + (perfect and 0.06 or 0.15 + 0.4 * rng:NextNumber())
		end
		local down = now >= press and now < press + 0.15
		if now > press + 0.5 then to = nil return send(D.At) end
		return send(to, down)
	end
end

-- pans over the thickest spots, one after the other, and cuts when it has them
function Brains.InstantReplay(W, obj, how, rng)
	local V = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local way, i, till, take, press = nil, 1, 0, nil, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, K = t.A.Pilot, t.Cam
		if not K then return { X = t.Front.X * 34 + now * 3 % 2, Y = t.Front.Z * 34, Down = false } end
		if not way or i > #way then
			local points = {}
			for _, m in ipairs(t:Seen()) do table.insert(points, m.Position) end
			if #points == 0 then return { X = t.Front.X * 34 + now * 3 % 2, Y = t.Front.Z * 34, Down = false } end
			local off = perfect and 0 or 14
			way = V.Spots(points, P.Frame, perfect and P.Spots or rng:NextNumber() < 0.5 and 1 or 2)
			-- (good hands leave out a place that isn't worth the way)
			if perfect then for j = #way, 2, -1 do if way[j].N < 0.34 * way[1].N then table.remove(way, j) end end end
			for _, s in ipairs(way) do s.X, s.Z = s.X + off * (rng:NextNumber() - 0.5), s.Z + off * (rng:NextNumber() - 0.5) end
			-- (the nearest first, and on from there)
			table.sort(way, function(a, b) return (a.X - K.X) ^ 2 + (a.Z - K.Z) ^ 2 < (b.X - K.X) ^ 2 + (b.Z - K.Z) ^ 2 end)
			i, till, take = 1, nil, nil
			press = now + (perfect and 0.18 or 0.2 + 0.3 * rng:NextNumber())
		end
		local s = way[i]
		if (K.X - s.X) ^ 2 + (K.Z - s.Z) ^ 2 < 9 and not till and now >= press then till = now + P.Still + (perfect and 0.12 or 0.25 * rng:NextNumber()) end
		if till and now >= till then i, till = i + 1, nil end
		local to = way[math.min(i, #way)]
		return { X = to.X - t.Foot.X + now % 0.2, Y = to.Z - t.Foot.Z, Down = now >= press and i <= #way }
	end
end

-- plays wherever most of them are, and hears the footsteps
function Brains.Playtime(W, obj, how, rng)
	local V = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local look, to, door, stop, again = 0, nil, nil, 0, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, T = t.A.Pilot, t.Toy
		if not T then return { X = t.Front.X * 30 + now * 3 % 2, Y = t.Front.Z * 30, Down = false } end
		if now >= look then
			look = now + (perfect and 0.12 or 0.4)
			-- (whoever was run over just now is no use)
			local points, all = {}, t:Seen()
			for _, m in ipairs(all) do if T.Seen or now >= (T.Hit[m] or 0) - 0.15 then table.insert(points, m.Position) end end
			if #points == 0 then for _, m in ipairs(all) do table.insert(points, m.Position) end end
			local most
			for _, s in ipairs((V.Spots(points, T.Seen and P.BoxRadius or P.Wide[T.Kind] * 0.6, perfect and 4 or 2))) do
				local far = math.sqrt((s.X - T.X) ^ 2 + (s.Z - T.Z) ^ 2)
				local worth = s.N / (T.Seen and 1 or 8 + far)
				if not most or worth > most then
					most = worth
					local o = perfect and 0 or 10
					to = W.V3(s.X + o * (rng:NextNumber() - 0.5), 0, s.Z + o * (rng:NextNumber() - 0.5))
				end
			end
		end
		if T.Near and T.Door ~= door then
			door = T.Door
			stop = door - (perfect and 0.16 or 0.02 + 0.75 * rng:NextNumber() ^ 1.4) + (not perfect and rng:NextNumber() < 0.15 and 0.5 or 0)
			again = door + P.Look + (perfect and 0.06 or 0.1 + 0.4 * rng:NextNumber())
		end
		if not to then return { X = t.Front.X * 30 + now * 3 % 2, Y = t.Front.Z * 30, Down = false } end
		return { X = to.X - t.Foot.X, Y = to.Z - t.Foot.Z, Down = not (door and now >= stop and now < again) }
	end
end

function Brains.GhostTrain(W, obj, how, rng)
	local V, M = W.req("ReplicatedStorage/Shared/Util/PilotMoves"), W.req("ReplicatedStorage/Shared/Util/PilotMath")
	local perfect = how == "Perfect"
	local S, last, mid, r, side, swept, before, lookAt, off = nil, nil, nil, 9, 1, 0, nil, 0, 0
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P = t.A.Pilot
		if not t.Snake then
			S = nil
			return { X = 1 + (now * 3) % 2, Y = 1 } -- (a hand on the mouse)
		end
		if not S then S, last, mid = V.Rails(t.Snake.At, t.Snake.Yaw, P), now, nil end
		local real = W.Nose -- (cockpit.luau: a real client drives it)
		if real then
			S.At, S.Yaw = W.V3(real.At.X, real.At.Y, real.At.Z), real.Yaw
			S.Closed = S.Real ~= nil and real.Mark > S.Real
			S.Real = real.Mark
		end
		local dt = math.clamp(now - last, 0, 0.1)
		last = now
		if not mid and now >= lookAt then
			lookAt = now + 0.1
			local points = {}
			for _, m in ipairs(t:Seen(t.Range - 14)) do if now >= (t.Snake.Dizzy[m] or 0) - 1 then table.insert(points, m.Position) end end
			local best = V.Spots(points, 9, 1)[1]
			if best then
				-- they walk on until the track is closed
				local on = W.V3(t.Foot.X - best.X, 0, t.Foot.Z - best.Z)
				mid = W.V3(best.X, 0, best.Z) + (on.Magnitude > 6 and on.Unit * (perfect and 4 or 2) or on * 0)
				if not perfect then mid += W.V3(rng:NextNumber() - 0.5, 0, rng:NextNumber() - 0.5) * 9 end
				r, swept, before = perfect and 9 or 8 + 4 * rng:NextNumber(), 0, nil
				local to = mid - S.At
				local dir = M.Dir(S.Yaw)
				side = -dir.Z * to.X + dir.X * to.Z > 0 and 1 or -1 -- (the middle on its right: clockwise)
			end
		end
		local want, fast = S.Yaw, false
		if mid then
			local rel = W.V3(S.At.X - mid.X, 0, S.At.Z - mid.Z)
			local far = math.max(rel.Magnitude, 0.1)
			local out = rel / far
			local round = W.V3(-out.Z, 0, out.X) * side
			if far > r * 1.5 then
				fast = perfect
				want = M.Yaw(-out + round * math.min(r / far, 0.9) * 1.1)
			else
				local a = math.atan2(out.Z, out.X)
				if before then swept += M.Wrap(a - before) * side end
				before = a
				want = M.Yaw(round + out * math.clamp((r - far) / 5, -0.8, 0.8) + out * (swept > 5.4 and 0.9 or 0))
				if swept > 7.6 or S.Closed then mid = nil end
			end
			if not perfect and now >= off then off = now + 0.3 end
			if not perfect then want += 0.35 * math.sin(now * 5.3) end
		end
		if real then return { X = 1, Y = 1, Go = want, Down = fast } end
		local x, z = V.Drive(S, want, fast and P.Fast or P.Speed, dt, P, t.Foot.X, t.Foot.Z, t.Range - 1)
		S.Closed = false
		if V.Lay(S, W.V3(x, S.At.Y, z), P) then
			local first = V.Loop(S, P.Close, P)
			if first and select(3, V.Land(S, first)) >= P.Small then S.Mark, S.Closed = #S.Trail, true end
		end
		return { X = S.At.X - t.Foot.X, Y = S.At.Z - t.Foot.Z, Down = fast }
	end
end
-- Shrink Lamp: presses in the middle of the best ring there is and pulls it open.
function Brains.ShrinkLamp(W, obj, how, rng)
	local V = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local perfect = how == "Perfect"
	local at, r, side, from, till, wait, down = nil, 0, nil, 0, 0, 0, false
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P = t.A.Pilot
		if down then
			local k = math.clamp((now - from) / (till - from), 0, 1)
			local p = at + side * r * k
			if now >= till + 0.06 then down, wait = false, now + (perfect and 0.12 or 0.25 + 0.5 * rng:NextNumber()) end
			return { X = p.X - t.Foot.X, Y = p.Z - t.Foot.Z, Down = down }
		end
		if now < wait then return at and { X = at.X - t.Foot.X, Y = at.Z - t.Foot.Z, Down = false } or nil end
		local points = {}
		for _, m in ipairs(t:Seen()) do table.insert(points, m.Position) end
		local best, x, z, wide = V.BestHoop(points, P)
		if best <= 0 then return nil end
		at = W.V3(x, 0, z)
		if not perfect then
			at += W.V3(rng:NextNumber() - 0.5, 0, rng:NextNumber() - 0.5) * 5
			wide *= 0.8 + 0.6 * rng:NextNumber()
		end
		r = math.clamp(wide, P.Least, P.Wide)
		local a = rng:NextNumber() * 2 * math.pi
		side = W.V3(math.cos(a), 0, math.sin(a))
		-- (outwards is where it may be out of reach)
		if (at + side * r - W.V3(t.Foot.X, 0, t.Foot.Z)).Magnitude > (at - W.V3(t.Foot.X, 0, t.Foot.Z)).Magnitude then side = -side end
		down, from, till = true, now + 0.05, now + 0.05 + (perfect and 0.35 or 0.5)
		return { X = at.X - t.Foot.X, Y = at.Z - t.Foot.Z, Down = true }
	end
end
function Brains.GiantBathtub(W, obj, how, rng)
	local M, V = W.req("ReplicatedStorage/Shared/Util/PilotMath"), W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local ActPath = W.req("ReplicatedStorage/Shared/Util/ActPath")
	local perfect = how == "Perfect"
	local yaw, look, upAt, tapAt, x, wave = nil, 0, 0, 0, 0, nil
	return function(now)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local P, w = t.A.Pilot, t.Flood
		if not w then
			if now >= look then
				look = now + (perfect and 0.1 or 0.4)
				local bx, bz = thick(t:Seen(), 10)
				if bx then yaw = M.Yaw(W.V3(bx - t.Foot.X, 0, bz - t.Foot.Z)) + (perfect and 0 or 0.25 * (rng:NextNumber() - 0.5)) end
			end
			if not yaw then return nil end
			if wave then wave, tapAt = nil, (t.Ready or now) + (perfect and 0.02 or 0.1 + 0.6 * rng:NextNumber()) end
			if now >= tapAt then upAt, tapAt = now + 0.08, now + 0.4 end
			return { X = yaw, Y = 0, Down = now < upAt }
		end
		if wave ~= w then wave, x, look, tapAt = w, 0, 0, w.From + (perfect and 0.02 or 0.2 + 0.3 * rng:NextNumber()) end
		if now >= look then
			look = now + (perfect and 0.08 or 0.35)
			local k = math.clamp(((w.Hop or now + P.Air) - w.From) / w.Time, 0, 1)
			local s, wide = V.Wave(t.A, w.Far, k)
			local at = ActPath.At(w.Way, s) + w.Dir * P.Ahead
			local side, best = W.V3(-w.Dir.Z, 0, w.Dir.X), -1
			for i = -4, 4 do
				local n = #t:Near(at + side * V.Crest(i / 4, wide) + W.V3(0, 1, 0), P.Radius) - math.abs(i / 4 - w.X) * 0.3
				if n > best then best, x = n, i / 4 end
			end
			if not perfect then x = math.clamp(x + 0.9 * (rng:NextNumber() - 0.5), -1, 1) end
		end
		if not w.Hop and now >= tapAt and now >= (w.Dry or 0) then
			upAt, tapAt = now + 0.07, now + P.Air + (perfect and 0.05 or 0.12 + 0.35 * rng:NextNumber())
		end
		local a = math.asin(x * math.sin(math.rad(P.Steer)))
		local side = W.V3(-w.Dir.Z, 0, w.Dir.X)
		return { X = M.Yaw(w.Dir * math.cos(a) + side * math.sin(a)), Y = 0, Down = now < upAt }
	end
end

-- It points at the best neighbour there is (W.Motif = an id: at that one), paints it and then plays that one's way with that one's brain. Nobody to
-- paint: it pulls the strokes over the row they come in.
function Brains.Copycat(W, obj, how, rng)
	local Motif = W.req("ReplicatedStorage/Shared/Util/Motif")
	local M = W.req("ReplicatedStorage/Shared/Util/PilotMoves")
	local Pilots = W.req("ServerScriptService/Services/PilotService")
	local perfect = how == "Perfect"
	local is, brain, from = nil, nil, 0
	local upAt, tapAt, look = 0, 0, 0
	local aim, pull -- where it points, and { AX, AZ, BX, BZ, Down, Up } the stroke it is at
	return function(now, dt, k)
		local t = W.Acts:Get(obj)
		if not t then return nil end
		local p = Pilots:Of(obj.Owner)
		if p.As then
			if p.As ~= is then
				is, from = p.As, now + (perfect and 1.1 or 1.4) -- (till the picture is up)
				brain = Brains[is.Item.Id](setmetatable({ Acts = { Get = function() return is end } }, { __index = W }), setmetatable({ Item = is.Item }, { __index = obj }), how, rng)
			end
			if now < from or k and k.Item.Id ~= is.Item.Id then return nil end
			return brain(now, dt, k)
		end
		if is then is, tapAt = nil, now + 1 end
		local P = t.A.Pilot
		if not t.ByHand then
			-- the rarest one (or W.Motif): what the server knows of, or on the screen what it sees there (the server hears nothing before the first move)
			local list, eye = t.Hand and t.Hand.List, t.Hand and t.Hand.Eye
			if k and k.My and k.My.List then list, eye = k.My.List, k.My.Eye end
			if not list or #list == 0 then return { X = t.Front.X * 30 + 2 * math.sin(now * 3), Y = t.Front.Z * 30, Down = false } end -- (it looks about)
			local o = list[1]
			for _, e in ipairs(list) do if e.Item.Id == W.Motif or not W.Motif and e.Item.Chance > o.Item.Chance then o = e end end
			if tapAt == 0 then tapAt = now + (W.Chooses or perfect and 0.4 or 0.9) end
			if now >= tapAt and eye and eye.Item == o.Item then upAt, tapAt = now + 0.1, now + 1.5 end
			local foot = o.Foot or o.At
			return { X = foot.X - t.Foot.X, Y = foot.Z - t.Foot.Z, Down = now < upAt }
		end
		local points = {}
		for _, m in ipairs(t:Seen()) do table.insert(points, m.Position + (m.Velocity or W.V3(0, 0, 0)) * 0.6) end
		if pull and now >= pull.Up + 0.05 then pull = nil end
		if #points == 0 then return aim and { X = aim[1], Y = aim[2], Down = false } end
		if not pull and now >= look then
			local pail = t.No == #t.A.Strokes
			local spot = M.Spots(points, pail and t.A.Splash or t.A.Wide / 2, 1)[1]
			if spot then
				local ax, az, bx, bz = spot.X, spot.Z, spot.X, spot.Z
				if not pail then ax, az, bx, bz = Motif.Best(P, points, spot.X, spot.Z, t.A.Wide) end
				local function front(x, z) -- (nobody pulls it behind their own castle; on the ground they stand all round it)
					if t.Height < 2 then return x, z end
					local d = (x - t.Foot.X) * t.Front.X + (z - t.Foot.Z) * t.Front.Z
					local by = math.max(8 - d, 0)
					return x + t.Front.X * by, z + t.Front.Z * by
				end
				ax, az = front(ax, az)
				bx, bz = front(bx, bz)
				local off = perfect and 0 or 13
				ax, az = ax + off * (rng:NextNumber() - 0.5), az + off * (rng:NextNumber() - 0.5)
				bx, bz = bx + off * (rng:NextNumber() - 0.5), bz + off * (rng:NextNumber() - 0.5)
				local d = now + (perfect and 0.15 or 0.35)
				pull = { ax - t.Foot.X, az - t.Foot.Z, bx - t.Foot.X, bz - t.Foot.Z, Down = d, Up = d + (pail and 0.1 or perfect and 0.25 or 0.45) }
				look = pull.Up + P.Every - (perfect and 0.4 or 0.5 - 0.5 * rng:NextNumber())
			end
		end
		if pull then
			local e = math.clamp((now - pull.Down - 0.06) / math.max(pull.Up - pull.Down - 0.1, 0.01), 0, 1)
			aim = now < pull.Down and { pull[1], pull[2] } or { pull[1] + (pull[3] - pull[1]) * e, pull[2] + (pull[4] - pull[2]) * e }
			return { X = aim[1], Y = aim[2], Down = now >= pull.Down and now < pull.Up }
		end
		return aim and { X = aim[1], Y = aim[2], Down = false } or { X = t.Front.X * 30, Y = t.Front.Z * 30, Down = false }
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
	local two = { false, false, At = {} }
	local nextSend = 0
	local Pilots, heard = W.req("ServerScriptService/Services/PilotService"), nil
	return function(now, dt)
		local h = think(now, dt)
		local p = Pilots:Of(player)
		if p and p.From ~= heard then -- (the turret has become somebody else: the kit begins anew as well)
			heard, n, was, last = p.From, math.max(n, p.From), false, nil
			two[1], two[2] = false, false
			table.clear(wire)
		end
		if h then
			for side, name in ipairs({ "Left", "Right" }) do
				local on = h[name]
				if on ~= nil and on ~= two[side] then
					two[side] = on
					n += 1
					if on then two.At[side] = now end
					table.insert(wire, { At = now + lag, Name = "ManButton", on, n, h.X, h.Y, on and h.Since or not on and now - two.At[side] or nil, side })
				end
			end
			if h.Down ~= nil and h.Down ~= was then
				was = h.Down
				n += 1
				if was then downAt = now end
				table.insert(wire, { At = now + lag, Name = "ManButton", was, n, h.X, h.Y, was and h.Since or not was and now - downAt or nil })
			end
			if now >= nextSend and (not last or last.X ~= h.X or last.Y ~= h.Y) then
				nextSend, last = now + SEND, h
				n += 1
				table.insert(wire, { At = now + lag, Name = "ManPilot", n, h.X, h.Y })
			end
		end
		while wire[1] and wire[1].At <= now do
			local e = table.remove(wire, 1)
			remotes[e.Name].OnServerEvent:Fire(player, table.unpack(e, 1, 6))
		end
	end
end

-- For a turret that fires its pilot (Services.HumanShot, the game's own): a body in the barrel that can be put somewhere, and m.Trip as ManningService
-- has it. m.Root is where the server has it.
function Robot.Body(W, m)
	W.Stub("CombatService", { PullShield = function() end })
	local V3, CF, item, foot = W.V3, W.CFrame, m.Obj.Item, m.Obj.CFrame.Position
	local rider, k = item.Act.Rider, item.ModelScale or 1
	if m.Obj.Size then foot -= V3(0, m.Obj.Size.Y / 2, 0) end
	local seat = CF.new(foot + V3((rider.X or 0) * k, rider.Y * k, rider.Z * k)) * CF.Angles(-math.rad(rider.Tilt or 0), 0, 0)
	local place = m.Obj.Model.Parent
	if not rawget(place, "GetPartBoundsInBox") then rawset(place, "GetPartBoundsInBox", function() return {} end) end
	W.Stub("PlacementRules", { Overlaps = function() return false end })
	m.Root = { Position = seat.Position, CFrame = seat, Anchored = true, Parent = true, SetNetworkOwner = function() end }
	m.Character = { Parent = true, PivotTo = function(_, cf) m.Root.CFrame, m.Root.Position = cf, cf.Position end }
	m.Hum = { Health = 100, Parent = true, Died = W.rbx.Signal() }
	m.Seat = { RootUp = 3, RootCF = seat }
	local Shot = W.req("ServerScriptService/Services/HumanShot")
	if not W.ShotOn then
		W.ShotOn = true
		Shot.Init()
	end
	m.Trip = function(at, arc, s, more)
		more.Leave = function() end
		return Shot.Trip(m, at, arc, s, more)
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
	if obj.Item.Act.Rider then Robot.Body(W, m) end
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
