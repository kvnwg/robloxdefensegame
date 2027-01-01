-- Pocket Black Hole (Shared.Turrets.PocketBlackHole): hops out over the thickest crowd, squeezes all round it Squeezes times and
-- swallows up to Files of them meanwhile (t:Take). Quiet; then the burp: those in it are hit, thrown out down the lane, everybody round
-- it is hit as well, and a star flies at the next crowd. Three meals and it starts again; each one is bigger. Who is too heavy to
-- swallow (bosses, Tanks) is squeezed all the harder.
-- Shows: Hop(where it eats, which meal, seconds till it is there); Eat(those it swallows, where each comes out, seconds they are gone,
--   seconds it eats); Squeeze(how many are hit); Burp(where the star comes down, seconds it flies, which meal); Star(where, how many are hit).
-- Piloted (below): a star in an elastic, shot round the hole.
--   Sling(where the hole hangs, where the star lies, where the moon is, which round, seconds till it is there, how many good ones it ate);
--   Pull(studs across, and along z: how far back it is); Fling(the same, when it goes); Pass(how many it goes through just now); Gulp(those it swallows, where each comes out, seconds they
--   are gone, seconds it eats, how many good ones it ate, how many the star hit, how it ended, how good it was); Belch(); Away(where it comes down
--   after all, in how many seconds); Swell(seconds); Bang(how many are hit); Pack().
local Util = game:GetService("ReplicatedStorage").Shared.Util
local ActAim = require(Util.ActAim)
local PilotMoves = require(Util.PilotMoves)
local StarOrbit = require(Util.StarOrbit)
local V3 = Vector3.new
local PocketBlackHole = {}

local function living(list)
	local out = {}
	for _, m in ipairs(list) do if m.Health > 0 and not m.Gone then table.insert(out, m) end end
	return out
end

function PocketBlackHole.Act(t)
	local A = t.A
	local m, aim = t:Pick("Pack", A.Radius[2])
	if not aim then return nil end
	t.Meal = (t.Meal or 0) % 3 + 1
	local meal = t.Meal
	local R = A.Radius[meal]
	if m then aim = ActAim.Crowd(t, m, R, A.Go + 0.3) end
	t:Aim(aim)
	local at = t:Ground(aim.X, aim.Z)
	t:Show("Hop", at, meal, A.Go)
	local eat = A.Eat / t._rate -- (quicker: it has them more often, so not as long each time)
	local shot = t:Shot(t:Budget(A.Every))
	local mid = at + V3(0, 1, 0)
	local files = {}
	-- (somebody gets on: it stops eating, and who is in it comes out)
	local run = { Shot = shot, Files = files }
	t.Run = run

	t:Later(A.Go, function()
		if t.Run ~= run then return end
		local gone = eat + A.Quiet + A.Out
		local d = V3(at.X - t.Foot.X, 0, at.Z - t.Foot.Z)
		local way = d.Magnitude > 0.5 and d.Unit or t.Front
		local lands, heavy = {}, {}
		for _, o in ipairs(t:Near(mid, R)) do
			local s, land = 0, nil
			if #files < A.Files[meal] and o.Radius <= A.Big and not o.Data.IsBoss then
				local a = (#files * 0.618 % 1 - 0.5) * math.pi * 1.1 -- (a fan, away from the castle)
				local out = way * math.cos(a) + V3(-way.Z, 0, way.X) * math.sin(a)
				local p = at + out * (A.Throw - 5 * (#files % 2))
				s, land = t:Take(o, "Slurped", gone, { To = t:Ground(p.X, p.Z), Over = true, Arc = 16 })
			end
			if s >= gone * 0.9 then
				table.insert(files, o)
				table.insert(lands, land)
			else
				if s > 0 then t:Back(o) end
				table.insert(heavy, o)
			end
		end
		t:Show("Eat", files, lands, gone, eat)
		for i = 1, A.Squeezes do
			t:Later(eat * (i - 0.5) / A.Squeezes, function()
				if t.Run ~= run then return end
				local each = shot.Total * A.Squeeze / A.Squeezes
				local list = living(heavy)
				if #list > 0 then t:Show("Squeeze", (t:Share(list, each, { Shot = shot, From = mid }))) end
			end)
		end
	end)

	t:Later(A.Go + eat + A.Quiet, function()
		if t.Run ~= run then return end
		t.Run = nil
		-- the burp
		local burp = shot.Total * A.Burp
		if #files > 0 then
			for _, o in ipairs(files) do t:Hurt(o, burp * 0.6 / #files, { Shot = shot, Kind = "Slurped" }) end
			burp *= 0.4
		end
		t:Blast(mid, R, burp, { Shot = shot })
		-- and the star, for whoever is thickest now
		local o, to = t:Pick("Pack", A.Star[meal])
		if o then to = ActAim.Crowd(t, o, A.Star[meal], A.Fall) end
		to = to and t:Ground(to.X, to.Z) or at
		t:Show("Burp", to, A.Fall, meal)
		t:Later(A.Fall, function()
			t:Show("Star", to, (t:Blast(to + V3(0, 1, 0), A.Star[meal], shot.Left, { Shot = shot })))
			t:Done(shot)
		end)
	end)
	return A.Every
end

---------------------------------------------------------------- piloted
local Pilot = {}
PocketBlackHole.Pilot = Pilot

-- t.Sling = { Hole, From, Moon (places on the ground), Up = when the star lies there, Down = when they began to pull, Told }, t.Star = { Way, How, Hits, Well, T0, I = the point it has
-- got to, Had = whom it hit last, Said, Shot } on its way, t.Meals = good ones it ate, t.Owed = seconds of its act there are to pay for, t.Next = when the next star comes
local function flat(v) return V3(v.X, 0, v.Z) end
local function turned(d, deg) return CFrame.Angles(0, math.rad(deg), 0) * d end
local SIDES = { 68, -68, 95, -95, 125, -125, 180 } -- degrees round from the castle: right of the hole when you can, clear of what stands low in your picture

-- the hole goes where the crowd is, the star lies beside it, and the moon hangs somewhere behind
local function sling(t, now)
	local P, was = t.A.Pilot, t.Was
	local all = {}
	for _, m in ipairs(t:Seen()) do table.insert(all, ActAim.Lead(m, P.Lead)) end
	local best = PilotMoves.Spots(all, P.Rest * 0.8, 1)[1]
	local wait = was and P.Next or P.First
	local hole = was and was.Hole or t:Ground(t.Foot.X + t.Front.X * 45, t.Foot.Z + t.Front.Z * 45)
	if best then
		local to = ActAim.Clear(t, t:Ground(best.X, best.Z), P.Free)
		if not was or flat(to - hole).Magnitude > P.Move then hole = to end
	end
	local home = flat(t.Foot - hole)
	home = home.Magnitude > 1 and home.Unit or -t.Front
	local from
	for _, a in ipairs(SIDES) do
		from = hole + turned(home, a) * P.Rest
		if ActAim.Wall(t, from) > 7 then break end
	end
	from = t:Ground(from.X, from.Z)
	local side = flat(from - hole).Unit
	local moon
	for _ = 1, 6 do
		local a, far = 90 + 180 * t.Rng:NextNumber(), t.Rng:NextNumber(P.MoonOut[1], P.MoonOut[2])
		moon = hole + turned(side, a) * far
		if ActAim.Wall(t, moon) > 5 then break end
	end
	t.Sling = { Hole = hole, From = from, Moon = t:Ground(moon.X, moon.Z), Up = now + wait, Told = 0 }
	t.Was = t.Sling
	t.Round = (t.Round or 0) + 1
	t:Show("Sling", hole, from, t.Sling.Moon, t.Round, wait, t.Meals)
end

function Pilot.Start(t)
	local run = t.Run
	t.Run = nil
	if run then
		for _, o in ipairs(run.Files) do t:Back(o) end
		t:Done(run.Shot)
	end
	t.Owed, t.Meals, t.Was, t.Star, t.Next = 0, 0, nil, nil, 0
	sling(t, os.clock())
end

-- off it goes: the whole way is known now
local function fling(t, p, now)
	local P, S = t.A.Pilot, t.Sling
	local px, pz = StarOrbit.Pull(p.X, p.Y, P)
	S.Down = nil
	if math.sqrt(px * px + pz * pz) < P.Least then
		t:Show("Pull", 0, 0)
		return
	end
	local way, how = StarOrbit.Way(S, px, pz, P)
	local seen = t:Seen()
	local n = #StarOrbit.Hits(seen, way, P)
	local most = math.max((StarOrbit.Best(seen, S, P)), n)
	local well = how == "In" and most > 0 and math.clamp(n / (P.Good * most), 0, 1) or 0
	local shot = t:Shot(t:Budget(math.min(t.Owed, P.Keep * t._rate)))
	t.Owed = math.max(t.Owed - shot.Total, 0)
	shot.Of = math.max(n, #t:Near(S.Hole + V3(0, 2, 0), P.Burst)) -- (one shot for all it goes through and all who feel the gulp, from the first of them on)
	t.Star = { Way = way, How = how, Hits = n, Well = well, T0 = now, I = 1, Said = now, Shot = shot, Hole = S.Hole, Some = most > 0, Half = #way / 2 }
	t.Sling = nil
	t:Show("Fling", px, pz)
end

function Pilot.Press(t, p, now)
	local S = t.Sling
	if S and now >= S.Up and not S.Down then S.Down = now end
end
function Pilot.Release(t, p, now)
	if t.Sling and t.Sling.Down then fling(t, p, now) end
end

-- it was too much: everything it ate comes out at once
local function bang(t, F)
	local P = t.A.Pilot
	t.Meals, t.Was = 0, nil
	t:Show("Swell", P.Swell)
	t:Later(P.Swell, function()
		t:Show("Bang", (t:Blast(F.Hole + V3(0, 2, 0), P.Bang, F.Shot.Left, { Shot = F.Shot })))
		t.Owed += F.Shot.Left
		t:Done(F.Shot)
	end)
	t.Next = os.clock() + P.Swell + 0.55
end

-- in it goes, and those nearest to it as well; then the burp
local function gulp(t, F, now)
	local A, P, shot = t.A, t.A.Pilot, F.Shot
	local mid = F.Hole + V3(0, 1, 0)
	if F.Well >= P.Gold then t.Meals += 1 end
	if t.Meals >= P.Row then return bang(t, F) end
	local meal = t.Meals + 1
	local gone = P.Eat + P.Quiet + A.Out
	local near = t:Near(mid, P.Swallow)
	table.sort(near, function(a, b) return flat(a.Position - mid).Magnitude < flat(b.Position - mid).Magnitude end)
	local way = flat(F.Hole - t.Foot)
	way = way.Magnitude > 0.5 and way.Unit or t.Front
	local files, lands = {}, {}
	for _, o in ipairs(near) do
		if #files >= A.Files[meal] then break end
		if o.Radius <= A.Big and not o.Data.IsBoss then
			local to = F.Hole + turned(way, (#files * 0.618 % 1 - 0.5) * 198) * (A.Throw - 5 * (#files % 2)) -- (a fan, away from the castle)
			local s, land = t:Take(o, "Slurped", gone, { To = t:Ground(to.X, to.Z), Over = true, Arc = 16 })
			if s >= gone * 0.9 then
				table.insert(files, o)
				table.insert(lands, land)
			elseif s > 0 then t:Back(o) end
		end
	end
	t:Show("Gulp", files, lands, gone, P.Eat, t.Meals, F.Hits, F.How, F.Well)
	t:Blast(mid, P.Burst, shot.Left * P.Gulp, { Shot = shot })
	t:Later(P.Eat + P.Quiet, function()
		local burp = shot.Left
		if #files > 0 then
			for _, o in ipairs(files) do t:Hurt(o, burp * 0.5 / #files, { Shot = shot, Kind = "Slurped" }) end
			burp *= 0.5
		end
		t:Show("Belch")
		t:Blast(mid, P.Burst, burp, { Shot = shot })
		t.Owed += shot.Left
		t:Done(shot)
	end)
	t.Next = now + P.Eat + P.Quiet + 0.2
end

-- it is gone for good? It comes back down on them
local function away(t, F, now)
	local A, P = t.A, t.A.Pilot
	local o, to = t:Pick("Pack", A.Star[3])
	if o then to = ActAim.Crowd(t, o, A.Star[3], P.Meteor) end
	to = to and t:Ground(to.X, to.Z) or F.Hole
	t:Show("Away", to, P.Meteor)
	t:Later(P.Meteor, function()
		t:Show("Star", to, (t:Blast(to + V3(0, 1, 0), A.Star[3], F.Shot.Left, { Shot = F.Shot })))
		t.Owed += F.Shot.Left
		t:Done(F.Shot)
	end)
	t.Next = now + P.Meteor + 0.2
end

function Pilot.Step(t, p, now, dt)
	local A, P, S, F = t.A, t.A.Pilot, t.Sling, t.Star
	t.Owed = math.min(t.Owed + dt * t._rate, A.Bank * t._rate)
	if S then
		t:Aim(S.Hole)
		if p.Held and not S.Down and now >= S.Up then S.Down = now end -- (pressed before it lay there)
		if S.Down then
			if now > S.Down + P.Hold then
				fling(t, p, now)
			elseif now >= S.Told then
				S.Told = now + P.Tell
				local px, pz = StarOrbit.Pull(p.X, p.Y, P)
				t:Show("Pull", px, pz)
			end
		end
	elseif F then
		local i = math.min(math.floor((now - F.T0) / StarOrbit.Every) + 1, #F.Way)
		if i - F.I >= P.Section or i == #F.Way then
			local hit = StarOrbit.Hits(t:Seen(), F.Way, P, F.I, i, F.Had)
			local part = F.Shot.Total * P.Fly * (i - F.I) / #F.Way
			F.Had = {}
			for _, m in ipairs(hit) do F.Had[m] = true end
			if #hit > 0 or now > F.Said + 1 then
				F.Said = now
				t:Show("Pass", #hit)
				t:Share(hit, math.min(part, F.Shot.Left), { Shot = F.Shot, From = V3(F.Way[i].X, F.Hole.Y + 3, F.Way[i].Z) })
			end
			if F.Some and F.I < F.Half and i >= F.Half then p:Score(F.Well, P.Score / 2) end
			F.I = i
		end
		if i == #F.Way then
			t.Star, F.Shot.Of = nil, nil
			if F.Some then p:Score(F.Well, P.Score / 2) end
			if F.How == "Off" then away(t, F, now) else gulp(t, F, now) end
		end
	elseif now >= t.Next then
		sling(t, now)
	end
end

-- back into the pocket with it (who is in it comes out by itself)
function Pilot.Rest(t)
	if t.Star then t:Done(t.Star.Shot) end
	t.Sling, t.Star, t.Was = nil, nil, nil
	t:Show("Pack")
end

return PocketBlackHole
