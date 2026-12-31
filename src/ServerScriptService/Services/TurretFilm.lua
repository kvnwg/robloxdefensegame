-- TurretFilm: where the new turrets hit in the last few seconds, for the one that plays it back (Services.Acts.InstantReplay). It
-- only runs while such a turret stands (Film.Keep). Hits close together in place and time are one entry: a tenth of a second, a
-- square of CELL studs. What a turret with Act.Films does is never filmed, so nothing is ever a replay of a replay.
local TurretFilm = {}

local TICK, CELL, SECONDS = 0.1, 6, 4 -- how fine, and how far back it goes
local slices = {}                     -- [tenth of a second] = { [square] = { P (where), S (seconds of its turret's DPS) } }
local last, till = 0, 0

-- Somebody wants to see it: film for the next few seconds.
function TurretFilm.Keep()
	till = os.clock() + SECONDS
end

-- t hit a monster at `at` (Services.TurretActs, every hit).
function TurretFilm.Note(t, at: Vector3, seconds: number)
	local now = os.clock()
	if now > till or t.A.Films or t.Item.Act.Films then return end
	local n = math.floor(now / TICK)
	if n ~= last then
		last = n
		for k in pairs(slices) do if k < n - SECONDS / TICK then slices[k] = nil end end
	end
	local slice = slices[n]
	if not slice then
		slice = {}
		slices[n] = slice
	end
	local key = math.floor(at.X / CELL) * 4096 + math.floor(at.Z / CELL)
	local e = slice[key]
	if e then e.S += seconds else slice[key] = { P = at, S = seconds } end
end

-- The last `seconds`, cut in n pieces of the same length, the oldest first: pieces[i] = { Sum, { P, S }, ... }. Also the sum of all of
-- them and the middle of it (nil: nothing on it). fits(point): may that hit be in it.
function TurretFilm.Cut(seconds: number, n: number, fits)
	local from = os.clock() - seconds
	local pieces, sum, mid = {}, 0, Vector3.zero
	for i = 1, n do pieces[i] = { Sum = 0 } end
	for k, slice in pairs(slices) do
		local i = math.floor((k * TICK - from) / seconds * n) + 1
		if i >= 1 and i <= n then
			for _, e in pairs(slice) do
				if fits(e.P) then
					table.insert(pieces[i], e)
					pieces[i].Sum += e.S
					sum += e.S
					mid += e.P * e.S
				end
			end
		end
	end
	return pieces, sum, sum > 0 and mid / sum or nil
end

return TurretFilm
