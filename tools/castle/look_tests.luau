--!nocheck
-- look_tests.luau: the LOOK button's rules (docs/design-review/castle/look-button/NOTE.md): Data.CastleTrims, Util.CastleTrim (what a part
-- wears besides its walls), Util.CastleLook (how far a tap reaches, what changes), and the same through the real
-- CastleService: undo, a fight, friends, saved castles. From the repo root:
--   lune run tools/castle/look_tests.luau
local R = require("./rules")
local S = require("./fake_server")
local check, done = R.Checker("look")
local function ok(text, yes, more) return check(yes, text .. (more ~= nil and ": " .. tostring(more) or "")) end

local Trims, Trim, Look, Graph = R.Trims, R.Trim, R.Look, R.Graph
local Rooms = S.require(S.shared.Data.CastleRooms)
local Parts = S.require(S.shared.Data.CastleParts)
local B = Parts.Build

---------------------------------------------------------------- the data
do
	local seen, n = {}, 0
	local function art(name, text)
		local rows = string.split(text, "/")
		local right = #rows == 7
		for _, r in ipairs(rows) do right = right and #r == 7 and not r:find("[^#%.]") end
		ok("a sign is 7 x 7", right, name)
		ok("no two signs alike", not seen[text], name .. " = " .. tostring(seen[text]))
		seen[text] = name
		n += 1
	end
	for _, name in ipairs(Trims.SignOrder) do art(name, Trims.Signs[name]) end
	for id in pairs(Rooms.Items) do
		local o = Trims.Outfits[id]
		if ok("every rolled structure has an outfit", o ~= nil, id) then
			art(id, o.Art)
			ok("of known colours", Trims.Dyes[o.Paint] and Trims.Dyes[o.Flag] and #o.SignName > 0, id)
			ok("of known tops", (o.Teeth == nil or Trims.Tops[o.Teeth].Kind == "Teeth") and (o.Roof == nil or Trims.Tops[o.Roof].Kind == "Roof"), id)
		end
	end
	for id in pairs(Trims.Outfits) do ok("no outfit of nothing", Rooms.Items[id] ~= nil, id) end
	ok("63 signs", n == 63, n)
	for _, list in ipairs({ { Trims.Paints, Trims.Dyes }, { Trims.TopOrder, Trims.Tops }, { Trims.SignOrder, Trims.Signs } }) do
		local have = 0
		for _, k in ipairs(list[1]) do ok("known", list[2][k] ~= nil, k) end
		for _ in pairs(list[2]) do have += 1 end
		ok("all of them on the screen", have == #list[1])
	end
	for _, style in ipairs(B.Styles) do ok("every material has looks of its own", Trims.Own[style] ~= nil, style) end
	local glyphs = S.require(S.shared.Data.CastleBuild).Glyphs
	for _, top in ipairs(Trims.TopOrder) do ok("a picture for every top", glyphs["Top" .. top] ~= nil, top) end
	for name, rows in pairs(glyphs) do for _, r in ipairs(rows) do ok("the rows of a glyph are as wide as each other", #r == #rows[1], name) end end
end

---------------------------------------------------------------- the text
do
	ok("nothing chosen", Trim.Clean("") == nil and Trim.Clean(nil) == nil and Trim.Clean(7) == nil and Trim.Clean("///") == nil)
	ok("only what is known", Trim.Clean("Dome/Pink/Gold/Star") == "Dome//Gold/Star" and Trim.Clean("Rubbish/x/y/z/w") == nil and Trim.Clean(("x"):rep(500)) == nil)
	ok("one thing at a time", Trim.Set("Stone", nil, { Paint = "Red" }) == "/Red", Trim.Set("Stone", nil, { Paint = "Red" }))
	local t = Trim.Set("Stone", Trim.Set("Stone", nil, { Paint = "Red" }), { Sign = "Skull" })
	local r = Trim.Read(t)
	ok("the rest stays", r.Paint == "Red" and r.Sign == "Skull" and r.Top == nil)
	ok("its own colour is nothing chosen", Trim.Set("Stone", "/Red", { Paint = Trims.Own.Stone.Paint }) == nil)
	ok("blank: its own again", Trim.Set("Stone", "/Red", { Paint = "" }) == nil)
	for _, style in ipairs(B.Styles) do
		local o = Trim.Of(style, nil)
		ok("a material by itself", o.Teeth == Trims.Own[style].Teeth and o.Paint == Trims.Own[style].Paint and not o.Full, style)
	end
	local o = Trim.Of("MarbleFortress", nil)
	ok("an outfit: its own sign, banners all round", o.Sign == "MarbleFortress" and o.Full)
	ok("no banners", Trim.Of("MarbleFortress", "///None").Sign == nil)
	-- whose is it
	ok("free for all", Trim.May(nil, "Stakes/Violet/Gold/Skull") and Trim.May(nil, "Cone") and Trim.May(nil, "///None"))
	ok("not free", not Trim.May(nil, "Dome") and not Trim.May({}, "Spire") and not Trim.May({}, "Horns") and not Trim.May({}, "///MarbleFortress"))
	ok("a sign comes with its structure", Trim.May({ MarbleFortress = 1 }, "///MarbleFortress") and #Trim.Signs({ MarbleFortress = 1 }) == #Trims.SignOrder + 1)
	for _, top in ipairs({ "Horns", "Dome", "Spire" }) do
		local from
		for id, out in pairs(Trims.Outfits) do if out.Teeth == top or out.Roof == top then from = id end end
		ok("some structure brings it", from ~= nil and Trim.May({ [from] = 1 }, top), top)
	end
	ok("what may not be worn falls away", Trim.Allowed(nil, "Dome/Red/Gold/MarbleFortress") == Trim.Clean("/Red/Gold"), Trim.Allowed(nil, "Dome/Red/Gold/MarbleFortress"))
	-- hostile things from a client
	for _, bad in ipairs({ 5, true, {}, { Style = {} }, { Top = 5 }, { Sign = ("x"):rep(9999) }, { Paint = "Red/Gold" }, { Flag = "" } }) do
		ok("rubbish changes nothing", next(Look.Read(bad, nil)) == nil)
	end
	ok("only what one has", Look.Read({ Style = "MarbleFortress", Top = "Dome", Sign = "Crown" }, {}).Sign == "Crown" and Look.Read({ Style = "MarbleFortress", Top = "Dome" }, {}).Style == nil and Look.Read({ Top = "Dome" }, {}).Top == nil)
end

---------------------------------------------------------------- how far it reaches, what changes
do
	local list = {
		{ "TowerSquare", 0, 0, 0 }, { "Wall", 7, 1, 0 }, { "Wall", 15, 1, 0 }, { "TowerRound", 22, 0, 0 }, { "TowerRound", 22, 0, 1 }, { "Wall", 40, 40, 0 }, { "Room", 60, 60, 0 }, { "Stairs", 80, 80, 0 },
	}
	local ix = Graph.Index({})
	for i, p in ipairs(list) do Graph.Put(ix, { Id = i, Shape = p[1], X = p[2], Z = p[3], Level = p[4], Turn = 0, Style = "Stone", Roof = B.Roofs[1] }) end
	local function say(id, may)
		local out = {}
		for _, e in ipairs(Look.Reaches(ix, id, may)) do table.insert(out, e.Reach .. #e.Ids) end
		return table.concat(out, " ")
	end
	ok("a wall: itself, the two side by side, all three, everything", say(2) == "One1 Row2 Kind3 All8", say(2))
	ok("a tower on a tower is its row", say(5) == "One1 Row2 Kind3 All8", say(5))
	ok("the only room", say(7) == "One1 All8", say(7))
	ok("only what one may change", say(2, function(i) return i <= 2 end) == "One1 All2", say(2, function(i) return i <= 2 end))
	ok("names", Look.Name("TowerRound", "One") == "THIS TOWER" and Look.Name("SlantWall", "Kind") == "ALL WALLS" and Look.Name("Stairs", "Kind") == "ALL STAIRS" and Look.Name("Room", "All") == "EVERYTHING")
	ok("a reach there isn't: the next shorter one", #Look.Group(ix, 7, "Kind") == 1 and #Look.Group(ix, 7, "Rubbish") == 1 and #Look.Group(ix, 7, nil) == 1)
	local function changed(id, reach, c, fight)
		local ids, by = {}, {}
		for _, e in ipairs(Look.Change(ix, id, reach, c, nil, fight)) do table.insert(ids, e.Id) by[e.Id] = e end
		table.sort(ids)
		return table.concat(ids, ","), by
	end
	local ids, by = changed(1, "All", { Top = "Cone" })
	ok("a roof goes on towers, not on walls or the room", ids == "1,4,5" and by[1].Roof == "Pointed" and by[1].Trim == "Cone", ids)
	ok("not in a fight", changed(1, "All", { Top = "Cone" }, true) == "")
	ok("other teeth in a fight: yes", changed(1, "All", { Top = "Balls" }, true) == "1,2,3,4,5,6,7,8", (changed(1, "All", { Top = "Balls" }, true)))
	ids, by = changed(2, "All", { Paint = "Red" })
	ok("a roof's colour only where a roof may be", ids == "1,4,5,7", ids)
	ids, by = changed(2, "All", { Style = "Stone" })
	ok("what is so already doesn't change", ids == "", ids)
	ids, by = changed(2, "All", { Style = "Marble" })
	ok("walls: all", ids == "1,2,3,4,5,6,7,8" and by[1].Trim == nil, ids)
	-- an outfit takes the rest along, a material leaves it
	local part = { Shape = "TowerSquare", Style = "Stone", Roof = "Pointed", Trim = "Cone/Red/Gold/Skull" }
	ok("a material leaves what one chose", Look.Wear(part, { Style = "Marble" }, true).Trim == part.Trim)
	ok("an outfit brings its own", Look.Wear(part, { Style = "MarbleFortress" }, true).Trim == nil)
	ok("back to battlements", Look.Wear(part, { Top = "Steps" }, true).Roof == B.Roofs[1] and Trim.Of("Stone", Look.Wear(part, { Top = "Steps" }, true).Trim).Teeth == "Steps")
	-- what new ones wear
	local last = { Style = "Stone", Roof = B.Roofs[1] }
	last = Look.Learn(last, { Top = "Stakes" })
	last = Look.Learn(last, { Top = "Cone" })
	last = Look.Learn(last, { Paint = "Violet" })
	local s, r, t = Look.New(last, "Wall")
	ok("walls keep the battlements one picked before the roof", s == "Stone" and Trim.Of(s, t).Teeth == "Stakes", t)
	s, r, t = Look.New(last, "TowerRound")
	ok("towers get the roof", r == "Pointed" and Trim.Of(s, t).Roof == "Cone" and Trim.Of(s, t).Paint == "Violet", t)
	last = Look.Learn(last, { Style = "MarbleFortress" })
	s, r, t = Look.New(last, "Wall")
	ok("an outfit: all of it", s == "MarbleFortress" and t == nil and r == "Pointed", t)
end

---------------------------------------------------------------- on the server
local CS = S.CS
local me, friend = S.Player(1), S.Player(2)
S.Players = { me, friend }
S.saves[me.UserId] = { Index = { Items = { MarbleFortress = 1 } } }
S.saves[friend.UserId] = { Index = { Items = {} } }
S.Config.Combos = true
S.State:SetAttribute("CastleSize", 30)
S.flush()
local function plan() return CS:State().Plan.Parts end
local function model(id) return CS:Rec(id).Model end
local function build(who, shape, x, z, level, more)
	local d = { Shape = shape, X = x, Z = z, Level = level or 0, Turn = 0, Style = "Stone" }
	for k, v in pairs(more or {}) do d[k] = v end
	local yes, why, id = CS:Build(who, d)
	S.flush()
	assert(yes, why)
	CS:State().Size = 30
	return id
end
local function wave(live)
	S.State:SetAttribute("State", live and "Wave" or "Intermission")
	S.State:SetAttribute("WaveLive", live)
	S.flush()
end
local a, b = build(me, "Wall", -4, -4), build(me, "Wall", 4, -4)
local c = build(me, "TowerSquare", 12, -4)
local f = build(friend, "Wall", -12, -4)
ok("a part is built with its looks", build(me, "Wall", 0, 12, 0, { Trim = "Stakes/Red/Gold/Skull" }) and plan()[5].Trim ~= nil and Trim.Read(plan()[5].Trim).Sign == "Skull" and model(5):GetAttribute("Trim") == plan()[5].Trim, plan()[5].Trim)
ok("not with what one hasn't", build(me, "Wall", 0, 20, 0, { Trim = "///PalaceOfAges", Style = "PalaceOfAges" }) and plan()[6].Trim == nil and plan()[6].Style == "Stone")
local health = model(a):GetAttribute("MaxHealth")
local yes, why = CS:Look(me, a, { Reach = "Row", Sign = "Star", Style = "Marble" })
ok("its row, not the friend's", yes and plan()[a].Style == "Marble" and plan()[b].Style == "Marble" and plan()[f].Style == "Stone" and Trim.Read(plan()[b].Trim).Sign == "Star", why)
ok("on the models", model(b):GetAttribute("Style") == "Marble" and model(b):GetAttribute("Trim") == plan()[b].Trim)
ok("never stronger", model(a):GetAttribute("MaxHealth") == health)
ok("one step to take back", CS:Undo(me, true) and plan()[a].Style == "Stone" and plan()[b].Style == "Stone" and plan()[a].Trim == nil and model(a):GetAttribute("Trim") == nil)
ok("and to do again", CS:Undo(me, false) and plan()[a].Style == "Marble" and model(b):GetAttribute("Style") == "Marble" and plan()[b].Trim ~= nil)
ok("not a friend's", CS:Look(friend, a, { Style = "Timber" }) == false and plan()[a].Style == "Marble")
ok("an outfit one has", CS:Look(me, c, { Style = "MarbleFortress" }) and model(c):GetAttribute("Look") == "MarbleFortress" and model(c):GetAttribute("Style") == "Marble")
ok("nothing known: nothing", CS:Look(me, c, { Style = 5, Top = {}, Reach = {} }) and plan()[c].Style == "MarbleFortress")
ok("no request at all", CS:Look(me, c, nil) == false and CS:Look(me, 999, { Style = "Stone" }) == false)
ok("a roof", CS:Look(me, c, { Top = "Cone" }) and plan()[c].Roof == "Pointed", plan()[c].Roof)
S.flush()
ok("and it is drawn", CS:Ways().Cuts[c].Pointed == true and model(c):GetAttribute("Seams"):find("P$") ~= nil, model(c):GetAttribute("Seams"))
-- no flag among a special room's chimneys, sails and tanks
do
	local CP = R.Parts or R.CastleParts or require("./draw").Parts
	local function flags(room)
		local n = 0
		local ways = { Trim = Trim.Of("Stone", "//Red/Star"), Room = room and {} or nil }
		for _, look in ipairs(CP.Plan("Room", "Stone", 1, nil, nil, ways).Looks) do if look.Name:find("^Flag") then n += 1 end end
		return n
	end
	ok("a flag on a room", flags(nil) == 1, flags(nil))
	ok("none on a special one", flags(true) == 0, flags(true))
	-- and no banner behind what hangs on its walls
	for kind, room in pairs({ Kitchen = "TimberShack|||10", Forge = "ClayBrickWall|||10", Windmill = "LogHut|||10", WaterSpout = "StoneKeep|||10" }) do
		local shape = R.RoomData.Rooms[kind].Shape
		local n = R.Build.Shapes[shape].Cells[1]
		for _, u in ipairs({ 0, -3, 4, -7, 7 }) do
			for side = 1, 4 do
				local over = R.RoomModels.Over(room, ("%d:%s"):format(side, u))
				ok("one thing on that side", #over == 1 and over[1][1] == side and over[1][2] < n / 2 + u and over[1][3] > n / 2 + u)
				for _, style in ipairs(R.Build.Styles) do
					local plan = CP.Plan(shape, style, 3, nil, nil, { Trim = Trim.Of(style, "//Red/Star"), Room = over })
					for l, look in ipairs(plan.Looks) do
						if look.Name:find("^Banner_") then
							local x, _, z, t = CP.LookAt(plan, l)
							if t == side - 1 then -- its foot: along the side, in cells from the left
								local c, s = ({ 1, 0, -1, 0 })[t + 1], ({ 0, 1, 0, -1 })[t + 1]
								local from = (x * c + z * s) / R.Data.Cube + n / 2
								ok("a banner beside it", from + 6 <= over[1][2] + 0.6 or from >= over[1][3] - 0.6, ("%s %s side %d: %s from %.1f, %d to %d"):format(kind, style, side, look.Name, from, over[1][2], over[1][3]))
							end
						end
					end
				end
			end
		end
	end
end
-- a saved castle keeps it
local packed = R.Plan.Clean(R.Plan.Pack(CS:State()))
local same = 0
for i, p in ipairs(packed.Parts) do
	local part = R.Plan.Part(packed, i)
	for _, q in pairs(plan()) do if q.Style == part.Style and q.Trim == part.Trim and q.Shape == part.Shape and q.Roof == part.Roof then same += 1 break end end
end
ok("a saved castle keeps every look", same == #packed.Parts and #packed.Parts == 6, same)
packed.Parts[1].W = "Rubbish//"
ok("a spoilt one: its own", R.Plan.Clean(packed).Parts[1].W == nil)
-- in a fight
wave(true)
ok("colours in a fight", CS:Look(me, a, { Reach = "All", Flag = "Gold" }) and Trim.Read(plan()[a].Trim).Flag == "Gold" and Trim.Read(plan()[c].Trim).Flag == "Gold" and me:GetAttribute("CastleUndoLook") == true)
ok("taken back in a fight", CS:Undo(me, true) and Trim.Read(plan()[a].Trim).Flag == nil)
local good, said = CS:Look(me, c, { Top = "Steps" })
ok("no roof comes or goes in a fight", good == false and plan()[c].Roof == "Pointed" and #said > 0, said)
ok("what was built isn't taken back in a fight", me:GetAttribute("CastleUndoLook") == true and CS:Undo(me, true) == false and plan()[c].Roof == "Pointed")
wave(false)
ok("after it: yes", CS:Undo(me, true) and plan()[c].Roof ~= "Pointed")
-- a part of the row is gone: the rest still goes back
ok("a row in timber", CS:Look(me, a, { Reach = "Row", Style = "Timber" }) and plan()[a].Style == "Timber" and plan()[b].Style == "Timber")
CS:State().Plan.Parts[b].Style = "Timber"
local step = CS:Take(me, b)
S.flush()
ok("taken down and back: it comes as it was", step and plan()[b] == nil and CS:Undo(me, true) and plan()[b] ~= nil and plan()[b].Style == "Timber" and Trim.Read(plan()[b].Trim).Sign == "Star")
ok("and then the row is marble again", CS:Undo(me, true) and plan()[a].Style == "Marble" and plan()[b].Style == "Marble")
done()
