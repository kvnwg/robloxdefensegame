--!nocheck
-- grit_tests.luau: no mix of turrets may keep monsters from walking (Data.Grit; user, 2026-12-31: "make sure they don't get
-- too op, liuke for example being able to chain CC enimies later on wil make the game unfair"). Runs the game's own
-- EnemyService (tools/turrets/harness.luau). From the repo root:  lune run tools/turrets/grit_tests.luau [seed]
local process = require("@lune/process")
local H = require("./harness")
local SEED = tonumber(process.args[1]) or 7
local DT = 1 / 30
local passed, bad = 0, 0
local function check(name, ok, why)
	if ok then passed += 1 else bad += 1 print("FAIL " .. name .. (why and "  (" .. tostring(why) .. ")" or "")) end
end
local function near(a, b, e) return math.abs(a - b) <= (e or 1e-6) end
local function problems(W, name)
	local p = W.Problems()
	check(name .. ": no errors", #p == 0, table.concat(p, " | "))
end
local function flat(W, v) return W.V3(v.X, 0, v.Z).Magnitude end

-- a lane long enough to walk for minutes: the gate `z` studs out, no shortened spawn, throws allowed out there
local function longLane(wave, z, seed)
	local W = H.World({ Wave = wave, Gate = H.rbx.Vector3.new(0, 0, -z), Seed = seed or SEED })
	W.req("ReplicatedStorage/Shared/Data/GameConfig").Hunt.SpawnDistance = nil
	W.Grit = W.req("ReplicatedStorage/Shared/Util/Grit")
	W.Grit.Data.Move.MaxRadius = 1e5
	return W
end
local function standing(s, now)
	return s.Knock ~= nil or now < (s.HoldUntil or 0) or now < (s.StopUntil or 0)
end
local HOLDS = { "Dance", "Slip", "Sleep", "Stuck", "Float", "Dance", "Slip", "Sleep" }
-- everything at once on one monster: 8 turrets that hold, 6 that move (always back), hits, a slow, sometimes a bite
local function everything(W, s, tick, take)
	local E, src = W.Enemy, { Player = W.Player, Kind = "Turret" }
	if tick % 3 == 0 then
		for i, k in ipairs(HOLDS) do if (tick / 3 + i) % 2 == 0 then E:Hold(s, k, 0.5 + i * 0.4, i) end end
		for i = 1, 6 do
			if (tick / 3 + i) % 3 == 0 then E:Move(s, s.Ground + W.V3((i - 3.5) * 2, 0, -(8 + 3 * i)), i % 2 == 0 and 6 or 0, 0.3 + i * 0.1, i) end
		end
		if take then E:Take(s, "Eaten", 2, "eater") end
		E:Slow(s, 0.3, 1)
	end
	E:Damage(s, 1, src)
end

---------------------------------------------------------------- (a) one monster, 8 holding and 6 moving turrets, 120 s
print("(a) one monster under 8 holding and 6 moving turrets, a slow and hits, for 120 s")
for _, wave in ipairs({ 1, 50, 100 }) do
	for _, kind in ipairs({ "Normal", "Elite" }) do
		local W = longLane(wave, 3000)
		local s = W.Spawn({ Health = 1e12, Speed = 12, Elite = kind == "Elite" and "Swift" or nil, Offset = W.V3(0, 0, 0) })
		local walk, all, back, marks = 0, 0, 0, {}
		local z0 = s.Ground.Z
		for i = 1, 120 * 30 do
			everything(W, s, i)
			local before = s.Ground.Z
			W.Step(DT)
			all += 1
			if not standing(s, W.Clock()) then walk += 1 end
			if s.Ground.Z < before then back += before - s.Ground.Z end
			if i % 600 == 0 then table.insert(marks, s.Ground.Z) end
		end
		local need = W.Grit.WalkShare(wave, 120, W.Grit.Cost(false, kind == "Elite"))
		local on = s.Ground.Z - z0
		print(("  wave %3d %-6s walks %4.1f%% of the time (at least %4.1f%% promised), thrown back %3.0f studs, still %4.0f studs further on")
			:format(wave, kind, walk / all * 100, need * 100, back, on))
		check("a wave " .. wave .. " " .. kind .. " walks", walk / all >= need - 0.01, walk / all)
		check("a wave " .. wave .. " " .. kind .. " gets on", on > 120 * 12 * 0.6 * need * 0.5, on)
		local prev = z0
		for k, z in ipairs(marks) do check("a wave " .. wave .. " further on after " .. k * 20 .. " s", z > prev, z - prev) prev = z end
		check("a shrug shows", s.Model:GetAttribute("ShrugAt") ~= nil)
		problems(W, "a")
	end
end

---------------------------------------------------------------- (b) a horde of 300
-- (far worse than any castle can do: every monster is worked on all the way in from the rift, not just within a turret's reach)
print("(b) a horde of 300 against a wall, every kind at once on every monster, all the way in")
for _, wave in ipairs({ 1, 60, 100 }) do
	local W = H.World({ Wave = wave, Seed = SEED })
	W.Wall({ X = 0, Z = 0, W = 60, H = 12, D = 8 })
	local list = {}
	for i = 1, 300 do
		list[i] = W.Spawn({ Health = 1e12, Speed = 12, Offset = W.V3((i % 20) * 3 - 30, 0, -math.floor(i / 20) * 3) })
	end
	local most, over, reached, firstAt, most80 = 0, 0, {}, nil, nil
	local n = 0
	for i = 1, 120 * 30 do
		for k = i % 5 + 1, 300, 5 do everything(W, list[k], i + k, k % 7 == 0) end
		W.Step(DT)
		local held, cap = W.Enemy:HeldCount()
		most = math.max(most, held)
		if held > cap then over += 1 end
		if i % 15 == 0 then
			for k, s in ipairs(list) do
				if not reached[k] and s.Ground.Z > -4 - s.Radius - 8 then
					reached[k] = true
					n += 1
					firstAt = firstAt or i / 30
					if n == 240 then most80 = i / 30 end
				end
			end
		end
	end
	local held, cap = W.Enemy:HeldCount()
	print(("  wave %3d: at most %d held at once (limit %d); the first at the wall after %.0f s, 240 of 300 after %s s, %d after 120 s (walking freely: 20 s)")
		:format(wave, most, cap, firstAt or -1, most80 and ("%.0f"):format(most80) or "-", n))
	check("b wave " .. wave .. " never over the share", over == 0 and most <= cap, most)
	check("b wave " .. wave .. " the limit is reached (the test pushes hard enough)", most >= cap * 0.9, most)
	check("b wave " .. wave .. " the horde gets there", n >= (wave >= 60 and 200 or 150), n)
	check("b wave " .. wave .. " nobody is gone", W.Enemy:Count() == 300, W.Enemy:Count())
	-- once everything stops, nothing stays held or taken
	for _ = 1, 4 * 30 do W.Step(DT) end
	held = W.Enemy:HeldCount()
	local t = 0
	for _ in pairs(W.Enemy:GetEnemies()) do t += 1 end
	check("b wave " .. wave .. " nothing stays held", held == 0, held)
	check("b wave " .. wave .. " all can be hit again", t == 300, t)
	problems(W, "b")
end

---------------------------------------------------------------- (c) a boss, a Tank
print("(c) a boss and a Tank under everything")
for _, wave in ipairs({ 10, 50, 100 }) do
	local W = longLane(wave, 3000)
	local s = W.Spawn({ Boss = true, Health = 1e15, Speed = 8, Size = 3, Offset = W.V3(0, 0, 0) })
	local walk, back, z0, longest, still = 0, 0, s.Ground.Z, 0, 0
	for i = 1, 120 * 30 do
		everything(W, s, i, true)
		local before = s.Ground.Z
		W.Step(DT)
		if standing(s, W.Clock()) then still += DT else walk += 1 still = 0 end
		longest = math.max(longest, still)
		if s.Ground.Z < before - 1e-9 then back += 1 end
		check("c the boss is never in the air or gone", s.Knock == nil and s.Gone == nil)
	end
	local share, need = walk / (120 * 30), W.Grit.WalkShare(wave, 120, 3)
	print(("  wave %3d boss walks %4.1f%% of the time (at least %4.1f%%), stands at most %.1f s in a row, never moved, %.0f studs further on")
		:format(wave, share * 100, need * 100, longest, s.Ground.Z - z0))
	check("c wave " .. wave .. " boss keeps walking", share >= need - 0.01 and share >= 0.85, share)
	check("c wave " .. wave .. " boss never pushed back", back == 0, back)
	problems(W, "c")
end
do
	local W = longLane(60, 3000)
	local s = W.Spawn({ Health = 1e12, Speed = 10, NoStop = true, Offset = W.V3(0, 0, 0) })
	local stood = 0
	for i = 1, 60 * 30 do
		everything(W, s, i, true)
		W.Step(DT)
		if standing(s, W.Clock()) then stood += 1 end
	end
	check("c a Tank is never stopped, moved or taken", stood == 0, stood)
	problems(W, "c Tank")
end

---------------------------------------------------------------- (d) hit stops alone
print("(d) hit stops alone (D22: 0.2 s, then 0.4 s immune, bosses 1.2 s)")
do
	local function run(wave, boss, seconds, dps, asBefore)
		local W = longLane(wave, 3000)
		if asBefore then W.Enemy.PayStop = function() return true end end -- (D22's own rule, without grit)
		local s = W.Spawn({ Health = 1e15, Speed = 12, Boss = boss, Size = boss and 3 or 1, Offset = W.V3(0, 0, 0) })
		local stood, first10 = 0, 0
		for i = 1, seconds * 30 do
			if i % math.max(1, math.floor(30 / dps)) == 0 then W.Enemy:Damage(s, 1, { Player = W.Player, Kind = "Turret" }) end
			W.Step(DT)
			if standing(s, W.Clock()) then
				stood += 1
				if i <= 300 then first10 += 1 end
			end
		end
		problems(W, "d")
		return first10 / 300, stood / (seconds * 30), s
	end
	for _, c in ipairs({ { 1, false }, { 100, false }, { 1, true }, { 100, true } }) do
		local a, b = run(c[1], c[2], 60, 30)
		local a0, b0 = run(c[1], c[2], 60, 30, true)
		print(("  wave %3d %-7s stands %4.1f%% of the first 10 s, %4.1f%% of a minute under steady fire (before grit %4.1f%%, %4.1f%%)")
			:format(c[1], c[2] and "boss" or "monster", a * 100, b * 100, a0 * 100, b0 * 100))
		check("d never more than before", b <= b0 + 1e-9, b)
		if c[1] == 1 and not c[2] then check("d the first 10 s are as before", near(a, a0, 0.001), a) end
	end
	-- a slow trickle of hits (one every 2 s) stops it every time, as before
	local _, b = run(1, false, 60, 0.5)
	check("d one hit every 2 s always stops it", near(b, 0.1, 0.03), b)
	-- steady fire never uses up what a real hold needs
	local W = longLane(100, 3000)
	local s = W.Spawn({ Health = 1e15, Speed = 12, Offset = W.V3(0, 0, 0) })
	for _ = 1, 30 * 30 do W.Enemy:Damage(s, 1, { Player = W.Player, Kind = "Turret" }) W.Step(DT) end
	local got = W.Enemy:Hold(s, "Dance", 2, 1)
	check("d after half a minute of fire a dance still holds it 1.2 s or more", got >= 1.2, got)
end

---------------------------------------------------------------- single rules
print("(e) the rules one by one")
do
	local W = longLane(1, 600)
	local E = W.Enemy
	local function fresh(m) m = m or {} m.Health = m.Health or 100 m.Offset = W.V3(0, 0, 0) return W.Spawn(m) end
	local s = fresh()
	W.Step(DT)
	check("hold: as asked", near(E:Hold(s, "Dance", 2, 1), 2))
	check("hold: attributes", s.Model:GetAttribute("HoldKind") == "Dance" and near(s.Model:GetAttribute("HoldUntil"), W.Clock() + 1e6 + 2, 1e-3))
	check("hold: a shorter one inside it is free", near(E:Hold(s, "Slip", 1, 1), 2) and s.Model:GetAttribute("HoldKind") == "Dance")
	check("hold: a longer one only gets what is left (3 s in all)", near(E:Hold(s, "Slip", 9, 1), 3, 0.02))
	check("hold: then nothing more", near(E:Hold(s, "Slip", 9, 1), 3, 0.02))
	for _ = 1, 3 * 30 + 2 do W.Step(DT) end
	check("hold: it is over", s.HoldUntil == nil and E:HeldCount() == 0)
	check("hold: under 0.4 s left is shrugged off... refilled 0.9 s after 3 s", near(E:Hold(s, "Dance", 2, 1), 0.92, 0.05))
	for _ = 1, 32 do W.Step(DT) end
	check("hold: shrugged off", E:Hold(s, "Dance", 2, 1) == 0 and s.Model:GetAttribute("ShrugAt") ~= nil)
	-- moves
	s = fresh()
	W.Step(DT)
	local from = s.Ground
	local studs, secs = E:Move(s, from + W.V3(0, 0, -20), 6, 0.8, 1)
	check("move: as asked", near(studs, 20, 1e-3) and near(secs, 0.8, 1e-3), studs)
	check("move: not again while in the air", E:Move(s, from, 0, 1, 1) == 0)
	for _ = 1, 12 do W.Step(DT) end
	check("move: up in the air", s.Lift and s.Lift > 4, s.Lift)
	for _ = 1, 14 do W.Step(DT) end
	check("move: landed 20 studs back and walks on", s.Knock == nil and near(s.Ground.Z, from.Z - 20, 2.5), s.Ground.Z - from.Z)
	studs = E:Move(s, s.Ground + W.V3(0, 0, -30), 0, 0.5, 1)
	check("move: only the 16 or so studs it has left", studs > 15 and studs < 18.5, studs)
	for _ = 1, 30 do W.Step(DT) end
	check("move: then it shrugs it off", E:Move(s, s.Ground + W.V3(0, 0, -30), 0, 0.5, 1) == 0)
	-- forward too: thrown over the lane or pulled in is a move like any other
	s = fresh()
	W.Step(DT)
	from = s.Ground
	check("move: pulled in", near((E:Move(s, from + W.V3(0, 0, 25), 0, 0.6, 1)), 25, 1e-3))
	for _ = 1, 22 do W.Step(DT) end
	local idx = s.Index
	check("move: goes on from the nearest route point", s.Points[idx] and s.Points[idx].Z > from.Z + 20, s.Points[idx] and s.Points[idx].Z - from.Z)
	-- walls
	local wall = W.Wall({ X = 0, Z = -500, W = 40, H = 10, D = 6 })
	s = W.Spawn({ Health = 100, At = W.V3(0, 0, -490) })
	W.Step(DT)
	E:Move(s, W.V3(0, 0, -520), 3, 0.5, 1)
	for _ = 1, 30 do
		W.Step(DT)
		check("move: never into a wall", not (math.abs(s.Ground.X) < 20 and math.abs(s.Ground.Z + 500) < 3), s.Ground)
	end
	check("move: never through a wall", s.Ground.Z > -497 or math.abs(s.Ground.X) > 20, s.Ground)
	W.Remove(wall)
	-- slows
	s = fresh()
	E:Slow(s, 0.1, 5)
	check("slow: never under 60%", near(s.SlowFactor, 0.6))
	E:Slow(s, 0.8, 5)
	check("slow: the strongest counts, they don't add up", near(s.SlowFactor, 0.6))
	problems(W, "e")
end

---------------------------------------------------------------- taken off the lane (Take)
do
	local W = longLane(1, 600)
	local E, eater = W.Enemy, { Name = "eater" }
	local s = W.Spawn({ Health = 100, Offset = W.V3(0, 0, 0) })
	W.Step(DT)
	local at, back = s.Ground, 0
	local got = E:Take(s, "Eaten", 10, eater, function() back += 1 end)
	check("take: at most MaxGone (2 s)", near(got, 2))
	check("take: shown", s.Model:GetAttribute("HoldKind") == "Gone" and s.Model:GetAttribute("GoneKind") == "Eaten")
	check("take: no target for anyone", E:GetEnemies()[s.Model] == nil and E:Count() == 1)
	E:Damage(s, 50, { Player = W.Player, Kind = "Turret" })
	check("take: others can't hurt it", s.Health == 100)
	E:Damage(s, 30, { Player = W.Player, Kind = "Turret", Taker = eater })
	check("take: what took it can", s.Health == 70)
	check("take: not twice", E:Take(s, "Eaten", 1, {}) == 0 and E:Hold(s, "Dance", 1) == 0 and E:Move(s, at + W.V3(0, 0, -9), 3, 1) == 0)
	for _ = 1, 62 do W.Step(DT) end
	check("take: back where it was, alive, once", E:GetEnemies()[s.Model] == s and back == 1 and flat(W, s.Ground - at) < 2 and s.Model:GetAttribute("HoldKind") == nil)
	for _ = 1, 30 do W.Step(DT) end
	check("take: walks on", s.Ground.Z > at.Z + 5, s.Ground.Z - at.Z)
	for _ = 1, 300 do W.Step(DT) end
	-- the turret goes while it has one
	check("take: again after a while", E:Take(s, "Eaten", 2, eater) > 1)
	E:Release(eater)
	check("take: the turret goes: back at once", E:GetEnemies()[s.Model] == s and E:HeldCount() <= 1)
	W.Step(DT) W.Step(DT)
	check("take: nothing stays held", E:HeldCount() == 0)
	-- dies in there
	for _ = 1, 300 do W.Step(DT) end
	local died = 0
	E.Died.Event:Connect(function() died += 1 end)
	E:Take(s, "Eaten", 2, eater)
	E:Damage(s, 1e6, { Player = W.Player, Kind = "Turret", Taker = eater })
	W.Step(DT)
	check("take: may die in there, once, and counts as a kill", E:Count() == 0 and died == 1 and E:HeldCount() == 0)
	-- a run that ends
	s = W.Spawn({ Health = 100 })
	W.Step(DT)
	E:Take(s, "Eaten", 2, eater)
	E:ClearAll()
	W.Step(DT)
	check("take: the run ends", E:Count() == 0 and E:HeldCount() == 0)
	-- never a boss or a Tank
	local b, t = W.Spawn({ Boss = true, Size = 3 }), W.Spawn({ NoStop = true })
	check("take: never a boss or a Tank", E:Take(b, "Eaten", 1, eater) == 0 and E:Take(t, "Eaten", 1, eater) == 0)
	-- bells and pads pay too
	local m = W.Spawn({ Health = 100 })
	W.Step(DT)
	local bell = W.Wall({ X = 60, Z = -400, W = 4, H = 4, D = 4 })
	check("bell: lures and stops", E:Lure(m, bell, W.Clock() + 5, 0.5, 2.5) and near(m.HoldUntil, W.Clock() + 0.5, 1e-6))
	-- a chest they can't resist: they go there, it costs half a hold, they hit the wall they touch, then they walk on
	local chest = { Name = "chest" }
	for _ = 1, 20 * 30 do W.Step(DT) end
	local t = W.Spawn({ Health = 100, Speed = 12, At = W.V3(0, 0, -300) })
	W.Step(DT)
	local spot = W.V3(25, 0, -290)
	check("lure: 5 s of it", near(E:Tempt(t, chest, spot, 5), 5, 1e-6))
	check("lure: costs half a hold", near(t.Grit.Hold, 0.5, 1e-6), t.Grit.Hold)
	for _ = 1, 90 do W.Step(DT) end
	check("lure: it is there", flat(W, t.Ground - spot) < 4, t.Ground)
	check("lure: the nearer one keeps it", E:Tempt(t, { Name = "other" }, spot + W.V3(60, 0, 0), 5) == 0)
	for _ = 1, 150 do W.Step(DT) end
	check("lure: over, it walks on", t.Bait == nil and flat(W, t.Ground - spot) > 8, t.Ground)
	local lured, all, z0 = 0, 0, t.Ground.Z
	for _ = 1, 60 * 30 do
		if E:Tempt(t, chest, t.Ground, 8) > 0 then lured += DT end
		W.Step(DT)
		all += DT
	end
	check("lure: never for good", lured / all < 0.72 and t.Ground.Z > z0 + 60, lured / all)
	check("lure: not a boss, a flyer or a Tank", E:Tempt(W.Spawn({ Boss = true }), chest, spot, 5) == 0
		and E:Tempt(W.Spawn({ Flying = true }), chest, spot, 5) == 0 and E:Tempt(W.Spawn({ NoStop = true }), chest, spot, 5) == 0)
	local wall = W.Wall({ X = 0, Z = -340, W = 40, H = 10, D = 4 })
	t = W.Spawn({ Health = 100, Speed = 12, At = W.V3(0, 0, -350) })
	W.Step(DT)
	E:Tempt(t, chest, W.V3(0, 0, -330), 5)
	local hits = W.Hits
	for _ = 1, 90 do W.Step(DT) end
	check("lure: what it touches comes first", t.Target == wall and W.Hits > hits, W.Hits)
	W.Remove(wall)
	chest.Dead = true
	W.Step(DT)
	check("lure: the chest goes: over", t.Target == nil or t.Target.Obj ~= chest)

	local g = W.Spawn({ Health = 100 })
	W.Step(DT)
	check("pad: throws 25 studs", E:Fling(g, g.Ground + W.V3(0, 0, -25), 8, 0.7, 0.25) and near(g.Knock.Arc, 8))
	for _ = 1, 40 do W.Step(DT) end
	check("pad: not again right away (11 studs left)", E:Fling(g, g.Ground + W.V3(0, 0, -25), 8, 0.7, 0.25) == false)
	problems(W, "take")
end

---------------------------------------------------------------- ... and back somewhere else (Take's To)
do
	local W = longLane(1, 600)
	local E, eater = W.Enemy, { Name = "eater" }
	local function fresh(z, m)
		m = m or {}
		m.Health, m.At = 100, W.V3(0, 0, z or -300)
		local s = W.Spawn(m)
		W.Step(DT)
		return s
	end
	local function wait(s) for _ = 1, 30 * s + 2 do W.Step(DT) end end
	local function untilBack(s)
		for _ = 1, 70 do
			if not s.Gone then return end
			W.Step(DT)
		end
	end
	-- a point: known at once, paid at once, reached when the time is over
	local s = fresh()
	local from = s.Ground
	local got, out = E:Take(s, "Hooked", 1, eater, { To = from + W.V3(0, 0, -20) })
	check("to: 20 studs back, told at once", near(got, 1) and out and near(out.Z, from.Z - 20, 1e-3), out)
	check("to: paid from Move", near(s.Grit.Move, 16, 0.1), s.Grit.Move)
	check("to: until then it is where it was", flat(W, s.Ground - from) < 1e-6)
	untilBack(s)
	check("to: it comes out there and walks on", near(s.Ground.Z, from.Z - 20, 1.5) and E:GetEnemies()[s.Model] == s, s.Ground.Z - from.Z)
	check("to: its model is there too", near(s.Root.CFrame.Z, s.Ground.Z, 0.5), s.Root.CFrame.Z)
	wait(1)
	check("to: it goes on along its way", s.Ground.Z > from.Z - 14, s.Ground.Z - from.Z)
	-- not enough allowance left: only part of the way
	s = fresh()
	from = s.Ground
	got, out = E:Take(s, "Hooked", 0.5, eater, { To = from + W.V3(0, 0, -90) })
	check("to: as far along as it can pay for (36 studs)", near(out.Z, from.Z - 36, 1e-3), out.Z - from.Z)
	wait(4)
	from = s.Ground
	got, out = E:Take(s, "Hooked", 0.5, eater, { To = from + W.V3(0, 0, -30) })
	check("to: the next time only what came back since (9 studs)", got > 0 and from.Z - out.Z > 5 and from.Z - out.Z < 11, from.Z - out.Z)
	wait(0.5)
	s = fresh()
	E:Move(s, s.Ground + W.V3(0, 0, -36), 0, 0.3)
	wait(0.4)
	from = s.Ground
	got, out = E:Take(s, "Hooked", 0.5, eater, { To = from + W.V3(0, 0, -30) })
	check("to: nothing left: where it was", got > 0 and flat(W, out - from) < 1e-6, out)
	untilBack(s)
	check("to: and there it is", flat(W, s.Ground - from) < 1)
	-- a function: asked when the time is over; Back: before that
	s = fresh()
	from = s.Ground
	local asked = 0
	got, out = E:Take(s, "Rolled", 1, eater, { To = function(m) asked += 1 return m.Ground + W.V3(3, 0, -12) end })
	check("to: a function isn't asked yet", got > 0 and out == nil and asked == 0)
	untilBack(s)
	check("to: asked once, at the end", asked == 1 and near(s.Ground.X, 3, 0.5) and near(s.Ground.Z, from.Z - 12, 1.5), s.Ground)
	s = fresh()
	from = s.Ground
	local back = 0
	E:Take(s, "Rolled", 2, eater, { To = function() error("not this one") end, OnBack = function() back += 1 end })
	check("back: not for others", E:Back(s, {}) == false and s.Gone ~= nil)
	check("back: at once, where it is told", E:Back(s, eater, from + W.V3(0, 0, -10)) and s.Gone == nil and near(s.Ground.Z, from.Z - 10, 1e-3)
		and near(s.Position.Z, from.Z - 10, 1e-3) and E:GetEnemies()[s.Model] == s and back == 1)
	check("back: only once", E:Back(s, eater) == false)
	wait(0.1)
	check("back: walks on, nothing stays held", E:HeldCount() == 0 and s.Ground.Z > from.Z - 10)
	-- the turret goes: where it was
	s = fresh()
	from = s.Ground
	E:Take(s, "Hooked", 2, eater, { To = from + W.V3(0, 0, -20) })
	E:Release(eater)
	check("to: the turret goes: at once, where it was", s.Gone == nil and flat(W, s.Ground - from) < 1e-6)
	-- a function that breaks or gives nothing
	s = fresh()
	from = s.Ground
	E:Take(s, "Rolled", 0.5, eater, { To = function() return nil end })
	untilBack(s)
	check("to: a function without an answer: where it was", flat(W, s.Ground - from) < 1)
	-- walls: never into one or through it; over it only when the arc clears it
	local wall = W.Wall({ X = 0, Z = -400, W = 60, H = 10, D = 6 })
	for _, c in ipairs({ { "through a wall", {}, false }, { "over it, too low", { Over = true, Arc = 6 }, false }, { "over it", { Over = true, Arc = 24 }, true } }) do
		s = fresh(-385)
		c[2].To = W.V3(0, 0, -412)
		got, out = E:Take(s, "Hooked", 0.5, eater, c[2])
		check("to: " .. c[1], got > 0 and (out.Z < -404) == c[3], out)
		check("to: " .. c[1] .. ", never inside", not (math.abs(out.X) < 30 + 1 and math.abs(out.Z + 400) < 3 + 1), out)
		wait(0.6)
		E:Despawn(s)
	end
	W.Remove(wall)
	-- a flyer stays a flyer
	local f = fresh(-300, { Flying = true })
	local high = f.Position.Y
	E:Take(f, "Eaten", 0.5, eater, { To = f.Ground + W.V3(0, 0, -10) })
	untilBack(f)
	check("to: a flyer comes back flying", near(f.Position.Y, high, 1) and near(f.Ground.Z, -310, 2), f.Position)
	-- dies in there: once, no way out paid or asked
	local died = 0
	E.Died.Event:Connect(function() died += 1 end)
	s = fresh()
	E:Take(s, "Rolled", 1, eater, { To = function() died += 100 return nil end })
	E:Damage(s, 1e6, { Player = W.Player, Kind = "Turret", Taker = eater })
	wait(1.5)
	check("to: may die in there", died == 1, died)
	problems(W, "to")
end

---------------------------------------------------------------- (f) at random
print("(f) at random, 12 hordes of 40")
do
	local r = H.rbx.Random.new(SEED * 977)
	for round = 1, 12 do
		local wave = r:NextInteger(1, 100)
		local W = longLane(wave, 900, SEED + round)
		local E, list, hist = W.Enemy, {}, {}
		for i = 1, 40 do
			local k = r:NextInteger(1, 10)
			list[i] = W.Spawn({ Health = 1e9, Speed = r:NextNumber(5, 25), Boss = k == 1, Size = k == 1 and 3 or r:NextNumber(0.6, 2),
				Elite = k == 2 and "Swift" or nil, Flying = k == 3 or nil, NoStop = k == 4 or nil })
			hist[i] = { Stood = 0, Back = 0 }
		end
		local T = 40
		for tick = 1, T * 30 do
			for _ = 1, r:NextInteger(0, 60) do
				local s = list[r:NextInteger(1, 40)]
				local op = r:NextInteger(1, 8)
				if op == 1 then E:Hold(s, "Dance", r:NextNumber(0, 5), op)
				elseif op == 2 then E:Move(s, s.Ground + W.V3(r:NextNumber(-60, 60), 0, r:NextNumber(-60, 60)), r:NextNumber(0, 20), r:NextNumber(0, 3), op)
				elseif op == 3 then E:Damage(s, 1, { Player = W.Player, Kind = "Turret" })
				elseif op == 4 then
					local to = s.Ground + W.V3(r:NextNumber(-50, 50), 0, r:NextNumber(-60, 30))
					local how = r:NextInteger(1, 4)
					E:Take(s, "Eaten", r:NextNumber(0, 5), op, how == 1 and { To = to } or how == 2 and { To = function() return to end } or how == 3 and { To = to, Over = true, Arc = 20 } or nil)
					if r:NextInteger(1, 3) == 1 then
						local v = list[r:NextInteger(1, 40)]
						E:Back(v, op, r:NextInteger(1, 2) == 1 and v.Ground + W.V3(0, 0, -20) or nil)
					end
				elseif op == 5 then E:Slow(s, r:NextNumber(0, 1.5), r:NextNumber(0, 4))
				elseif op == 6 then E:Fling(s, s.Ground + W.V3(r:NextNumber(-20, 20), 0, r:NextNumber(-30, 5)), 8, 0.7, 0.3)
				elseif op == 7 then E:Tempt(s, { Name = "chest" }, s.Ground + W.V3(r:NextNumber(-40, 40), 0, r:NextNumber(-40, 20)), r:NextNumber(0, 9))
				else E:Release(op) end
			end
			local was = {}
			for i, s in ipairs(list) do was[i] = s.Ground end
			W.Step(DT)
			local held, cap = E:HeldCount()
			if held > cap or held < 0 then check("f share", false, held) end
			for i, s in ipairs(list) do
				local h = hist[i]
				if standing(s, W.Clock()) then h.Stood += DT end
				if s.Data.IsBoss and (s.Knock or s.Gone) then check("f boss moved", false) end
				if s.NoStop and standing(s, W.Clock()) then check("f tank stopped", false) end
				if s.Gone and s.Gone.Until - W.Clock() > 2 + 1e-6 then check("f gone too long", false) end
				if s.Ground.X ~= s.Ground.X or math.abs(s.Ground.Y) > 0.01 and not s.Data.Flying then check("f ground", false, s.Ground) end
			end
		end
		for i, s in ipairs(list) do
			local cost = W.Grit.Cost(s.Data.IsBoss, s.Elite ~= nil)
			local most = (3 + W.Grit.HoldRefill(wave) * T) / cost
			check(("f %s stands at most %.1f of %d s"):format(s.Model.Name, most, T), hist[i].Stood <= most + 0.5, hist[i].Stood)
		end
		check("f nobody is lost", E:Count() == 40, E:Count())
		for _ = 1, 150 do W.Step(DT) end
		local n = 0
		for _ in pairs(E:GetEnemies()) do n += 1 end
		check("f everybody is back", n == 40 and E:HeldCount() == 0, n)
		problems(W, "f")
	end
end

print(("%d passed, %d FAILED (seed %d)"):format(passed, bad, SEED))
process.exit(bad == 0 and 0 or 1)
