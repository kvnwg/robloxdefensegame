--!nocheck
-- panel_shots.luau: the cards that say what works together, for screen.js: the card of a placed turret (SelectController), Run Stats
-- (RunStatsPanel) and the TURRETS / STRUCTURES panels (InventoryController), the real scripts in the pretend client.
--   lune run tools/castle/panel_shots.luau <out.json> [desk|touch] [which ...]
-- Pretend: the numbers of a run, the icons (pictures of Roblox's: left out).
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local roblox = require("@lune/roblox")
local C = require("./client")
local V3, V2 = roblox.Vector3.new, roblox.Vector2.new
local S, W = C.S, C.W
local touch = process.args[2] == "touch"
local only = {}
for i = 3, #process.args do only[process.args[i]] = true end
local shots = {}
local function shot(name)
	if next(only) and not only[name] then return end
	local s = C.Shot()
	s.touch = touch
	shots[(touch and "phone-" or "desk-") .. name] = s
end
C.Open({ Size = touch and V2(812, 375) or V2(1280, 720), Touch = touch, Combos = true, Drawn = true, At = V3(-34, 3, -30) })
local EVENTS = { Destroying = true, SelectionGained = true, SelectionLost = true, InputBegan = true, InputEnded = true, InputChanged = true, TouchLongPress = true }
local gui = W.Inside.DEFAULT.Frame
for k in pairs(EVENTS) do gui[k] = W.Signal() end
W.Inside.DEFAULT.TextLabel.TextBounds, W.Inside.DEFAULT.TextLabel.TextFits = V2(60, 16), true
W.Inside.ISA.ScrollingFrame = { "GuiObject" }
W.Inside.DEFAULT.ScrollingFrame = W.Inside.DEFAULT.Frame
function W.Inside.M:GetBoundingBox() -- (along the world's axes: these models stand at the origin)
	local lo, hi = roblox.Vector3.one * math.huge, -roblox.Vector3.one * math.huge
	for _, p in ipairs(self:GetDescendants()) do
		if p:IsA("BasePart") then
			local cf, h = p.CFrame, p.Size / 2
			local e = V3(0, 0, 0)
			for _, a in ipairs({ cf.RightVector * h.X, cf.UpVector * h.Y, cf.LookVector * h.Z }) do e += V3(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) end
			lo, hi = lo:Min(cf.Position - e), hi:Max(cf.Position + e)
		end
	end
	return roblox.CFrame.new((lo + hi) / 2), hi - lo
end
do -- (a window is no bigger than its UISizeConstraint says; a card in a grid as big as its cell)
	local mt = getmetatable(W.Workspace)
	local plain = mt.__index
	mt.__index = function(self, k)
		local v = plain(self, k)
		if k == "AbsoluteSize" then
			local up = plain(self, "Parent")
			for _, c in ipairs(up and W.Inside.raw[up] and W.Inside.raw[up].Kids or {}) do
				if c.ClassName == "UIGridLayout" and c.CellSize then return V2(c.CellSize.X.Offset, c.CellSize.Y.Offset) end
			end
			for _, c in ipairs(W.Inside.raw[self].Kids) do
				if c.ClassName == "UISizeConstraint" and c.MaxSize then v = V2(math.min(v.X, c.MaxSize.X), math.min(v.Y, c.MaxSize.Y)) end
			end
		end
		return v
	end
end
for _, name in ipairs({ "PanelKit", "SelectController", "RunStatsPanel", "ItemPicture", "ComboSigns", "InventoryController" }) do W.Real(name) end
for _, name in ipairs({ "SellPlacedRequest", "RunStats", "SellRequest", "InventoryUpdate" }) do
	local r = W.New("RemoteEvent")
	r.Name, r.Parent = name, W.Inside.Remotes
end
for _, name in ipairs({ "BuildUI", "InventoryUI", "ProgressUI" }) do
	local g = W.New("ScreenGui")
	g.Name, g.Enabled, g.Parent = name, name ~= "InventoryUI", W.PlayerGui
end
C.Stub("TurretTagController", { DpsOf = function(m) return m:GetAttribute("Dps") or 0 end })
local Catalog = W.Shared("Util", "ItemCatalog")
W.Require("SelectController"):Start()
local panel = W.Require("RunStatsPanel").Build(W.PlayerGui.BuildUI)
C.Step(0.1)

-- the numbers of a run
local function item(id, damage, kills, mutation, where) return { ItemId = id, Damage = damage, Kills = kills, Mutation = mutation, Where = where or "Placed" } end
local SNAP = {
	Run = { World = "Grasslands", Wave = 34, Started = W.Workspace:GetServerTimeNow() - 1510, Coop = false, Players = 1 },
	Luck = { Base = 12.4, Chain = 3, Total = 37.2, Parts = { { Key = "Die", Name = "Gold die", Mult = 12 }, { Key = "Index", Name = "Index", Mult = 1.03 } } },
	Coins = 48200, Ground = 1300, Kills = 6120, TeamKills = 6120, Bosses = 3, Damage = 3120000, TeamDamage = 3120000, Rolls = 412, Deaths = 1,
	Top = { item("TornadoJar", 1214000, 2140), item("GiantToaster", 821000, 1703, "Golden"), item("PopcornPot", 402000, 988) },
	Best = { ItemId = "TornadoJar", Chance = 4.2e14 },
	Pair = { ItemId = "TornadoJar", With = "GiantToaster", Damage = 262000 },
}
panel.Frame.Visible = true
C.Step(0.3)
W.Inside.Remotes.RunStats.OnClientEvent:Fire(SNAP)
C.Step(1)
shot("stats")
SNAP.Pair = { ItemId = "BossOnALeash", With = "MarbleFortress", Mutation = "Rainbow", Damage = 918e9 }
W.Inside.Remotes.RunStats.OnClientEvent:Fire(SNAP)
C.Step(1)
shot("stats-room")
panel.Frame.Visible = false

-- a placed one is tapped (o = its attributes)
local Folder = W.Workspace:FindFirstChild("Placed") or W.New("Folder")
Folder.Name, Folder.Parent = "Placed", W.Workspace
local function tap(id, o)
	for _, c in ipairs(Folder:GetChildren()) do c.Parent = nil end
	local it = Catalog.ById[id]
	local m = W.Shared("Util", "ItemModels").Build(it)
	m.Name = id
	for k, v in pairs({ ItemId = id, Owner = C.Me.UserId, PlacedId = id, Kind = it.Kind or "Turret", Category = it.Category, Health = 340, MaxHealth = 500, SellValue = 1200, Trait = "Sharp" }) do m:SetAttribute(k, v) end
	for k, v in pairs(o) do m:SetAttribute(k, v) end
	m:PivotTo(roblox.CFrame.new(-20, 3, -10))
	m.Parent = Folder
	C.Look(V3(-20, 9, 12), V3(-20, 3, -10))
	C.Step(0.1)
	C.Point(V3(-20, 4, -10))
	C.Click()
	C.Step(0.4)
	return m
end
tap("GiantToaster", { Kills = 214, DamageDealt = 1214000, DealtWith = "MarbleFortress|262000", Dps = 118 })
shot("card-room")
local jar = tap("TornadoJar", { Kills = 31, DamageDealt = 90400, Dps = 5.4e10 })
shot("card-none")
jar:SetAttribute("DealtWith", "GiantToaster|3100")
C.Step(0.5)
shot("card-grows")
for _, c in ipairs(Folder:GetChildren()) do c.Parent = nil end
C.Step(0.3)

-- the bag
local Inv = W.Require("InventoryController")
Inv:Start()
local function bag(...)
	local list = {}
	for i, id in ipairs({ ... }) do list[i] = { Uid = tostring(i), ItemId = id, Trait = i % 2 == 0 and "Sharp" or "Swift", SellValue = 120 * i * i } end
	W.Inside.Remotes.InventoryUpdate.OnClientEvent:Fire(list)
	C.Step(0.5)
end
for k, v in pairs({ InventoryCount = 12, InventoryMax = 30, TurretLimit = 4, StructureLimit = 4, TraitRerolls = 2 }) do C.Me:SetAttribute(k, v) end
local function rooms(...)
	local out = {}
	for _, kind in ipairs({ ... }) do
		local best
		for id in pairs(W.Shared("Data", "CastleRooms").Items) do
			local it = Catalog.ById[id]
			if it and W.Shared("Util", "RoomRules").Of(id) == kind and (not best or it.Chance < best.Chance) then best = it end
		end
		table.insert(out, best.Id)
	end
	return table.unpack(out)
end
bag("GiantToaster", "RockGoat", "GiantBathtub", "WeatherJar", "JackInTheBox", "SnowGlobe", "Copycat", "FlyingSaucer", rooms("Kitchen", "TarKettle"))
Inv.Toggle("Turret")
C.Step(0.8)
shot("bag-turrets")
Inv.Toggle("Structure")
C.Step(0.8)
shot("bag-two-rooms")
bag("GiantToaster", "RockGoat", "GiantBathtub", "WeatherJar", rooms("Kitchen", "Forge", "Windmill", "StormSpire", "Observatory", "WaterSpout", "IceHouse", "TarKettle"))
shot("bag-rooms")
fs.writeFile(process.args[1], serde.encode("json", shots))
