-- HitReactDebug: Studio DEBUG "WatchHitReact" (RunManager), for the hit-stop check in
-- docs/design-review/hit-react/BRIEF.md. Logs one monster's speed and hit-stop state every frame for a few seconds,
-- then a summary. Not a service: RunManager requires it when the command is used.
-- arg = "seconds [poke] [boss]":
--   seconds  how long to watch (default 3, 1 to 10)
--   poke     you hit the monster every POKE_EVERY seconds with a tiny hit of your own (a player hit, so it stops the
--            monster, as steady turret fire would). Without it, let your turrets shoot it.
--   boss     watch the nearest boss instead of the nearest monster
-- The monster watched is the nearest one at least MIN_DISTANCE studs from you (so it walks toward you instead of
-- standing and swinging at you). One line a frame: seconds since the start, speed (studs a second, from how far its
-- feet moved since the last frame), STOP / IMMUNE / WALK (EnemyService, Data.HitReact), ATTACK when it is going for a
-- target, and its health.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local EnemyService = require(script.Parent.EnemyService)
local HitReact = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("HitReact"))
local HitReactRules = require(RS:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("HitReactRules"))

local POKE_EVERY = 0.1
local MIN_DISTANCE = 15
local STILL = 0.05 -- studs a second: slower than this counts as standing

local HitReactDebug = {}
local busy = false

local function flatDist(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function pick(from: Vector3, boss: boolean)
	local best, bestD, any, anyD
	for _, s in pairs(EnemyService:GetEnemies()) do
		if (s.Data.IsBoss == true) == boss then
			local d = flatDist(s.Ground, from)
			if d >= MIN_DISTANCE and (not bestD or d < bestD) then
				best, bestD = s, d
			end
			if not anyD or d < anyD then
				any, anyD = s, d
			end
		end
	end
	return best or any
end

local function stateOf(s, now: number): string
	if now < (s.StopUntil or 0) then
		return "STOP"
	elseif now < (s.ImmuneUntil or 0) then
		return "IMMUNE"
	end
	return "WALK"
end

function HitReactDebug.Watch(player: Player?, arg)
	if busy then
		print("[HitReact] already watching a monster")
		return
	end
	local words = type(arg) == "string" and string.split(arg, " ") or {}
	local seconds = math.clamp(tonumber(words[1]) or 3, 1, 10)
	local poke = table.find(words, "poke") ~= nil
	local boss = table.find(words, "boss") ~= nil
	local function myPos(): Vector3
		local hrp = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		return hrp and hrp.Position or Vector3.zero
	end
	local s = pick(myPos(), boss)
	if not s then
		print("[HitReact] no " .. (boss and "boss" or "monster") .. " to watch")
		return
	end
	busy = true
	local isBoss = s.Data.IsBoss == true
	print(("[HitReact] watching %s%s for %.1f s%s. Stop %.2f s, immune %.2f s after it (most standing a monster gets under steady fire: %d%%). Its speed %.1f studs/s."):format(
		s.Data.Name or s.Data.Id, isBoss and " (boss)" or "", seconds, poke and ", poking it every 0.1 s" or "",
		HitReact.StopSeconds or 0, HitReactRules.ImmuneSeconds(HitReact, isBoss),
		math.floor(HitReactRules.StandShare(HitReact, isBoss) * 100 + 0.5), s.Speed or 0))

	local t0 = os.clock()
	local lastPos, lastT = s.Ground, t0
	local nextPoke = t0
	local stops = {} -- seconds each stop stood still
	local cur -- the stop being measured: { Stood }
	local lastStop = s.StopUntil or 0
	local total, standing, walkDist, walkTime = 0, 0, 0, 0
	-- the same over whole stop-and-walk cycles (from the first stop to the latest), so a short watch that ends
	-- right after a stop doesn't count more standing than the rule allows
	local mark, cycTotal, cycStanding = nil, 0, 0
	local first = true -- the first frame only starts the measure (its step may have run before or after this)
	local function pokeIt(now: number)
		nextPoke = now + POKE_EVERY
		-- a tiny hit from you: stops the monster like a turret shot, never kills it
		EnemyService:Damage(s, math.max(s.MaxHealth * 1e-4, 1e-3), { Player = player, Kind = "Turret", From = myPos() })
	end
	local conn
	local function finish(why)
		conn:Disconnect()
		busy = false
		local list = {}
		for _, v in ipairs(stops) do
			table.insert(list, ("%.3f"):format(v))
		end
		local share, over
		if cycTotal > 0 then
			share, over = cycStanding / cycTotal, ("%.2f s of whole stop-and-walk cycles"):format(cycTotal)
		else
			share, over = total > 0 and standing / total or 0, ("%.2f s"):format(total)
		end
		print(("[HitReact] summary%s: %d stops, stood %s s; walked %.1f studs/s between stops (its speed %.1f); standing %d%% of %s (the rule allows at most %d%%)"):format(
			why or "", #stops, #list > 0 and table.concat(list, ", ") or "-", walkTime > 0 and walkDist / walkTime or 0,
			s.Speed or 0, math.floor(share * 100 + 0.5), over,
			math.floor(HitReactRules.StandShare(HitReact, isBoss) * 100 + 0.5)))
	end
	-- Each line shows the move of the latest EnemyService step. Roblox doesn't promise which Heartbeat handler runs
	-- first, so at the start and end of a stop one line can show the state of the next frame (STOP with a speed,
	-- or IMMUNE at speed 0). The stood times in the summary count frames at speed 0: 0.2 s is 11 or 12 frames at 60 fps.
	conn = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if EnemyService:GetEnemies()[s.Model] ~= s then
			finish(" (the monster died or was removed)")
			return
		end
		if now - t0 > seconds then
			finish()
			return
		end
		if first then
			first = false
			lastPos, lastT = s.Ground, now
			if poke then
				pokeIt(now)
			end
			return
		end
		local dt = now - lastT
		local moved = flatDist(s.Ground, lastPos)
		local speed = dt > 0 and moved / dt or 0
		lastPos, lastT = s.Ground, now
		-- the state that held during this frame's step (read before this frame's poke)
		local st = stateOf(s, now)
		local note = ""
		if (s.StopUntil or 0) ~= lastStop then
			lastStop = s.StopUntil or 0
			if mark then
				cycTotal, cycStanding = total - mark.Total, standing - mark.Standing
			else
				mark = { Total = total, Standing = standing }
			end
			cur = { Stood = 0 }
			table.insert(stops, 0)
			note = ("  <- hit: stopped for %.3f s, then immune %.3f s"):format(HitReact.StopSeconds or 0,
				(s.ImmuneUntil or 0) - (s.StopUntil or 0))
		end
		if dt > 0 then
			total += dt
			if speed < STILL then
				standing += dt
				if cur then
					cur.Stood += dt
					stops[#stops] = cur.Stood
				end
			else
				-- it moves again: that stop is measured. A turret's hit can land after this frame's step, so the frame the stop
				-- starts on may still show movement: a stop is closed only by a moving frame after at least one still one.
				if cur and cur.Stood > 0 then
					cur = nil
				end
				walkDist += moved
				walkTime += dt
			end
		end
		print(("[HitReact] %6.3f  speed %6.2f  %-6s%s  hp %s/%s%s"):format(now - t0, speed, st, s.Target and " ATTACK" or "",
			tostring(math.ceil(s.Health)), tostring(math.ceil(s.MaxHealth)), note))
		if poke and now >= nextPoke then
			pokeIt(now)
		end
	end)
end

return HitReactDebug
