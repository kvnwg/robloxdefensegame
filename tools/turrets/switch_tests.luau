--!nocheck
-- switch_tests.luau: the change-over from the 88 old turrets to the new ones (GameConfig.NewTurrets; what goes with it:
-- docs/design-review/castle/SWITCH.md), with the game's own ItemCatalog, ProgressionService, PlacementService,
-- LeaderboardService and models outside Studio. Works whichever way the switch stands in the repo: every part loads the
-- game with it off or on. Run from the repo root:  lune run tools/turrets/switch_tests.luau
--   A. the item lists with the switch off and on, stand-ins, world exclusives, the TURRETS button's picture
--   B. a save made before it: bag, Index, mutations, rarest pull, rewards; twice; a new save; the switch off; off again
--   C. a checkpoint with old turrets standing on the ground, a roof, a wall's side and top, in every world
--   D. the rarest-pull board: items found again by their own number, old rows without a wrong name
--   E. which turrets are your best (Util.TurretPower: the hotbar, EQUIP BEST, SELL UNUSED), their tags, the trait Explosive
local serde = require("@lune/serde")
local L = require("../gadgets/loader")
local roblox, env, shared = L.roblox, L.env, L.shared
local V3, CF = roblox.Vector3.new, roblox.CFrame.new
local Instance = roblox.Instance

local pass, fail = 0, 0
local function check(cond, name, ...)
	if cond then pass += 1 return end
	fail += 1
	print("FAIL " .. string.format(name, ...))
end
local function deep(x)
	if type(x) ~= "table" then return x end
	local c = {}
	for k, v in pairs(x) do c[k] = deep(v) end
	return c
end
local function same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in pairs(a) do if not same(v, b[k]) then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end

---------------------------------------------------------------- a server with the switch off or on
-- (Lune's parts have a CFrame but no Position, its Attachments no WorldCFrame or WorldPosition; as in tools/castle/mount_tests.luau)
local function partPositions(src)
	for _, n in ipairs({ "hb", "PrimaryPart", "part", "q", "p", "src" }) do
		src = string.gsub(src, "%f[%w]" .. n .. "%.Position", n .. ".CFrame.Position")
	end
	src = string.gsub(src, "%f[%w](%w+)%.WorldCFrame", "(%1.Parent.CFrame * %1.CFrame)")
	return (string.gsub(src, "%f[%w](%w+)%.WorldPosition", "(%1.Parent.CFrame * %1.CFrame).Position"))
end
L.patch["PlacementRules.lua"], L.patch["FortressDeck.lua"] = partPositions, partPositions
roblox.implementMethod("Model", "GetBoundingBox", function(self) return self.PrimaryPart.CFrame, self.PrimaryPart.Size end)
-- (the loader's ScaleTo does nothing; here a turret has to stand at its real size)
L.patch["ItemModels.lua"] = function(src) return (string.gsub(src, "model:ScaleTo%(s%)", "SCALE(model, s)")) end
function env.SCALE(model, k)
	local at = model.PrimaryPart.CFrame
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local rel = at:ToObjectSpace(d.CFrame)
			d.Size, d.CFrame = d.Size * k, at * (rel - rel.Position + rel.Position * k)
		elseif d:IsA("Attachment") then
			d.CFrame = d.CFrame - d.CFrame.Position + d.CFrame.Position * k
		end
	end
end

local placedFolder = Instance.new("Folder")
local map = Instance.new("Folder")
env.workspace = {
	Terrain = {},
	FindFirstChild = function(_, n) return n == "Placed" and placedFolder or n == "Map" and map or nil end,
	GetServerTimeNow = function() return 100 end,
	Raycast = function(_, from, dir) -- flat ground at 0
		if dir.Y < 0 and from.Y >= 0 and from.Y + dir.Y <= 0 then return { Position = V3(from.X, 0, from.Z) } end
		return nil
	end,
	GetPartBoundsInBox = function() return {} end, -- (what is in the way is mount_tests' business)
}
env.RaycastParams = { new = function() return {} end }
env.OverlapParams = env.RaycastParams
env.Random = { new = function() return { NextNumber = function(_, a, b) return ((a or 0) + (b or 1)) / 2 end } end }
local quiet = setmetatable({}, { __index = function() return function() end end })
local runState = Instance.new("Folder")
runState:SetAttribute("State", "Intermission")
local board = { Attr = {}, SetAttribute = function(s, k, v) s.Attr[k] = v end }
local remote = setmetatable({}, { __index = function() return { FireClient = function() end, FireAllClients = function() end } end })
local RS = {
	Shared = shared,
	FindFirstChild = function(_, n) return n == "RunState" and runState or n == "Leaderboards" and board or nil end,
	WaitForChild = function(s, n) return n == "RunState" and runState or n == "Remotes" and remote or s[n] end,
}
local players, rows, guid = {}, {}, 0
local PLACE_LIMIT = 99 -- turrets a player may have standing
local services = {
	ReplicatedStorage = RS,
	Players = { GetPlayers = function() return players end, PlayerRemoving = { Connect = function() end },
		GetPlayerByUserId = function() return nil end, GetNameFromUserIdAsync = function(_, id) return "Player " .. id end },
	HttpService = { GenerateGUID = function() guid += 1 return "id-" .. guid end, JSONEncode = function(_, t) return serde.encode("json", t) end },
	RunService = { IsStudio = function() return false end },
	DataStoreService = { GetOrderedDataStore = function(_, name)
		rows[name] = rows[name] or {}
		return {
			SetAsync = function(_, key, value) rows[name][key] = value end,
			GetSortedAsync = function() return { GetCurrentPage = function()
				local out = {}
				for key, value in pairs(rows[name]) do table.insert(out, { key = key, value = value }) end
				return out
			end } end,
		}
	end },
}
env.game = { GetService = function(_, n) return services[n] or quiet end }
local later = {}
env.task = {
	wait = function() end, spawn = function() end, delay = function(_, f) table.insert(later, f) end,
	defer = function(f, ...) local a = { ... } table.insert(later, function() f(table.unpack(a)) end) end,
}
local function flush()
	for _ = 1, 20 do
		local now = later
		later = {}
		for _, f in ipairs(now) do f() end
	end
end

-- G = { Catalog, Config, Profile(d) -> player, Progression, Placement, Board }
local function game(on)
	L.reset()
	L.patch["Data/GameConfig.lua"] = function(src)
		local text, n = string.gsub(src, "\n\tNewTurrets = %a+,", "\n\tNewTurrets = " .. tostring(on) .. ",", 1)
		assert(n == 1, "GameConfig: no NewTurrets line")
		return text
	end
	table.clear(players)
	for _, m in ipairs(placedFolder:GetChildren()) do m:Destroy() end
	local G = { Catalog = L.requireInst(shared.Util.ItemCatalog), Config = L.requireInst(shared.Data.GameConfig) }
	G.Config.Castle.On = false -- (rolled walls and rooms, as the checkpoints of today have them: with castles see tools/castle/service_tests.luau)
	local profiles, runs, uid = {}, {}, 0
	local fakes = {
		DataService = { MockMode = false, BeforeRelease = {}, ProfileLoaded = { Event = { Connect = function() end } },
			GetData = function(_, p) return profiles[p] end },
		LuckService = { PlaceLimits = function() return PLACE_LIMIT, 99 end, WaveSlots = function() return 0 end },
		AugmentService = { Mult = function() return 1 end, Restore = function() end },
		RateLimit = function() return true end,
		RunPlayerService = {
			Get = function(_, p) return runs[p] end, Sync = function() end, AddCoins = function() end,
			AddItem = function(_, p, e)
				uid += 1
				local c = table.clone(e)
				c.Uid = "u" .. uid
				table.insert(runs[p].Inventory, c)
				return c
			end,
			RemoveItems = function(_, p, uids)
				for i, e in ipairs(runs[p].Inventory) do
					if e.Uid == uids[1] then return { table.remove(runs[p].Inventory, i) } end
				end
				return {}
			end,
		},
	}
	local function service(name, fix)
		local e = table.clone(env)
		e.script = { Parent = setmetatable({}, { __index = function(_, k) return { Fake = fakes[k] or quiet } end }) }
		e.require = function(x) if x.Fake then return x.Fake end return L.requireInst(x) end
		e.TEST_FOLDER = placedFolder
		e.print = function() end
		local src = L.fs.readFile("src/ServerScriptService/Services/" .. name .. ".lua")
		local out = L.luau.load(fix and fix(src) or src, { debugName = name, environment = e })()
		fakes[name] = out
		return out
	end
	G.Placement = service("PlacementService", function(src)
		local text, n = string.gsub(src, "\nlocal folder\n", "\nlocal folder = TEST_FOLDER\n", 1)
		assert(n == 1, "PlacementService: no 'local folder' line")
		return partPositions(text)
	end)
	G.Progression = service("ProgressionService")
	G.Progression.Send = function() end
	G.Board = service("LeaderboardService")
	G.Board:Init()
	function G.Profile(d)
		local p = { Name = "Tester", DisplayName = "Tester", UserId = 7, Parent = true, Attr = { InventoryMax = 99 } }
		function p:SetAttribute(k, v) self.Attr[k] = v end
		function p:GetAttribute(k) return self.Attr[k] end
		profiles[p], runs[p] = d, { Inventory = {} }
		table.insert(players, p)
		return p, runs[p]
	end
	-- what a join does with a save (ProgressionService's onLoaded, the parts that touch items)
	function G.Join(p)
		G.Progression:MigrateRemovedItems(p)
		G.Progression:CheckIndex(p)
	end
	return G
end

---------------------------------------------------------------- A. the lists
local function split(C)
	local old, new = {}, {}
	for _, it in ipairs(C.All) do
		if it.Category == "Turret" then table.insert(it.Act and new or old, it) end
	end
	return old, new
end
local OLD, NEW = {}, {} -- ids
local CHANCE = {}
do
	local C = game(false).Catalog
	local old, new = split(C)
	check(#old == 88 and #new == 0, "off: %d old and %d new turrets roll", #old, #new)
	check(next(C.Old) == nil and C.StandIn("PebbleShooter", 1) == nil, "off: nothing is out")
	for _, it in ipairs(old) do OLD[it.Id], CHANCE[it.Id] = true, it.Chance end
	local known = 0
	for _, it in ipairs(C.Everything) do if it.Act then known += 1 check(C.Get(it.Id) == it, "off: the admin can give %s", it.Id) end end
	check(known >= 40, "off: %d new ones known", known)
	check(L.requireInst(shared.Data.RollPresentation).Bar.TurretsModel == "PebbleShooter", "off: the button's picture")

	C = game(true).Catalog
	old, new = split(C)
	check(#old == 0 and #new == known, "on: %d old and %d new turrets roll", #old, #new)
	for _, it in ipairs(new) do NEW[it.Id] = true end
	local out = 0
	for id in pairs(C.Old) do out += 1 check(OLD[id] and C.Get(id) == nil, "on: %s is out", id) end
	check(out == 88, "on: %d are out", out)
	for _, it in ipairs(C.Everything) do check(not OLD[it.Id], "on: %s isn't in the admin's list", it.Id) end
	local button = C.Get(L.requireInst(shared.Data.RollPresentation).Bar.TurretsModel)
	check(button and button.Act, "on: the button's picture is a turret of the game")
	for w = 0, 8 do
		local nearest = {}
		for id in pairs(OLD) do
			local s = C.StandIn(id, w)
			check(s and NEW[s.Id] and (s.World == nil or s.World == w), "on: %s in world %d becomes %s", id, w, s and s.Id)
			for _, it in ipairs(new) do
				if s and (it.World == nil or it.World == w) and math.abs(math.log(it.Chance / CHANCE[id])) < math.abs(math.log(s.Chance / CHANCE[id])) - 1e-9 then nearest[id] = it.Id end
			end
		end
		check(next(nearest) == nil, "on: world %d: something nearer than its stand-in: %s", w, tostring(next(nearest)))
	end
	check(C.StandIn("StoneKeep", 1) == nil and C.StandIn("NoSuchItem", 1) == nil and C.StandIn("RockGoat", 1) == nil and C.StandIn(nil, 1) == nil,
		"on: only old turrets have a stand-in")
	for w = 1, 5 do
		local n = 0
		for _, it in ipairs(new) do if it.World == w then n += 1 end end
		check(n >= 1, "on: world %d has %d turrets of its own", w, n)
	end
end

---------------------------------------------------------------- B. saves
-- a save from before the switch: everything rolled once or more, all of it in a bag, an old turret as the rarest pull
local function oldSave(version)
	local d = { RemovedItemsVersion = version, IndexLuckMult = 1, Stats = { RarestPullId = "TheLastShot", RarestPullN = CHANCE.TheLastShot },
		Index = { Items = { StoneKeep = 4, ClayBrickWall = 1, GraniteKeep = 2 }, Mutations = { Golden = 9 }, Traits = { Swift = 9 },
			ClaimedRewards = { Turrets = true, World3 = true }, ItemMutations = { Golden = { StoneKeep = 1 }, Void = {} } },
		Checkpoints = { ["1"] = { Wave = 50, Peak = 50, Inventory = { { ItemId = "StoneKeep", Trait = "Sturdy", SellValue = 23 } }, Placed = {} },
			["4"] = { Wave = 25, Inventory = {}, Placed = {} } } }
	for id in pairs(OLD) do
		d.Index.Items[id] = 1
		d.Index.ItemMutations.Golden[id], d.Index.ItemMutations.Void[id] = 2, 1
		table.insert(d.Checkpoints["1"].Inventory, 1, { ItemId = id, Mutation = "Golden", Trait = "Sharp", SellValue = 5 })
		table.insert(d.Checkpoints["1"].Placed, { ItemId = id, Trait = "Sharp", X = 0, Z = 0 })
		table.insert(d.Checkpoints["4"].Inventory, { ItemId = id })
	end
	return d
end
local function oldIds(t, found)
	found = found or {}
	for k, v in pairs(t) do
		if OLD[k] then table.insert(found, k) end
		if type(v) == "table" then oldIds(v, found) elseif OLD[v] then table.insert(found, v) end
	end
	return found
end
do
	-- the switch off: not a thing changes
	local G = game(false)
	local d = oldSave(2)
	local was = deep(d)
	G.Join((G.Profile(d)))
	was.IndexLuckMult = d.IndexLuckMult -- (worked out from the claimed rewards on every load)
	check(same(d, was), "off: a save changed")
	check(math.abs(d.IndexLuckMult - 1.1 * 1.05) < 1e-9, "off: Index Luck %f", d.IndexLuckMult)

	-- on: the old ones go, everything else stays
	G = game(true)
	local C = G.Catalog
	for _, version in ipairs({ 0, 1, 2 }) do
		d = oldSave(version)
		d.Index.Items.PaperLantern = version == 0 and 3 or nil -- (gone since version 1)
		local placed = deep(d.Checkpoints["1"].Placed)
		local p = G.Profile(d)
		G.Join(p)
		check(d.RemovedItemsVersion == 3, "on: version %d", d.RemovedItemsVersion)
		check(same(d.Checkpoints["1"].Placed, placed), "on: the placed list keeps its places (hosts are named by place)")
		d.Checkpoints["1"].Placed = {}
		local left = oldIds(d)
		check(#left == 0, "on: %d old ones left in the save: %s", #left, tostring(left[1]))
		check(same(d.Index.Items, { StoneKeep = 4, ClayBrickWall = 1, GraniteKeep = 2 }), "on: the Index keeps what is in the game")
		check(same(d.Index.ItemMutations, { Golden = { StoneKeep = 1 }, Void = {} }), "on: the mutation pages too")
		check(#d.Checkpoints["1"].Inventory == 1 and d.Checkpoints["1"].Inventory[1].ItemId == "StoneKeep" and #d.Checkpoints["4"].Inventory == 0, "on: the bags")
		check(d.Checkpoints["1"].Wave == 50 and d.Checkpoints["1"].Peak == 50, "on: the waves")
		check(d.Stats.RarestPullId == "GraniteKeep" and d.Stats.RarestPullN == C.Get("GraniteKeep").Chance, "on: the rarest pull is %s", d.Stats.RarestPullId)
		check(same(d.Index.ClaimedRewards, { Turrets = true, World3 = true }) and math.abs(d.IndexLuckMult - 1.1 * 1.05) < 1e-9,
			"on: rewards already earned stay (Luck x%f)", d.IndexLuckMult)
		local once = deep(d)
		G.Join(p)
		check(same(d, once), "on: a second time changes nothing")
	end

	-- a rarest pull that is still in the game stays; one with nothing left in the Index is empty
	d = oldSave(2)
	d.Stats = { RarestPullId = "GraniteKeep", RarestPullN = 123 }
	G.Join((G.Profile(d)))
	check(same(d.Stats, { RarestPullId = "GraniteKeep", RarestPullN = 123 }), "on: a structure's record stays")
	d = oldSave(2)
	d.Index.Items = { PebbleShooter = 1 }
	G.Join((G.Profile(d)))
	check(same(d.Stats, { RarestPullId = "", RarestPullN = 0 }), "on: nothing left to be the rarest")

	-- a save from after the switch, a new player's, and odd ones
	local new = { RemovedItemsVersion = 3, IndexLuckMult = 1, Stats = { RarestPullId = "DiscoBall", RarestPullN = 1e6 },
		Index = { Items = { DiscoBall = 1, RockGoat = 3 }, Mutations = {}, Traits = {}, ClaimedRewards = {}, ItemMutations = { Golden = { RockGoat = 1 } } },
		Checkpoints = { ["1"] = { Wave = 25, Inventory = { { ItemId = "RockGoat" } }, Placed = { { ItemId = "DiscoBall", X = 0, Z = 0 } } } } }
	for _, version in ipairs({ 0, 3 }) do
		d = deep(new)
		d.RemovedItemsVersion = version
		G.Join((G.Profile(d)))
		check(same(d, new), "on: a new save (version %d) changed", version)
	end
	d = { Stats = {}, Index = { Items = {}, Mutations = {}, Traits = {}, ClaimedRewards = {} }, Checkpoints = {} }
	G.Join((G.Profile(d)))
	check(d.RemovedItemsVersion == 3 and next(d.Index.Items) == nil, "on: a save without anything")

	-- switched off again: saves from in between load and lose nothing
	G = game(false)
	d = deep(new)
	G.Join((G.Profile(d)))
	check(same(d, new), "off again: a new save changed")
end

---------------------------------------------------------------- C. a checkpoint
do
	-- four turrets of every old kind on and beside a room and a wall, saved by the game of today
	local G = game(false)
	local C = G.Catalog
	local saves = {}
	local function build(id)
		local p, run = G.Profile({ Stats = {}, Index = { Items = {} }, Checkpoints = {} })
		local function place(itemId, spec)
			table.insert(run.Inventory, { ItemId = itemId, Uid = "x", SellValue = 11, Trait = OLD[itemId] and "Sharp" or nil, Mutation = OLD[itemId] and "Golden" or nil })
			local ok, why = G.Placement:Place(p, "x", spec)
			table.clear(run.Inventory)
			flush()
			return ok, why
		end
		check(place("StoneKeep", { X = 0, Z = 0, Rotation = 0 }) and place("ClayBrickWall", { X = 60, Z = 0, Rotation = 90 }), "%s: a room and a wall", id)
		local host = {}
		for _, o in pairs(G.Placement:GetAll()) do host[o.Item.Id] = o end
		local spots = {
			{ X = -40, Z = 20, Rotation = 45 },
			{ HostId = host.StoneKeep.Id, Slot = "Slot_Roof_1" },
			{ HostId = host.StoneKeep.Id, Mount = { Face = "+Z", U = 0, V = 6 } },
			{ HostId = host.ClayBrickWall.Id, Mount = { Face = "Top", U = 0, V = 0 } },
		}
		local n = 0
		for _, spec in ipairs(spots) do if place(id, spec) then n += 1 end end
		local list = G.Placement:Serialize(p)
		for _, o in pairs(G.Placement:GetAll()) do if not o.Host then G.Placement:Remove(o, false) end end
		flush()
		check(#list == n + 2 and n >= 3, "%s: %d turrets stood, %d saved", id, n, #list - 2)
		return list, n
	end
	for id in pairs(OLD) do saves[id] = { build(id) } end

	G = game(true)
	C = G.Catalog
	local stood, bagged, kept = 0, 0, 0
	for id, save in pairs(saves) do
		for _, world in ipairs({ 1, 4 }) do
			local list, n = save[1], save[2]
			local before = deep(list)
			local bag = { { ItemId = id, Trait = "Sharp" }, { ItemId = "ClayBrickWall" }, { ItemId = "RockGoat" }, { ItemId = "NoSuchItem" } }
			local p, run = G.Profile({ Stats = {}, Index = { Items = {} }, Checkpoints = { [tostring(world)] = { Wave = 25, Inventory = bag, Placed = list } } })
			local ok, wave = pcall(G.Progression.RestoreCheckpoint, G.Progression, p, world)
			flush()
			check(ok and wave == 25, "%s: the run goes on (%s)", id, tostring(wave))
			check(same(list, before), "%s: the save itself is left alone", id)
			local want = C.StandIn(id, world)
			local up, spots, mounts = 0, 0, 0
			for _, o in pairs(G.Placement:GetAll()) do
				if o.Category == "Turret" then
					up += 1
					check(o.Item == want and o.Entry.ItemId == want.Id and o.Entry.Act == nil, "%s became %s", id, o.Item.Id)
					check(o.Entry.Trait == "Sharp" and o.Entry.Mutation == "Golden" and o.Entry.SellValue == 11, "%s keeps its trait and mutation", id)
					if o.Host then mounts += 1 end
					for _, e in ipairs(before) do
						if OLD[e.ItemId] and (e.Slot or "") == (o.Slot or "") and (e.Host and before[e.Host].ItemId) == (o.Host and o.Host.Item.Id)
							and (e.Host or math.abs(e.X - o.CFrame.X) + math.abs(e.Z - o.CFrame.Z) < 0.05) then spots += 1 break end
					end
				end
			end
			local inBag, other = 0, 0
			for _, e in ipairs(run.Inventory) do
				check(not OLD[e.ItemId], "%s in the bag", e.ItemId)
				if e.ItemId == want.Id and e.Trait == "Sharp" then inBag += 1 else other += 1 end
			end
			check(up + inBag == n and spots == up, "%s in world %d: %d stand (%d where they were), %d in the bag, of %d", id, world, up, spots, inBag, n)
			check(other == 2, "%s: %d other items in the bag", id, other)
			check(#(G.Placement:FloatingTurrets(false) or {}) == 0, "%s: nothing floats", id)
			stood, bagged, kept = stood + up, bagged + inBag, kept + n
			-- saved again: no old turret left, and it loads just the same
			local again = G.Placement:Serialize(p)
			check(#oldIds(again) == 0 and #again == up + 2, "%s: saved again with %d old ones", id, #oldIds(again))
			for _, o in pairs(G.Placement:GetAll()) do if not o.Host then G.Placement:Remove(o, false) end end
			flush()
			table.clear(run.Inventory)
			G.Placement:Restore(p, again, world)
			flush()
			local m = 0
			for _, o in pairs(G.Placement:GetAll()) do if o.Category == "Turret" then m += 1 end end
			check(m == up and #run.Inventory == 0, "%s: %d of %d back the second time", id, m, up)
			for _, o in pairs(G.Placement:GetAll()) do if not o.Host then G.Placement:Remove(o, false) end end
			flush()
			table.clear(players)
		end
	end
	print(("checkpoints: %d old turrets came back as new ones: %d where they stood, %d into the bag"):format(kept, stood, bagged))
end

---------------------------------------------------------------- D. the rarest-pull board
do
	local rowsOf = function() return rows["LB_RarestPull_v1"] end
	local shown = function() return serde.decode("json", board.Attr.RarestPull) end
	for _, on in ipairs({ false, true }) do
		local G = game(on)
		local C, PC = G.Catalog, L.requireInst(shared.Util.PullCode)
		for _, it in ipairs(C.All) do
			local v = PC.Encode(it.Id, it.Chance)
			check(PC.Decode(v, C.All) == it and v == math.floor(v) and v > 0 and v < 2 ^ 53, "board (%s): %s reads as itself", tostring(on), it.Id)
			-- a row of before ends in its place in that day's list, at most 206 (D30)
			check(PC.IdCode(it.Id) > 206, "board: %s's number could be an old row's place", it.Id)
			for _, place in ipairs({ 0, 57, 206 }) do
				local item, n = PC.Decode(math.floor(v / 1000) * 1000 + place, C.All)
				check(item == nil and math.abs(n / it.Chance - 1) < 0.06, "board (%s): an old row of 1 in %g names %s", tostring(on), it.Chance, item and item.Id)
			end
		end
		check(PC.Encode("", 0) == 0 and PC.Encode(nil, nil) == 0, "board: no pull is 0")
	end
	-- rows sort by odds
	local PC = L.requireInst(shared.Util.PullCode)
	check(PC.Encode("StoneKeep", 85) < PC.Encode("PebbleShooter", 90) and PC.Encode("A", 1e15) < PC.Encode("B", 1.01e15), "board: rarer is higher")

	-- three rows from today's game, then the switch: one player is here, one is away, one row is of an even older day
	local G = game(false)
	G.Profile({ Stats = { RarestPullId = "TheLastShot", RarestPullN = CHANCE.TheLastShot } })
	G.Board:WriteAll()
	G.Board:Refresh()
	check(shown()[1].Sub == G.Catalog.Get("TheLastShot").Name and shown()[1].Tier == "Infinite", "off: the board names it")
	rowsOf()["8"] = PC.Encode("KrakenCannon", CHANCE.KrakenCannon)
	rowsOf()["9"] = math.floor(math.log10(CHANCE.MagmaMortar) * 1000) * 1000 + 61
	G = game(true)
	local p = G.Profile(oldSave(2))
	G.Join(p)
	G.Board:Refresh()
	local list = {}
	for _, e in ipairs(shown()) do list[e.UserId] = e end
	check(list[7].Sub == G.Catalog.Get("GraniteKeep").Name, "on: the player who is here shows %s", tostring(list[7].Sub))
	check(list[8] and list[8].Sub == nil and list[8].Tier == "Mythic" and list[8].Text == "1 in 100B", "on: an old turret's row: %s, %s", tostring(list[8].Text), tostring(list[8].Sub))
	check(list[9] and list[9].Sub == nil and list[9].Tier == "Legendary" and list[9].Text == "1 in 4M", "on: an old row: %s, %s", tostring(list[9].Text), tostring(list[9].Sub))
	G.Board:WriteAll()
	check(rowsOf()["7"] == PC.Encode("GraniteKeep", G.Catalog.Get("GraniteKeep").Chance), "on: their row is written anew")
end

---------------------------------------------------------------- E. the best of a bag
do
	local G = game(true)
	local C = G.Catalog
	local TP, IS = L.requireInst(shared.Util.TurretPower), L.requireInst(shared.Util.ItemStats)
	local Traits, Mutations = L.requireInst(shared.Data.Traits), L.requireInst(shared.Data.Mutations)
	local Odds = L.requireInst(shared.Util.RollOdds)
	local list = {}
	for _, it in ipairs(C.All) do if it.Category == "Turret" then table.insert(list, it) end end
	table.sort(list, function(a, b) return a.Chance < b.Chance end)
	local before = 0
	for _, it in ipairs(list) do
		local power, dps = TP.Power(it)
		check(TP.Crowd(it) == 1 and power == dps and math.abs(dps / (it.Stats.Damage * it.Stats.FireRate) - 1) < 1e-9, "%s: ranked by its DPS alone", it.Id)
		check(power > before, "%s (1 in %g) ranks above every commoner one", it.Id, it.Chance)
		before = power
		local tag, q = TP.Tag(it)
		check(q ~= nil and tag == q.Label and #tag > 0 and not q.Counted, "%s: its tag '%s' has no crowd factor", it.Id, tag)
		check(math.abs(TP.Power(it, "Golden") / power - 2) < 1e-9 and math.abs(TP.Power(it, nil, "Sharp") / power - 1.25) < 1e-9, "%s: Golden x2, Sharp x1.25", it.Id)
		-- the trait Explosive
		local st = IS.Compute(it, nil, "Explosive")
		check(st.Blast == 1.3 and IS.Compute(it).Blast == 1 and math.abs(TP.Power(it, nil, "Explosive") / power - 1.1) < 1e-9, "%s: Explosive x1.1, blasts 1.3 as wide", it.Id)
	end
	local said = Traits.ById.Explosive.Act.Description
	check(Traits.DescriptionFor(Traits.ById.Explosive, list[1]) == said and said ~= Traits.ById.Explosive.Description, "a new turret's Explosive text")
	check(Traits.DescriptionFor(Traits.ById.Explosive) == Traits.ById.Explosive.Description, "the plain text without an item")
	local shown = serde.encode("json", Odds.TraitProbs("Turret"))
	check(shown:find("reach 30%% wider") ~= nil and not shown:find("splash radius"), "the odds list says the new text")

	-- a full bag: the three best by DPS x mutation x trait are the ones it puts up, whatever they do
	local rng = 7
	local function rnd(n) rng = (rng * 16807) % 2147483647 return rng % n + 1 end
	for round = 1, 12 do
		local p, run = G.Profile({ Stats = {}, Index = { Items = {} }, Checkpoints = {} })
		p.Character = nil
		local want = {}
		for i = 1, 14 do
			local it = list[rnd(#list)]
			local mut = rnd(4) == 1 and Mutations.List[rnd(#Mutations.List)].Id or nil
			local trait = rnd(2) == 1 and "Sharp" or nil
			run.Inventory[i] = { ItemId = it.Id, Mutation = mut, Trait = trait, Uid = "b" .. i, SellValue = 1 }
			want[i] = TP.Power(it, mut, trait)
		end
		table.sort(want, function(a, b) return a > b end)
		PLACE_LIMIT = 3
		local ok, said2 = G.Placement:EquipBest(p)
		flush()
		local got = {}
		for _, o in pairs(G.Placement:GetAll()) do table.insert(got, (TP.Power(o.Item, o.Entry.Mutation, o.Entry.Trait))) end
		table.sort(got, function(a, b) return a > b end)
		check(ok and #got == 3 and got[1] == want[1] and got[2] == want[2] and got[3] == want[3], "round %d: EQUIP BEST put up the best 3 (%d, %s)", round, #got, tostring(said2))
		-- again: nothing better in the bag. A turret that has grown isn't swapped for one a little better on its card
		check(G.Placement:EquipBest(p) == false, "round %d: and leaves them there", round)
		if round == 1 then
			local weakest
			for _, o in pairs(G.Placement:GetAll()) do if not weakest or TP.Power(o.Item, o.Entry.Mutation, o.Entry.Trait) < TP.Power(weakest.Item, weakest.Entry.Mutation, weakest.Entry.Trait) then weakest = o end end
			local pw = TP.Power(weakest.Item, weakest.Entry.Mutation, weakest.Entry.Trait)
			weakest.Model:SetAttribute("DpsFactor", 0.8)
			check(TP.Placed(weakest.Item, weakest.Model) == pw, "a young grower counts as its card")
			weakest.Model:SetAttribute("DpsFactor", 1.25)
			check(math.abs(TP.Placed(weakest.Item, weakest.Model) / pw - 1.25) < 1e-9, "a grown one with what it has grown to")
		end
		for _, o in pairs(G.Placement:GetAll()) do G.Placement:Remove(o, false) end
		flush()
		table.clear(players)
	end
end

print(("%d passed, %d failed"):format(pass, fail))
if fail > 0 then require("@lune/process").exit(1) end
