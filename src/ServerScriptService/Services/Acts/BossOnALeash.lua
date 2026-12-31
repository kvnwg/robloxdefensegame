-- Boss on a Leash (Shared.Turrets.BossOnALeash): twice it charges at the thickest crowd to the end of its chain, falls on its back, and
-- runs round at the end of it (first a little to the side with fewer monsters, then right through them to the other), so that the chain
-- hits everybody between the doghouse and it; the third time it runs into them, grows three times and slams down, in three rings.
-- Which boss it is (only how it looks): the last one its player beat, Services.BossPets.
-- Shows: Sic(where the chain ends); Clang() the chain is out; Round(degrees: which way it faces at the start, to the first turn, to the
--   second); Big(where, seconds till it slams); Roar(); Slam(where); Home() it goes back to its roof; Shake()
--   it shakes the dust out.  State Boss = the EnemyId.
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local BossPets = require(script.Parent.Parent.BossPets)
local V3 = Vector3.new
local BossOnALeash = {}

-- (asked again before every act: the boss of this very wave may have fallen)
local function look(t)
	local id = BossPets.Of(t.Owner)
	if id == t.Boss then return end
	t.Boss = id
	BossPets.Show(id)
	t:Set("Boss", id)
end

function BossOnALeash.Start(t)
	t.Beat = 0
	look(t)
end

local function dirOf(deg: number): Vector3
	return V3(math.sin(math.rad(deg)), 0, math.cos(math.rad(deg)))
end

-- which way to go. Monsters right at the castle's foot: more straight ahead, so that it doesn't run along (or through) its own wall
local function wayTo(t, aim): (Vector3, number)
	local d = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
	local far = d.Magnitude
	if far < 0.5 then return t.Front, far end
	local ahead = t.A.Ahead - far
	if ahead > 0 and d:Dot(t.Front) > -0.2 * far then d += t.Front * ahead end
	return d.Unit, far
end

-- everybody the chain passes on its way from one angle to the other
local function between(t, from: number, to: number)
	local A, out = t.A, {}
	local mid, half = (from + to) / 2, math.abs(to - from) / 2
	for _, m in ipairs(t:Near(t.Foot, A.Chain + A.Reach)) do
		local x, z = m.Position.X - t.Foot.X, m.Position.Z - t.Foot.Z
		local d = math.max(math.sqrt(x * x + z * z), 1)
		local off = (math.deg(math.atan2(x, z)) - mid + 180) % 360 - 180
		if math.abs(off) <= half + math.deg(math.atan2(m.Radius, d)) then table.insert(out, m) end
	end
	return out
end

-- the chain turns from one angle to the other
local function turn(t, shot, from: number, to: number, over: number, spend: number)
	local A, left = t.A, spend
	local steps = math.max(2, math.ceil(math.abs(to - from) / 12))
	for i = 1, steps do
		t:Later(over * (i - 0.5) / steps, function()
			local list = between(t, from + (to - from) * (i - 1) / steps, from + (to - from) * i / steps)
			-- (what a slice without monsters doesn't use, the next ones have)
			local was = shot.Left
			t:Share(list, i == steps and left or math.min(left, left * 1.6 / (steps - i + 1)), { Shot = shot, From = t.Foot })
			left -= was - shot.Left
			-- the chain takes the legs of some of them: head over heels along with it (from their Grit)
			local n = 0
			for _, m in ipairs(list) do
				if n >= A.Trip then break end
				local r = V3(m.Position.X - t.Foot.X, 0, m.Position.Z - t.Foot.Z)
				if m.Health > 0 and r.Magnitude > 6 then
					local along = V3(r.Z, 0, -r.X).Unit * (to > from and 1 or -1)
					if t:Move(m, m.Ground + along * A.TripBy[1], A.TripBy[2], A.TripBy[3], { Flip = true }) > 0 then n += 1 end
				end
			end
		end)
	end
end

local function charge(t, aim)
	local A = t.A
	local way = wayTo(t, aim)
	local a0 = math.deg(math.atan2(way.X, way.Z))
	local stop = t:Ground(t.Foot.X + way.X * A.Chain, t.Foot.Z + way.Z * A.Chain)
	local start = t:Ground(t.Foot.X + way.X * A.Lands, t.Foot.Z + way.Z * A.Lands)
	t:Aim(stop)
	t:Show("Sic", stop)
	local shot = t:Shot(t:Budget(A.Every))
	local up = V3(0, 2, 0)
	for i = 1, 4 do
		t:Later(A.Go + A.Run * (i - 0.5) / 4, function()
			t:Share(t:Along(start:Lerp(stop, (i - 1) / 4) + up, start:Lerp(stop, i / 4) + up, A.Wide), shot.Total * A.Share[1] / 3, { Shot = shot, From = start })
		end)
	end
	local clang = A.Go + A.Run
	t:Later(clang, function()
		t:Show("Clang")
		-- which side has fewer: there first, then through all of them
		local left, right = #between(t, a0, a0 + A.Turn[1]), #between(t, a0 - A.Turn[1], a0)
		local side = left <= right and 1 or -1
		local a1 = a0 + side * A.Turn[1]
		local a2 = a1 - side * A.Turn[2]
		t:Later(A.Yank, function()
			t:Show("Round", a0, a1, a2)
			turn(t, shot, a0, a1, A.TurnFor[1], shot.Total * A.Share[3])
			t:Later(A.TurnFor[1], function() turn(t, shot, a1, a2, A.TurnFor[2], shot.Left) end)
			t:Later(A.TurnFor[1] + A.TurnFor[2] + 0.02, function()
				t:Show("Home")
				t:Done(shot)
			end)
		end)
	end)
	t:Later(clang + A.Yank * 0.72, function() t:Blast(stop + up, A.Flop, shot.Total * A.Share[2], { Shot = shot }) end)
	return A.Every
end

local function big(t, m, aim)
	local A = t.A
	local wait = A.Go + A.BigRun + 3 * A.Pump + A.Roar
	if m then aim = ActAim.Crowd(t, m, A.Slam[2], wait) end
	local way, far = wayTo(t, aim)
	far = math.clamp(far, A.BigAt[1], A.BigAt[2])
	local at = t:Ground(t.Foot.X + way.X * far, t.Foot.Z + way.Z * far)
	t:Aim(at)
	t:Show("Big", at, wait)
	local shot = t:Shot(t:Budget(A.BigEvery))
	for i = 1, 3 do -- (every time it grows it pushes them)
		t:Later(A.Go + A.BigRun + A.Pump * (i - 0.5), function() t:Blast(at + V3(0, 2, 0), 9 + 3 * i, shot.Total * 0.07, { Shot = shot }) end)
	end
	t:Later(wait - A.Roar, function() t:Show("Roar") end)
	t:Later(wait, function()
		t:Show("Slam", at)
		for i, r in ipairs(A.Slam) do
			t:Later(A.RingFor * (i - 1), function()
				t:Blast(at + V3(0, 2, 0), r, i == 3 and shot.Left or shot.Total * 0.27, { Shot = shot })
				if i == 3 then t:Done(shot) end
			end)
		end
	end)
	t:Later(wait + 0.95, function() t:Show("Home") end)
	t:Later(wait + 2.3, function() t:Show("Shake") end)
	return A.BigEvery
end

function BossOnALeash.Act(t)
	look(t)
	local m, aim = t:Pick("Pack", t.A.Wide)
	if not aim then return nil end
	t.Beat += 1
	if t.Beat % 3 == 0 then return big(t, m, aim) end
	return charge(t, aim)
end

return BossOnALeash
