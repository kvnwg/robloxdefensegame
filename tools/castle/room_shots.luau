--!nocheck
-- room_shots.luau: special rooms on the build screen for screen.js: one in the hand with its lines, a plain room that becomes one, a chosen one,
-- LOOK, a turret in the hand (docs/design-review/castle/build-screen/).
--   lune run tools/castle/room_shots.luau <out.json> [desk|touch] [which ...]
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local roblox = require("@lune/roblox")
local C = require("./client")
local V3, V2 = roblox.Vector3.new, roblox.Vector2.new
local S = C.S
local touch = process.args[2] == "touch"
local only = {}
for i = 3, #process.args do only[process.args[i]] = true end
local shots = {}
local function shot(name)
	if next(only) and not only[name] then return end
	local s = C.Shot()
	s.touch = touch
	if not touch then s.at = { C.W.UIS.At.X, C.W.UIS.At.Y } end
	shots[(touch and "phone-" or "desk-") .. name] = s
end
C.Open({ Size = touch and V2(812, 375) or V2(1280, 720), Touch = touch, Combos = true, Drawn = true, At = V3(-34, 3, -30) })
local Catalog = S.require(S.shared.Util.ItemCatalog)
S.saves[C.Me.UserId] = { Index = { Items = { MarbleFortress = 2, TimberShack = 1, BarnFortress = 1, IceBlockFort = 1, WorldsmithFortress = 1, StoneKeep = 1, PalaceOfAges = 1, IronColossusWall = 1, ClayBrickWall = 2 } } }
S.fakes.LuckService.PlaceLimits = function() return 20, 4 end
C.Me:SetAttribute("StructureLimit", 4)
local function build(shape, x, z, level, style, turn, uid, roof)
	local ok, why, id = S.CS:Build(C.Me, { Shape = shape, X = x, Z = z, Level = level or 0, Turn = turn or 0, Style = style, Roof = roof, Uid = uid })
	S.flush()
	assert(ok, why)
	return id
end
local function turret(item, on, u, v, face)
	local uid = S.give(C.Me, Catalog.Get(item))
	local ok, why
	for _, d in ipairs({ 0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5 }) do -- (where it doesn't stand before a ladder or a door)
		ok, why = S.PS:Place(C.Me, uid, { HostId = "Castle" .. on, Mount = { Face = face or "Top", U = (u or 0) + d, V = v or 0 } })
		S.flush()
		if ok then return end
	end
	error(item .. ": " .. why)
end
S.State:SetAttribute("CastleSize", 24)
S.CS:State().Size = 24
local left = build("TowerRound", -12, -4, 0, "Stone", 0, nil, "Pointed")
local w1 = build("Wall", -4, -4, 0, "Stone")
local w2 = build("Wall", 4, -4, 0, "Stone")
local right = build("TowerRound", 12, -4, 0, "Stone")
local room = build("Room", -4, 4, 0, "Timber")
turret("RockGoat", w1, 0)
turret("ChickenCoop", w2, 0)
turret("PopcornPot", right, 0, 0)
C.Bag()
local function give(id) C.Give(nil, nil, { Id = id }) return S.bags[C.Me].Inventory[#S.bags[C.Me].Inventory] end
give("TimberShack") give("ClayBrickWall") give("StoneKeep") give("BarnFortress")
C.Give("Spikes", "Common")
C.Give("Bell", "Rare")
C.Step(0.2)
local B = C.W.Require("BuildController")
local function hold(id)
	for _, e in ipairs(S.bags[C.Me].Inventory) do if e.ItemId == id then return B.Begin(e) end end
end
local FRONT = { V3(30, 44, -58), V3(2, 4, 2) }
C.Look(table.unpack(FRONT))
hold("TimberShack")
C.Point(V3(6, 0, -18))
C.Step(0.8)
shot("kitchen")
hold("ClayBrickWall")
C.Point(V3(24, 0, -20))
C.Step(0.8)
shot("forge")
hold("StoneKeep")
C.Point(V3(44, 0, 0))
C.Step(0.8)
shot("spout")
-- the other four, each with what it looks for
local function clear() for _, o in pairs(table.clone(S.PS:GetAll())) do if o.Item.Category == "Turret" then S.PS:Remove(o, false) end end S.flush() end
C.Screen.Hold(nil)
clear()
turret("JunkCannon", w1, 0)
turret("GiantToaster", w2, 0)
turret("GenieLamp", room, 0, 0)
give("WatchtowerPost") give("AuroraDeck") give("IceBlockFort") give("IronGateBarricade")
for _, e in ipairs({ { "WatchtowerPost", "spire", V3(6, 0, -18) }, { "AuroraDeck", "observatory", V3(17, 0, 18) }, { "IceBlockFort", "icehouse", V3(6, 0, -19) }, { "IronGateBarricade", "kettle", V3(-4, 0, -17) } }) do
	hold(e[1])
	C.Point(e[3])
	C.Step(0.8)
	shot(e[2])
end
C.Screen.Hold(nil)
clear()
turret("RockGoat", w1, 0)
turret("ChickenCoop", w2, 0)
turret("PopcornPot", right, 0, 0)
-- nowhere for one more: the plain room behind becomes it
S.State:SetAttribute("CastleSize", 5)
S.CS:State().Size = 5
C.Look(V3(34, 48, 60), V3(0, 4, 4))
hold("BarnFortress")
C.Point(V3(0, 12.1, 18))
C.Step(0.8)
shot("becomes")
if touch then C.Press("Tick") else C.Click() end
C.Step(1)
C.Screen.Side("Parts")
C.Screen.Hold(nil)
C.Point(V3(5, 11.9, 20))
C.Step(0.2)
if not touch then C.Click() end
C.Step(0.8)
shot("chosen")
C.Press("Look")
C.Step(0.8)
shot("look")
C.Press("LookPage")
C.Step(0.4)
shot("look2")
C.Press("Look3")
C.Step(0.6)
C.Press("LookTop")
C.Step(0.3)
C.Press("Look6")
C.Step(0.8)
shot("look3")
C.Press("LookBrush")
C.Press("Look7")
C.Step(0.8)
shot("look4")
C.Press("LookReach")
C.Press("LookFlag")
C.Step(0.4)
C.Press("Look6")
C.Step(0.8)
shot("look5")
C.Screen.Close()
C.Step(0.6)
S.give(C.Me, Catalog.Get("ChickenCoop"))
C.Bag()
C.W.Camera.CameraType = roblox.Enum.CameraType.Scriptable
C.Look(V3(34, 48, 60), V3(0, 4, 4))
B.Begin(S.bags[C.Me].Inventory[#S.bags[C.Me].Inventory])
C.Point(V3(2, 12.1, 17)) -- (beside the pot: it has the corner behind to itself)
C.Step(0.8)
shot("turret")
print(#C.Refused, C.Refused[1] and C.Refused[1].Why)
fs.writeFile(process.args[1], serde.encode("json", shots))
