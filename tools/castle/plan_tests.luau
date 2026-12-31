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
	for i = 1, 500 do many.Parts[i] = { S = "Wall", X = i, Z = 0, L = 0, T = 0, Y = "Gold", F = ("x"):rep(99), Q = 1 } end
	local c = Plan.Clean(many)
	check(#c.Parts == R.Config.Size.Max and c.Parts[1].Y == R.Build.Styles[1] and c.Parts[1].F == "" and c.Parts[1].Q == nil, "cut down to what belongs there")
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
	-- a friend's parts aren't in my design, and nobody puts up more than their share
	local friend = W.Player(2, 0, 3, 150)
	PS:ClearAll()
	W.flush()
	CS:Build(friend, { Shape = "Wall", X = 20, Z = 20, Level = 0, Turn = 0 })
	CS:Build(me, { Shape = "Wall", X = -20, Z = 20, Level = 0, Turn = 0 })
	CS:SaveDesign(friend, 1)
	check(#W.saves[2].CastleDesigns["1"].Parts == 1 and W.saves[2].CastleDesigns["1"].Parts[1].X == 20, "only their own")
	cleared = 8 -- (16 parts, 8 each)
	RS:SetAttribute("Wave", 9)
	CS:PutUp(me, 3)
	go(8)
	check(State.Used(CS:State(), 1) == 8, "up to my share: " .. State.Used(CS:State(), 1))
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
