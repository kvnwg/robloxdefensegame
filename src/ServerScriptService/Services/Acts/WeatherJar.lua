-- Weather Jar (Shared.Turrets.WeatherJar): every Act.Every seconds the cloud lets go what its player chose (Ask; until then another
-- weather every wave). Each of the four is one shot and comes out at the same damage (Act.Worth): Hail (t:Blast), Snow (t:Share, t:Slow, t:Hold on a few),
-- Wind (t:Along, t:Move), Thunder (t:Blast, Kind "Lightning").
-- Shows: Hail(where each stone lands, seconds till the first is there, seconds between two, seconds in the air); Snow(middle, seconds
--   till it starts, seconds, radius); Ice(those that freeze, seconds); Wind(from, to, seconds till it starts, seconds, studs wide);
--   Thunder(where each bolt strikes, seconds till the first, seconds between two).
-- States: Weather = the Id of the Option; Rest = true between waves.
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local WeatherJar = {}

local function flat(v) return V3(v.X, 0, v.Z) end

local function open(t, id)
	t.Weather = id
	t:Set("Weather", id)
end
function WeatherJar.Start(t)
	t.N = 0
	open(t, t.A.Ask.Options[1].Id)
	t:Set("Rest", true)
end
function WeatherJar.Ask(t, id)
	t.Picked = id
	open(t, id)
end
function WeatherJar.Save(t) return { P = t.Picked, N = t.N } end
function WeatherJar.Load(t, saved)
	t.N = tonumber(saved.N) or 0
	for _, o in ipairs(t.A.Ask.Options) do if o.Id == saved.P then WeatherJar.Ask(t, o.Id) end end
end
function WeatherJar.WaveStart(t)
	t:Set("Rest", nil)
	if t.Picked then return end
	local list = t.A.Ask.Options
	open(t, list[t.N % #list + 1].Id)
	t.N += 1
end
function WeatherJar.WaveEnd(t) t:Set("Rest", true) end

-- points on different monsters round the crowd's middle, where they will be: the thickest spots first
local function spots(t, mid, n, first, gap, apart)
	local A = t.A
	local crowd, points = t:Near(mid, A.Around), {}
	for i = 1, n do
		local late = first + (i - 1) * gap
		local best
		for _ = 1, 6 do
			local o = crowd[t.Rng:NextInteger(1, math.max(#crowd, 1))]
			local p = o and ActAim.Lead(o, late)
			if p then
				best = best or p
				local free = true
				for k = math.max(1, i - 5), i - 1 do if flat(points[k] - p).Magnitude < apart then free = false break end end
				if free then best = p break end
			end
		end
		best = best or mid
		points[i] = t:Ground(best.X, best.Z)
	end
	return points
end

local DO = {}

function DO.Hail(t, mid, shot)
	local A = t.A
	local first = A.Lead + A.Fall
	local points = spots(t, mid, A.Stones, first, A.StoneGap, A.StoneSplash)
	t:Show("Hail", points, A.Lead, A.StoneGap, A.Fall)
	for i, p in ipairs(points) do
		t:Later(first + (i - 1) * A.StoneGap, function()
			t:Blast(p, A.StoneSplash, shot.Left / (A.Stones - i + 1), { Shot = shot, Kind = "Ice" })
			if i == A.Stones then t:Done(shot) end
		end)
	end
end

function DO.Snow(t, mid, shot)
	local A = t.A
	mid = t:Ground(mid.X, mid.Z)
	t:Show("Snow", mid, A.Lead, A.SnowFor, A.SnowRadius)
	for i = 1, A.Snows do
		t:Later(A.Lead + i / A.Snows * A.SnowFor, function()
			local list = t:Near(mid, A.SnowRadius)
			t:Share(list, shot.Left / (A.Snows - i + 1), { Shot = shot, Kind = "Snow", From = mid })
			for _, m in ipairs(list) do if m.Health > 0 then t:Slow(m, A.SnowSlow, A.SnowSlowFor) end end
			if i < A.Snows then return end
			t:Done(shot)
			local ice, long = {}, 0
			t.Rng:Shuffle(list)
			for _, m in ipairs(list) do
				if #ice >= A.Freezes then break end
				local s = m.Health > 0 and not m.Data.IsBoss and t:Hold(m, "Freeze", A.Freeze) or 0
				if s > 0.2 then
					table.insert(ice, m)
					long = math.max(long, s)
				end
			end
			if #ice > 0 then t:Show("Ice", ice, long) end
		end)
	end
end

function DO.Wind(t, mid, shot)
	local A = t.A
	local dir = flat(mid - t.Foot)
	dir = dir.Magnitude > 0.5 and dir.Unit or t.Front
	local a, b = mid - dir * A.WindLong * 0.4, mid + dir * A.WindLong * 0.6
	a, b = t:Ground(a.X, a.Z), t:Ground(b.X, b.Z)
	t:Show("Wind", a, b, A.Lead, A.WindFor, A.WindWide)
	for i = 1, A.Winds do
		t:Later(A.Lead + (i - 0.5) / A.Winds * A.WindFor, function()
			local list = t:Along(a, b, A.WindWide)
			t:Share(list, shot.Left / (A.Winds - i + 1), { Shot = shot, Kind = "Wind", From = a })
			if i == 1 then
				for _, m in ipairs(list) do if m.Health > 0 then t:Move(m, m.Ground + dir * A.Push, 0.8, A.Push / A.PushSpeed) end end
			elseif i == A.Winds then
				t:Done(shot)
			end
		end)
	end
end

function DO.Thunder(t, mid, shot)
	local A = t.A
	local points = spots(t, mid, A.Bolts, A.Lead, A.BoltGap, A.BoltSplash * 1.2)
	t:Show("Thunder", points, A.Lead, A.BoltGap)
	for i, p in ipairs(points) do
		t:Later(A.Lead + (i - 1) * A.BoltGap, function()
			t:Blast(p, A.BoltSplash, shot.Left / (A.Bolts - i + 1), { Shot = shot, Kind = "Lightning" })
			if i == A.Bolts then t:Done(shot) end
		end)
	end
end

function WeatherJar.Act(t)
	local A = t.A
	local m, aim = t:Pick("Pack", 10)
	if not aim then return nil end
	t:Aim(aim)
	DO[t.Weather](t, m and ActAim.Crowd(t, m, 12, A.Lead + 0.7) or aim, t:Shot(t:Budget(A.Every) * (A.Worth[t.Weather] or 1)))
	return A.Every
end

return WeatherJar
