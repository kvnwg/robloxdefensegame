--!nocheck
-- Tests of castle step 1, part 9: saving. Util.CastlePlan with generated castles, then checkpoints and designs in the (fake)
-- world of fake_server.luau. Run from the repo root: lune run tools/castle/plan_tests.luau
local W = require("./fake_server")
local R = require("./rules")
local Build, random = require("./random_castle")(R)
local serde = require("@lune/serde")
local check, done = R.Checker("plan")
local Plan, State, Ways, Grid = R.Plan, R.State, R.Ways, R.Grid

local function through(plan) return serde.decode("json", serde.encode("json", plan)) end -- (as a DataStore does)
local function at(p) return ("%s %d %d %d %d"):format(p.Shape, p.X, p.Z, p.Level, p.Turn) end
local function set(st, more)
	local out = {}
	for _, p in pairs(st.Plan.Parts) do out[at(p) .. (more and (" " .. tostring(p.Style) .. " " .. tostring(p.Roof) .. " " .. tostring(p.Seed)) or "")] = true end
	return out
end
local function same(a, b)
	for k in pairs(a) do if not b[k] then return false end end
	for k in pairs(b) do if not a[k] then return false end end
	return true
end
local function put(plan, opts)
	local st = State.New(200)
	st.Size = 200
	local ids, n = {}, 0
	for i in ipairs(plan.Parts) do
		ids[i] = State.Add(st, Plan.Part(plan, i), opts and { Id = plan.Parts[i].I } or {})
		if ids[i] then n += 1 end
	end
	st.Shut, st.Open = Plan.Keys(plan, ids)
	return st, n, ids
end
local function describe(st) -- the ways without the parts' numbers
	local w = Ways.Of(st.Plan, { Shut = st.Shut, Open = st.Open })
	local count = {}
	for _, way in ipairs(w.List) do
		local k = way.Kind -- (which of two towers side by side has the ladder up goes by their numbers)
		count[k] = (count[k] or 0) + 1
	end
	return count, #w.List
end

---------------------------------------------------------------- the plan alone
local most, moved = 0, 0
for s = 1, 60 do
	local _, parts = Build(s + 500, 10 + s % 50, { High = 0.45 })
	local st = State.New(200)
	st.Size = 200
	for i, p in ipairs(parts) do
		p.Style, p.Roof, p.Seed, p.Owner = R.Build.Styles[i % #R.Build.Styles + 1], R.Build.Roofs[i % #R.Build.Roofs + 1], i * 7, 5
		State.Add(st, p, {})
	end
	-- moved about, some taken down: the order it was built in doesn't stand any more
	for _ = 1, 30 do
		local id = st.Order[random(1, #st.Order)]
		local ok = State.Move(st, id, { X = random(-30, 30), Z = random(-30, 30), Level = random(0, 2), Turn = random(0, 3) }, {})
		if ok then moved += 1 end
	end
	if s % 3 == 0 then State.Take(st, st.Order[random(1, #st.Order)]) end
	-- some ways changed by hand
	local ways = Ways.Of(st.Plan, { Shut = st.Shut, Open = st.Open })
	for k, way in ipairs(ways.List) do if k % 5 == 0 and way.Key then State.Way(st, ways, way.Key, true, function() return true end) end end
	local plan = Plan.Pack(st)
	check(#plan.Parts == #st.Order, function() return ("castle %d: %d of %d parts packed"):format(s, #plan.Parts, #st.Order) end)
	most = math.max(most, #serde.encode("json", plan))
	local clean = Plan.Clean(through(plan))
	-- as a checkpoint: the same Ids
	local st2, n = put(clean, true)
	check(n == #st.Order and same(set(st, true), set(st2, true)), "all of it is back, with its looks")
	local ids = true
	for id, p in pairs(st.Plan.Parts) do if not st2.Plan.Parts[id] or at(st2.Plan.Parts[id]) ~= at(p) then ids = false end end
	check(ids, "under the same Ids")
	check(same(st.Shut, st2.Shut) and same(st.Open, st2.Open), "the ways walled up by hand")
	-- as a design, turned: the same castle with other Ids
	for q = 0, 3 do
		local turned = Plan.Turned(clean, q)
		for _, p in ipairs(turned.Parts) do p.I = nil end
		local st3, m = put(turned)
		check(m == n, function() return ("castle %d turned %d: %d of %d"):format(s, q, m, n) end)
		if q == 0 then
			local a, b = describe(st), describe(st3)
			local eq = true
			for k, v in pairs(a) do if b[k] ~= v then eq = false end end
			check(eq, function() return ("castle %d: with the same ways %s %s"):format(s, serde.encode("json", a), serde.encode("json", b)) end)
		end
	end
	check(same(set((put(Plan.Turned(Plan.Turned(clean, 1), 3)))), set(st)), "there and back")
end
print(("the longest of 60 saved castles: %d bytes; %d moves"):format(most, moved))
do -- turned by a quarter its front looks to the left
	local st = State.New(200)
	State.Add(st, { Shape = "Gate", X = -4, Z = -20, Level = 0, Turn = 0 }, {})
	local p = Plan.Part(Plan.Turned(Plan.Pack(st), 1), 1)
	local x, _, z = Grid.Centre({ Shape = p.Shape, X = p.X, Z = p.Z, Level = 0, Turn = p.Turn })
	check(x < -30 and math.abs(z) < 0.01 and Grid.WorldSide(1, p.Turn) == 4, "the front is on the left now")
end
do -- what isn't a plan
	for _, bad in ipairs({ 5, "x", {}, { Parts = 3 }, { Parts = {} }, { Parts = { 1 } }, { Parts = { { S = "Moon", X = 0, Z = 0, L = 0, T = 0 } } },
		{ Parts = { { S = "Wall", X = 0.5, Z = 0, L = 0, T = 0 } } }, { Parts = { { S = "Wall", X = 0 / 0, Z = 0, L = 0, T = 0 } } },
		{ Parts = { { S = "Wall", X = 1e9, Z = 0, L = 0, T = 0 } } }, { Parts = { { S = "Wall", X = 0, Z = 0, L = 0, T = 7 } } } }) do
		check(Plan.Clean(bad) == nil, "not a plan")
	end
	local many = { Parts = {} }
	for i = 0, 499 do many.Parts[i + 1] = { S = "Wall", X = i % 8 * 9 - 36, Z = i // 8 * 2 % 60 - 30, L = 0, T = 0, Y = "Gold", F = ("x"):rep(99), Q = 1 } end
	local c = Plan.Clean(many)
	check(#c.Parts == R.Config.Size.Max and c.Parts[1].Y == R.Build.Styles[1] and c.Parts[1].F == "" and c.Parts[1].Q == nil, "cut down to what belongs there")
end

---------------------------------------------------------------- a save from another version of the game
do
	local function places(plan) -- [place] = true
		local out = {}
		for i in ipairs(plan.Parts) do out[Plan.Place(Plan.Part(plan, i))] = true end
		return out
	end
	local function ways(plan) -- its ways by the places of their parts
		local out = {}
		for _, k in ipairs({ "Shut", "Open" }) do
			for _, w in ipairs(plan[k]) do
				table.insert(out, k .. " " .. (w:gsub("^(%d+)([%->])(%d+)", function(a, sign, b)
					local p, q = Plan.Place(Plan.Part(plan, tonumber(a))), Plan.Place(Plan.Part(plan, tonumber(b)))
					if sign == "-" and p > q then p, q = q, p end
					return p .. sign .. q
				end):gsub("^(%d+)([@^])", function(a, sign) return Plan.Place(Plan.Part(plan, tonumber(a))) .. sign end)))
			end
		end
		table.sort(out)
		return out
	end
	local function within(a, b) -- everything of list a is in list b
		for _, x in ipairs(a) do if not table.find(b, x) then return false end end
		return true
	end
	-- a hall with an upper floor and a tower on it, a wall between, a hall behind
	local st = State.New(200)
	local low = State.Add(st, { Shape = "Room", X = -4, Z = -4, Level = 0, Turn = 0 }, {})
	local up = State.Add(st, { Shape = "Room", X = -4, Z = -4, Level = 1, Turn = 0 }, {})
	State.Add(st, { Shape = "TowerSquare", X = -4, Z = -4, Level = 2, Turn = 0 }, {})
	local wall = State.Add(st, { Shape = "Wall", X = 4, Z = -1, Level = 0, Turn = 0 }, {})
	local round = State.Add(st, { Shape = "TowerRound", X = 12, Z = -4, Level = 0, Turn = 0 }, {})
	local behind = State.Add(st, { Shape = "TowerRound", X = 12, Z = 4, Level = 0, Turn = 0 }, {})
	check(low and up and wall and round and behind, "the castle to save")
	st.Shut[low .. "-" .. up], st.Shut[round .. "-" .. behind], st.Open[round .. "@1"] = true, true, true
	local plan = through(Plan.Pack(st))
	check(plan.Sizes.Room[1] == 8 and plan.Sizes.TowerSquare[2] == 6 and plan.Sizes.Gate == nil, "it says how big each shape was")
	local all = Plan.Clean(through(plan))
	check(#all.Parts == 6 and #ways(all) == 3 and same(places(all), places(plan)), "all of it is known today")
	-- a shape that no longer exists
	local old = through(plan)
	for _, p in ipairs(old.Parts) do if p.S == "Room" and p.L == 0 then p.S = "Igloo" end end
	local c = Plan.Clean(old)
	check(#c.Parts == 3, "the hall is gone and what stood on it with it: " .. #c.Parts)
	check(within(ways(c), ways(plan)) and #ways(c) == 2, "the ways of the others are still theirs")
	-- (the same, as the game itself loses one)
	local was = R.Build.Shapes.TowerRound
	R.Build.Shapes.TowerRound = nil
	c = Plan.Clean(through(plan))
	R.Build.Shapes.TowerRound = was
	check(#c.Parts == 4 and #c.Shut == 1 and #c.Open == 0, "without the shape")
	-- a size that no longer exists
	old = through(plan)
	old.Sizes.TowerRound = { 9, 8 }
	c = Plan.Clean(old)
	check(#c.Parts == 4, "a tower that was bigger then")
	old.Sizes = nil
	check(#Plan.Clean(old).Parts == 6, "a save that doesn't say")
	old.Sizes = { Room = "big", Wall = {} }
	check(#Plan.Clean(old).Parts == 5, "one that says it badly")
	-- a newer one: more in it than we know
	old = through(plan)
	old.V, old.Garden, old.Parts[1].Paint = 9, { 1, 2 }, "blue"
	old.Parts[4].Y, old.Parts[4].R, old.Parts[4].F = "Glass", "Dome", 7
	table.insert(old.Shut, "3~4")
	table.insert(old.Open, "2@4;5@1")
	table.insert(old.Open, 12)
	c = Plan.Clean(old)
	check(#c.Parts == 6 and c.V == 1 and c.Garden == nil and c.Parts[1].Paint == nil and #ways(c) == 3, "what we don't know is left out")
	local odd = c.Parts[4]
	check(odd.Y == R.Build.Styles[1] and odd.R == R.Build.Roofs[1] and odd.F == "", "it looks like the first of ours")
	-- too high, too far out, overlapping, holes in the list
	old = through(plan)
	old.Parts[2].L, old.Parts[4].X = 40, 190
	table.insert(old.Parts, { S = "Wall", X = 5, Z = -1, L = 0, T = 0 })
	c = Plan.Clean(old)
	check(within({ "x" }, { "x" }) and #c.Parts == 3, "a storey there is none, a place too far out, one in another: " .. #c.Parts)
	old = through(plan)
	old.Parts[1] = false
	check(#Plan.Clean(old).Parts == 3, "a hole in the list")
	-- smaller castles than then
	local many = {}
	for i = 0, 499 do many[i + 1] = { S = "Wall", X = i % 8 * 9 - 36, Z = i // 8 * 2 % 60 - 30, L = 0, T = 0 } end
	check(#Plan.Clean({ Parts = many }).Parts == R.Config.Size.Max, "as many as a castle has today")

	-- whatever is in it: never an error, and all that is left of it can be built
	local JUNK = { 0, -1, 1, 3.5, 1e9, -1e9, 0 / 0, 1 / 0, "", "Wall", "Room", "7", "1-2", true, false, {}, { 1 }, { S = "Wall" }, ("x"):rep(400) }
	local function junk() return JUNK[random(1, #JUNK)] end
	local function spoil(t, deep)
		for k, v in pairs(table.clone(t)) do
			if type(v) == "table" and random(1, 100) > 4 then spoil(v, deep + 1)
			elseif random(1, 100) <= 7 then t[k] = junk()
			elseif random(1, 100) <= 2 then t[k] = nil end
		end
		if random(1, 100) <= 3 then t[junk() == junk() and "Q" or random(1, 9)] = junk() end
	end
	local left, whole_ = 0, 0
	for s = 1, 150 do
		local _, parts = Build(s + 9000, 8 + s % 24, { High = 0.4 })
		local st1 = State.New(200)
		st1.Size = 200
		for _, p in ipairs(parts) do State.Add(st1, p, {}) end
		local w = Ways.Of(st1.Plan, {})
		for k, way in ipairs(w.List) do if k % 4 == 0 then State.Way(st1, w, way.Key, true) end end
		local bad = Plan.Pack(st1)
		spoil(bad, 0)
		local ok, got = pcall(Plan.Clean, bad)
		check(ok, function() return "Clean " .. s .. ": " .. tostring(got) end)
		if ok and got then
			left += #got.Parts
			whole_ += #parts
			local fine, why = pcall(function()
				for q = 0, 3 do
					local st2, n = put(Plan.Turned(got, q))
					assert(n == #got.Parts, "all that is left of it can be built: " .. n .. " of " .. #got.Parts)
					Ways.Of(st2.Plan, { Shut = st2.Shut, Open = st2.Open })
					Plan.Room(Plan.Turned(got, q), st1.Plan, function(id) return id % 3 > 0 end)
				end
				serde.encode("json", got)
			end)
			check(fine, function() return "spoilt " .. s .. ": " .. tostring(why) end)
		end
	end
	print(("spoilt saves: %d of %d parts are left"):format(left, whole_))
end

---------------------------------------------------------------- the checkpoint of a run
local CS, PS, RS = W.CS, W.PS, W.State
local cleared = 90
W.fakes.CastleHunt = { Stats = function() return { Maps = 0, Fields = 0, Work = 0, Jams = 0 } end }
W.fakes.LuckService.WavesCleared = function() return cleared end
local me = W.Player(1, 0, 3, 150)
local function build(sh, x, z, t, l, look)
	local d = { Shape = sh, X = x, Z = z, Turn = t or 0, Level = l or 0 }
	for k, v in pairs(look or {}) do d[k] = v end
	local ok, why, id = CS:Build(me, d)
	check(ok, sh .. ": " .. tostring(why))
	return id
end
local a = build("Room", -4, -4)
local gone = build("Wall", 20, 20)
local b = build("Room", 4, -4, 0, 0, { Style = R.Build.Styles[2] })
local up = build("TowerSquare", -4, -4, 0, 1)
build("Wall", -12, -4)
W.flush()
CS:Take(me, gone)
W.flush()
local door = CS:Ways().ByKey[a .. "-" .. b]
check(door and CS:Way(me, a .. "-" .. b, true), "a doorway walled up")
W.flush()
local gun = W.item("Common")
local ok, why
for _, at in ipairs({ { -3, 3 }, { 3, 3 }, { 3, -3 }, { -3, -3 } }) do -- (a ladder comes up in one corner)
	if not ok then ok, why = PS:Place(me, W.give(me, gun), { HostId = "Castle" .. up, Mount = { Face = "Top", U = at[1], V = at[2] } }) end
end
check(ok, "a turret on the tower: " .. tostring(why))
CS:Rolled({ Id = "Test", Category = "Structure", Chance = 5e4, Rarity = "Epic" }, {})
W.flush()
local tough = CS:State().Tough
RS:SetAttribute("State", "Wave")
RS:SetAttribute("WaveLive", true)
PS:Damage(CS:Rec(b).Obj, 1e12, nil) -- broken at the moment: it is part of the castle all the same
W.flush()
local kept = through({ Castle = CS:Serialize(), Placed = PS:Serialize(me) })
local before = set(CS:State(), true)
RS:SetAttribute("WaveLive", false)
PS:ClearAll()
W.flush()
check(CS:State() == nil and CS:Serialize() == nil, "the run is over")
cleared = 0
CS:Restore(me, kept.Castle)
PS:Restore(me, kept.Placed, 1)
cleared = 90
RS:SetAttribute("Wave", 90)
W.flush()
local st = CS:State()
check(same(set(st, true), before), "the castle is back")
check(st.Tough == tough and st.Rich > 1, "as tough as it was")
check(st.Shut[a .. "-" .. b] and CS:Ways().ByKey[a .. "-" .. b].Shut, "the doorway is still walled up")
local n = 0
for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" then n += 1 check(o.Host == CS:Rec(up).Obj, "the turret stands on its tower") end end
check(n == 1, "one turret")
check(st.Size == State.SizeAt(90), "its size is that of the wave")
CS:Restore(me, nil)
CS:Restore(me, { Parts = "x", Best = 0 / 0, Rich = "y" })
check(CS:State().Tough == tough, "a broken save changes nothing")

---------------------------------------------------------------- designs
do
	check(not CS:SaveDesign(me, 4) and not CS:SaveDesign(me, "1") and not CS:SaveDesign(me, 0), "three slots")
	check(CS:SaveDesign(me, 1), "saved")
	W.saves[1] = through(W.saves[1])
	local _, list = CS:Designs(me)
	check(list[1] and #list[1].Parts == 4 and list[2] == false and list[3] == false, "one of the three")
	check(not CS:PutUp(me, 2), "nothing in the second")
	local _, _, left = CS:PutUp(me, 1)
	check(left == 0, "it stands already")
	PS:ClearAll()
	W.flush()
	RS:SetAttribute("State", "Intermission")
	-- a bigger one than fits: as far as the size goes, on with the next breaks
	local _, parts = Build(777, 30, { High = 0.3 })
	cleared = 90
	RS:SetAttribute("Wave", 91)
	for _, p in ipairs(parts) do CS:Build(me, { Shape = p.Shape, X = p.X, Z = p.Z, Turn = p.Turn, Level = p.Level }) end
	W.flush()
	local whole = set(CS:State())
	local total = #CS:State().Order
	check(total > 20 and CS:SaveDesign(me, 3), "a big one saved")
	PS:ClearAll()
	W.flush()
	cleared = 0
	RS:SetAttribute("Wave", 0)
	W.time = 1000
	local function go(seconds) for _ = 1, seconds * 10 do W.time += 0.1 W.tick() end end
	check(CS:PutUp(me, 3) and me:GetAttribute("CastleComing") == total, "it is coming")
	go(0.5)
	local now = #CS:State().Order
	check(now > 1 and now < 8, "part by part: " .. now)
	go(5)
	check(#CS:State().Order == 12 and me:GetAttribute("CastleComing") == total - 12, "as far as the size goes")
	cleared = 6
	RS:SetAttribute("State", "Wave")
	RS:SetAttribute("Wave", 7)
	RS:SetAttribute("WaveLive", true)
	go(3)
	check(#CS:State().Order == 12, "not in a fight")
	check(not CS:PutUp(me, 3), "and none is begun in one")
	RS:SetAttribute("WaveLive", false)
	go(3)
	check(#CS:State().Order == 15, "on in the next break")
	-- one taken down stays down; what stands in the way is left out
	CS:Take(me, CS:State().Order[#CS:State().Order])
	cleared = 90
	RS:SetAttribute("Wave", 91)
	go(12)
	local missing = 0
	local mine = set(CS:State())
	for k in pairs(whole) do if not mine[k] then missing += 1 end end
	check(missing >= 1 and missing < 6, "all but the one taken down and what stood on it: " .. missing)
	-- stop
	PS:ClearAll()
	W.flush()
	CS:PutUp(me, 3, 1)
	go(0.4)
	CS:PutUp(me, 0)
	local k = #CS:State().Order
	go(3)
	check(#CS:State().Order == k and me:GetAttribute("CastleComing") == nil, "stopped")
	-- turned
	CS:PutUp(me, 3, 1)
	go(12)
	check(#CS:State().Order == total, "all of it, turned: " .. #CS:State().Order)
	-- a design is the whole castle, whoever built it, and nobody puts up more than their share
	local friend = W.Player(2, 0, 3, 150)
	PS:ClearAll()
	W.flush()
	CS:Build(friend, { Shape = "Wall", X = 20, Z = 20, Level = 0, Turn = 0 })
	CS:Build(me, { Shape = "Wall", X = -20, Z = 20, Level = 0, Turn = 0 })
	CS:SaveDesign(friend, 1)
	check(#W.saves[2].CastleDesigns["1"].Parts == 2, "both walls")
	cleared = 8 -- (16 parts, 8 each)
	RS:SetAttribute("Wave", 9)
	CS:PutUp(me, 3)
	go(8)
	check(State.Used(CS:State(), 1) == 8, "up to my share: " .. State.Used(CS:State(), 1))
end

---------------------------------------------------------------- a design where another castle stands
do
	local friend = W.Players[2]
	local function go(seconds) for _ = 1, seconds * 10 do W.time += 0.1 W.tick() end end
	local function guns() -- the turrets: { { what they stand on, how high } }
		local out = {}
		for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" then table.insert(out, { On = o.Host and o.Host.Castle, Y = o.CFrame.Y - o.Size.Y / 2, Who = o.Owner, O = o }) end end
		table.sort(out, function(a, b) return a.Y < b.Y end)
		return out
	end
	local function clear()
		PS:ClearAll()
		W.flush()
		RS:SetAttribute("State", "Intermission")
		cleared = 90
		RS:SetAttribute("Wave", 91)
		CS:State()
	end
	table.remove(W.Players, 2)
	clear()
	-- the design: a hall with a tower on it and a wall
	build("Room", -4, -4)
	build("TowerSquare", -4, -4, 0, 1)
	build("Wall", 4, -2)
	W.flush()
	check(CS:SaveDesign(me, 2), "a small one saved")
	local wanted = set(CS:State())
	clear()
	-- what stands: a wall right through it with a turret on it, and a gate far away; and a turret on the ground where the hall goes
	local through_ = build("Wall", -2, 0, 0)
	local far = build("Gate", 20, 20)
	W.flush()
	local ok, why = PS:Place(me, W.give(me, gun), { HostId = "Castle" .. through_, Mount = { Face = "Top", U = 0, V = 0 } })
	check(ok, "a turret on the wall: " .. tostring(why))
	ok, why = PS:Place(me, W.give(me, gun), { X = -4, Z = -6, RotDeg = 0 })
	check(ok, "a turret on the ground: " .. tostring(why))
	W.flush()
	local before2 = set(CS:State())
	-- without a word it waits for room
	CS:PutUp(me, 2, 0)
	go(2)
	check(me:GetAttribute("CastleComing") ~= nil and me:GetAttribute("CastleDesign") == "2:0" and CS:State().Plan.Parts[through_], "what is in the way stays, those parts wait")
	CS:PutUp(me, 0)
	check(me:GetAttribute("CastleDesign") == nil, "stopped")
	CS:Undo(me, true)
	W.flush()
	check(same(set(CS:State()), before2), "taken back")
	-- with a word it makes room
	local undos = me:GetAttribute("CastleUndo")
	local yes, _, left = CS:PutUp(me, 2, 0, true)
	W.flush()
	check(yes and left == 3 and not CS:State().Plan.Parts[through_] and CS:State().Plan.Parts[far], "only what is in the way comes down")
	go(2)
	local now = set(CS:State())
	local all = true
	for k in pairs(wanted) do if not now[k] then all = false end end
	check(all and #CS:State().Order == 4 and me:GetAttribute("CastleComing") == nil and me:GetAttribute("CastleDesign") == nil, "it stands: " .. #CS:State().Order)
	local g = guns()
	check(#g == 2 and g[1].On and g[1].Y > 11 and g[2].On, function() return "the turrets were lifted onto it: " .. #g .. " " .. tostring(g[1] and g[1].Y) end)
	check(me:GetAttribute("CastleUndo") == undos + 1, "all of it is one step")
	check(CS:Undo(me, true), "taken back")
	W.flush()
	check(same(set(CS:State()), before2), "the old castle is back")
	g = guns()
	check(#g == 2, "with both turrets")
	local hung = 0
	for _, t in ipairs(g) do if t.On == through_ then hung += 1 end end
	check(hung >= 1, "one on its wall")
	check(CS:Undo(me, false), "and done again")
	W.flush()
	now = set(CS:State())
	all = true
	for k in pairs(wanted) do if not now[k] then all = false end end
	check(all, "the design is there again")
	check(select(3, CS:PutUp(me, 2, 0, true)) == 0, "it stands already")
	check(me:GetAttribute("CastleDesign") == nil, "and nothing is coming")

	-- with a friend: theirs stays
	table.insert(W.Players, friend)
	clear()
	RS:SetAttribute("Wave", 90)
	local theirs = select(3, CS:Build(friend, { Shape = "Room", X = -4, Z = 0, Level = 0, Turn = 0 }))
	W.flush()
	check(CS:PutUp(me, 2, 0, true), "it may begin")
	go(2)
	check(CS:State().Plan.Parts[theirs] and #CS:State().Order == 2 and me:GetAttribute("CastleComing") == 2, "what a friend built stays: " .. #CS:State().Order)
	clear()
	local low = build("Wall", -2, 0)
	W.flush()
	check(CS:Build(friend, { Shape = "Wall", X = -2, Z = 0, Level = 1, Turn = 0 }), "a friend's wall on mine")
	W.flush()
	local no, why2 = CS:PutUp(me, 2, 0, true)
	check(no == false and why2 == "Someone else's part stands on it" and CS:State().Plan.Parts[low], "what holds up a friend's part stays too")
	table.remove(W.Players, 2)
	-- a save of another version: what is left of it, and it ends
	clear()
	local bad = through(W.saves[1].CastleDesigns["2"])
	for _, p in ipairs(bad.Parts) do if p.S == "Room" then p.S = "Igloo" end end
	W.saves[1].CastleDesigns["2"], W.saves[1].CastleDesigns["3"] = bad, 17
	local _, list = CS:Designs(me)
	check(list[2] and #list[2].Parts == 1 and list[3] == false, "one part is left of it, nothing of the other")
	check(CS:PutUp(me, 2, 3, true), "it goes up")
	go(1)
	check(#CS:State().Order == 1 and me:GetAttribute("CastleComing") == nil, "all there is")
	W.saves[1].CastleDesigns = "gone"
	local fine, none = CS:Designs(me)
	check(fine and none[1] == false and CS:SaveDesign(me, 1), "a broken list is a new one")
end

---------------------------------------------------------------- the two sample castles of the admin tools
do
	PS:ClearAll()
	W.flush()
	cleared = 0
	RS:SetAttribute("Wave", 1)
	local function go(seconds) for _ = 1, seconds * 10 do W.time += 0.1 W.tick() end end
	for _, name in ipairs({ "Ring", "Star" }) do
		local ix, list = require("./planned")(R)[name]()
		-- every hollow part and every walk of it can be reached from every other without going outside
		local ways = Ways.Of(ix, {})
		for _, p in ipairs(list) do
			local body = R.Build.Shapes[p.Shape].Body
			if body == "Hollow" and p.Shape ~= "Gate" or body == "Round" then
				check(ways.Together("i" .. p.Id, "i" .. (name == "Ring" and 17 or 13)), function() return name .. ": no way to part " .. p.Id end)
			end
		end
		check(CS:Sample(me, name), name)
		go(6)
		check(#CS:State().Order == #list, name .. " stands, whatever the wave: " .. #CS:State().Order)
		check(CS:Sample(me, "Report"), "report")
		check(CS:Sample(me, "Clear") and #CS:State().Order == 0, "taken down")
		W.flush()
	end
	PS:ClearAll()
	W.flush()
	check(not CS:Sample(me, "Moon"), "no such castle")
	check(CS:State().Size == State.SizeAt(0), "and the size is its own again")
end
done()
