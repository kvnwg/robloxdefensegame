--!nocheck
-- own_tests.luau: what only one of the new turrets does, and the tests of every turret (act_tests, bench) can't see: two arms that wake
-- a tower, a door that comes in two pieces, an egg that keeps what it is, weather you pick, a painter who becomes his neighbour.
--   lune run tools/turrets/own_tests.luau [Id]      from the repo root
local process = require("@lune/process")
local H = require("./harness")
local V3 = H.rbx.Vector3.new
local DT = 1 / 30
local only = process.args[1]
local passed, failed = 0, 0
local function ok(cond, what, ...)
	if cond then passed += 1 else
		failed += 1
		print("  FAIL " .. what:format(...))
	end
end
local function section(id, name, fn)
	if only and only ~= id then return end
	print(id .. ": " .. name)
	fn()
end
local function fresh(o)
	o = o or {}
	local W = H.World({ Wave = o.Wave or 25, Seed = o.Seed or 1, Player = V3(0, 3, 60) })
	W.StartTurrets()
	W.Said = {}
	W.Acts.WatchShow = function(_, name) W.Said[name] = (W.Said[name] or 0) + 1 end
	W.DpsOf = function(id) local s = W.Catalog.Get(id).Stats return s.Damage * s.FireRate end
	return W
end
local function steps(W, seconds, fn)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		W.Step(DT)
		if fn then fn() end
	end
end
-- monsters that stand still in the lane
local function crowd(W, n, health, o)
	local out = {}
	for i = 1, n do
		local s = { Health = health, Speed = 0.001, At = V3(((i - 1) % 10) * 4 - 18, 0, -24 - math.floor((i - 1) / 10) * 5) }
		for k, v in pairs(o or {}) do s[k] = v end
		out[i] = W.Spawn(s)
	end
	return out
end
local function lost(list)
	local n = 0
	for _, m in ipairs(list) do n += m.MaxHealth - math.max(m.Health, 0) end
	return n
end
local function clean(W, what)
	local p = W.Problems()
	ok(#p == 0, "%s: %s", what, table.concat(p, " | "))
end
local function state(obj, name) return obj.Model:GetAttribute("Act_" .. name) end

section("LogRoller", "a log rolls under a hornet and gets it", function()
	local W = fresh()
	local dps = W.DpsOf("LogRoller")
	W.Turret1("LogRoller", { X = 0, Z = 0 })
	local list = crowd(W, 4, dps * 1e4, { Flying = true, Size = 0.7 })
	steps(W, 12)
	ok(list[1].Position.Y > 8, "they hover (%.1f up)", list[1].Position.Y)
	ok(lost(list) > dps * 3, "%.1f s of its DPS in 12 s", lost(list) / dps)
	clean(W, "logs")
end)

section("TornadoJar", "the tornado climbs over its own building, not through other walls", function()
	local function try(what, crowdAt, o, most, wall)
		local W = fresh()
		local dps = W.DpsOf("TornadoJar")
		local hall = W.Wall({ X = 0, Z = 0, W = 24, H = 8, D = 24 })
		if wall then W.Wall(wall) end
		W.Turret1("TornadoJar", { X = 0, Z = -8, Y = 8, Host = hall, Slot = 1 })
		-- it comes out at the front first
		local bait = W.Spawn({ Health = 1e30, Speed = 0.001, At = V3(0, 0, -22) })
		steps(W, 3)
		W.Enemy:Damage(bait, 1e30)
		local list = {}
		for i = 1, 8 do
			local s = { Health = dps * 1e4, Speed = 0.001, At = V3(crowdAt[1] + (i % 3 - 1) * 2, 0, crowdAt[2] + (i // 3 - 1) * 2) }
			for k, v in pairs(o or {}) do s[k] = v end
			list[i] = W.Spawn(s)
		end
		steps(W, 15)
		local share = lost(list) / dps / 15
		if most then ok(share < most, "%s: %.2f of its DPS, at most %.2f", what, share, most)
		else ok(share > 0.4, "%s: %.2f of its DPS", what, share) end
		clean(W, "tornado, " .. what)
	end
	try("flyers over its own roof", { 0, 3 }, { Flying = true, Size = 0.7 })
	try("a crowd behind its own building", { 0, 22 })
	try("a crowd in front", { 0, -30 })
	try("a crowd behind somebody else's wall", { 0, -52 }, nil, 0.1, { X = 0, Z = -34, W = 90, H = 10, D = 4 })
end)

-- What lies beside the building (a chess board, a book) reaches nobody who hovers over its roof: it is laid up there when most of
-- them are, and stays down when more stand round it.
local function ownRoof(id, wave, what, z, high_, low_)
	local function try(where, over, round)
		local W = fresh({ Wave = wave })
		local dps = W.DpsOf(id)
		local hall = W.Wall({ X = 0, Z = 0, W = 24, H = 8, D = 24 })
		W.Turret1(id, { X = 0, Z = z or 0, Y = 8, Host = hall, Slot = 1 })
		local up, down = {}, {}
		for i = 1, over do up[i] = W.Spawn({ Health = dps * 1e4, Speed = 0.001, Flying = true, Size = 0.7, At = V3((i % 3 - 1) * 4, 0, (i // 3 - 1) * 4) }) end
		for i = 1, round do
			local a = i / round * math.pi * 2
			down[i] = W.Spawn({ Health = dps * 1e4, Speed = 0.001, At = V3(math.sin(a) * 20, 0, math.cos(a) * 20) })
		end
		steps(W, 15)
		local high, low = lost(up) / dps / 15, lost(down) / dps / 15
		if round == 0 then ok(high > (high_ or 0.4), "%s%s: %.2f of its DPS", what, where, high)
		else ok(low > (low_ or 0.4), "%s%s: %.2f of its DPS on those round it", what, where, low) end
		clean(W, id .. ", " .. what .. where)
	end
	try("flyers over its own roof", 8, 0)
	try("a few of them, and a crowd round the building", 6, 24)
end

-- one monster alone, at a time: over the roof, right at the wall (on foot, and hovering above that strip), a little further out
local function everywhere(id, wave)
	local W = fresh({ Wave = wave })
	local dps = W.DpsOf(id)
	local hall = W.Wall({ X = 0, Z = 0, W = 24, H = 8, D = 24 })
	W.Turret1(id, { X = 0, Z = -8, Y = 8, Host = hall, Slot = 1 })
	for _, p in ipairs({ { 0, 0 }, { 0, 10 }, { 0, -13.6 }, { 5, -13.6 }, { -10, -13.6 }, { 13.6, 0 }, { -13.6, -8 }, { -13.6, 6 }, { 0, 13.6 }, { 9, 13.6 }, { 0, -18 }, { 17, 17 } }) do
		for _, fly in ipairs({ true, false }) do
			if not fly and math.max(math.abs(p[1]), math.abs(p[2])) < 13 then continue end
			local m = W.Spawn({ Health = dps * 0.3, Speed = 0.001, Flying = fly, Size = 0.7, At = V3(p[1], 0, p[2]) })
			local t = 0
			while W.Enemy:IsAlive(m) and t < 20 do
				steps(W, 0.5)
				t += 0.5
			end
			ok(not W.Enemy:IsAlive(m), "%s: one %s at %.1f, %.1f is never reached", id, fly and "that flies" or "on foot", p[1], p[2])
			if W.Enemy:IsAlive(m) then W.Enemy:Damage(m, 1e30) end
			steps(W, 6)
		end
	end
	clean(W, "one alone")
end

section("ChessMaster", "the board is laid up over the building when that is where they hover, and nobody stands behind its first rank", function()
	ownRoof("ChessMaster", 25, "")
	everywhere("ChessMaster", 25)
end)

for id, what in pairs({ LogRoller = "the logs roll", SnowballRoller = "the balls roll", GiantYoYo = "the yo-yo goes", GiantToaster = "the toast rolls" }) do
	section(id, what .. " over the roof when that is where they hover, and nobody anywhere is safe from it", function()
		ownRoof(id, 25, "", -8, 0.4, id == "GiantYoYo" and 0.1) -- (one string, a ring of monsters: it meets two or three)
		everywhere(id, 25)
	end)
end

section("RewindClock", "the dial lies up there when it can't reach them from below", function()
	ownRoof("RewindClock", 25, "")
	everywhere("RewindClock", 25)
end)

section("ChickenCoop", "with only flyers about the hens flutter over and leave their eggs under them", function()
	everywhere("ChickenCoop", 25)
	local W = fresh()
	local dps = W.DpsOf("ChickenCoop")
	W.Turret1("ChickenCoop", { X = 0, Z = 0 })
	local up = crowd(W, 4, dps * 1e4, { Flying = true, Size = 0.7 })
	steps(W, 12)
	ok((W.Said.Egg or 0) >= 4 and (W.Said.Run or 0) == 0, "%d eggs, %d runs", W.Said.Egg or 0, W.Said.Run or 0)
	ok(lost(up) > dps * 4, "%.1f s of its DPS in 12 s", lost(up) / dps)
	local walks = crowd(W, 2, dps * 1e4)
	local was = W.Said.Egg
	steps(W, 6)
	ok((W.Said.Run or 0) >= 1 and lost(walks) > 0, "somebody on foot: they run again")
	ok(W.Said.Egg <= was + 3, "and lay no more in the air")
	clean(W, "chickens")
end)

section("GiantToaster", "one slice goes straight at whoever is alone", function()
	local W = fresh()
	local dps = W.DpsOf("GiantToaster")
	W.Turret1("GiantToaster", { X = 0, Z = 0 })
	for _, p in ipairs({ { 0, -20 }, { 9, -16 }, { -14, -3 } }) do
		local m = W.Spawn({ Health = dps * 1e4, Speed = 0.001, Size = 0.7, At = V3(p[1], 0, p[2]) })
		steps(W, 6)
		ok(m.Health < m.MaxHealth, "one at %.1f, %.1f never gets a slice", p[1], p[2])
		W.Enemy:Damage(m, 1e30)
		steps(W, 3)
	end
	clean(W, "toast")
end)

section("SpringGlove", "it punches ahead by how fast they really get on", function()
	-- how many of its punches hit somebody. One in four flies: it hovers round the player on the roof, looks at them and never gets on
	-- (led by its walking speed, 19 of 20 punches went past it)
	local function hits(n, flies)
		local W = H.World({ Wave = 25, Seed = 1, Player = V3(0, 11, 0) })
		W.StartTurrets()
		local dps = W.Catalog.Get("SpringGlove").Stats.Damage * W.Catalog.Get("SpringGlove").Stats.FireRate
		local hall = W.Wall({ X = 0, Z = 0, W = 24, H = 8, D = 24 })
		local t = W.Acts:Get(W.Turret1("SpringGlove", { X = 0, Z = -8, Y = 8, Host = hall, Slot = 1 }))
		local on, all, show = 0, 0, t.Show
		t.Show = function(self, name, at, ...)
			if name == "Pow" then
				all += 1
				on += at and 1 or 0
			end
			return show(self, name, at, ...)
		end
		for i = 1, n do
			local fly = flies and i % 4 == 1
			W.Spawn({ Health = dps * 1e4, Speed = 16, Flying = fly, Size = fly and 0.7 or 1, At = V3((i % 8 - 4) * 3, 0, -42 - i // 8 * 3) })
		end
		steps(W, 30)
		clean(W, "glove")
		return on / math.max(all, 1), all
	end
	for _, o in ipairs({ { 1, false, "one that walks" }, { 1, true, "one that flies" }, { 10, true, "ten" }, { 26, true, "a crowd" } }) do
		local share, all = hits(o[1], o[2])
		ok(all >= 15 and share >= 0.75, "%s: %.2f of %d punches hit somebody", o[3], share, all)
	end
end)

section("PopUpBook", "so is the book, on every page, and the knight rides along the wall", function()
	for i, name in ipairs({ "shark", "ship", "knight", "volcano", "dinosaur", "wolf" }) do ownRoof("PopUpBook", 24 + i, name .. ", ") end
	local W = fresh({ Wave = 27 })
	local dps = W.DpsOf("PopUpBook")
	local hall = W.Wall({ X = 0, Z = 0, W = 24, H = 8, D = 24 })
	W.Turret1("PopUpBook", { X = 0, Z = 0, Y = 8, Host = hall, Slot = 1 })
	-- they press against the wall
	local list = {}
	for i = 1, 5 do list[i] = W.Spawn({ Health = dps * 0.1, Speed = 0.001, At = V3(-12 + i * 4, 0, -13.2) }) end
	steps(W, 20)
	local left = 0
	for _, m in ipairs(list) do if W.Enemy:IsAlive(m) then left += 1 end end
	ok(left == 0, "%d of 5 at the wall are still there after 20 s of the knight", left)
	clean(W, "knight at the wall")
	everywhere("PopUpBook", 27)
end)

section("CastleGiant", "two arms wake the tower", function()
	local W = fresh()
	local dps = W.DpsOf("CastleGiant")
	local tower = W.Wall({ X = 0, Z = 8, W = 14, H = 21, D = 12 })
	local side = { Face = "Left", U = 0, V = 9 }
	local a = W.Turret1("CastleGiant", { X = -10.6, Y = 9, Z = 8, Yaw = 90, Host = tower, Mount = side })
	local list = crowd(W, 30, dps * 1e4)
	steps(W, 6)
	ok(not state(a, "Awake") and (W.Said.Clap or 0) == 0, "one arm is only an arm")
	local b = W.Turret1("CastleGiant", { X = 10.6, Y = 9, Z = 8, Yaw = -90, Host = tower, Mount = { Face = "Right", U = 0, V = 9 } })
	steps(W, 1.5)
	ok(state(a, "Awake") and state(b, "Awake"), "two are a giant")
	local at, dir = state(a, "Face") or state(b, "Face"), state(a, "FaceDir") or state(b, "FaceDir")
	ok(at and math.abs(at.X) < 0.5 and math.abs(at.Z - 2) < 0.3 and at.Y > 8 and at.Y < 20, "its face is on the front of the tower (%s)", tostring(at))
	ok(dir and dir.Z < -0.99, "and looks at the monsters (%s)", tostring(dir))
	ok(not (state(a, "Face") and state(b, "Face")), "there is one face")
	local was = lost(list)
	local home = {}
	for _, m in ipairs(list) do home[m] = m.Ground end
	for _ = 1, 15 do
		steps(W, 2)
		for m, p in pairs(home) do if not m.Gone and not m.Knock then m.Ground = p end end
	end
	local share = (lost(list) - was) / dps / 30
	ok(share > 1.5 and share < 2.5, "two arms do %.2f of one's DPS", share)
	ok((W.Said.Clap or 0) >= 2, "they clap (%d)", W.Said.Clap or 0)
	W.Remove(b)
	steps(W, 1.5)
	ok(not state(a, "Awake") and not state(a, "Face"), "one arm gone, the tower sleeps again")
	local claps = W.Said.Clap
	steps(W, 8)
	ok(W.Said.Clap == claps, "and there is nobody to clap with")
	W.Remove(tower)
	clean(W, "castle giant")

	-- no tower between them, or one too far up: two arms
	W = fresh()
	local low = W.Turret1("CastleGiant", { X = -10, Z = 0 })
	local far = W.Turret1("CastleGiant", { X = 10, Z = 0 })
	crowd(W, 10, dps * 1e4)
	steps(W, 3)
	ok(not state(low, "Awake") and not state(far, "Awake"), "with no tower between them nothing wakes up")
	clean(W, "castle giant, no tower")
end)

section("TwoDoors", "the second door", function()
	local W = fresh()
	local dps = W.DpsOf("TwoDoors")
	local wall = W.Wall({ X = 0, Z = 3, W = 30, H = 12, D = 6 })
	local shed = W.Wall({ X = 20, Z = -30, W = 10, H = 8, D = 10 })
	local at = { Z = 3, Y = 12, Host = wall, Slot = 1 }
	local obj = W.Turret1("TwoDoors", at)
	local me = obj.Owner
	steps(W, 0.5)
	local door = state(obj, "Door")
	ok(door and door.Y < 1 and door.Z < -8, "it stands in front of the wall by itself (%s)", tostring(door))
	ok(W.Acts:Ask(me, obj.Id, { X = -12, Z = -40 }) and state(obj, "Door").X == -12, "the player says where")
	local good, why = W.Acts:Ask(me, obj.Id, { X = 0, Z = -90 })
	ok(not good and why == obj.Item.Act.Ask.Far, "not too far away (%s)", tostring(why))
	good, why = W.Acts:Ask(me, obj.Id, { X = 20, Z = -30 })
	ok(not good and why == obj.Item.Act.Ask.In, "not in a building (%s)", tostring(why))
	ok(not W.Acts:Ask({}, obj.Id, { X = 0, Z = -30 }), "nobody else's")
	for _, bad in ipairs({ { X = 0 / 0, Z = 0 }, { X = "a" }, 5, "x", { X = math.huge, Z = 0 } }) do ok(not W.Acts:Ask(me, obj.Id, bad), "nonsense") end
	ok(not W.Acts:Ask(me, "nobody", { X = 0, Z = -30 }), "of a turret that is gone")
	ok(state(obj, "Door").X == -12, "and it still stands where it was")
	-- moved: the door stays; moved far away: it comes along
	local entry = obj.Entry
	W.Remove(obj)
	obj = W.Turret1("TwoDoors", { X = 6, Z = 3, Y = 12, Host = wall, Slot = 1, Entry = entry })
	steps(W, 0.2)
	ok(state(obj, "Door").X == -12, "the turret moved a little: the door stays")
	entry = obj.Entry
	W.Remove(obj)
	obj = W.Turret1("TwoDoors", { X = 100, Z = 40, Entry = entry })
	steps(W, 0.2)
	ok((state(obj, "Door") - V3(100, 0, 40)).Magnitude < 60, "far away: it comes along (%s)", tostring(state(obj, "Door")))
	W.Remove(obj)
	-- both doors work
	W = fresh()
	obj = W.Turret1("TwoDoors", { Z = 3 })
	W.Shed = shed
	local list = crowd(W, 30, dps * 1e4)
	local blue = {}
	W.Acts.WatchShow = nil
	local t = W.Acts:Get(obj)
	local show = t.Show
	t.Show = function(self, name, ...)
		if name == "Lick" then table.insert(blue, (...)) end
		return show(self, name, ...)
	end
	steps(W, 20)
	local n = 0
	for _, b in ipairs(blue) do if b then n += 1 end end
	ok(#blue >= 6 and math.abs(n - #blue / 2) <= 1, "they take turns (%d of %d)", n, #blue)
	W.Remove(obj)
	steps(W, 2.5)
	for _, m in ipairs(list) do ok(not m.Gone, "nobody stays inside") end
	clean(W, "two doors")
end)

section("DragonEgg", "from an egg to a dragon in the air", function()
	local W = fresh()
	local obj = W.Turret1("DragonEgg", { Z = 3 })
	local A = obj.Item.Act
	local function wave(n)
		W.RunState:SetAttribute("Wave", n)
		W.RunState:SetAttribute("WaveLive", true)
		steps(W, 0.1)
		W.RunState:SetAttribute("WaveLive", false)
		steps(W, 0.1)
	end
	W.RunState:SetAttribute("WaveLive", false) -- (placed in wave 25: that one counts)
	steps(W, 0.1)
	local seen, entry = { [0] = state(obj, "Form") }, nil
	for stood = 2, 51 do
		wave(24 + stood)
		seen[stood] = state(obj, "Form")
		if stood == 17 then -- moved, or picked up and put down again: the entry goes with it
			entry = obj.Entry
			W.Remove(obj)
			obj = W.Turret1("DragonEgg", { X = 9, Z = 3, Entry = entry })
			ok(state(obj, "Form") == 2, "it is as big as it was (%s)", tostring(state(obj, "Form")))
		end
	end
	ok(seen[0] == 0 and seen[4] == 0, "an egg for five waves")
	for i, f in ipairs(A.Forms) do ok(seen[f.At] == i and (f.At == 50 or seen[f.At + 1] == i), "after %d waves it is %d (%s)", f.At, i, tostring(seen[f.At])) end
	ok(math.abs((obj.Model:GetAttribute("DpsFactor") or 0) - 1.25) < 0.001, "and as strong as it gets (%s)", tostring(obj.Model:GetAttribute("DpsFactor")))
	ok(A.Keep == true, "kept in the bag too")
	W.Remove(obj)
	local new = W.Turret1("DragonEgg", { Z = 3 })
	steps(W, 0.1)
	ok(state(new, "Form") == 0 and math.abs(new.Model:GetAttribute("DpsFactor") - 0.8) < 0.001, "a new one is an egg")
	clean(W, "dragon")
end)

section("WeatherJar", "you pick the weather", function()
	local A = fresh().Catalog.Get("WeatherJar").Act
	local W = fresh()
	local obj = W.Turret1("WeatherJar", { Z = 3 })
	steps(W, 0.1)
	local seen = {}
	for n = 26, 30 do -- nobody has said anything: another one every wave
		W.RunState:SetAttribute("WaveLive", false)
		steps(W, 0.1)
		ok(state(obj, "Rest") == true, "it rests between waves")
		W.RunState:SetAttribute("Wave", n)
		W.RunState:SetAttribute("WaveLive", true)
		steps(W, 0.1)
		table.insert(seen, state(obj, "Weather"))
	end
	ok(table.concat(seen, " ") == "Snow Wind Thunder Hail Snow", "by itself: %s", table.concat(seen, " "))
	ok(W.Acts:Ask(obj.Owner, obj.Id, "Wind") and state(obj, "Weather") == "Wind", "you say wind, it is wind at once")
	ok(not W.Acts:Ask(obj.Owner, obj.Id, "Frogs") and state(obj, "Weather") == "Wind", "it hasn't got frogs")
	ok(not W.Acts:Ask(obj.Owner, obj.Id, { 1 }) and not W.Acts:Ask(nil, obj.Id, "Snow"), "nonsense and strangers are refused")
	W.RunState:SetAttribute("WaveLive", false)
	steps(W, 0.1)
	W.RunState:SetAttribute("Wave", 31)
	W.RunState:SetAttribute("WaveLive", true)
	steps(W, 0.1)
	ok(state(obj, "Weather") == "Wind", "and stays what you said")
	local entry = obj.Entry
	W.Remove(obj)
	local again = W.Turret1("WeatherJar", { X = 9, Z = 3, Entry = entry })
	ok(state(again, "Weather") == "Wind", "moved, or a checkpoint later: still (%s)", tostring(state(again, "Weather")))
	clean(W, "picking")

	for _, o in ipairs(A.Ask.Options) do
		local w = fresh()
		local list = crowd(w, 40, w.DpsOf("WeatherJar") * 50)
		local jar = w.Turret1("WeatherJar", { Z = 3 })
		w.Acts:Ask(jar.Owner, jar.Id, o.Id)
		local from, slow, most, far = {}, 0, 0, 0
		for i, m in ipairs(list) do from[i] = m.Position end
		steps(w, 20, function()
			local held = 0
			for _, m in ipairs(list) do
				if m.Model:GetAttribute("HoldKind") == "Freeze" and (m.Model:GetAttribute("HoldUntil") or 0) > H.rbx.Clock() + 1e6 then held += 1 end
			end
			most = math.max(most, held)
		end)
		for i, m in ipairs(list) do far = math.max(far, from[i].Z - m.Position.Z) end
		local share = lost(list) / 20 / w.DpsOf("WeatherJar")
		ok(share > 0.75 and share < 1.25, "%s does %.2f of its DPS", o.Id, share)
		ok((w.Said[o.Id] or 0) >= 6, "%s: %d times", o.Id, w.Said[o.Id] or 0)
		if o.Id == "Snow" then ok(most >= 1 and most <= A.Freezes, "snow freezes %d at once", most) else ok(most == 0, "only snow freezes") end
		if o.Id == "Wind" then ok(far > 6, "wind blows them back (%.0f studs)", far) else ok(far < 2, "%s leaves them where they are (%.0f)", o.Id, far) end
		clean(w, o.Id)
	end
end)

section("Copycat", "it becomes its neighbour", function()
	local W = fresh()
	local dps, A = W.DpsOf("Copycat"), W.Catalog.Get("Copycat").Act
	local list = crowd(W, 30, dps * 1e4)
	local me = W.Turret1("Copycat", { Z = 3 })
	local function is() return me.Model:GetAttribute("Copy") end
	steps(W, 8)
	ok(is() == nil and (W.Said.Stroke or 0) >= 3 and (W.Said.Bucket or 0) >= 1, "alone it paints")
	local function does(seconds) -- its share of its own DPS, whatever it is; the neighbours' hits don't count
		local got, hurt = 0, W.Enemy.Damage
		function W.Enemy:Damage(m, amount, source)
			local before = m.Health
			local a, b = hurt(self, m, amount, source)
			if source and source.Taker == me then got += before - math.max(m.Health, 0) end
			return a, b
		end
		steps(W, seconds)
		W.Enemy.Damage = hurt
		return got / seconds / dps
	end

	-- a poor neighbour first, then one that is nearer
	local tube = W.Turret1("TubeMan", { X = 14, Z = 3 })
	W.Said = {}
	steps(W, 1)
	ok(is() == "TubeMan", "it is the Tube Man (%s)", tostring(is()))
	ok(W.Said.Stroke == nil, "and doesn't paint")
	ok(me.Model:GetAttribute("CopyShow") and me.Model:GetAttribute("CopyShow") ~= me.Model:GetAttribute("ShowId"), "its show has a number of its own")
	steps(W, 1)
	local share = does(12)
	ok(share > 0.75 and share < 1.25, "a Tube Man with the DPS of a Copycat (%.2f)", share)
	local cat = W.Turret1("GiantCat", { X = -9, Z = 3 })
	steps(W, 1)
	ok(is() == "GiantCat", "somebody nearer: now it is that (%s)", tostring(is()))

	-- never a mirror in a mirror
	local twin = W.Turret1("Copycat", { X = 0, Z = 11 })
	steps(W, 1)
	ok(is() == "GiantCat" and twin.Model:GetAttribute("Copy") ~= "Copycat", "two of them don't copy each other (%s, %s)", tostring(is()), tostring(twin.Model:GetAttribute("Copy")))
	W.Remove(twin)

	-- the neighbours go, one by one
	W.Remove(cat)
	steps(W, 1)
	ok(is() == "TubeMan", "the cat is gone: the Tube Man again (%s)", tostring(is()))
	W.Remove(tube)
	W.Said = {}
	steps(W, 9)
	ok(is() == nil and me.Model:GetAttribute("CopyShow") == nil and (W.Said.Stroke or 0) >= 3, "nobody there: it paints again (%s)", tostring(is()))
	for name in pairs(me.Model:GetAttributes()) do ok(name:sub(1, 5) ~= "Copy_", "%s is left behind", name) end

	-- somebody else's, or too far away: no
	local far = W.Turret1("GiantCat", { X = A.Beside + 8, Z = 3 })
	steps(W, 1)
	ok(is() == nil, "too far away to see (%s)", tostring(is()))
	W.Remove(far)

	-- what the player picks for the real one goes for the picture too
	local jar = W.Turret1("WeatherJar", { X = 14, Z = 3 })
	W.Acts:Ask(jar.Owner, jar.Id, "Wind")
	steps(W, 1)
	ok(is() == "WeatherJar" and me.Model:GetAttribute("Copy_Weather") == "Wind", "the same weather (%s)", tostring(me.Model:GetAttribute("Copy_Weather")))
	W.Acts:Ask(jar.Owner, jar.Id, "Snow")
	ok(me.Model:GetAttribute("Copy_Weather") == "Snow" and jar.Model:GetAttribute("Act_Weather") == "Snow", "both change at once (%s)", tostring(me.Model:GetAttribute("Copy_Weather")))
	ok(me.Model:GetAttribute("Act_Weather") == nil, "under the name of a copy")
	W.Remove(jar)

	-- a grown dragon: grown, but no stronger than a Copycat; and the egg isn't touched
	local egg = W.Turret1("DragonEgg", { X = 14, Z = 3, Entry = { ItemId = "DragonEgg", Act = { W = 50 } } })
	steps(W, 1)
	ok(is() == "DragonEgg" and me.Model:GetAttribute("Copy_Form") == egg.Model:GetAttribute("Act_Form"), "as grown as the real one (%s)", tostring(me.Model:GetAttribute("Copy_Form")))
	steps(W, 1)
	share = does(14)
	ok(share > 0.75 and share < 1.25, "with the DPS of a Copycat (%.2f)", share)
	W.Remove(egg)

	-- one that holds monsters hits softer, and so does a picture of it; afterwards the Copycat has all of its DPS again
	local globe = W.Turret1("SnowGlobe", { X = 14, Z = 3 })
	steps(W, 1)
	ok(is() == "SnowGlobe" and me.Model:GetAttribute("DpsFactor") == 0.75, "a copy of one that holds shows 0.75 of its DPS (%s)", tostring(me.Model:GetAttribute("DpsFactor")))
	steps(W, 12) -- (till what it had saved up is spent)
	share = does(20)
	ok(share > 0.75 * 0.75 and share < 0.75 * 1.35, "and does no more (%.2f)", share)
	W.Remove(globe)
	steps(W, 1)
	ok(me.Model:GetAttribute("DpsFactor") == nil, "itself again: all of it (%s)", tostring(me.Model:GetAttribute("DpsFactor")))

	-- a third arm wakes no castle giant
	local tower = W.Wall({ X = 0, Z = 28, W = 14, H = 21, D = 12 })
	local a = W.Turret1("CastleGiant", { X = -10.6, Y = 9, Z = 28, Yaw = 90, Host = tower, Mount = { Face = "Left", U = 0, V = 9 } })
	local b = W.Turret1("Copycat", { X = 10.6, Y = 9, Z = 28, Yaw = -90, Host = tower, Mount = { Face = "Right", U = 0, V = 9 } })
	steps(W, 2)
	ok(b.Model:GetAttribute("Copy") == nil or not state(a, "Awake"), "an arm and a picture of an arm are no giant")
	W.Remove(a)
	W.Remove(b)

	-- a gunner on it: the cat's paw goes where they point, and they hear of the hits; gone in the middle of it
	W.Turret1("GiantCat", { X = 14, Z = 3 })
	steps(W, 3)
	local there, hits = V3(16, 0, -26), 0
	for i = 1, 25 do W.Spawn({ Health = dps * 1e4, Speed = 0.001, At = there + V3((i % 5 - 2) * 2, 0, (i // 5 - 2) * 2) }) end
	W.Turret:SetManned(me, { Firing = true, FireRateMult = 1.5, DamageMult = 1.5, Pick = function() return nil, there end, OnShot = function(_, e) hits += e.Hits end })
	share = does(8)
	ok(share > 1.1 and hits > 0, "manned it does more (%.2f, %d hits told)", share, hits)
	W.Remove(me)
	W.Said = {}
	steps(W, 3)
	clean(W, "copying")
end)

section("TheCursor", "who goes in the bin comes out of it", function()
	local W = fresh()
	local dps = W.DpsOf("TheCursor")
	local A = W.Catalog.Get("TheCursor").Act
	local obj = W.Turret1("TheCursor", {})
	local list = crowd(W, 20, dps * 1e4)
	local boss = W.Spawn({ Health = dps * 1e4, Speed = 0.001, At = V3(4, 0, -32), Boss = true })
	local home, most, bossAway = {}, 0, false
	for _, m in ipairs(list) do home[m] = m.Ground end
	local was = {}
	steps(W, A.Go + A.Drag + 0.9, function()
		local n = 0
		for _, m in ipairs(list) do if m.Held then n += 1; was[m] = true end end
		most = math.max(most, n)
		bossAway = bossAway or boss.Held ~= nil
	end)
	ok(most > 0 and most <= A.Files, "some of them are picked up, at most %d (%d)", A.Files, most)
	ok(not bossAway, "a boss is too heavy")
	ok(lost({ boss }) > 0, "so it is clicked")
	steps(W, A.Stay + 0.3)
	local back, moved = 0, 0
	for m in pairs(was) do
		if not m.Held and not m.Gone and m.Health > 0 then back += 1 end
		if (m.Ground - home[m]).Magnitude > 4 then moved += 1 end
	end
	ok(back == most and moved == most, "all of them are out again, beside the bin (%d, %d of %d)", back, moved, most)
	W.Said = {}
	steps(W, A.Every * 6)
	ok((W.Said.Hang or 0) == 2 and (W.Said.Tip or 0) == 2 and (W.Said.Drag or 0) >= 4, "every third time it hangs (%d of %d)", W.Said.Hang or 0, (W.Said.Drag or 0) + (W.Said.Hang or 0))
	clean(W, "binned")
end)

section("PocketBlackHole", "who was eaten comes out again", function()
	local W = fresh()
	local dps = W.DpsOf("PocketBlackHole")
	local A = W.Catalog.Get("PocketBlackHole").Act
	W.Turret1("PocketBlackHole", {})
	local list = crowd(W, 40, dps * 1e5)
	local boss = W.Spawn({ Health = dps * 1e5, Speed = 0.001, At = V3(0, 0, -30), Boss = true })
	local eaten, most, bossAway, longest = {}, 0, false, 0
	steps(W, A.Every * 6, function()
		local n = 0
		for _, m in ipairs(list) do
			if m.Held then
				n += 1
				eaten[m] = (eaten[m] or 0) + DT
			elseif eaten[m] then
				longest = math.max(longest, eaten[m])
				eaten[m] = 0
			end
		end
		most = math.max(most, n)
		bossAway = bossAway or boss.Held ~= nil
	end)
	ok(most > 4 and most <= A.Files[3], "never more than %d in its belly (%d)", A.Files[3], most)
	ok(longest < 2.05, "nobody is gone longer than 2 seconds (%.2f)", longest)
	ok(not bossAway and lost({ boss }) > 0, "a boss is squeezed, not eaten")
	local back = 0
	for _, m in ipairs(list) do if not m.Gone and m.Health > 0 then back += 1 end end
	ok(back == #list, "all of them live and are here (%d of %d)", back, #list)
	ok((W.Said.Burp or 0) >= 5 and W.Said.Star >= 5, "a burp and a star after each (%d, %d)", W.Said.Burp or 0, W.Said.Star or 0)
	clean(W, "eating")
end)

section("InstantReplay", "what the others did happens again, with its own DPS", function()
	local W = fresh()
	local dps = W.DpsOf("InstantReplay")
	local list = crowd(W, 30, dps * 1e5)
	local me = W.Turret1("InstantReplay", { Z = 3 })
	local twin = W.Turret1("InstantReplay", { X = 16, Z = 3 })
	steps(W, 16)
	ok((W.Said.Echo or 0) >= 6 and not W.Said.Replay, "two of them and nobody else: only old footage, never a film of a film")
	W.Remove(twin)

	-- a turret far weaker than it on one side: that is where the light hits
	local goat = W.Turret1("RockGoat", { X = -10, Z = 3 })
	W.Said = {}
	local got, by, hurt = 0, {}, W.Enemy.Damage
	function W.Enemy:Damage(m, amount, source)
		local before = m.Health
		local a, b = hurt(self, m, amount, source)
		if source and source.Taker == me then
			got += before - math.max(m.Health, 0)
			by[m] = (by[m] or 0) + 1
		end
		return a, b
	end
	steps(W, 34)
	W.Enemy.Damage = hurt
	ok((W.Said.Replay or 0) >= 3 and W.Said.Flash >= 3, "it plays what the goat did (%d)", W.Said.Replay or 0)
	local share = got / 34 / dps
	ok(share > 0.75 and share < 1.25, "and does its own DPS with it, not the goat's (%.2f)", share)
	local some = 0
	for _ in pairs(by) do some += 1 end
	ok(some >= 20, "nearly everybody gets some of it (%d)", some)

	-- with the goat gone the film is empty again
	W.Remove(goat)
	steps(W, 9)
	W.Said = {}
	steps(W, 12)
	ok(not W.Said.Replay and (W.Said.Echo or 0) >= 4, "nothing on the film: old footage again")
	ok(lost(list) > 0, "they are hurt")
	clean(W, "the film")
end)

section("BossOnALeash", "the last boss you beat, on a chain", function()
	local W = fresh()
	local Pets = W.req("ServerScriptService/Services/BossPets")
	local Enemies = W.req("ReplicatedStorage/Shared/Data/Enemies")
	Pets:Init()
	W.Profile = { Stats = { LastBoss = "" } }
	local dps = W.DpsOf("BossOnALeash")
	local A = W.Catalog.Get("BossOnALeash").Act
	local dog = W.Turret1("BossOnALeash", {})
	W.Step(DT)
	local first = state(dog, "Boss")
	ok(Enemies.ById[first] and Enemies.ById[first].IsBoss, "nobody beaten: the world's first boss (%s)", tostring(first))
	local list = crowd(W, 40, dps * 1e5)
	local far = W.Spawn({ Health = dps * 1e5, Speed = 0.001, At = V3(0, 0, -(A.Chain + A.Reach + 12)) })
	local boss = W.Spawn({ Health = dps * 1e5, Speed = 0.001, At = V3(0, 0, -40), Boss = true })
	local at, moved = boss.Position, false
	local tripped, longest, air = {}, 0, {}
	steps(W, A.Every * 2 + 1, function()
		moved = moved or (boss.Position - at).Magnitude > 1
		for _, m in ipairs(list) do
			if m.Fling or m.Position.Y > 4 then
				tripped[m] = true
				air[m] = (air[m] or 0) + DT
				longest = math.max(longest, air[m])
			else
				air[m] = 0
			end
		end
	end)
	local n = 0
	for _ in pairs(tripped) do n += 1 end
	ok(n >= 3 and n <= 2 * 10 * A.Trip, "the chain trips some of them (%d)", n)
	ok(longest < 1, "and they are down again within a second (%.2f)", longest)
	ok(not moved and boss.Health < boss.MaxHealth, "a boss is hit, and stays where it is")
	ok(far.Health == far.MaxHealth, "nobody past the end of its chain is hit by the first two")
	ok(W.Said.Sic == 3 or W.Said.Sic == 2 and W.Said.Big == 1, "twice it charges (%d)", W.Said.Sic or 0)
	steps(W, A.BigEvery)
	ok(W.Said.Big == 1 and W.Said.Slam == 1, "the third time it is as big as it was")

	-- a boss falls: that one is on the chain from the next act on, and still in the next run
	local other = first == "GoblinChief" and "GrizzlyAlpha" or "GoblinChief"
	W.Enemy.Died:Fire({ Data = Enemies.ById[other], Extra = "Summon" }, true)
	steps(W, 7)
	ok(state(dog, "Boss") == first, "a boss another monster called doesn't count")
	W.Enemy.Died:Fire({ Data = Enemies.ById[other] }, false)
	steps(W, 7)
	ok(state(dog, "Boss") == first, "nor one that wasn't beaten")
	W.Enemy.Died:Fire({ Data = Enemies.ById[other] }, true)
	steps(W, 7)
	ok(state(dog, "Boss") == other and W.Profile.Stats.LastBoss == other, "the one that falls is on the chain, and in the save (%s)", tostring(state(dog, "Boss")))
	W.Player:SetAttribute("LastBoss", nil)
	ok(Pets.Of(W.Player) == other, "the next run remembers it")
	W.Profile.Stats.LastBoss = "NoSuchBoss"
	ok(Pets.Of(W.Player) == first, "one that is gone from the game: the first boss again")
	clean(W, "the leash")
end)

section("Turns", "the four biggest shows take turns on the lane", function()
	-- for how long two of them are there at once, how often each comes, and what they do to the crowd
	local function fight(wait)
		local W = fresh()
		local Cfg = W.req("ReplicatedStorage/Shared/Data/TurretShow").Turns
		local was = Cfg.Wait
		Cfg.Wait = wait
		local now, there, came = 0, {}, { MoonWinch = 0, StarBear = 0, LandWhale = 0, Playtime = 0 }
		W.Acts.WatchShow = function(t, name)
			local A, id, secs = t.A, t.Item.Id, nil
			if id == "MoonWinch" and name == "Drop" then secs = A.Hang + A.Fall + A.Lie
			elseif id == "StarBear" and name == "Come" then secs = 60
			elseif id == "LandWhale" and name == "Jump" then secs = A.Under + A.Air + A.Lie
			elseif id == "Playtime" and name == "Tower" then secs = A.Lead + 3 * A.Block + A.Flick + A.Topple end
			if secs then there[id], came[id] = now + secs, came[id] + 1 end
			if id == "StarBear" and name == "Gone" then there[id] = 0 end
		end
		for i, id in ipairs({ "MoonWinch", "StarBear", "LandWhale", "Playtime" }) do W.Turret1(id, { X = i * 12 - 30, Z = 4, Y = 9 }) end
		local list = crowd(W, 60, W.DpsOf("Playtime") * 1e4)
		local two = 0
		steps(W, 70, function()
			now += DT
			local n = 0
			for _, till in pairs(there) do if till > now then n += 1 end end
			if n > 1 then two += DT end
		end)
		Cfg.Wait = was
		clean(W, "four big ones")
		return two, came, lost(list)
	end
	local two, came, hurt = fight(4)
	local was, _, before = fight(0)
	print(("  two of them at once: %.1f s of 70, and %.1f s when nobody waits; damage x%.2f; they came %d, %d, %d and %d times"):format(two, was, hurt / before,
		came.MoonWinch, came.StarBear, came.LandWhale, came.Playtime))
	ok(two < was * 0.5, "they are there together less than half as long (%.1f s, before %.1f)", two, was)
	for id, n in pairs(came) do ok(n >= 3, "%s still comes (%d)", id, n) end
	ok(hurt > before * 0.93 and hurt < before * 1.07, "and nobody loses damage by it (x%.2f)", hurt / before)
	-- on two sides of the castle they don't wait for each other, and one that is piloted never does
	local W = fresh()
	local Turns = W.req("ServerScriptService/Services/ActTurns")
	local function one(man) return { Manned = function() return man end } end
	local a, b, c, d = one(), one(), one(), one(V3(0, 0, 0))
	ok(Turns.Ask(a, 0, V3(0, 0, -30), 20, 5), "the first may")
	ok(not Turns.Ask(b, 1, V3(10, 0, -40), 20, 2) and Turns.Wanted(a, 1.5), "the second waits, and the first knows it")
	ok(Turns.Ask(c, 1, V3(0, 0, 90), 20, 2), "one on another side doesn't")
	ok(Turns.Ask(d, 1, V3(0, 0, -30), 20, 1), "one with a pilot doesn't")
	ok(Turns.Ask(b, 5.6, V3(10, 0, -40), 20, 2), "it may when the first is over")
	Turns.Stay(b, 6, V3(10, 0, -40), 30)
	local waits = 0
	for k = 0, 8 do if not Turns.Ask(a, 6 + k * 0.5, V3(0, 0, -30), 20, 5) then waits += 1 end end
	ok(waits == 8, "and nobody waits longer than Turns.Wait (%d of 9 times no)", waits)
end)

section("Clear", "nothing big comes down on the castle, wherever the crowd is", function()
	-- a wide castle with a wing that stands forward on the right, and the crowd far over on one side of it
	local WALLS = { { X = 0, Z = 20, W = 130, D = 40, H = 9 }, { X = 58, Z = -14, W = 14, D = 28, H = 9 } }
	local function castle()
		local W = fresh()
		local first
		for _, w in ipairs(WALLS) do
			local wall = W.Wall(w)
			first = first or wall
		end
		return W, first
	end
	local function flatTo(p) -- studs from the castle (0: on it)
		local best = math.huge
		for _, w in ipairs(WALLS) do
			local dx, dz = math.max(math.abs(p.X - w.X) - w.W / 2, 0), math.max(math.abs(p.Z - w.Z) - w.D / 2, 0)
			best = math.min(best, math.sqrt(dx * dx + dz * dz))
		end
		return best
	end
	local W, host = castle()
	local Aim = W.req("ReplicatedStorage/Shared/Util/ActAim")
	local obj = W.Turret1("MoonWinch", { X = -30, Z = 5, Y = 9, Host = host })
	steps(W, 0.2)
	local t = W.Acts:Get(obj)
	local rng, near, far, behind = H.rbx.Random and H.rbx.Random.new(3), math.huge, 0, 0
	local function any(lo, hi) return rng and rng:NextNumber(lo, hi) or lo + (hi - lo) * math.random() end
	for _ = 1, 400 do
		local p, r = V3(any(-90, 45), 0, any(-70, 2)), any(6, 26)
		local way = any(0, 6.28)
		local b = V3(math.cos(way), 0, math.sin(way)) * any(0, 25)
		local q = Aim.Clear(t, p, r, -b, b)
		for k = -1, 1, 0.1 do near = math.min(near, flatTo(q + b * k) - r) end
		if q.Z > 0 and math.abs(q.X) < 65 then behind += 1 end
		far = math.max(far, (V3(q.X, 0, q.Z) - p).Magnitude - r - b.Magnitude)
	end
	ok(near > -1, "of 400 of any size none lies on it (%.2f studs)", near)
	ok(behind == 0, "none comes out behind it (%d)", behind)
	print(("  moved at most %.0f studs more than it is wide"):format(far))
	local q = Aim.Clear(t, V3(-30, 0, -4), 15)
	ok(math.abs(q.X + 30) < 0.1 and math.abs(q.Z + 15) < 0.1, "straight in front of a wall its rim is at the wall (%.1f, %.1f)", q.X, q.Z)
	q = Aim.Clear(t, V3(-30, 0, -40), 15)
	ok(math.abs(q.Z + 40) < 0.1, "what is far enough stays where it is (%.1f)", q.Z)
	-- the four of them against such a crowd
	local W2, host2 = castle()
	local low, seen = {}, {}
	local function look(x, name, ...)
		local A, id, p = x.A, x.Item.Id, { ... }
		local list = {}
		if id == "MoonWinch" and name == "Drop" then list = { { p[1], p[4] * 0.86 } }
		elseif id == "StarBear" and name == "Come" then list = { { p[1], A.Wide }, { p[1] + p[2] * (A.Long - A.Wide), A.Wide } }
		elseif id == "StarBear" and name == "Walk" then list = { { p[2], A.Wide }, { p[2] + p[3] * (A.Long - A.Wide), A.Wide } }
		elseif id == "LandWhale" and name == "Jump" then
			local half = p[3] * (A.Long - A.Wide) * 0.5
			list = { { p[2] - half, A.Wide * 0.5 }, { p[2], A.Wide * 0.5 }, { p[2] + half, A.Wide * 0.5 } }
		elseif id == "Playtime" and name == "Tower" then list = { { p[1], A.Off } } end
		for _, e in ipairs(list) do
			low[id] = math.min(low[id] or math.huge, flatTo(e[1]) - e[2])
			seen[id] = (seen[id] or 0) + 1
		end
	end
	local four = {}
	for i, id in ipairs({ "MoonWinch", "StarBear", "LandWhale", "Playtime" }) do four[i] = W2.Turret1(id, { X = i * 12 - 60, Z = 5, Y = 9, Host = host2 }) end
	for i = 1, 60 do W2.Spawn({ Health = W2.DpsOf("Playtime") * 1e4, Speed = 0.001, At = V3((i % 10) * 4 - 2, 0, -8 - (i // 10) * 5) }) end
	steps(W2, 0.2)
	for _, o in ipairs(four) do
		local x = W2.Acts:Get(o)
		local show = x.Show
		x.Show = function(self, name, ...)
			look(self, name, ...)
			return show(self, name, ...)
		end
	end
	steps(W2, 60)
	clean(W2, "a crowd on one side")
	for _, id in ipairs({ "MoonWinch", "StarBear", "LandWhale", "Playtime" }) do
		ok((seen[id] or 0) > 0 and low[id] > -0.7, "%s keeps off the castle (%d times, nearest %.1f studs)", id, seen[id] or 0, low[id] or 0)
	end
end)

print(("%d passed, %d failed"):format(passed, failed))
process.exit(failed == 0 and 0 or 1)
