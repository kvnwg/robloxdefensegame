-- Instant Replay (Shared.Turrets.InstantReplay): two acts of old footage (the monsters of a crowd as they were a moment ago run into
-- themselves, one after the other, each a small blast), then the last Window seconds of the castle again: piece by piece whoever stands where
-- the other turrets hit then is hit, as much of it where they hit much, all from its own DPS; what is left goes into the flash at
-- the end. With nothing on the film (it stands alone) it goes on with old footage.
-- Shows: Echo(whose echo runs (a list; one can be in it more than once), seconds till the first crash, seconds to the next); Crash(where the last
--   one crashes); Replay(how many seconds ago it starts, seconds till the clap, seconds it plays, the middle of it); Flash(where).
local Services = script.Parent.Parent
local TurretFilm = require(Services.TurretFilm)
local V3 = Vector3.new
local InstantReplay = {}

function InstantReplay.Step() TurretFilm.Keep() end

local function flat(v) return V3(v.X, 0, v.Z) end

local function echo(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Crowd)
	if not aim then return nil end
	t:Aim(aim)
	local list = {}
	for _, o in ipairs(t:Near(m and m.Position or aim, A.Crowd)) do
		if #list < A.Echoes then table.insert(list, o) end
	end
	if #list == 0 then return nil end
	local alone = #list
	while #list < A.Few do table.insert(list, list[(#list - alone) % alone + 1]) end
	t:Show("Echo", list, A.Lead, A.Next)
	local shot = t:Shot(t:Budget(A.Every))
	for i, o in ipairs(list) do
		t:Later(A.Lead + A.Next * (i - 1), function()
			local at = o.Position -- (when it has died meanwhile: where that was)
			t:Blast(at, A.Crash, shot.Left / (#list - i + 1), { Shot = shot })
			if i == #list then
				t:Show("Crash", at)
				t:Done(shot)
			end
		end)
	end
	return A.Every
end

local function replay(t, pieces, sum, mid)
	local A = t.A
	t:Aim(mid)
	t:Show("Replay", A.Window, A.Clap, A.Plays, t:Ground(mid.X, mid.Z))
	local shot = t:Shot(t:Budget(A.EveryReplay))
	local left = sum
	for i, piece in ipairs(pieces) do
		t:Later(A.Clap + A.Plays * (i - 0.5) / #pieces, function()
			if piece.Sum <= 0 then return end
			local list, there = {}, {}
			for _, e in ipairs(piece) do
				for _, o in ipairs(t:Near(e.P, A.Spot)) do
					if not there[o] then
						there[o] = true
						table.insert(list, o)
					end
				end
			end
			t:Share(list, shot.Left * 0.9 * math.min(piece.Sum / left, 1), { Shot = shot })
			left -= piece.Sum
		end)
	end
	t:Later(A.Clap + A.Plays, function()
		t:Show("Flash", t:Ground(mid.X, mid.Z))
		t:Blast(mid, A.Round, shot.Left, { Shot = shot })
		t:Done(shot)
	end)
	return A.EveryReplay
end

function InstantReplay.Act(t)
	local A = t.A
	t.No = (t.No or 0) + 1
	if t.No >= A.Cycle then
		local _, aim = t:Pick("Pack", A.Crowd)
		if not aim then return nil end
		local far = t.Range + 6
		local pieces, sum, mid = TurretFilm.Cut(A.Window, A.Pieces, function(p) return flat(p - t.Pos).Magnitude < far end)
		-- somebody must be there to see it, and a gunner decides where
		if mid and sum >= A.Least and #t:Near(mid, A.Round) > 0 and not (t.Wish and flat(mid - t.Wish).Magnitude > A.Near) then
			t.No = 0
			return replay(t, pieces, sum, mid)
		end
	end
	return echo(t)
end

return InstantReplay
