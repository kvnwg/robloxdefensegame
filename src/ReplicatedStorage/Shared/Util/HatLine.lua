-- HatLine: who gets one of the Party Cake's party hats while its pilot sweeps over the lane (Services.Acts.PartyCake .Pilot and
-- Controllers.TurretPilots.PartyCake: the same on both sides, so what you see at once is what the server finds a moment later). Pure maths.
-- L = { N = hats in the stack, Given = { who, ... } in that order, On = { [who] = how many }, Line = { who, ... } swept over, waiting for theirs,
--   Next = when the next one may drop, First = when the first one did }; who = whatever the caller calls a monster by.
local PilotMoves = require(script.Parent.PilotMoves)

local HatLine = {}

-- how many hats there are, after so many waves (P = Act.Pilot, most = Act.Candles)
function HatLine.Stack(waves: number, P, most: number): number
	local k = most > 1 and math.clamp((waves - 1) / (most - 1), 0, 1) or 1
	return math.floor(P.Hats[1] + (P.Hats[2] - P.Hats[1]) * k + 0.5)
end

-- how many one of them wears: a big one a tower of them
function HatLine.Most(boss: boolean?, elite: boolean?, P): number
	return boss and P.Wears.Boss or elite and P.Wears.Elite or 1
end

function HatLine.New(n: number)
	return { N = n, Given = {}, On = {}, Line = {}, Next = 0 }
end

-- your hand went from ax, az to bx, bz: does that touch who stands at x, z and is r wide? Then they get in the line (unless they have theirs).
function HatLine.Sweep(L, who, x: number, z: number, r: number, most: number, ax: number, az: number, bx: number, bz: number, touch: number)
	if #L.Given + #L.Line >= L.N then return end
	local has = L.On[who] or 0
	if has >= most or PilotMoves.Off(x, z, ax, az, bx, bz) > touch + r then return end
	if table.find(L.Line, who) then return end
	table.insert(L.Line, who)
end

-- the next one that gets a hat now (nil: nobody, or it is too soon); all = whoever still waits, at once
function HatLine.Take(L, now: number, every: number, all: boolean?)
	if #L.Line == 0 or #L.Given >= L.N or not all and now < L.Next then return nil end
	local who = table.remove(L.Line, 1)
	L.Next = now + every
	L.First = L.First or now
	table.insert(L.Given, who)
	L.On[who] = (L.On[who] or 0) + 1
	return who
end

return HatLine
