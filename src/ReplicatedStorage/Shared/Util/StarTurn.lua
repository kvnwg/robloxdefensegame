-- StarTurn: the night sky a pilot of the Star Bear turns with their hand (Acts.StarBear Pilot, TurretPilots.StarBear, TurretShows.StarBear). Twelve stars
-- hang in front of an old drawing of a bear, some near, some far away. Seen from just the right side each of them sits on its place in the drawing;
-- from any other side they are a heap of stars. The server only knows how many degrees off it is, the screens draw the rest. Pure maths.
--   sky = { U, V } the right side: degrees to the right, and up. The pointer is in studs (Services.PilotService), x to the right and y down: Stud of them for a degree
local StarTurn = {}

StarTurn.Count = 12
StarTurn.Stud = 0.4
-- how deep each star is (1 = all of it): the deep ones are off their place soonest. Dealt out anew for every sky
local DEEP = { 0.16, 0.24, 0.33, 0.42, 0.5, 0.58, 0.66, 0.74, 0.82, 0.9, 0.96, 1 }

function StarTurn.Deep(i: number, no: number): number
	local n = StarTurn.Count
	local d = DEEP[(i * 5 + no * 7) % n + 1]
	return (i * 7 + no * 3) % 5 < 2 and -d or d
end

-- degrees between where your hand has turned it and the right side; the two ways one by one, and all in all
function StarTurn.Off(x: number, y: number, sky): (number, number, number)
	local du, dv = x / StarTurn.Stud - sky.U, -y / StarTurn.Stud - sky.V
	return du, dv, math.sqrt(du * du + dv * dv)
end

-- does a star this deep sit on its place? P = Act.Pilot: within Fit degrees all of them do
function StarTurn.Sits(deep: number, off: number, P): boolean
	return math.abs(deep) * off <= P.Fit
end
function StarTurn.Sitting(off: number, no: number, P): number
	local n = 0
	for i = 1, StarTurn.Count do if StarTurn.Sits(StarTurn.Deep(i, no), off, P) then n += 1 end end
	return n
end

-- how good a bear that is, 0 to 1
function StarTurn.Well(off: number, P): number
	return math.clamp((P.Lost - off) / (P.Lost - P.Fit), 0, 1) ^ P.Hard
end
function StarTurn.Size(well: number, great: boolean?, P): number
	return great and P.Great or P.Small + (P.Large - P.Small) * well
end

-- the next right side: so many degrees from where your hand is now (x, y: the pointer), a = which way (radians), never past Most
function StarTurn.Next(x: number, y: number, a: number, far: number, most: number)
	local u, v = x / StarTurn.Stud, -y / StarTurn.Stud
	local best, bestFar
	for i = 0, 7 do -- (the first way that stays inside; else the one that gets farthest)
		local b = a + i * math.pi / 4
		local nu, nv = u + far * math.cos(b), v + far * math.sin(b)
		local out = math.sqrt(nu * nu + nv * nv)
		if out <= most then return { U = nu, V = nv } end
		nu, nv = nu * most / out, nv * most / out
		local d = math.sqrt((nu - u) ^ 2 + (nv - v) ^ 2)
		if d > (bestFar or -1) then best, bestFar = { U = nu, V = nv }, d end
	end
	return best
end

return StarTurn
