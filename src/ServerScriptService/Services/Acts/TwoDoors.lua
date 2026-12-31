-- Two Doors (Shared.Turrets.TwoDoors): the red door is the turret, the blue one stands at t.Door on the ground (the player's choice,
-- Ask; else Act.Apart studs in front of it). It is no placed thing: it can't be lost, counts for nothing and stands in nobody's way.
-- Every Act.Every seconds one of them licks (they take turns): its carpet shoots out at the thickest crowd, bites all on it
-- (t:Share), pulls up to Eats of them in (t:Take), and the other door spits them onto the crowd farther out (t:Blast).
-- Shows: Lick(is it the blue door, the way the carpet goes, seconds); Spit(is it the red door, those in it, where each lands, seconds,
--   where the heap lands).
-- State Door = where the blue door stands.
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local V3 = Vector3.new
local TwoDoors = {}

local function flat(v) return V3(v.X, 0, v.Z) end

---------------------------------------------------------------- the second door
local function free(t, x, z)
	local p = t:Ground(x, z)
	return t:Outside(p + V3(0, 2, 0), t.Front) == nil and p or nil
end
local function stand(t, p)
	t.Door = p
	t:Set("Door", p)
end
-- where it stands until the player says something else
local function first(t)
	local A = t.A
	for _, far in ipairs({ 0, 8, 16, 24, -8 }) do
		for _, side in ipairs({ 0, 12, -12 }) do
			local at = t.Below + t.Front * (A.Apart + far) + V3(-t.Front.Z, 0, t.Front.X) * side
			local p = free(t, at.X, at.Z)
			if p then return p end
		end
	end
	return t.Below
end
function TwoDoors.Start(t)
	stand(t, first(t))
end
function TwoDoors.Load(t, saved) -- (moved too far away from it: it comes along)
	local x, z = tonumber(saved.X), tonumber(saved.Z)
	local p = x and z and (V3(x, 0, z) - flat(t.Foot)).Magnitude <= t.A.Ask.Reach and free(t, x, z)
	if p then stand(t, p) end
end
function TwoDoors.Save(t) return { X = t.Door.X, Z = t.Door.Z } end
function TwoDoors.Ask(t, at) stand(t, at) end -- (checked by the engine: near enough, not in a building)
function TwoDoors.WaveStart(t) -- (something was built on it)
	if not free(t, t.Door.X, t.Door.Z) then stand(t, first(t)) end
end

---------------------------------------------------------------- in one door, out of the other
-- the way the carpet goes: down the wall the red door stands on, then over the ground
local function carpet(t, blue, aim)
	local A = t.A
	local from = blue and t.Door or t.Foot
	local d = flat(aim - from)
	local dir = d.Magnitude > 0.5 and d.Unit or t.Front
	if blue then return { from, t:Ground(from.X + dir.X * A.Tongue, from.Z + dir.Z * A.Tongue) } end
	local base = t:Edge(dir)
	local far = math.max(flat(aim - base).Magnitude + 8, 16)
	local out = t:Ground(base.X + dir.X * far, base.Z + dir.Z * far)
	if from.Y - base.Y < 2 then return { from, out } end
	return { from, V3(base.X, from.Y, base.Z), base, out }
end

-- where the other door spits them: the thickest crowd farther out than where they come from
local function goal(t, from)
	local A = t.A
	local far = flat(from - t.Foot).Magnitude
	local best, most = nil, 1
	local seen = t:Seen()
	for _ = 1, math.min(#seen, 24) do
		local m = seen[t.Rng:NextInteger(1, #seen)]
		if flat(m.Position - t.Foot).Magnitude >= far then
			local n = 0
			for _, o in ipairs(seen) do if flat(o.Position - m.Position).Magnitude < A.Splash then n += 1 end end
			if n > most then best, most = m, n end
		end
	end
	if best then return ActAim.Crowd(t, best, A.Splash, A.Stay) end
	local dir = flat(from - t.Foot)
	return from + (dir.Magnitude > 0.5 and dir.Unit or t.Front) * A.Back * 0.4
end

function TwoDoors.Act(t)
	local A = t.A
	local man = t:Manned()
	local m, aim = t:Pick("Pack", A.Wide)
	if not aim then return nil end
	-- the blue door's own crowd
	local near, blue = nil, false
	if not man then
		local best, most = nil, 0
		local round = t:Near(t.Door, A.Tongue - 3)
		for i = 1, math.min(#round, 20) do
			local o = round[t.Rng:NextInteger(1, #round)]
			local n = #t:Near(o.Position, A.Wide * 0.7)
			if n > most then best, most = o, n end
		end
		near = best
		blue = near ~= nil and not t.WasBlue -- (they take turns)
	end
	t.WasBlue = blue
	if blue then m, aim = near, near.Position end
	if not blue or not man then t:Aim(aim) end
	if m then aim = ActAim.Lead(m, A.Out) end
	local way = carpet(t, blue, aim)
	local shot = t:Shot(t:Budget(A.Every))
	t:Show("Lick", blue, way, A.Out)
	t:Later(A.Out, function()
		local a, b = way[#way - 1], way[#way]
		local list = t:Along(a, b, A.Wide)
		t:Share(list, shot.Total * A.Bites, { Shot = shot, Kind = "Bite", From = a })
		-- the nearest to the end go in: the ones it can swallow
		table.sort(list, function(x, y) return flat(x.Position - b).Magnitude < flat(y.Position - b).Magnitude end)
		local to = man and aim or goal(t, #list > 0 and list[1].Position or aim)
		to = t:Ground(to.X, to.Z)
		local inside, lands = {}, {}
		for _, o in ipairs(list) do
			if #inside >= A.Eats then break end
			if o.Health > 0 and not o.Gone and not o.Data.IsBoss and o.Radius <= A.Gulp then
				local k = #inside + 1
				local turn, r = k * 2.4, k == 1 and 0 or 3.5
				local s, land = t:Take(o, "Eaten", A.Stay, { To = t:Ground(to.X + math.cos(turn) * r, to.Z + math.sin(turn) * r), Over = true, Arc = 30 })
				if s > A.Stay * 0.6 then
					table.insert(inside, o)
					table.insert(lands, land)
				elseif s > 0 then
					t:Back(o)
				end
			end
		end
		t:Show("Spit", blue, inside, lands, A.Stay, to)
		t:Later(A.Stay + 0.05, function() -- (they are out)
			t:Blast(to, A.Splash, shot.Left, { Shot = shot })
			t:Done(shot)
		end)
	end)
	return A.Every
end

return TwoDoors
