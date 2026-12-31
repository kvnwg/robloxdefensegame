-- The Party Cake (Shared.Turrets.PartyCake): as many candles as waves it has stood (t.Waves, at most Candles). They go off one after the
-- other, a handful at a time looks for monsters, each for one of its own while there are enough, follows it and bursts there (t:Blast).
-- More candles: more, smaller bangs, and more of them in all (t:Grow).
-- Shows: Fire(number of the first candle, who each one is after (one after the other), where that is now, seconds till that first one
--   goes, seconds between two, seconds in the air, how wide a bang is). State Candles = how many it has.
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local PartyCake = {}

local function count(t)
	t.N = math.clamp(t.Waves, 1, t.A.Candles)
	t:Set("Candles", t.N)
	t:Grow((t.N - 1) / (t.A.Candles - 1))
end
PartyCake.Start = count
PartyCake.WaveStart = count

local function where(t, m)
	return m.Data.Flying and m.Position or t:Ground(m.Position.X, m.Position.Z)
end

-- candles first to last look for somebody and go
local function light(t, first, last, volley)
	local A = t.A
	local _, aim = t:Pick("Pack", volley.Wide)
	if not aim then return end -- (nobody there any more: they stay on the cake)
	t:Aim(aim)
	-- first the one in the thickest crowd, then everybody it can reach, those no rocket has been after yet before the others
	local list = t:Manned() and t:Near(aim, A.Around) or t:Seen()
	for i = #list, 2, -1 do
		local j = t.Rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
	table.sort(list, function(a, b) return (volley.Had[a] or 0) < (volley.Had[b] or 0) end)
	local thick = ActAim.Grab(t, aim, volley.Wide)
	if thick and first == 1 then table.insert(list, 1, thick) end
	local mobs, points = {}, {}
	for i = first, last do
		local k = i - first
		local m = #list > 0 and list[k % #list + 1] or nil
		if m then volley.Had[m] = (volley.Had[m] or 0) + 1 end
		local at = m and where(t, m) or t:Ground(aim.X, aim.Z)
		mobs[k + 1], points[k + 1] = m or false, at
		t:Later(A.Lead + k * A.Gap + A.Fly, function()
			t:Blast(m and where(t, m) or at, volley.Wide, volley.Shot.Total / volley.N, { Shot = volley.Shot, Kind = "Fire" })
		end)
	end
	t:Show("Fire", first, mobs, points, A.Lead, A.Gap, A.Fly, volley.Wide)
end

function PartyCake.Act(t)
	local A, n = t.A, t.N
	if not t:Pick("Pack", 8) and not t:Manned() then return nil end
	local every = A.Every + A.EveryMore * (n - 1)
	local volley = { N = n, Had = {}, Wide = A.Blast[1] + (A.Blast[2] - A.Blast[1]) * (n - 1) / (A.Candles - 1), Shot = t:Shot(t:Budget(every)) }
	for first = 1, n, A.Handful do
		local last = math.min(first + A.Handful - 1, n)
		if first == 1 then light(t, first, last, volley) else
			t:Later((first - 1) * A.Gap, function() light(t, first, last, volley) end)
		end
	end
	t:Later(A.Lead + n * A.Gap + A.Fly, function() t:Done(volley.Shot) end)
	return every
end

return PartyCake
