-- Pocket Black Hole (Shared.Turrets.PocketBlackHole): hops out over the thickest crowd, squeezes all round it Squeezes times and
-- swallows up to Files of them meanwhile (t:Take). Quiet; then the burp: those in it are hit, thrown out down the lane, everybody round
-- it is hit as well, and a star flies at the next crowd. Three meals and it starts again; each one is bigger. Who is too heavy to
-- swallow (bosses, Tanks) is squeezed all the harder.
-- Shows: Hop(where it eats, which meal, seconds till it is there); Eat(those it swallows, where each comes out, seconds they are gone,
--   seconds it eats); Squeeze(how many are hit); Burp(where the star comes down, seconds it flies, which meal); Star(where, how many are hit).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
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
	local shot = t:Shot(t:Budget(A.Every))
	local mid = at + V3(0, 1, 0)
	local files = {}

	t:Later(A.Go, function()
		local gone = A.Eat + A.Quiet + A.Out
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
		t:Show("Eat", files, lands, gone, A.Eat)
		for i = 1, A.Squeezes do
			t:Later(A.Eat * (i - 0.5) / A.Squeezes, function()
				local each = shot.Total * A.Squeeze / A.Squeezes
				local list = living(heavy)
				if #list > 0 then t:Show("Squeeze", (t:Share(list, each, { Shot = shot, From = mid }))) end
			end)
		end
	end)

	t:Later(A.Go + A.Eat + A.Quiet, function()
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

return PocketBlackHole
