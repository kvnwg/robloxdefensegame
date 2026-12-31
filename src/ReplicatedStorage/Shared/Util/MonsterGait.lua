-- MonsterGait: how each client reads a monster's walk and steps its legs (EnemyAnimController; tuning in
-- Data.Fx.MonsterWalk). User 2026-12-19: "half the time i see the monsters gliding instead of walking".
-- Pure: no Roblox calls, so tools/anim/gait_test.luau runs it outside Studio and gets the same answers.
--
--  * Speed (NewSpeed / Observe): how fast the monster moves, read from its replicated Root. Positions arrive in bursts
--    (the server moves far monsters every 2nd frame, GameConfig.Horde.FarMove, and the network batches 300 roots), so
--    one reading often sees no move and the next sees two or three. The old reading (this tick's move over this tick's
--    time) read 0 on the empty ticks and threw the bunched ones away as teleports (over 80 studs/s), so fast walkers
--    (the Rush speed-up, charges) read near 0 and slid along. Here each move is counted over the time since the last
--    move seen (two moves at a time, so bursts and ticks that don't line up average out). A pause (a 0.2 s hit stop)
--    doesn't count as walking time: a move after a pause counts over at most SpanMult x the usual time between moves.
--    No move for HoldSeconds (or HoldMult x the usual time between moves, if longer) and the monster stands.
--  * StallFor: no new position for this long and the legs hold mid-stride (the server holds the monster still), so
--    they don't step in place while it stands and the speed reading still bridges the pause.
--  * Step: the walk cycle (0..1) moves on by speed x dt / stride, but never by more than 1 / MinSamples of a cycle in
--    one update (1 / (2 x MinSamples) for bug legs, which swing twice a cycle). Drawn less often than that, legs alias:
--    a goblin under the Rush speed-up steps 7 times a second, and drawn 7.5 times a second its legs look still or creep
--    backwards. When the cap holds the cadence back, the legs take bigger steps instead (boost, at most MaxStrideBoost).
--  * Plan: which update a monster gets this tick, from how far it is from the camera, whether the camera sees it and
--    its rank among the near ones in view. EnemyAnimController runs the same rules inline (keep them in step), and
--    also updates a monster at once when its hit stop ends between its updates or it moves while held in one.
--  * EnemyAnimController also runs StallFor, Step, DoubleShare, Turn and OnTick inline (2026-12-19: they run for every
--    monster update, and the calls cost more than the rules): a change here goes there too.
-- Every function takes the walk's numbers as Config(Data.Fx.MonsterWalk), made once (nil = the defaults): Observe, Step
-- and the rest run for every monster update, so they read numbers that are already checked.
local MonsterGait = {}

local function num(v, default: number): number
	return type(v) == "number" and v or default
end

-- the numbers this module reads, when Data.Fx.MonsterWalk leaves one out
local DEFAULTS = {
	Radius = 150, Near = 70, MaxFull = 32, MidDiv = 4, FarRadius = 400, FarDiv = 4, MinSeenHz = 6, UnseenDiv = 8,
	UnseenRadius = 40, HoldSeconds = 0.3, HoldMult = 2.5, SpanMult = 1.5, SpeedRate = 8, StopRate = 12,
	TeleportSpeed = 200, MinMove = 0.02, MinSamples = 3, MaxStrideBoost = 1.4, StallSeconds = 0.1, StallMult = 1.5,
}

-- A copy of cfg (Data.Fx.MonsterWalk) with every number this module reads filled in and in range.
function MonsterGait.Config(cfg)
	local c = {}
	if type(cfg) == "table" then
		for k, v in pairs(cfg) do
			c[k] = v
		end
	end
	for k, v in pairs(DEFAULTS) do
		c[k] = num(c[k], v)
	end
	c.MinSamples = math.max(c.MinSamples, 2)
	c.MaxStrideBoost = math.max(c.MaxStrideBoost, 1)
	c.MinSeenHz = math.max(c.MinSeenHz, 1e-3)
	local fs = type(c.FarScale) == "table" and c.FarScale or {}
	c.FarScale = { Min = num(fs.Min, 1), Max = num(fs.Max, 3) }
	return c
end

local BASE = MonsterGait.Config(nil)

-- A speed reading for a monster first seen at (x, z) (flat) at time now (seconds, os.clock).
--   X, Z, T  where and when the last move was seen;  S  when the last sample was taken
--   I        the usual seconds between moves seen (how often its position arrives)
--   PD, PS   the move before this one: studs and the seconds it was counted over
--   Stand    it stood still (or nothing is known yet)
function MonsterGait.NewSpeed(x: number, z: number, now: number)
	return { X = x, Z = z, T = now, S = now, I = 1 / 30, PD = 0, PS = 0, Stand = true, Speed = 0 }
end

-- The seconds of no move after which a monster stands.
function MonsterGait.HoldFor(g, c): number
	c = c or BASE
	return math.max(c.HoldSeconds, c.HoldMult * g.I)
end

-- A new sample of the monster's Root at (x, z) at time now. Returns the speed (studs/s).
function MonsterGait.Observe(g, now: number, x: number, z: number, c): number
	c = c or BASE
	local gap = now - g.S -- seconds since the last sample
	if gap <= 0 then
		return g.Speed
	end
	g.S = now
	local since = now - g.T -- seconds since the last move seen (>= gap)
	local hold = math.max(c.HoldSeconds, c.HoldMult * g.I)
	local dx, dz = x - g.X, z - g.Z
	local d2 = dx * dx + dz * dz
	local minMove = c.MinMove
	if d2 > minMove * minMove then
		local d = math.sqrt(d2)
		local paused = g.Stand or since > hold
		-- the walking time this move covers: the time since the last move, but after a pause no more than the usual
		-- time between moves (it only just set off again), and never less than this sample's gap
		local span = math.max(gap, math.min(since, c.SpanMult * g.I))
		g.X, g.Z, g.T = x, z, now
		if d / span > c.TeleportSpeed then
			g.PD, g.PS, g.Stand = 0, 0, true -- a jump (put somewhere new, streamed in again), not a walk
			return g.Speed
		end
		if paused then
			g.PD, g.PS = 0, 0
		else
			g.I += (since - g.I) * 0.25
		end
		local raw = (d + g.PD) / (span + g.PS)
		g.PD, g.PS, g.Stand = d, span, false
		g.Speed += (raw - g.Speed) * (1 - math.exp(-span * c.SpeedRate))
	elseif since > hold then
		g.Stand = true
		g.Speed *= math.exp(-gap * c.StopRate)
		if g.Speed < 0.05 then
			g.Speed = 0
		end
	end
	return g.Speed
end

-- One update's step of the walk cycle. phase 0..1; speed studs/s; stride studs per cycle (two steps); dt seconds since
-- this monster's last update; mult = how many times its fastest joint swings per cycle (2 for bug legs, else 1).
-- Returns the new phase, the stride boost (1 = none) the legs should use, and the part of a cycle it moved.
function MonsterGait.Step(phase: number, speed: number, stride: number, dt: number, c, mult: number?): (number, number, number)
	c = c or BASE
	local adv = math.max(speed, 0) * math.max(dt, 0) / math.max(stride, 0.1)
	local cap = 1 / (c.MinSamples * math.max(mult or 1, 1))
	local boost = 1
	if adv > cap then
		boost = math.min(adv / cap, c.MaxStrideBoost)
		adv = cap
	end
	return (phase + adv) % 1, boost, adv
end

-- How much of a joint that swings twice a cycle (a head's nod, a walker's bob) still shows when the cycle moved `adv`
-- in one update: 1 while it is drawn at least MinSamples times a swing, fading to 0 at half that.
function MonsterGait.DoubleShare(adv: number, c): number
	return math.clamp(2 - adv * 2 * (c or BASE).MinSamples, 0, 1)
end

-- Radians an oscillator turning at `rate` (radians/s) moves in one update of dt seconds, capped like Step (wings: a
-- wasp's beat about 5 times a second).
function MonsterGait.Turn(rate: number, dt: number, c): number
	return math.min(math.abs(rate) * math.max(dt, 0), 2 * math.pi / (c or BASE).MinSamples)
end

-- How far from the camera a monster of this Size (model attribute Scale) still walks on screen when it is in view.
function MonsterGait.FarCut(scale: number?, c): number
	c = c or BASE
	local s = math.clamp(num(scale, 1), c.FarScale.Min, math.max(c.FarScale.Max, c.FarScale.Min))
	return math.max(c.FarRadius * s, c.Radius)
end

-- Which update a monster gets. dist = studs from the camera; seen = in the camera's view; rank = its place (1 = nearest)
-- among the monsters in view within Radius (ignored otherwise); farCut = FarCut(its Size); seenCap = the most ticks
-- apart a monster in view may update (SeenCap of the tick rate; nil = no cap). Returns:
--   div   it updates every div-th tick (OnTick; 2.5 = 2 updates in 5 ticks; 0 = not now: its pose waits)
--   full  every animated joint; false = only the joints that walk (legs and arms, wings, a hopper's hop, a flyer's or
--         floater's hover, a serpent's wave). The caller gives bosses every joint anyway.
--   out   too far to matter: back to its rest pose (the caller resets it once)
function MonsterGait.Plan(dist: number, seen: boolean, rank: number?, farCut: number, c, seenCap: number?): (number, boolean, boolean)
	c = c or BASE
	local cap = num(seenCap, math.huge)
	if dist > farCut then
		return 0, false, true
	end
	if seen and dist <= c.Radius then
		local r = rank or math.huge
		if r <= c.MaxFull and dist <= c.Near then
			return 1, true, false
		elseif r <= c.MaxFull * 3 then
			return math.min(2, cap), true, false
		end
		return math.min(c.MidDiv, cap), true, false
	elseif seen then
		return math.min(c.FarDiv, cap), false, false
	elseif dist <= c.UnseenRadius then
		return c.UnseenDiv, false, false -- out of view, but its shadow can reach the screen
	end
	return 0, false, false -- out of view and farther: it waits until the camera turns to it
end

-- Seconds without a new position after which a monster's legs hold (the server holds it still: a hit stop this client
-- missed, a swing at a wall), given gap = the usual seconds between its new positions: never less than StallSeconds,
-- and StallMult x the gap when they come farther apart (a network that batches doesn't make its legs stutter).
function MonsterGait.StallFor(gap: number, c): number
	c = c or BASE
	return math.max(c.StallSeconds, c.StallMult * gap)
end

-- The most ticks apart a monster in view may update at tickHz ticks a second, so it still updates MinSeenHz times a
-- second at low frame rates (under 30 fps every frame is a tick and fewer come). Not a whole number in between: at
-- 15 ticks a second it is 2.5 (OnTick).
function MonsterGait.SeenCap(tickHz: number, c): number
	return math.max(1, num(tickHz, 30) / (c or BASE).MinSeenHz)
end

-- Is tick n (a count that goes up by 1 a tick, plus the monster's own offset) one of the updates of a monster that
-- updates every div-th tick? A whole div: every div-th tick (n % div == 0); between, as evenly as it goes (2.5: ticks
-- 3 and 5 of every 5); div <= 1: every tick. n % div < 1 is floor(n / div) ~= floor((n - 1) / div) (a multiple of div
-- lies in (n - 1, n]) without the two floors; EnemyAnimController writes it inline.
function MonsterGait.OnTick(n: number, div: number): boolean
	return n % div < 1
end

return MonsterGait
