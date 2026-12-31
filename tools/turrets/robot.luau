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

-- looks where they are thickest, hands over the eyes, and looks again as soon as somebody there turns round (or a little too early, or too late)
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
