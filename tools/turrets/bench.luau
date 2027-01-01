--!nocheck
-- bench.luau: what a new turret really does (docs/design-review/castle/TURRET-BUILD.md "Names both sides share"). Runs its real act
-- through the real engine, EnemyService and Grit (harness.luau) against made-up hordes, and checks it against its number.
--   lune run tools/turrets/bench.luau <Id|all> [more Ids] [-v] [-s<seed>] [-w<wave>] [-g<waves>] [-a<answer>] [-c<Id>] [-p<How>]    from the repo root; -v lists
--   its show messages; -w: another wave than 25 (Genie Lamp: another wish); -g20: it has stood twenty waves already (turrets that grow);
--   -aSnow: what its player chose (Act.Ask: the Weather Jar); -cGiantCat: that turret stands beside it (and hurts nobody): the Copycat
--   becomes it, and is measured with what that one does; -pIdle, -pAverage, -pPerfect: a robot pilots it its own way (robot.luau): how much more than its
--   card it does then (at most 2.25 times), and how good the robot was on average; -pAll: only a table of all three against nobody on it
-- For wall heights 0, 8 and 24: 300 small monsters (health = 1.5 s of its DPS), 10 big ones (8x) and a boss walk in over
-- 45 s; those that stand at the wall for 7 s have got through. Then a lone boss, a crowd far tougher than the turret, and a
-- wave that is easy for it. A turret with Shy in its data (Garden Gnomes) fights its horde once more with a player looking on.
-- Limits: real DPS 0.75 to 1.25 of its number (lone boss at least 0.4); one hit at most 1.5 / 3 / 6 s of its DPS (small / elite /
-- boss); never a monster gone with health left; something to see at least every 2 s; no errors.
local process = require("@lune/process")
local H = require("./harness")
local Robot = require("./robot")
local realClock = os.clock
local DT = 1 / 30

-- What is on the move in plain sight without a message for every bit of its way (the message that sent it off said where to): that is something to
-- see as well. Only what everybody sees moving all the time belongs here.
local MOVING = {
	PinballCannon = function(t) return t.Pin ~= nil and #t.Pin.Balls > 0 end, -- (a ball rolls up the lane, or down it to the flippers)
}

local bad, seed, waveNo, grown, answer, beside, pilot = 0, 1, 25, nil, nil, nil, nil
local function row(ok, fmt, ...)
	if not ok then bad += 1 end
	print((ok and "  ok    " or "  FAIL  ") .. fmt:format(...))
end

-- One run. o = { Height, Kind = "Horde" | "Boss" | "Tough", Seconds, Seed } -> what was measured
local function run(id, o)
	local W = H.World({ Wave = waveNo, Seed = o.Seed or seed, Player = H.rbx.Vector3.new(0, 3, 60) })
	local V3 = W.V3
	W.StartTurrets()
	local item = assert(W.Catalog.Get(id), "no turret " .. id)
	assert(item.Act, id .. " is not one of the new turrets")
	local dps = item.Stats.Damage * item.Stats.FireRate
	local act = W.req("ServerScriptService/Services/Acts/" .. id)
	local R = { Dps = dps, Real = 0, Reach = 0, Hard = { Normal = 0, Elite = 0, Boss = 0 }, Vanished = 0, Kills = 0, Through = 0, Hits = 0,
		Idle = 0, Due = 0, Held = 0, Alive = 0, MostHeld = 0, Moved = 0, Cost = 0, Shows = {}, Bytes = 0, Fewest = math.huge, Early = 0 }

	-- its own code's time (the damage it does included)
	local raw = {}
	for _, k in ipairs({ "Act", "Step" }) do
		local fn = act[k]
		if fn then
			raw[k] = fn
			act[k] = function(...)
				local t0 = realClock()
				local out = fn(...)
				R.Cost += realClock() - t0
				return out
			end
		end
	end

	-- the castle: a wall with the turret on it (height 0: it stands on the ground in front of one)
	local wall = W.Wall({ X = 0, Z = o.Height > 0 and 0 or 12, W = 60, H = math.max(o.Height, 8), D = 10 })
	local obj = W.Turret1(id, { X = 0, Z = 0, Y = o.Height, Host = o.Height > 0 and wall or nil, Slot = o.Height > 0 and 1 or nil,
		Entry = grown and { ItemId = id, Act = { W = grown } } or nil })
	if answer then assert(W.Acts:Ask(obj.Owner, obj.Id, answer), id .. " doesn't take " .. answer) end
	if beside then
		W.Turret1(beside, { X = 11, Z = 0, Y = o.Height, Host = o.Height > 0 and wall or nil, Slot = o.Height > 0 and 2 or nil,
			Entry = grown and { ItemId = beside, Act = { W = grown } } or nil })
	end
	W.Step(DT)
	local t = assert(W.Acts:Get(obj), "the engine has no act running for " .. id)
	if beside then
		for _ = 1, 20 do if not t._copy then W.Step(DT) end end
		t = assert(t._copy, id .. " doesn't become " .. beside)
	end
	R.Due = t._purse * dps -- (the second of DPS a turret comes with)
	local robot = pilot and Robot.On(W, obj, pilot, { Seed = o.Seed or seed })
	R.Skill = 0

	-- every hit, as EnemyService gets it
	local hitsOn, lastSeen = {}, nil
	local damage, move = W.Enemy.Damage, W.Enemy.Move
	function W.Enemy:Damage(m, amount, source)
		local before = m.Health
		local mine = source and source.Taker == obj
		if beside and not mine then return false, 0 end
		local a, b = damage(self, m, amount, source)
		if mine and m.Health < before then
			local unit = pilot and t.Dps or dps * (obj.Model:GetAttribute("DpsFactor") or 1) -- (a second of its DPS, as it is now)
			local s = amount / unit
			local kind = m.Data.IsBoss and "Boss" or m.Elite and "Elite" or "Normal"
			R.Hard[kind] = math.max(R.Hard[kind], s)
			R.Real += before - math.max(m.Health, 0)
			R.Hits += 1
			hitsOn[m] = (hitsOn[m] or 0) + 1
			lastSeen = W.Clock()
			if m.Health <= 0 then
				R.Kills += 1
				R.Fewest = math.min(R.Fewest, hitsOn[m])
				-- dead after fewer hits than its health is worth?
				if hitsOn[m] < math.floor(m.MaxHealth / unit / (pilot and 1.5 or 1) / W.req("ReplicatedStorage/Shared/Util/TurretRules").Cap(m.Data.IsBoss, m.Elite ~= nil) + 1e-6) then R.Early += 1 end
			end
		end
		return a, b
	end
	function W.Enemy:Move(...)
		local studs, secs = move(self, ...)
		R.Moved += studs or 0
		return studs, secs
	end
	W.Acts.WatchShow = function(_, name, size)
		R.Shows[name] = (R.Shows[name] or 0) + 1
		R.Bytes += size
		lastSeen = W.Clock()
	end

	-- the monsters
	local plan = {}
	if o.Kind == "Horde" then
		for i = 1, 300 do table.insert(plan, { At = (i - 1) * 0.15, Health = dps * 1.5 }) end
		for i = 1, 10 do table.insert(plan, { At = i * 4, Health = dps * 12, Size = 2, Elite = i % 2 == 0 and "Armored" or nil }) end
		table.insert(plan, { At = 20, Health = dps * 40, Size = 4, Boss = true, Speed = 9 })
	elseif o.Kind == "Boss" then
		table.insert(plan, { At = 0, Health = dps * 1e6, Size = 4, Boss = true, Speed = 9 })
	elseif o.Kind == "Easy" then
		for i = 1, 300 do table.insert(plan, { At = (i - 1) * 0.15, Health = dps * 0.1 }) end
	else
		for i = 1, 80 do table.insert(plan, { At = (i - 1) * 0.1, Health = dps * 20 }) end
	end
	table.sort(plan, function(a, b) return a.At < b.At end)

	local start, at, known, stood = W.Clock(), 1, {}, {}
	local gone = {}
	while W.Clock() - start < o.Seconds do
		local now = W.Clock() - start
		while plan[at] and plan[at].At <= now do
			local p = plan[at]
			at += 1
			local m = W.Spawn({ Health = p.Health, Size = p.Size, Boss = p.Boss, Elite = p.Elite, Speed = p.Speed,
				Offset = V3((at * 37 % 21) - 10, 0, 0) })
			known[m] = true
		end
		if o.Watched and now >= (R.LookAt or 0) then -- (somebody on the wall keeps his eyes on the lane)
			R.LookAt = now + 0.4
			W.Look(V3(0, o.Height + 6, 20), V3(0, 0, -30), 65)
		end
		if robot then robot.Step(DT) end
		W.Step(DT)
		local alive = 0
		for m in pairs(known) do
			if not W.Enemy:IsAlive(m) then
				if m.Health > 0 then R.Vanished += 1 end
				known[m] = nil
			else
				alive += 1
				if m.Gone then
					gone[m] = (gone[m] or 0) + DT
					if gone[m] > 2.2 then R.Vanished += 1 gone[m] = -1e9 end
				else
					gone[m] = nil
				end
				if m.Held or m.Gone then R.Held += DT end
				if not m.Gone and m.Ground.Z > -14 and (o.Kind == "Horde" or o.Kind == "Easy") then
					stood[m] = (stood[m] or 0) + DT
					if stood[m] > (m.Data.IsBoss and 20 or 7) then
						R.Through += 1
						known[m] = nil
						W.Enemy:Despawn(m)
					end
				end
			end
		end
		R.Alive += alive * DT
		R.MostHeld = math.max(R.MostHeld, (W.Enemy:HeldCount()))
		if #t._list > 0 then
			R.Reach += DT
			R.Due += t.Dps * DT
			if robot then
				local x = t.Dps / dps / (obj.Model:GetAttribute("DpsFactor") or 1)
				R.Skill += x * DT
				R.MaxBuff, R.MinBuff = math.max(R.MaxBuff or x, x), math.min(R.MinBuff or x, x)
			end
			local nose = obj.Model:GetAttribute("Act_Nose") -- (Ghost Train: it drives, that is something to see)
			if nose ~= R.Nose then R.Nose, lastSeen = nose, W.Clock() end
			if not lastSeen or MOVING[id] and MOVING[id](t) then lastSeen = W.Clock() end
			R.Idle = math.max(R.Idle, W.Clock() - lastSeen)
		else
			lastSeen = nil
		end
		if at > #plan and next(known) == nil then break end
	end
	R.Time = W.Clock() - start
	R.Problems, R.Lost, R.Factor = W.Problems(), t._lost or 0, obj.Model:GetAttribute("DpsFactor") or 1
	R.Share = R.Real / math.max(R.Due, 1e-9) -- of its DPS of the moment (height, grown: the number its tag shows)
	R.Card = R.Real / math.max(R.Reach, DT) / dps -- of the number on its card
	R.Height = t.Height
	for k, fn in pairs(raw) do act[k] = fn end
	return R
end

local function short(n)
	for _, u in ipairs({ { 1e24, "Sp" }, { 1e21, "Sx" }, { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }) do
		if n >= u[1] then return ("%.3g%s"):format(n / u[1], u[2]) end
	end
	return ("%.4g"):format(n)
end

local function problems(R)
	for _, p in ipairs(R.Problems) do row(false, "error: %s", p) end
end

local function check(id, verbose)
	local t0 = realClock()
	local head
	for _, h in ipairs({ 0, 8, 24 }) do
		local R = run(id, { Kind = "Horde", Height = h, Seconds = 100 })
		if not head then
			head = true
			print(("%s: %s DPS"):format(id, short(R.Dps)))
		end
		row(R.Share >= 0.75 and R.Share <= 1.25, "wall %2d: does %.2f of its DPS%s over %d s with monsters in reach; %d killed, %d got through",
			h, R.Share, R.Factor ~= 1 and (" of the moment (x%.2f up there: %.2f of its card)"):format(R.Factor, R.Card) or "", R.Reach, R.Kills, R.Through)
		if pilot then
			row(R.MinBuff >= 1.5 - 1e-6 and R.MaxBuff <= 2.25 + 1e-6, "         %s pilot: its DPS x%.2f on average (%.2f to %.2f), so it does %.2f times its card with the crowd counted",
				pilot, R.Skill / math.max(R.Reach, DT), R.MinBuff, R.MaxBuff, R.Card)
		end
		row(R.Hard.Normal <= 1.5 + 1e-6 and R.Hard.Elite <= 3 + 1e-6 and R.Hard.Boss <= 6 + 1e-6,
			"         hardest hit %.2f s of DPS (elite %.2f, boss %.2f), %.1f hits a second", R.Hard.Normal, R.Hard.Elite, R.Hard.Boss, R.Hits / math.max(R.Reach, 1))
		row(R.Vanished == 0 and R.Early == 0, "         %d gone with health left", R.Vanished + R.Early)
		row(R.Idle <= 2, "         longest time with nothing to see %.1f s", R.Idle)
		row(R.Lost == 0, "         shows %.1f a second, %d bytes a second, %d over the limit", (function() local n = 0 for _, k in pairs(R.Shows) do n += k end return n / R.Time end)(), R.Bytes / R.Time, R.Lost)
		print(("        held %.1f%% of the monsters' time (at most %d at once), moved %d studs in all; its code %.2f ms a second"):format(
			100 * R.Held / math.max(R.Alive, 1e-6), R.MostHeld, R.Moved, 1000 * R.Cost / R.Time))
		if verbose then for name, n in pairs(R.Shows) do print(("        show %s x%d"):format(name, n)) end end
		problems(R)
	end
	local item = H.World().Catalog.Get(id)
	if item.Act.Shy then -- (one that acts differently while somebody looks: both ways have to do its DPS)
		local R = run(id, { Kind = "Horde", Height = 8, Seconds = 100, Watched = true })
		row(R.Share >= 0.75 and R.Share <= 1.25, "looked at all the time (wall 8): does %.2f of its DPS; %d killed", R.Share, R.Kills)
		row(R.Vanished == 0 and R.Early == 0 and R.Idle <= 2, "         %d gone with health left, longest time with nothing to see %.1f s", R.Vanished + R.Early, R.Idle)
		problems(R)
	end
	local B = run(id, { Kind = "Boss", Height = 8, Seconds = 45 })
	row(B.Share >= 0.4 and B.Share <= 1.25, "lone boss: %.2f of its DPS, hardest hit %.2f s, longest pause %.1f s", B.Share, B.Hard.Boss, B.Idle)
	problems(B)
	local T = run(id, { Kind = "Tough", Height = 8, Seconds = 60 })
	row(T.Vanished == 0 and T.Early == 0 and T.Hard.Normal <= 1.5 + 1e-6,
		"far tougher monsters (20 s of its DPS each): none gone with health left, %d killed%s, hardest hit %.2f s", T.Kills,
		T.Kills > 0 and (", with at least %d hits each"):format(T.Fewest) or "", T.Hard.Normal)
	row(T.Share <= 1.25, "         does %.2f of its DPS to them", T.Share)
	problems(T)
	local E = run(id, { Kind = "Easy", Height = 8, Seconds = 100 })
	print(("        an easy wave (300 monsters worth 0.1 s of its DPS each): kills %d, the last after %d s"):format(E.Kills, E.Time))
	problems(E)
	print(("        (%.0f s to run)"):format(realClock() - t0))
end

-- What piloting is worth (-pAll): its damage against the same turret with nobody on it, for the robot that does nothing, the average and the
-- perfect one, over so many hordes each. User, 2026-12-31: at most 2.25x, whatever it hits (5% more is luck).
-- And what it holds and moves: Grit pays for all of it, so with a pilot they stand still and are moved as long as without one (HOLDS more is luck).
local HORDES = { HornetHive = 6, LandWhale = 6, StarBear = 6 } -- so many each where two are not enough (one hornet more or less early on, and it ends elsewhere; a whale falls a dozen times in all, a bear jumps nine times); 2 for all others
-- One that holds nobody by itself and does with a pilot (the Land Whale's mouth): NEW of their time at most.
local HOLDS, NEW = 1.3, 0.05
-- seconds without a hit or a show while it is piloted (2.2): more for what is on its way over the lane the whole time
local QUIET = { DragonEgg = 6, InstantReplay = 2.5 } -- (the camera is filming then: what is on film lies in the picture, not on a monster)
local LIMITS = { Idle = { 1.4, 1.6 }, Average = { 1.72, 2.12 }, Perfect = { 1.95, 2.25 * 1.05 } }
-- The hive, hands off, depends on how high it stands: over 18 hordes each 1.40x on the ground, 1.49x at 8 studs, 1.56x at 24 (with somebody on it, it
-- grows slower than by itself: Act.Pilot.Hatch, set so that the three together are 1.5x). So on the ground it is a little less than its gauge says.
local IDLE = { HornetHive = { 1.35, 1.65 } }
local function compare(id)
	local seeds = HORDES[id] or 2
	local act = H.World().Catalog.Get(id).Act
	local crowd = act.Pilot.Crowd
	local all, did, said = 0, 0, 0
	local held, alive, moved, kills = {}, {}, {}, {}
	print(("%s (Act.Pilot.Crowd %s)"):format(id, tostring(crowd)))
	for _, h in ipairs({ 0, 8, 24 }) do
		local got, buff = {}, {}
		for _, how in ipairs({ "Nobody", "Idle", "Average", "Perfect" }) do
			pilot = how ~= "Nobody" and how or nil
			local a, b = 0, 0
			for s = 1, seeds do
				local R = run(id, { Kind = "Horde", Height = h, Seconds = 70, Seed = seed + s - 1 })
				-- (standing high counts for both and is taken out; what one grows by in the fight is part of what it does: Factor is that at the end only)
				a, b = a + R.Card / (act.Grow and 1 or R.Factor or 1) / seeds, b + R.Skill / math.max(R.Reach, DT) / seeds
				held[how], alive[how] = (held[how] or 0) + R.Held, (alive[how] or 0) + R.Alive
				moved[how], kills[how] = (moved[how] or 0) + R.Moved / seeds / 3, (kills[how] or 0) + R.Kills / seeds / 3
				problems(R)
				if R.MaxBuff and R.MaxBuff > 2.25 + 1e-6 or R.Vanished + R.Early > 0 or R.Lost > 0 or R.Idle > (QUIET[id] or 2.2) then
					row(false, "%s, wall %d: buff up to %.3f, %d gone with health left, %d shows over the limit, nothing to see for %.1f s", how, h, R.MaxBuff or 0, R.Vanished + R.Early, R.Lost, R.Idle)
				end
			end
			got[how], buff[how] = a, b
		end
		all += got.Nobody / 3
		local line = ("wall %2d: by itself %.2f of its DPS"):format(h, got.Nobody)
		local fine = true
		for _, how in ipairs({ "Idle", "Average", "Perfect" }) do
			local x = got[how] / got.Nobody
			line ..= ("; %s %.2fx (gauge %.2fx)"):format(how:lower(), x, buff[how])
			local limit = how == "Idle" and IDLE[id] or LIMITS[how]
			fine = fine and x >= limit[1] and x <= limit[2]
			if how ~= "Idle" then did, said = did + x, said + buff[how] end
		end
		row(fine and got.Perfect >= got.Average, "%s", line)
	end
	if moved.Nobody > 0 or held.Nobody > 0 or held.Perfect > 0 then
		local line, own, fine = "held and moved:", held.Nobody / alive.Nobody, true
		for _, how in ipairs({ "Nobody", "Idle", "Average", "Perfect" }) do
			local x = held[how] / alive[how]
			line ..= ("%s %s %.1f%% of their time, %.0f studs"):format(how == "Nobody" and "" or ";", how == "Nobody" and "by itself" or how:lower(), 100 * x, moved[how])
			fine = fine and x <= (own == 0 and NEW or math.max(own * HOLDS, own + 0.01))
		end
		row(fine, "%s", line)
	end
	row(crowd and math.abs(did / said - 1) < 0.04, "played it does %.2f of what its gauge says (by itself %.2f of its DPS): Act.Pilot.Crowd should be about %.2f",
		did / said, all, (crowd or all) * said / did)
end

local ids, verbose = {}, false
for _, a in ipairs(process.args) do
	if a == "-v" then verbose = true elseif a:match("^%-s%d+$") then seed = tonumber(a:sub(3)) elseif a:match("^%-w%d+$") then waveNo = tonumber(a:sub(3)) elseif a:match("^%-g%d+$") then grown = tonumber(a:sub(3)) elseif a:match("^%-a%w+$") then answer = a:sub(3) elseif a:match("^%-c%w+$") then beside = a:sub(3) elseif a:match("^%-p%w+$") then pilot = a:sub(3) elseif a == "all" then
		for _, item in ipairs(H.World().Catalog.Everything) do if item.Act then table.insert(ids, 1, item.Id) end end
	else table.insert(ids, a) end
end
if #ids == 0 then
	print("usage: lune run tools/turrets/bench.luau <Id|all> [-v] [-s<seed>] [-w<wave>] [-g<waves>] [-a<answer>] [-c<Id>] [-p<How>]")
	process.exit(1)
end
local table_ = pilot == "All"
for _, id in ipairs(ids) do if table_ then compare(id) else check(id, verbose) end end
print(bad == 0 and "all good" or (bad .. " checks failed"))
process.exit(bad == 0 and 0 or 1)
