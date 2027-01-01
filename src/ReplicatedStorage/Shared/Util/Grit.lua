-- Grit: the maths of the one shared limit on holding, slowing and moving monsters (numbers and why: Data.Grit).
-- Pure: no Roblox calls, the caller passes the time, so the game, the tests and the bench get the same answers.
-- A monster's allowance is one small table g, made the first time something works on it (Grit.New) and refilled only when
-- it is asked for (from the seconds since it was last touched), so a horde of 300 costs nothing a frame.
--   g = { Hold = seconds left, Move = studs left, At = time of the last refill, Speed = its walking speed (studs/s) }
-- cost = Grit.Cost(isBoss, isElite). wave = the wave being played: later waves refill slower.
local Data = script.Parent.Parent:WaitForChild("Data")
local G = require(Data:WaitForChild("Grit"))

local Grit = {}
Grit.Data = G

-- a value that goes from its Early to its Late number between the waves of Data.Grit.Ramp
local function ramp(v, wave: number): number
	local r = G.Ramp
	local k = math.clamp(((wave or 1) - r.From) / math.max(r.To - r.From, 1), 0, 1)
	return v.Early + (v.Late - v.Early) * k
end

-- seconds of holding, and studs of moving, that come back each second at a wave
function Grit.HoldRefill(wave: number): number
	return ramp(G.Hold.Refill, wave)
end
function Grit.MoveRefill(wave: number, speed: number?): number
	local r = ramp(G.Move.Refill, wave)
	if speed then r = math.min(r, G.Move.SpeedShare * speed) end
	return r
end

-- the least share of the time a monster walks over `seconds`, whatever works on it (for the tests and the bench)
function Grit.WalkShare(wave: number, seconds: number, cost: number?): number
	local c = cost or 1
	return math.clamp(1 - (G.Hold.Full / seconds + Grit.HoldRefill(wave)) / c, 0, 1)
end

function Grit.Cost(isBoss: boolean?, isElite: boolean?): number
	return isBoss and G.Cost.Boss or isElite and G.Cost.Elite or G.Cost.Normal
end

function Grit.New(now: number, speed: number?)
	return { Hold = G.Hold.Full, Move = G.Move.Full, At = now, Speed = speed }
end

-- brings g up to date
function Grit.Refill(g, now: number, wave: number)
	local dt = now - g.At
	if dt <= 0 then return end
	g.At = now
	g.Hold = math.min(G.Hold.Full, g.Hold + dt * Grit.HoldRefill(wave))
	g.Move = math.min(G.Move.Full, g.Move + dt * Grit.MoveRefill(wave, g.Speed))
end

-- Something wants to hold a monster for `want` seconds from now; `held` = seconds it is held already (0 if not). Pays and
-- returns how long it is held from now on (all of it, the seconds it already had included), or 0: it shrugs it off.
function Grit.Hold(g, now: number, wave: number, cost: number, want: number, held: number?): number
	Grit.Refill(g, now, wave)
	held = math.max(held or 0, 0)
	want = math.max(want, G.Hold.Min)
	if want <= held then return held end -- it already stands that long: nothing to pay
	local more = math.min(want - held, g.Hold / cost)
	if more <= 0 or held + more < G.Hold.Min then return held end
	g.Hold -= more * cost
	return held + more
end

-- Seconds that were paid and not held after all (somebody let go of it early).
function Grit.Back(g, cost: number, seconds: number)
	g.Hold = math.min(g.Hold + math.max(seconds, 0) * cost, G.Hold.Full)
end

-- A hit stop of `seconds` (D22): only from the top half of the allowance. Pays and returns true, or false.
function Grit.Stop(g, now: number, wave: number, cost: number, seconds: number): boolean
	Grit.Refill(g, now, wave)
	local pay = seconds * cost
	if g.Hold - pay < G.Hold.Full * G.Hold.StopShare - 1e-9 then return false end
	g.Hold -= pay
	return true
end

-- How much of a move (studs, seconds) the monster would let through now: studs and seconds, shortened together, or 0, 0
-- when it shrugs it off. The seconds are paid from the hold allowance too: a monster in the air doesn't walk (`held` =
-- seconds it is held already, which are paid). Nothing is paid yet: the caller looks for a safe place to land first,
-- then calls PayMove with what really happens.
function Grit.CanMove(g, now: number, wave: number, cost: number, studs: number, seconds: number, held: number?): (number, number)
	Grit.Refill(g, now, wave)
	seconds = math.max(seconds, G.Move.MinSeconds)
	local k = math.min(1, (g.Hold / cost + (held or 0)) / seconds)
	if studs > 0 then k = math.min(k, g.Move / (studs * cost)) end
	local s = studs * k
	if k <= 0 or s < math.min(G.Move.Min, studs) or (studs <= 0 and seconds * k < G.Move.MinSeconds) then return 0, 0 end
	return s, math.max(seconds * k, G.Move.MinSeconds)
end
function Grit.PayMove(g, cost: number, studs: number, seconds: number, held: number?)
	g.Move = math.max(0, g.Move - studs * cost)
	g.Hold = math.max(0, g.Hold - math.max(seconds - (held or 0), 0) * cost)
end

-- Something wants to lure a monster for `want` seconds from now; `had` = seconds it is lured already. Pays the seconds it
-- hadn't (a share of a hold each) and returns how long it is lured from now on, or 0: it can resist.
function Grit.Lure(g, now: number, wave: number, cost: number, want: number, had: number?): number
	Grit.Refill(g, now, wave)
	local L = G.Lure
	had = math.max(had or 0, 0)
	want = math.max(want, L.Min)
	if want <= had then return had end
	local more = math.min(want - had, g.Hold / (L.Share * cost))
	if had + more < L.Min then return had end
	g.Hold -= more * L.Share * cost
	return had + more
end

-- a slow never goes under the floor
function Grit.Slow(factor: number): number
	return math.clamp(factor, G.Slow.MinFactor, 1)
end

-- how many of `alive` monsters may be held at one moment
function Grit.MaxHeld(alive: number): number
	return math.max(G.Share.AtLeast, math.floor(alive * G.Share.Of))
end

return Grit
