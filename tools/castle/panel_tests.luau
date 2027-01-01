--!nocheck
-- panel_tests.luau: the STRUCTURES panel with the castle on: SELL UNUSED and RECALL ALL count the special rooms that stand in the
-- castle, the cards say what a trait and a mutation do there. The real InventoryController (client.luau) and the real server (fake_server.luau).
--   lune run tools/castle/panel_tests.luau
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local C = require("./client")
local V3, V2 = roblox.Vector3.new, roblox.Vector2.new
local S, W = C.S, C.W
local good, bad = 0, 0
local function check(ok, what)
	if ok then good += 1 else bad += 1 print("FAIL", what) end
end
C.Open({ Size = V2(1280, 720), Combos = true, At = V3(0, 3, 40) })
C.Panels()
local LIMIT = 3
S.fakes.LuckService.PlaceLimits = function() return 3, LIMIT end
C.Me:SetAttribute("StructureLimit", LIMIT)
C.Me:SetAttribute("InventoryMax", 30)
W.Player:SetAttribute("TurretLimit", 3)
local Catalog = W.Shared("Util", "ItemCatalog")
local recall = W.New("RemoteFunction")
recall.Name, recall.Parent = "RecallAllRequest", W.Inside.Remotes
W.Inside.raw[recall].Props.InvokeServer = function(_, kind)
	local r = S.PS:RecallAll(C.Me, kind)
	S.flush()
	return r
end
local tips = {}
local Kit = W.Require("UIKit")
local tooltip = Kit.tooltip
Kit.tooltip = function(o, text, ...) tips[o] = text return tooltip(o, text, ...) end
local Inv = W.Require("InventoryController")
Inv:Start()
local function bag()
	W.Player:SetAttribute("InventoryCount", #S.bags[C.Me].Inventory)
	W.Inside.Remotes.InventoryUpdate.OnClientEvent:Fire(table.clone(S.bags[C.Me].Inventory))
	C.Step(0.3)
end
local function have(id, mutation, trait) return (C.Give(nil, nil, { Id = id, Mutation = mutation, Trait = trait })) end
local function text(name) return C.Find(name, W.PlayerGui.InventoryUI).Text end
local function card(id)
	for o, t in pairs(tips) do
		if o.Parent and o.Name == "Item" and type(t) == "string" and t:sub(1, #Catalog.Get(id).Name) == Catalog.Get(id).Name then return t end
	end
	return ""
end
local function room(id, x, z, mutation, trait)
	local ok, why, part = S.CS:Build(C.Me, { Shape = "Room", X = x, Z = z, Level = 0, Turn = 0, Uid = have(id, mutation, trait) })
	S.flush()
	assert(ok, why)
	return part
end

---------------------------------------------------------------- nothing stands: the best three stay
for _, id in ipairs({ "TimberShack", "ClayBrickWall", "BarnFortress", "StoneKeep" }) do have(id) end
Inv.Toggle("Structure")
bag()
check(text("SellUnused") == "Sell 1 unused", "four rooms, three slots: one is unused, says " .. text("SellUnused"))
check(text("RecallAll") == "None placed", "nothing to recall, says " .. text("RecallAll"))

---------------------------------------------------------------- two of them stand: they take slots
local S0 = S.bags[C.Me].Inventory
table.clear(S0)
room("TimberShack", -8, 0)
room("BarnFortress", 8, 0)
for _, id in ipairs({ "TimberShack", "ClayBrickWall", "ClayBrickWall" }) do have(id) end
bag()
C.Step(0.3)
local placed = 0
for _, m in ipairs(W.Workspace.Placed:GetChildren()) do if m:GetAttribute("Room") then placed += 1 end end
check(placed == 2, "two rooms stand, " .. placed)
check(text("RecallAll") == "Recall all 2", "both can come back, says " .. text("RecallAll"))
local best = {} -- the two that stand and the bag's three, best first: what is over three slots and in the bag
for _, e in ipairs({ { "BarnFortress", true }, { "TimberShack", true }, { "TimberShack" }, { "ClayBrickWall" }, { "ClayBrickWall" } }) do
	table.insert(best, { Catalog.Get(e[1]), e[2] })
end
local R = W.Shared("Data", "Rarities")
table.sort(best, function(a, b)
	local x, y = R.ById[a[1].Rarity].Order, R.ById[b[1].Rarity].Order
	if x ~= y then return x > y end
	local h, k = a[1].Stats.Health or 0, b[1].Stats.Health or 0
	if h ~= k then return h > k end
	return a[2] == true and b[2] ~= true
end)
local over = 0
for i, e in ipairs(best) do if i > LIMIT and not e[2] then over += 1 end end
check(over > 0 and text("SellUnused") == ("Sell %d unused"):format(over), ("%d are over the slots, says %s"):format(over, text("SellUnused")))

---------------------------------------------------------------- the plain parts take none
S.CS:Build(C.Me, { Shape = "Wall", X = 0, Z = -8, Level = 0, Turn = 0 })
S.flush()
C.Step(0.3)
bag()
check(text("SellUnused") == ("Sell %d unused"):format(over) and text("RecallAll") == "Recall all 2", "a wall takes no slot")

---------------------------------------------------------------- RECALL ALL
C.Press(C.Find("RecallAll", W.PlayerGui.InventoryUI))
C.Step(0.2)
check(text("RecallAll") == "Confirm: recall 2", "the first press asks, says " .. text("RecallAll"))
C.Press(C.Find("RecallAll", W.PlayerGui.InventoryUI))
C.Step(0.4)
check(text("RecallAll") == "Recalled 2", "the second brings both, says " .. text("RecallAll"))
bag()
check(#S.bags[C.Me].Inventory == 5, "five in the bag, " .. #S.bags[C.Me].Inventory)
C.Step(3)
check(text("RecallAll") == "None placed", "and none stands, says " .. text("RecallAll"))

---------------------------------------------------------------- what a card says
table.clear(S.bags[C.Me].Inventory)
have("TimberShack", "Golden", "Sturdy")
have("WatchBell", "Golden", "Sturdy")
have("ClayBrickWall", nil, "Bulwark")
bag()
local t = card("TimberShack")
check(t:find("Trait: %+30%% castle toughness") and t:find("Golden: x2 castle toughness"), "a golden sturdy Kitchen: " .. t)
t = card("ClayBrickWall")
check(t:find("Trait: %+60%% castle toughness") and not t:find("damage"), "a Bulwark Forge: " .. t)
t = card("WatchBell")
check(t:find("Trait: %+30%% health") and not t:find("castle"), "a bell stays as it was: " .. t)
local T = S.require(S.shared.Util.CastleTough)
local it = S.require(S.shared.Util.ItemCatalog).Get("TimberShack")
local plain = T.Of(it)
check(math.abs(T.Of(it, "Golden") / plain - 2) < 1e-6 and math.abs(T.Of(it, nil, "Sturdy") / plain - 1.3) < 1e-6, "and it is so")
print(("panel_tests: %d passed, %d failed"):format(good, bad))
process.exit(bad == 0 and 0 or 1)
