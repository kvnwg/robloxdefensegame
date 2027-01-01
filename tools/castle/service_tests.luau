--!nocheck
-- Tests of castle step 1 on the server: the real Services.CastleService on the real PlacementService in a fake world
-- (fake_server.luau): parts stand, hold monsters, carry turrets, break, fall, and are built up again after the wave.
-- Run from the repo root: lune run tools/castle/service_tests.luau
local process = require("@lune/process")
local W = require("./fake_server")
local PS, CS, State, flush = W.PS, W.CS, W.State, W.flush
local V3, CF = W.roblox.Vector3.new, W.roblox.CFrame.new
local Body = W.require(W.shared.Util.CastleBody)
local MM = W.require(W.shared.Util.MountMath)
local PR = W.require(W.shared.Util.PlacementRules)
local C = W.Config.Castle

local checks, failed = 0, 0
local function check(name, ok, detail)
	checks += 1
	if not ok then
		failed += 1
		print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or ""))
	end
	return ok
end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 0.01) end

check("with the switch off there is no castle", W.Off)
local me = W.Player(1)
local function build(shape, x, z, level, turn, more)
	local d = { Shape = shape, X = x, Z = z, Level = level or 0, Turn = turn or 0 }
	for k, v in pairs(more or {}) do d[k] = v end
	local ok, why, id = CS:Build(me, d)
	flush()
	return ok and id, why
end
local function obj(id) local r = CS:Rec(id) return r and r.Obj end
local function model(id) return CS:Rec(id).Model end
local function solids(id)
	local n = 0
	for _, p in ipairs(model(id):GetChildren()) do if p:IsA("BasePart") and p.CanCollide then n += 1 end end
	return n
end
local function wave(live) State:SetAttribute("State", live and "Wave" or "Intermission") State:SetAttribute("WaveLive", live) flush() end
local small, big = W.item("Common"), W.item("Infinite")
local function turret(it, id, mount)
	local ok, why = PS:Place(me, W.give(me, it), { HostId = "Castle" .. id, Mount = mount })
	flush()
	if not ok then table.remove(W.bags[me].Inventory) return nil, why end
	for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" and o.Host and o.Host.Castle == id and o.Mount.Face == mount.Face and near(o.Mount.U, mount.U) and near(o.Mount.V, mount.V) then return o end end
end
local function reset()
	wave(false)
	PS:ClearAll()
	flush()
	table.clear(W.bags[me].Inventory)
	check("all gone after a reset", next(PS:GetAll()) == nil and CS:State() == nil and #W.placed:GetChildren() == 0)
end

---------------------------------------------------------------- a room with a room on it, a wall beside it
local a = build("Room", 0, 0, 0, 0, { Style = "Timber", Roof = "Pointed" })
local b = build("Room", 0, 0, 1, 0, { Roof = "Pointed" })
local w = build("Wall", 8, 3)
check("three parts", a and b and w)
check("they are placed things of the run", obj(a) and obj(a).Owner == nil and obj(a).Kind == "Room" and PS:CountFor(me) == 0)
check("on the ground they hold monsters, higher up they don't", obj(a).Blocker and obj(w).Blocker and not obj(b).Blocker)
W.tick(2)
check("solid", solids(a) > 4 and solids(w) >= 1)
check("a ladder up", model(a):FindFirstChild("Ladder") ~= nil and model(a):GetAttribute("Hatch") == true and model(b):GetAttribute("HatchBelow") == true)
check("a door onto the wall walk", model(b):GetAttribute("Doors") ~= "", model(b):GetAttribute("Doors"))
check("the lower room has a way in", model(a):GetAttribute("Doors") ~= "")
check("its look", model(a):GetAttribute("Style") == "Timber" and model(b):GetAttribute("Roof") == "Pointed" and model(w):GetAttribute("Roof") == "Battlements")
check("the run knows the size", State:GetAttribute("CastleUsed") == 3 and State:GetAttribute("CastleSize") == 12)
check("junk is refused", not build("Wall", 0.5, 0) and not build("Junk", 40, 0) and not build("Room", 0, 0) and not build("Wall", 90, 0))

---------------------------------------------------------------- turrets on it
local t1, why = turret(small, w, { Face = "-Z", U = 0, V = 6 })
check("a turret on the side of a wall", t1, why)
check("a bracket holds it", t1 and t1.Model:FindFirstChild("Bracket") ~= nil)
local t2
t2, why = turret(small, w, { Face = "Top", U = 3, V = 0 })
check("one on its top", t2 and near(t2.CFrame.Y - t2.Size.Y / 2, 12), why)
local t3
t3, why = turret(big, b, { Face = "Top", U = 0, V = 0 })
check("a big one on a pointed roof", t3 and near(t3.CFrame.Y - t3.Size.Y / 2, 24), why)
check("the pointed roof makes way", model(b):GetAttribute("Roof") == "Battlements", model(b):GetAttribute("Roof"))
PS:Remove(t3, false)
flush()
check("and comes back", model(b):GetAttribute("Roof") == "Pointed")
-- never in front of a door: the doorway onto the wall is on side 2 of the upper room
local side, from = model(b):GetAttribute("Doors"):match("(%d):([%d%.]+)")
check("the door is where the wall is", side == "2", model(b):GetAttribute("Doors"))
do
	local host = PR and Body.Host(model(b))
	check("no turret before a door", MM.OverDoor(host, { Face = "+X", U = (tonumber(from) + 3 - 12) * 0.75, V = 5 }, 4))
	local t = turret(small, b, { Face = "+X", U = host.Doors[1].U, V = 5 })
	check("the server says so too", t == nil)
end
check("sight: a turret on the wall shoots past the wall only", (function()
	local list, by = PS:SightPieces()
	local skip = PS:SightSkip(t2)
	return #list == 3 and skip[by[obj(w)]] and not skip[by[obj(a)]]
end)())
check("nothing floats", #(PS:FloatingTurrets(false) or {}) == 0)

---------------------------------------------------------------- a fight
wave(true)
check("nothing is moved or taken down in a fight", not CS:Take(me, w) and not CS:Move(me, w, { X = 20, Z = 20, Level = 0, Turn = 0 }) and not CS:Way(me, "1-2", true))
local max = obj(a).MaxHealth
local ver = PS:SightVersion()
PS:Damage(obj(a), max * 0.5, { Ground = V3(9, 0, -3) })
check("half its health", near(obj(a).Health, max * 0.5))
check("told at the next tick", near(model(a):GetAttribute("Health"), max))
W.tick(1)
check("there it is", near(model(a):GetAttribute("Health"), max * 0.5) and model(a):GetAttribute("LastHit") ~= nil)
check("a hit at the front, at a monster's height", near(model(a):GetAttribute("LastHit").Z, -9) and near(model(a):GetAttribute("LastHit").Y, C.HitHeight - 6))
check("turrets look again: it stands half as high", PS:SightVersion() > ver and obj(a).Standing == 0.5)
do
	local _, by = PS:SightPieces()
	check("its box is cut down", near(by[obj(a)].Boxes[1].Y1, 6) and near(by[obj(b)].Boxes[1].Y1, 24))
end
PS:Damage(obj(a), max * 0.4999999)
W.tick(1)
check("a tiny bit left holds monsters as before", obj(a) and obj(a).Blocker and not obj(a).Dead and solids(a) > 4)

-- the lower room goes: the upper one comes down, the wall stays; the turret that stood on it comes along
t3 = turret(small, b, { Face = "Top", U = 0, V = 0 })
me.Character.Root.CFrame = CF(9, 27, 9) -- (standing on the upper room)
PS:Damage(obj(a), max)
flush()
check("the lower room is gone", obj(a) == nil and model(a).Parent ~= W.placed and model(a):GetAttribute("Health") == 0 and solids(a) == 0)
check("the upper one lies where it stood", near(obj(b).CFrame.Y, 6) and obj(b).Blocker and near(model(b).PrimaryPart.CFrame.Y, 6))
check("one storey costs 30%", near(obj(b).Health / obj(b).MaxHealth, 0.7))
check("told how it came down", near(model(b):GetAttribute("FallDrop"), 12) and model(b):GetAttribute("FallAt") ~= nil)
check("the player on it came down with it", near(me.Character.Root.CFrame.Y, 15))
do
	local n, on = 0, nil
	for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" then n += 1 if o.Host and o.Host.Castle == b then on = o end end end
	check("so did its turret", n == 3 and on and near(on.CFrame.Y - on.Size.Y / 2, 12), n)
end
check("the door onto the wall is barred", model(b):GetAttribute("Bars") ~= "", model(b):GetAttribute("Bars"))
check("a player gets out of it", (model(b):GetAttribute("Bars") or ""):find(":1") ~= nil)
me.Character.Root.CFrame = CF(0, 3, 90)
local where = CS:State().Used
check("nothing new where the broken room comes back", not build("TowerSquare", 0, 0))
check("but elsewhere", build("Wall", 0, -20))
-- the wall breaks: its turrets drop to the ground, unlike it they don't come back up
PS:Damage(obj(w), math.huge)
flush()
do
	local low = 0
	for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" and not o.Host then low += 1 check("on the ground", near(o.CFrame.Y - o.Size.Y / 2, 0)) end end
	check("the wall's two turrets lie on the ground", low == 2, low)
end
local version = CS:Version()

---------------------------------------------------------------- the break
wave(false)
check("everything is back", obj(a) and obj(b) and obj(w) and near(obj(a).Health, max) and near(obj(b).Health, max) and near(obj(b).CFrame.Y, 18))
check("the ways have to be worked out again", CS:Version() > version)
check("no bars", model(b):GetAttribute("Bars") == "")
check("and to everybody", near(model(a):GetAttribute("Health"), max) and model(a).Parent == W.placed)
do
	local on, ground = {}, 0
	for _, o in pairs(PS:GetAll()) do
		if o.Category == "Turret" then
			if o.Host then on[o.Host.Castle] = (on[o.Host.Castle] or 0) + 1 else ground += 1 end
			check("no turret is stuck in a part", o.Host or not (function()
				for _, id in ipairs({ a, b, w }) do
					local l = obj(id).CFrame:PointToObjectSpace(o.CFrame.Position)
					if math.abs(l.X) < obj(id).Size.X / 2 and math.abs(l.Z) < obj(id).Size.Z / 2 and math.abs(l.Y) < 6 then return true end
				end
			end)())
		end
	end
	check("the upper room's turret went up with it", on[b] == 1)
	check("three turrets still", (on[w] or 0) + on[b] + ground == 3)
	check("nothing floats after the break", #(PS:FloatingTurrets(false) or {}) == 0)
	check("and none was hurt by being lifted", (function()
		for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" and o.Host and o.Host.Castle == w and o.Health < o.MaxHealth * 0.69 then return false end end
		return true
	end)())
end
-- a player stands where it comes back: solid only once they left
wave(true)
PS:Damage(obj(w), math.huge)
flush()
me.Character.Root.CFrame = CF(27, 3, 9)
wave(false)
W.tick(3)
local function foot(id) -- is the wall itself solid (its battlements are, nobody stands in them)
	for _, p in ipairs(model(id):GetChildren()) do if p.Name == "Solid" and p.Size.Y > 11 then return p.CanCollide end end
end
check("not solid while somebody stands in it", foot(w) == false and obj(w).Blocker)
me.Character.Root.CFrame = CF(27, 3, 60)
W.tick(2)
check("solid once they left", foot(w) == true)

---------------------------------------------------------------- building in the break
check("a room under another isn't moved away", not CS:Move(me, a, { X = 20, Z = 20, Level = 0, Turn = 0 }))
local ok
-- (a turret that was lifted onto the wall can stand right before the door: then it stays walled up)
for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" and o.Host == obj(w) and math.abs(o.Mount.U) > 4 then PS:Remove(o, false) end end
flush()
ok, why = CS:Move(me, w, { X = -8, Z = 3, Level = 0, Turn = 0 })
flush()
check("the wall goes to the other side, with its turrets", ok and near(obj(w).CFrame.X, -9), why)
check("the door goes with it", model(b):GetAttribute("Doors"):match("^4:") ~= nil or model(b):GetAttribute("Doors"):find(";4:") ~= nil, model(b):GetAttribute("Doors"))
ok, why = CS:Move(me, w, { Shape = "SlantWall", X = -8, Z = 3, Level = 0, Turn = 0 })
flush()
check("turned by 45 degrees it is a slanted wall", ok and model(w):GetAttribute("Shape") == "SlantWall" and model(w):FindFirstChild("Frame") ~= nil, why)
ok, why = turret(small, w, { Face = "-Z", U = 0, V = 7 })
check("a turret on the slanted side", ok and near(ok.CFrame.LookVector.X, 0.7071) and near(ok.CFrame.LookVector.Z, -0.7071), why)
check("ways by hand", CS:Way(me, a .. "-" .. b, true) and select(1, flush()) == nil and model(a):GetAttribute("Hatch") == false)
check("and open again", CS:Way(me, a .. "-" .. b, false) and select(1, flush()) == nil and model(a):GetAttribute("Hatch") == true)
check("a door to the outside by hand", CS:Way(me, a .. "@3", false) and select(1, flush()) == nil and model(a):GetAttribute("Doors"):find("3:") ~= nil)
check("not just any", not CS:Way(me, "99@3", false) and not CS:Way(me, a .. "@9", false) and not CS:Way(me, 5, false))
check("a new look", CS:Look(me, b, { Style = "Marble", Roof = "Battlements" }) and select(1, flush()) == nil and model(b):GetAttribute("Style") == "Marble" and model(b):GetAttribute("Roof") == "Battlements")
CS:Look(me, b, { Style = "Junk" })
check("not a look there isn't", model(b):GetAttribute("Style") == "Marble")

-- a second player: a share each, their own parts
local you = W.Player(2, 50, 3, 50)
check("not someone else's part", not CS:Take(you, w) and not CS:Move(you, w, { X = 20, Z = 20, Level = 0, Turn = 0 }) and not CS:Look(you, w, {}))
check("they build on the same castle", CS:Build(you, { Shape = "Wall", X = 8, Z = 3, Level = 0, Turn = 0 }))
flush()
table.remove(W.Players)
check("a turret stands in the way of a part", (function()
	PS:Place(me, W.give(me, small), { X = 60, Z = 0, Rotation = 0 })
	flush()
	local id, w2 = build("Room", 22, -4)
	return not id and w2 == "A turret is in the way"
end)())
ok, why = CS:Take(me, a)
flush()
check("taken down, with what stood on it", ok and CS:Rec(a) == nil and CS:Rec(b) == nil, why)
check("nothing floats at the end", #(PS:FloatingTurrets(false) or {}) == 0)

-- hazards that hit everything at once
wave(true)
for _, o in pairs(PS:GetAll()) do if not o.Host then PS:Damage(o, math.huge) end end
flush()
check("all broken, none left standing", (function() for _, o in pairs(PS:GetAll()) do if o.Castle then return false end end return true end)())
wave(false)
check("and all back", (function() local n = 0 for _, o in pairs(PS:GetAll()) do if o.Castle then n += 1 end end return n end)() == count(CS:State().Plan.Parts))
reset()

---------------------------------------------------------------- size and toughness
do
	W.fakes.LuckService.WavesCleared = function() return math.max((tonumber(State:GetAttribute("Wave")) or 0) - (State:GetAttribute("WaveLive") and 1 or 0), 0) end
	State:SetAttribute("Wave", 0)
	local id = build("Room", 0, 0)
	check("12 parts at the start", State:GetAttribute("CastleSize") == 12)
	State:SetAttribute("Wave", 40)
	check("32 after 40 waves", State:GetAttribute("CastleSize") == 32)
	local structure = function(rarity) for _, it in ipairs(W.require(W.shared.Util.ItemCatalog).All) do if it.Category == "Structure" and it.Rarity == rarity then return it end end end
	local rare, legend = structure("Rare"), structure("Legendary")
	CS:Rolled(rare, {})
	local h = obj(id).MaxHealth
	check("a rolled structure makes it tougher at once in a break", h > C.Tough.Start and near(State:GetAttribute("CastleTough"), h) and near(obj(id).Health, h))
	CS:Rolled(structure("Common"), {})
	check("a worse one changes nothing", obj(id).MaxHealth == h)
	wave(true)
	PS:Damage(obj(id), h / 2)
	CS:Rolled(legend, { Mutation = "Golden" })
	check("in a fight it waits", obj(id).MaxHealth == h and near(obj(id).Health, h / 2))
	wave(false)
	check("until the break", near(obj(id).MaxHealth, 2 * C.Tough.Base * legend.Chance ^ C.Tough.Exponent * C.Tough.Rare, 1) and obj(id).Health == obj(id).MaxHealth)
	local v = CS:Version()
	wave(true)
	wave(false)
	check("a wave that breaks nothing changes nothing", CS:Version() == v)
	State:SetAttribute("Wave", 0)
	reset()
end

---------------------------------------------------------------- rows, taken back, done again (castle step 2)
do
	local function undo(back) local ok2, w2 = CS:Undo(me, back) flush() return ok2, w2 end
	local function parts() return count(CS:State().Plan.Parts) end
	local function models() local n = 0 for _, m in ipairs(W.placed:GetChildren()) do if m:GetAttribute("CastleId") then n += 1 end end return n end
	local row = {}
	for i = 0, 4 do row[i + 1] = { Shape = "Wall", X = -20 + i * 8, Z = 20, Level = 0, Turn = 0, Style = "Timber" } end
	local ok, _, ids = CS:Row(me, row)
	flush()
	check("a row in one go", ok and #ids == 5 and parts() == 5 and models() == 5)
	check("who built it and when", model(ids[1]):GetAttribute("Builder") == 1 and model(ids[1]):GetAttribute("BuiltAt") ~= nil and model(ids[1]):GetAttribute("Style") == "Timber")
	check("one step", me:GetAttribute("CastleUndo") == 1 and me:GetAttribute("CastleRedo") == 0)
	ok, _, ids = CS:Row(me, { row[5], { Shape = "Wall", X = 20, Z = 20, Level = 0, Turn = 0 } })
	flush()
	check("what is in the way is left out", ok and #ids == 1 and parts() == 6)
	check("none of them fits", CS:Row(me, row) == false and parts() == 6)
	check("junk", CS:Row(me, {}) == false and CS:Row(me, { 5 }) == false and CS:Row(me, { { Shape = "Wall", X = 1 / 0, Z = 0, Level = 0, Turn = 0 } }) == false and not CS:Row(me, "x"))
	check("taken back", undo(true) and parts() == 5 and undo(true) and parts() == 0 and models() == 0 and CS:Undo(me, true) == false)
	check("done again", undo(false) and undo(false) and parts() == 6 and models() == 6 and CS:Undo(me, false) == false and me:GetAttribute("CastleUndo") == 2)

	-- a room with a room on it: moved together, turrets and all
	local a1 = build("Room", 0, 0)
	local b1 = build("Room", 0, 0, 1)
	local tb, wb, U, V
	for _, at in ipairs({ { 3, 4 }, { -3, 4 }, { 3, -4 }, { -3, -4 } }) do -- (a ladder comes up in one of the corners)
		if not tb then
			U, V = at[1], at[2]
			tb, wb = turret(small, b1, { Face = "Top", U = U, V = V })
		end
	end
	local ta, wa
	for _, face in ipairs({ "-X", "+X", "+Z", "-Z" }) do -- (one of them is the door)
		if not ta then ta, wa = turret(small, a1, { Face = face, U = 0, V = 6 }) end
	end
	check("turrets on both", ta and tb, (wa or "") .. (wb or ""))
	check("not from under it", select(2, CS:Move(me, a1, { X = 0, Z = -20, Level = 0, Turn = 0 })) ~= nil and CS:State().Plan.Parts[a1].Z == 0)
	ok, why = CS:Group(me, { { Id = b1, X = 0, Z = -20, Level = 1, Turn = 1 }, { Id = a1, X = 0, Z = -20, Level = 0, Turn = 1 } })
	flush()
	check("both at once", ok and CS:State().Plan.Parts[a1].Z == -20 and near(obj(b1).CFrame.Z, (-20 + 4) * 2.25), why)
	local function hanging(id) local n = 0 for _, ch in pairs(obj(id).Children) do if not ch.Dead then n += 1 end end return n end
	check("their turrets went along", hanging(a1) == 1 and hanging(b1) == 1)
	check("and back", undo(true) and CS:State().Plan.Parts[a1].Z == 0 and CS:State().Plan.Parts[b1].Turn == 0 and hanging(a1) == 1 and hanging(b1) == 1)

	-- taken down: the turrets drop unhurt, and hang there again when it is taken back
	local hp = {}
	for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" then hp[#hp + 1] = o.Health / o.MaxHealth end end
	ok, why = CS:Take(me, a1)
	flush()
	check("both are gone", ok and why == "Took down 2 parts" and parts() == 6)
	local n, whole = 0, true
	for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" then n += 1 whole = whole and o.Health == o.MaxHealth and not o.Host end end
	check("two turrets on the ground, unhurt", n == 2 and whole, n)
	ok, why = undo(true)
	check("back again, with their turrets", ok and parts() == 8 and hanging(a1) == 1 and hanging(b1) == 1, why)
	do
		local ch = select(2, next(obj(b1).Children))
		check("where it hung", ch and ch.Mount.Face == "Top" and near(ch.Mount.U, U) and near(ch.Mount.V, V) and near(ch.CFrame.Y - ch.Size.Y / 2, 24))
	end
	check("again down", undo(false) and parts() == 6)
	do -- one of them was moved since: it stays where the player put it
		local moved
		for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" and not moved then moved = o end end
		check("a turret moved by hand", PS:Move(me, moved.Id, { X = 60, Z = 60, Rotation = 0 }))
		flush()
		check("only the other hangs again", undo(true) and hanging(a1) + hanging(b1) == 1)
	end
	check("nothing floats", #(PS:FloatingTurrets(false) or {}) == 0)

	-- a wall turned by 45 degrees keeps its turret where there is a place for it
	local w1 = build("Wall", 20, -20)
	local tw = turret(small, w1, { Face = "Top", U = 0, V = 0 })
	ok, why = CS:Move(me, w1, { Shape = "SlantWall", X = 20, Z = -20, Level = 0, Turn = 0 })
	flush()
	check("a slanted wall with the turret on it", tw and ok and model(w1):GetAttribute("Shape") == "SlantWall" and hanging(w1) == 1, why)
	check("nothing but its other half", CS:Move(me, w1, { Shape = "Room", X = 20, Z = -20, Level = 0, Turn = 0 }) == false)
	check("and a wall again", undo(true) and model(w1):GetAttribute("Shape") == "Wall" and hanging(w1) == 1)

	-- looks and ways are steps too
	check("another look", CS:Look(me, w1, { Style = "Marble" }) and model(w1):GetAttribute("Style") == "Marble" and undo(true) and model(w1):GetAttribute("Style") ~= "Marble")
	local key = a1 .. ">" .. b1
	for k in pairs(CS:Ways().ByKey) do if CS:Ways().ByKey[k].Kind == "Hatch" then key = k end end
	check("walled up", CS:Way(me, key, true)) flush()
	check("the clients know", string.find(State:GetAttribute("CastleShut"), key, 1, true) ~= nil and CS:Ways().ByKey[key].Shut)
	check("open again", undo(true) and State:GetAttribute("CastleShut") == "" and not CS:Ways().ByKey[key].Shut)
	check("and shut", undo(false) and CS:Ways().ByKey[key].Shut and undo(true))

	-- a fight: nothing is taken back, but it is kept for later
	local steps = me:GetAttribute("CastleUndo")
	wave(true)
	ok, why = undo(true)
	check("not in a fight", not ok and me:GetAttribute("CastleUndo") == steps, why)
	local nw = build("Wall", 28, 4)
	check("but one can build", nw and me:GetAttribute("CastleUndo") == steps + 1)
	wave(false)
	W.tick(1)
	check("after it", undo(true) and me:GetAttribute("CastleUndo") == steps and not obj(nw))

	-- somebody else's
	local you = W.Player(2)
	for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" and o.CFrame.Y > 24 then PS:Remove(o) end end -- (one may have dropped onto that roof)
	flush()
	local theirs = select(3, CS:Build(you, { Shape = "Room", X = 0, Z = 0, Level = 2, Turn = 0 }))
	flush()
	check("the other one's own steps", theirs and you:GetAttribute("CastleUndo") == 1)
	ok, why = CS:Take(me, a1)
	check("not from under someone else's part", not ok, why)
	check("nor moved", not CS:Move(me, theirs, { X = 0, Z = 40, Level = 0, Turn = 0 }))
	table.remove(W.Players)
	check("when they left it goes along", (CS:Take(me, a1)))
	flush()
	check("a step that is stuck goes the second time", (function()
		local x = build("Wall", 28, 0)
		CS:Take(me, x) flush()
		table.insert(W.Players, you)
		CS:Build(you, { Shape = "Wall", X = 28, Z = 0, Level = 0, Turn = 0 }) flush()
		local now = me:GetAttribute("CastleUndo")
		local first = undo(true)
		local same = me:GetAttribute("CastleUndo") == now
		local second = undo(true)
		return not first and same and not second and me:GetAttribute("CastleUndo") == now - 1
	end)())
	table.remove(W.Players)
	W.bags[you] = nil

	-- a whole design is one step
	reset()
	check("cleared with the run", me:GetAttribute("CastleUndo") == nil)
	check("a design goes up", (CS:Sample(me, "Ring")))
	W.time = os.clock()
	for _ = 1, 200 do W.time += 0.1 W.tick(1) end
	W.time = nil
	local all = parts()
	check("one step", all > 20 and me:GetAttribute("CastleUndo") == 1, all)
	check("taken back at once", undo(true) and parts() == 0 and models() == 0)
	check("and up at once", undo(false) and parts() == all and models() == all)
	check("cleared in one step", CS:Sample(me, "Clear") and parts() == 0) flush()
	check("and back", undo(true) and parts() == all)
	reset()
end

---------------------------------------------------------------- what is rolled: where the toughness comes from, what is still placed
do
	local Catalog = W.require(W.shared.Util.ItemCatalog)
	local function item(kind, rarity) for _, it in ipairs(Catalog.All) do if it.Category == "Structure" and it.Kind == kind and (not rarity or it.Rarity == rarity) then return it end end end
	local function from() return State:GetAttribute("CastleToughFrom") end
	build("Room", 0, 0)
	check("nothing rolled yet", from() == nil and State:GetAttribute("CastleTough") == C.Tough.Start and State:GetAttribute("CastleNext") == nil)
	local wall, room = item("Wall", "Rare"), item("Room", "Mythic")
	local r = CS:Rolled(wall, { Mutation = "Golden", Trait = "Sturdy" })
	local first = State:GetAttribute("CastleTough")
	check("the roll it comes from", from() == wall.Id .. "|Golden|Sturdy" and r and r.Now and r.From == C.Tough.Start and near(r.To, first))
	check("a worse one says nothing", CS:Rolled(item("Wall", "Uncommon"), {}) == nil and from() == wall.Id .. "|Golden|Sturdy")
	wave(true)
	r = CS:Rolled(room, {})
	check("a better one in a fight waits", r and not r.Now and from() == wall.Id .. "|Golden|Sturdy" and near(State:GetAttribute("CastleTough"), first)
		and State:GetAttribute("CastleNextFrom") == room.Id .. "||" and near(State:GetAttribute("CastleNext"), r.To))
	local saved = CS:Serialize()
	wave(false)
	check("and counts in the break", from() == room.Id .. "||" and near(State:GetAttribute("CastleTough"), r.To) and State:GetAttribute("CastleNext") == nil and State:GetAttribute("CastleNextFrom") == nil)
	reset()
	check("gone with the run", from() == nil and State:GetAttribute("CastleTough") == nil)
	CS:Restore(me, saved)
	flush()
	check("saved with the run", from() == room.Id .. "||" and near(State:GetAttribute("CastleTough"), r.To) and count(CS:State().Plan.Parts) == 1)
	reset()

	-- walls, barricades, rooms and platforms aren't placed; everything else is
	for _, kind in ipairs({ "Wall", "Barricade", "Room", "Platform" }) do
		local ok, why = PS:Place(me, W.give(me, item(kind)), { X = 0, Z = 40, Rotation = 0 })
		check(kind .. " isn't placed", not ok and why ~= nil, why)
	end
	check("they stay in the bag", #W.bags[me].Inventory == 4)
	for i, kind in ipairs({ "Spikes", "Bell", "AxeArch", "ShockFence", "Barracks" }) do
		local ok, why = PS:Place(me, W.give(me, item(kind, "Uncommon")), { X = -100 + i * 34, Z = 60, Rotation = 0 })
		flush()
		check(kind .. " is", ok, why)
	end
	reset()

	-- a run saved before there were castles
	local ring, gun = item("Spikes", "Uncommon"), W.item("Common")
	local cp = {
		Placed = {
			{ ItemId = room.Id, Mutation = "Golden", X = 0, Z = 0, Rotation = 0, BaseY = 0, HealthFrac = 1 },
			{ ItemId = gun.Id, Host = 1, Slot = "Slot_Roof_1", HealthFrac = 1 },
			{ ItemId = wall.Id, X = 0, Z = 30, Rotation = 0, BaseY = 0, HealthFrac = 1 },
			{ ItemId = gun.Id, Host = 3, Mount = { Face = "+Z", U = 0, V = 4 }, HealthFrac = 1 },
			{ ItemId = ring.Id, X = 50, Z = 50, Rotation = 0, BaseY = 0, HealthFrac = 1 },
			{ ItemId = gun.Id, X = -50, Z = 50, Rotation = 0, BaseY = 0, HealthFrac = 1 },
		},
		Inventory = { { ItemId = item("Wall", "Uncommon").Id } },
	}
	for _, combos in ipairs({ false, true }) do
		local was = W.Config.Combos
		W.Config.Combos = combos
		CS:FromOld(cp)
		PS:Restore(me, cp.Placed, 1)
		flush()
		W.Config.Combos = was
		local kinds, bag = {}, {}
		for _, o in pairs(PS:GetAll()) do kinds[o.Kind or o.Category] = (kinds[o.Kind or o.Category] or 0) + 1 end
		for _, e in ipairs(W.bags[me].Inventory) do bag[e.ItemId] = (bag[e.ItemId] or 0) + 1 end
		check("its rooms and walls are gone, the rest stands", count(PS:GetAll()) == 2 and kinds.Spikes == 1)
		check("their turrets are in the bag", bag[gun.Id] == 2)
		-- with Combos on a rolled room or wall is one of the castle's special rooms: it is in the bag, to be built
		check("and so are they, as special rooms, only then", bag[room.Id] == (combos and 1 or nil) and bag[wall.Id] == (combos and 1 or nil) and #W.bags[me].Inventory == (combos and 4 or 2), combos)
		if not combos then reset() end
	end
	check("the best of them is the castle's toughness", from() == room.Id .. "|Golden|")
	reset()
end

---------------------------------------------------------------- a big castle through three waves
do
	local R = require("./rules")
	local Random = require("./random_castle")(R)
	local rng = 5
	local function random(n) rng = (rng * 1103515245 + 12345) % 2147483648 return rng % n + 1 end
	for s = 1, 6 do
		local _, list = Random(s, 40, { High = 0.45 })
		CS:Build(me, { Shape = "Wall", X = 300, Z = 0, Level = 0, Turn = 0 }) -- (refused, but the castle is there now)
		CS:State().Size = 60
		local ids = {}
		for _, p in ipairs(list) do
			local id, w3 = CS:Build(me, { Shape = p.Shape, X = p.X, Z = p.Z, Level = p.Level, Turn = p.Turn, Roof = p.Id % 3 == 0 and "Pointed" or nil })
			check("castle " .. s .. " part " .. p.Id, id, w3)
			table.insert(ids, p.Id)
		end
		flush()
		-- turrets everywhere
		local n = 0
		for _ = 1, 60 do
			local id = ids[random(#ids)]
			local o = obj(id)
			local face = ({ "Top", "+X", "-X", "+Z", "-Z" })[random(5)]
			if o and turret(small, id, { Face = face, U = random(9) - 5, V = face == "Top" and random(9) - 5 or 4 + random(8) }) then n += 1 end
		end
		check("turrets on it", n > 3, n)
		local total = 0
		for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" then total += 1 end end
		for _ = 1, 3 do
			wave(true)
			for _ = 1, 25 do
				local id = ids[random(#ids)]
				if obj(id) then PS:Damage(obj(id), obj(id).MaxHealth * (random(10) / 8), { Ground = V3(0, 0, 0) }) end
				if random(4) == 1 then W.tick(1) end
			end
			W.tick(1)
			flush()
			check("nothing floats in a fight", #(PS:FloatingTurrets(false) or {}) == 0, (PS:FloatingTurrets(false) or {})[1])
			for _, id in ipairs(ids) do
				local r = CS:Rec(id)
				check("model and rules agree", (r.Obj ~= nil) == (CS:State().Now.Parts[id] ~= nil) and (not r.Obj or near(r.Obj.CFrame.Y, (Body.Hitbox(CS:State().Now.Parts[id])).Y)))
			end
			wave(false)
			W.tick(1)
			check("nothing floats after it", #(PS:FloatingTurrets(false) or {}) == 0, (PS:FloatingTurrets(false) or {})[1])
			for _, id in ipairs(ids) do check("all of it stands", obj(id) and obj(id).Health == obj(id).MaxHealth and near(obj(id).CFrame.Y, (Body.Hitbox(CS:State().Plan.Parts[id])).Y)) end
			local left = #W.bags[me].Inventory
			for _, o in pairs(PS:GetAll()) do if o.Category == "Turret" then left += 1 end end
			check("turrets go by their own damage only", left <= total)
		end
		reset()
	end
end

print(("service: %d checks, %d failed"):format(checks, failed))
if failed > 0 then process.exit(1) end
