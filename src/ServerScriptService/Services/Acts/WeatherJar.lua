-- Weather Jar (Shared.Turrets.WeatherJar): every Act.Every seconds the cloud lets go what its player chose (Ask; until then another
-- weather every wave). Each of the four is one shot and comes out at the same damage (Act.Worth): Hail (t:Blast), Snow (t:Share, t:Slow, t:Hold on a few),
-- Wind (t:Along, t:Move), Thunder (t:Blast, Kind "Lightning").
-- Shows: Hail(where each stone lands, seconds till the first is there, seconds between two, seconds in the air); Snow(middle, seconds
--   till it starts, seconds, radius); Ice(those that freeze, seconds); Wind(from, to, seconds till it starts, seconds, studs wide);
--   Thunder(where each bolt strikes, seconds till the first, seconds between two).
-- States: Weather = the Id of the Option; Rest = true between waves.
-- Piloted (Act.Pilot), whatever was picked: the cloud goes where the pointer is and always drizzles a little. Held: hail, as long as there is some in it, and
-- puddles under it; half of what it earns waits for the lightning. A tap: a bolt, and all puddles with it when it strikes one. A swipe: wind, and the
-- cloud is full again. The puddles are the pilot's own: they don't count as wet (T:Soak), or the lightning would be paid twice for them.
-- Shows: Over(from, to, seconds); Puddle(number, where); Zap(where, the puddles it runs through, some of those it hits, how many);
--   Gust(from, to, how many); Dry(): all puddles gone. State Pour = true: hail.
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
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

---------------------------------------------------------------- piloted
local Pilot = {}
WeatherJar.Pilot = Pilot
local UP = Vector3.yAxis

-- t.Sky = { X, Z = where the cloud is (studs from the foot), Water (1 = full), Down = when the button went down, Wet = { { X, Z, Till, No } } puddles, No, Saved = seconds
--   for the lightning, In = { [monster] = when it was under it last }, Hand = for PilotMoves.Swipe, Beat, Tell, Said, Zapped, Blew }
function Pilot.Start(t, p)
	t.Sky = { X = p.X, Z = p.Y, Water = 1, Wet = {}, No = 0, Saved = 0, In = {}, Hand = {}, Beat = 0, Tell = 0, Zapped = os.clock(), Blew = 0 }
	p:Due(t)
end

local function best(t, n)
	local P = t.A.Pilot
	return math.min(n / math.clamp(#t:Seen() * P.Share, 1, P.Most), 1)
end

-- hail on the ground: the puddle there grows, or there is another one
local function melt(t, F, now)
	local W = t.A.Pilot.Puddle
	local near, off
	for _, w in ipairs(F.Wet) do
		local d = (w.X - F.X) ^ 2 + (w.Z - F.Z) ^ 2
		if not off or d < off then near, off = w, d end
	end
	if near and off < W.Gap ^ 2 then
		near.Till = now + W.Lasts
		return
	end
	F.No = F.No % W.Most + 1
	for i, w in ipairs(F.Wet) do if w.No == F.No then table.remove(F.Wet, i) break end end
	table.insert(F.Wet, { X = F.X, Z = F.Z, Till = now + W.Lasts, No = F.No })
	t:Show("Puddle", F.No, t:Ground(t.Foot.X + F.X, t.Foot.Z + F.Z))
end

local function zap(t, p, F, now)
	local P = t.A.Pilot
	local at = t:Ground(t.Foot.X + F.X, t.Foot.Z + F.Z)
	local quick = math.clamp((P.Slow - now + F.Zapped) / (P.Slow - P.Quick), 0, 1) * 0.5 + 0.5
	F.Zapped = now
	local through = false
	for _, w in ipairs(F.Wet) do
		if (w.X - F.X) ^ 2 + (w.Z - F.Z) ^ 2 <= (P.Puddle.R + P.Strikes * 0.5) ^ 2 then through = true end
	end
	local list, seen, points = {}, {}, {}
	local function all(from, r)
		for _, m in ipairs(t:Near(from, r)) do
			if not seen[m] then
				seen[m] = true
				table.insert(list, m)
			end
		end
	end
	all(at, P.Strikes)
	if through then
		for _, w in ipairs(F.Wet) do
			local q = t:Ground(t.Foot.X + w.X, t.Foot.Z + w.Z)
			table.insert(points, q)
			all(q, P.Puddle.R)
		end
		F.Wet = {}
	end
	local models = {}
	for i = 1, math.min(#list, 14) do models[i] = list[i].Model end
	t:Show("Zap", at, points, models, #list)
	if #list > 0 then
		local shot = t:Shot(t:Budget(p:Due(t)) + F.Saved)
		F.Saved = 0
		t:Share(list, shot.Total, { Shot = shot, Kind = "Lightning", From = at + UP * 20 })
		t:Done(shot)
	end
	p:Score(best(t, #list) ^ P.Strict * quick, P.Score.Zap)
end

local function gust(t, p, F, now, x, z, dx, dz)
	local P = t.A.Pilot
	local G = P.Gust
	local dir = V3(dx, 0, dz)
	local a = t:Ground(t.Foot.X + x, t.Foot.Z + z)
	local b = V3(t.Foot.X + p.X, 0, t.Foot.Z + p.Y) + dir * G.Long
	b = t:Ground(b.X, b.Z)
	F.Blew, F.Water = now, 1
	local list = t:Along(a, b, G.Wide)
	t:Show("Gust", a, b, #list)
	p:Score(best(t, #list), P.Score.Gust)
	if #list == 0 then return end
	local shot = t:Shot(t:Budget(p:Due(t)))
	t:Share(list, shot.Total, { Shot = shot, Kind = "Wind", From = a })
	t:Done(shot)
	for _, m in ipairs(list) do
		if m.Health > 0 and not m.Gone then
			-- (never towards the castle: that part of it is left out)
			local out = flat(m.Position - t.Foot)
			out = out.Magnitude > 1 and out.Unit or t.Front
			local way = dir - out * math.min(dir:Dot(out), 0)
			if way.Magnitude > 0.25 then t:Move(m, m.Ground + way * G.Push, 0.8, G.Push / G.Speed) end
		end
	end
end

function Pilot.Press(t, p, now)
	t.Sky.Down = now
end

function Pilot.Release(t, p, now, held)
	local F = t.Sky
	F.Down, F.Hand = nil, {}
	if held < t.A.Pilot.Tap and now - F.Zapped >= t.A.Pilot.Again then zap(t, p, F, now) end
end

function Pilot.Step(t, p, now, dt)
	local P, F = t.A.Pilot, t.Sky
	PilotMoves.Follow(F, p.X, p.Y, dt, P.Fly, P.Soft)
	local at = t:Ground(t.Foot.X + F.X, t.Foot.Z + F.Z)
	t:Aim(at)
	for i = #F.Wet, 1, -1 do if now >= F.Wet[i].Till then table.remove(F.Wet, i) end end
	-- what is in it
	local pours = p.Held and F.Down ~= nil and now - F.Down >= P.Tap and F.Water > 0
	if pours then
		F.Water = math.max(F.Water - dt / P.Pours, 0)
		melt(t, F, now)
	elseif not p.Held then
		F.Water = math.min(F.Water + dt / P.Fills, 1)
		local x, z, dx, dz = PilotMoves.Swipe(F.Hand, p.X, p.Y, now, P.Swipe)
		if x and F.Water <= P.Gust.Under and now - F.Blew >= P.Gust.Again then gust(t, p, F, now, x, z, dx, dz) end
	end
	if pours ~= F.Pours then
		F.Pours = pours
		t:Set("Pour", pours or nil)
	end
	-- whoever stands under it
	if now >= F.Beat then
		F.Beat = now + 1 / P.Beats
		local list = t:Near(at, P.Wide)
		if #list > 0 then
			local due = t:Budget(p:Due(t))
			local save = math.clamp(P.SaveMost - F.Saved, 0, due * P.Save)
			F.Saved += save
			local shot = t:Shot(due - save)
			-- (whoever was under it within a second counts as hit by the same one, as by itself)
			local n = 0
			for _, m in ipairs(list) do F.In[m] = now end
			for m, last in pairs(F.In) do if now - last < 1 then n += 1 else F.In[m] = nil end end
			shot.Of = n
			t:Share(list, shot.Total, { Shot = shot, Kind = pours and "Ice" or nil, From = at })
			t:Done(shot)
			if pours then p:Score(best(t, #list), P.Score.Pour) end
		end
	end
	if now >= F.Tell then
		F.Tell = now + 0.2
		if not F.Said or (F.Said - at).Magnitude > 0.4 then
			t:Show("Over", F.Said or at, at, 0.24)
			F.Said = at
		end
	end
end

function Pilot.Rest(t)
	if not t.Sky then return end
	t.Sky = nil
	t:Set("Pour", nil)
	t:Show("Dry")
end

return WeatherJar
