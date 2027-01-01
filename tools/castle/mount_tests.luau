--!nocheck
-- mount_tests.luau: unit tests for the free turret mounts (user request 2026-12-31, "let turrets stick to sides of
-- walls"; GameConfig.Placement.Mounts), outside Studio. Run from the repo root:
--   lune run tools/castle/mount_tests.luau
-- They load the real modules (Util.MountMath, PlacementRules, ItemModels and the PlacementService) into a small fake
-- world: a Placed folder whose hitboxes can be looked up as boxes, and a flat ground with an optional hill.
--   A. MountMath: every side, the grid, the edges, the height on low and high walls, bad numbers, rays
--   B. MountPlacement: sizes Common to Infinite, a turned host, doors and ways through, neighbours, ground, bad input
--   C. fortresses: rooms standing, fallen and cut down to the deck, towers, roofs
--   D. brackets: at most 8 parts, nothing solid, where they sit
--   E. the server: place, slots and mounts together, swap, move, fall, a fallen room, decks, save and load, removal
--   F. the build preview: BuildGhost, and BuildController's lookAt and evaluate cut out of the file by their text (if a cut
--      fails, the code moved: update the markers)
local L = require("../gadgets/loader")
local roblox, env, requireInst, shared = L.roblox, L.env, L.requireInst, L.shared
local V3, CF = roblox.Vector3.new, roblox.CFrame.new
local Instance, Enum = roblox.Instance, roblox.Enum

local pass, fail = 0, 0
local function check(name, cond, detail)
	if cond then
		pass += 1
	else
		fail += 1
		print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or ""))
	end
end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-3) end
local function v(p) return string.format("%.2f, %.2f, %.2f", p.X, p.Y, p.Z) end

---------------------------------------------------------------- the fake world
-- (the loader's stub pivots a model without a PrimaryPart, a bracket, from the origin: right for the one time it is moved)
roblox.implementMethod("Model", "GetBoundingBox", function(self) return self.PrimaryPart.CFrame, self.PrimaryPart.Size end)

-- (Lune's parts have a CFrame but no Position, its Attachments no WorldCFrame or WorldPosition)
local function partPositions(src)
	for _, n in ipairs({ "hb", "PrimaryPart", "part", "q", "p", "src" }) do
		src = string.gsub(src, "%f[%w]" .. n .. "%.Position", n .. ".CFrame.Position")
	end
	src = string.gsub(src, "%f[%w](%w+)%.WorldCFrame", "(%1.Parent.CFrame * %1.CFrame)")
	return (string.gsub(src, "%f[%w](%w+)%.WorldPosition", "(%1.Parent.CFrame * %1.CFrame).Position"))
end
L.patch["PlacementRules.lua"], L.patch["FortressDeck.lua"] = partPositions, partPositions

local placedFolder = Instance.new("Folder")
placedFolder.Name = "Placed"
local map = Instance.new("Folder")
map.Name = "Map"
local gates = Instance.new("Folder")
gates.Name = "Gates"
gates.Parent = map
local ground = function() return 0 end

-- two upright boxes (each turned round Y only) overlap?
local function boxesMeet(cfA, sA, cfB, sB)
	if math.abs(cfA.Y - cfB.Y) >= (sA.Y + sB.Y) / 2 then return false end
	local d = cfB.Position - cfA.Position
	local ax, az, bx, bz = cfA.RightVector, cfA.LookVector, cfB.RightVector, cfB.LookVector
	for _, axis in ipairs({ ax, az, bx, bz }) do
		local ra = sA.X / 2 * math.abs(ax:Dot(axis)) + sA.Z / 2 * math.abs(az:Dot(axis))
		local rb = sB.X / 2 * math.abs(bx:Dot(axis)) + sB.Z / 2 * math.abs(bz:Dot(axis))
		if math.abs(d.X * axis.X + d.Z * axis.Z) >= ra + rb then return false end
	end
	return true
end
local world = {
	Terrain = {},
	FindFirstChild = function(_, n) return n == "Placed" and placedFolder or n == "Map" and map or nil end,
	GetServerTimeNow = function() return 100 end,
	Raycast = function(_, origin, dir)
		local y = ground(origin.X, origin.Z)
		if dir.Y < 0 and origin.Y >= y and origin.Y + dir.Y <= y then return { Position = V3(origin.X, y, origin.Z) } end
		return nil
	end,
	GetPartBoundsInBox = function(_, cf, size)
		local list = {}
		for _, m in ipairs(placedFolder:GetChildren()) do
			local p = m:IsA("Model") and m.PrimaryPart
			if p and boxesMeet(cf, size, p.CFrame, p.Size) then table.insert(list, p) end
		end
		for _, p in ipairs(gates:GetChildren()) do
			if boxesMeet(cf, size, p.CFrame, p.Size) then table.insert(list, p) end
		end
		return list
	end,
}
env.workspace = world
env.RaycastParams = { new = function() return {} end }
env.OverlapParams = env.RaycastParams
env.Random = env.Random or { new = function(seed)
	local r = seed % 233280
	return { NextNumber = function(_, a, b)
		r = (r * 9301 + 49297) % 233280
		return (a or 0) + ((b or 1) - (a or 0)) * r / 233280
	end }
end }

-- services and the game's own helpers the modules ask for
local runState = Instance.new("Folder")
runState.Name = "RunState"
runState:SetAttribute("State", "Intermission")
local remote = setmetatable({}, { __index = function() return { FireClient = function() end, FireAllClients = function() end } end })
local RS = {
	Shared = shared,
	FindFirstChild = function(s, n) return n == "RunState" and runState or nil end,
	WaitForChild = function(s, n) return n == "RunState" and runState or n == "Remotes" and remote or s[n] end,
}
local guid = 0
local services = {
	ReplicatedStorage = RS,
	Players = { GetPlayers = function() return {} end },
	HttpService = { GenerateGUID = function() guid += 1 return "id-" .. guid end },
	RunService = { IsStudio = function() return false end },
}
env.game = { GetService = function(_, n) return services[n] or setmetatable({}, { __index = function() return function() end end }) end }
-- what the code puts off runs when flush() says so
local later = {}
env.task = {
	wait = function() end, spawn = function(f, ...) if type(f) == "function" then f(...) end end,
	defer = function(f, ...) local a = { ... } table.insert(later, function() f(table.unpack(a)) end) end,
	delay = function(_, f) table.insert(later, f) end,
}
local function flush()
	for _ = 1, 20 do
		if #later == 0 then return end
		local now = later
		later = {}
		for _, f in ipairs(now) do f() end
	end
end

local GameConfig = requireInst(shared.Data.GameConfig)
GameConfig.Castle.On, GameConfig.Combos = false, false -- (rolled walls and rooms: with castles they are no longer placed, rolled_tests.luau)
local ItemCatalog = requireInst(shared.Util.ItemCatalog)
local ItemModels = requireInst(shared.Util.ItemModels)
local MM = requireInst(shared.Util.MountMath)
local PR = requireInst(shared.Util.PlacementRules)
local M = GameConfig.Placement.Mounts

-- one turret a rarity tier
local turrets, TIERS = {}, { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Celestial", "Cosmic", "Infinite" }
for _, it in ipairs(ItemCatalog.All) do
	if it.Category == "Turret" and (not turrets[it.Rarity] or not table.find(turrets[it.Rarity].Mounts, "Wall")) then turrets[it.Rarity] = it end
end
for i = 2, #TIERS do turrets[TIERS[i]] = turrets[TIERS[i]] or turrets[TIERS[i - 1]] end -- (a tier no turret has been built for yet)
local small, big = turrets.Common, turrets.Infinite
local function item(id) return ItemCatalog.ById[id] or error("no item " .. id) end
local function firstOf(kind, rarity, fortress)
	for _, it in ipairs(ItemCatalog.All) do
		if it.Kind == kind and (not rarity or it.Rarity == rarity) and (it.Fortress ~= nil) == (fortress == true) then return it end
	end
	error("no " .. kind .. " " .. tostring(rarity))
end

-- puts a model in the world as the server does (attributes only as far as the rules read them)
local nextId = 0
local function put(it, x, z, rot, floorY)
	local m = ItemModels.Build(it)
	local size = m.PrimaryPart.Size
	m:PivotTo(CF(x, (floorY or 0) + size.Y / 2, z) * roblox.CFrame.Angles(0, math.rad(rot or 0), 0))
	nextId += 1
	m:SetAttribute("ItemId", it.Id)
	m:SetAttribute("Category", it.Category)
	m:SetAttribute("Kind", it.Kind)
	m:SetAttribute("PlacedId", "t" .. nextId)
	if it.Fortress then
		m:SetAttribute("Fortress", true)
		m:SetAttribute("Deck", it.Fortress.Deck)
	end
	m.Parent = placedFolder
	return m
end
local function clear()
	for _, m in ipairs(placedFolder:GetChildren()) do m:Destroy() end
	gates:ClearAllChildren()
	ground = function() return 0 end
end

---------------------------------------------------------------- A. MountMath
local FACES = { "+X", "-X", "+Z", "-Z" }
local OUT = { ["+X"] = V3(1, 0, 0), ["-X"] = V3(-1, 0, 0), ["+Z"] = V3(0, 0, 1), ["-Z"] = V3(0, 0, -1) }
do
	local wall = { X = 16, Y = 12, Z = 6, Mode = "All", Inset = 0 }
	for _, f in ipairs(FACES) do
		local along = (f == "+X" or f == "-X") and 6 or 16
		local m = MM.Fit(wall, 4, { Face = f, U = 100, V = 100 })
		check("A side " .. f .. " stops at its edge", m.U <= (along - 4) / 2 and m.U > (along - 4) / 2 - 1.01 and m.V == 12, m.U .. " " .. m.V)
		local n = MM.Fit(wall, 4, { Face = f, U = -100, V = -100 })
		check("A side " .. f .. " lowest is MinHeight", n.U == -m.U and n.V == M.MinHeight, n.U .. " " .. n.V)
		local g = MM.Fit(wall, 4, { Face = f, U = 0.4, V = 7.6 })
		check("A side " .. f .. " sits on the grid", g.U == 0 and g.V == 8)
		check("A side " .. f .. " fits what it fitted", MM.Same(MM.Fit(wall, 4, g), g) and MM.Same(MM.Fit(wall, 4, m), m))
		-- the turret's middle, half its width out from the wall
		local x, y, z, off = MM.Spot(wall, g, 4, 5)
		local want = OUT[f] * ((along == 6 and 8 or 3) + 2)
		check("A side " .. f .. " starts at the wall", near(x, want.X) and near(z, want.Z) and y == 8 and off == 0, x .. " " .. z)
		-- it looks away from the wall
		local look = roblox.CFrame.Angles(0, math.rad(MM.Yaw(f)), 0).LookVector
		check("A side " .. f .. " looks out", look:Dot(OUT[f]) > 0.999, v(look))
	end
	local low = { X = 12, Y = 4, Z = 3, Mode = "All", Inset = 0 }
	check("A a low wall: as high as fits", MM.Fit(low, 4, { Face = "-Z", U = 0, V = 1 }).V == 4)
	check("A too wide for the side: in its middle", MM.Fit(low, 10.4, { Face = "+X", U = 3, V = 4 }).U == 0)
	local top = MM.Fit({ X = 20, Y = 9, Z = 20, Mode = "All", Inset = 1.6 }, 4, { Face = "Top", U = 50, V = -50 })
	check("A a top keeps its rim free", top.U == 6 and top.V == -6, top.U .. " " .. top.V)
	local r, why = MM.Fit({ X = 20, Y = 9, Z = 20, Mode = "Top" }, 4, { Face = "+X", U = 0, V = 5 })
	check("A a platform has no sides", r == nil and why == "Turrets only go on top of this", why)

	for name, bad in pairs({ none = false, text = "x", face = { Face = "Up", U = 0, V = 0 }, noU = { Face = "Top", V = 0 },
		nan = { Face = "Top", U = 0 / 0, V = 0 }, inf = { Face = "+X", U = math.huge, V = 0 }, minus = { Face = "+X", U = 0, V = -math.huge },
		str = { Face = "+X", U = "1", V = 0 }, tab = { Face = {}, U = 0, V = 0 }, far = { Face = "+X", U = 1e9, V = 0 } }) do
		check("A bad input: " .. name, MM.Clean(bad) == nil)
	end
	local clean = MM.Clean({ Face = "Top", U = 1, V = 2, Junk = {} })
	check("A Clean keeps only the mount", clean.Face == "Top" and clean.U == 1 and clean.V == 2 and clean.Junk == nil)

	-- pointing at it
	for _, f in ipairs(FACES) do
		local n = OUT[f]
		local p = V3(n.X * 8, 7, n.Z * 3)
		local m = MM.At(wall, 4, p.X, p.Y, p.Z, n.X, 0, n.Z)
		check("A pointing at " .. f, m and m.Face == f and m.V == 7 and m.U == 0)
	end
	check("A pointing at the top", MM.At(wall, 4, 3, 12, 0, 0, 1, 0).Face == "Top")
	check("A pointing at the underside", MM.At(wall, 4, 3, 0, 0, 0, -1, 0) == nil)
	local t, nx, ny, nz = MM.Hit(wall, 0, 6, -20, 0, 0, 1)
	check("A a ray meets the front", near(t, 17) and nz == -1 and nx == 0 and ny == 0, t)
	t, nx, ny, nz = MM.Hit(wall, 1, 40, 1, 0, -1, 0)
	check("A a ray meets the top", near(t, 28) and ny == 1, t)
	check("A a ray past it", MM.Hit(wall, 40, 6, -20, 0, 0, 1) == nil)
	check("A a ray from inside", MM.Hit(wall, 0, 6, 0, 0, 0, 1) == nil)

	local room = { X = 20, Y = 11, Z = 20, Mode = "All", Inset = 1.6, Door = { W = 4, H = 6.6 } }
	check("A over the door", MM.OverDoor(room, { Face = "-Z", U = 0, V = 7 }, 4))
	check("A beside the door", not MM.OverDoor(room, { Face = "-Z", U = 7, V = 5 }, 4))
	check("A high over the door", not MM.OverDoor(room, { Face = "-Z", U = 0, V = 10 }, 4))
	check("A the other sides have no door", not MM.OverDoor(room, { Face = "+Z", U = 0, V = 5 }, 4) and not MM.OverDoor(room, { Face = "Top", U = 0, V = 0 }, 4))
end

---------------------------------------------------------------- B. MountPlacement on placed things
-- Common to Infinite on every side of a wall and a room, at three turns
do
	for _, hostItem in ipairs({ firstOf("Wall"), firstOf("Barricade"), firstOf("Room") }) do
		for _, rot in ipairs({ 0, 90, 37 }) do
			clear()
			local host = put(hostItem, 10, -6, rot, 3)
			local hb = host.PrimaryPart
			for _, tier in ipairs(TIERS) do
				local it = turrets[tier]
				local size = ItemModels.Size(it)
				for _, f in ipairs(FACES) do
					local name = ("B %s %d° %s %s"):format(hostItem.Id, rot, tier, f)
					local n = hb.CFrame:VectorToWorldSpace(OUT[f])
					local half = (OUT[f].X ~= 0 and hb.Size.X or hb.Size.Z) / 2
					local point = hb.CFrame.Position + n * half + V3(0, hb.Size.Y / 2 - 0.1, 0)
					local mount = PR.MountAt(it, host, point, n)
					local r, why = nil, nil
					if mount then r, why = PR.MountPlacement(it, host, mount) end
					-- a big bracket may reach down over a room's door
					if not r and f == "-Z" and why == "That would block the door" then r = "door" end
					if r == "door" then
						check(name, hostItem.Kind == "Room")
					else
						check(name .. " fits", r ~= nil, why or "no mount")
					end
					if r and r ~= "door" then
						local back = (r.CFrame.Position - hb.CFrame.Position):Dot(n) - half - size.Z / 2
						check(name .. " back at the wall", near(back, 0, 0.01), back)
						check(name .. " looks out", r.CFrame.LookVector:Dot(n) > 0.999)
						check(name .. " upright", r.CFrame.UpVector.Y > 0.9999)
						local floor = r.CFrame.Y - size.Y / 2 - 3
						check(name .. " height", floor >= math.min(M.MinHeight, hb.Size.Y) - 0.01 and floor <= hb.Size.Y + 0.01, floor)
					end
				end
				local top = PR.MountAt(it, host, hb.CFrame.Position + V3(0, hb.Size.Y / 2, 0), V3(0, 1, 0))
				local r, why = PR.MountPlacement(it, host, top)
				check(("B %s %d° %s Top"):format(hostItem.Id, rot, tier), r and near(r.CFrame.Y - size.Y / 2, 3 + hb.Size.Y), why)
			end
		end
	end

	clear()
	local room = put(firstOf("Room"), 0, 0, 0)
	local hb = room.PrimaryPart
	local r, why = PR.MountPlacement(small, room, { Face = "-Z", U = 0, V = 5 })
	check("B not in front of the door", r == nil and why == "That would block the door", why)
	r, why = PR.MountPlacement(small, room, { Face = "+Z", U = 60, V = 5 })
	check("B beyond the edge", r == nil and why == "Too close to the edge", why)
	r, why = PR.MountPlacement(small, room, { Face = "+Z", U = 0, V = 1 })
	check("B under the lowest height", r == nil and why == "Too close to the edge", why)
	r, why = PR.MountPlacement(small, room, { Face = "+Z", U = 0.5, V = 5 })
	check("B off the grid", r == nil, why)
	for name, bad in pairs({ nan = { Face = "+Z", U = 0 / 0, V = 5 }, str = "x", none = false, face = { Face = "Z", U = 0, V = 5 } }) do
		check("B bad request: " .. name, PR.MountPlacement(small, room, bad) == nil)
	end
	check("B only turrets", PR.MountPlacement(firstOf("Wall"), room, { Face = "+Z", U = 0, V = 5 }) == nil)
	check("B only on structures that take them", PR.MountPlacement(small, put(firstOf("Spikes"), 80, 0), { Face = "+Z", U = 0, V = 5 }) == nil)

	-- a neighbour flush against the side
	local other = put(firstOf("Room"), hb.Size.X, 0, 0)
	r, why = PR.MountPlacement(small, room, { Face = "+X", U = 0, V = 5 })
	check("B a joined side", r == nil and why == "Another structure is in the way", why)
	check("B the free side beside it", PR.MountPlacement(small, room, { Face = "-X", U = 0, V = 5 }) ~= nil)
	other:Destroy()

	-- another turret on the same side
	r = PR.MountPlacement(small, room, { Face = "+Z", U = 0, V = 5 })
	local t = put(small, 0, 0)
	t:PivotTo(r.CFrame)
	r, why = PR.MountPlacement(small, room, { Face = "+Z", U = 2, V = 5 })
	check("B on another turret", r == nil and why == "Too close to another turret", why)
	check("B the same turret, moved", PR.MountPlacement(small, room, { Face = "+Z", U = 2, V = 5 }, t) ~= nil)
	check("B beside another turret", PR.MountPlacement(small, room, { Face = "+Z", U = 4, V = 5 }) ~= nil)
	-- a structure isn't built through it
	r, why = PR.GroundPlacement(firstOf("Room"), 0, hb.Size.Z / 2 + ItemModels.Size(firstOf("Room")).Z / 2, 0, nil)
	check("B nothing is built where it hangs", r == nil and why == "Something is in the way", why)
	check("B but beside it", PR.GroundPlacement(firstOf("Room"), -hb.Size.X, 0, 0, nil) ~= nil)
	t:Destroy()

	-- the ground
	ground = function(_, z) return z > hb.Size.Z / 2 + 1 and 7 or 0 end
	r, why = PR.MountPlacement(small, room, { Face = "+Z", U = 0, V = 5 })
	check("B a hill in the way", r == nil and why == "The ground is in the way", why)
	ground = function() return 0 end
	-- a gate of the map
	local gate = Instance.new("Part")
	gate.Size, gate.CFrame = V3(4, 20, 4), CF(0, 5, hb.Size.Z / 2 + 2)
	gate.Parent = gates
	r, why = PR.MountPlacement(small, room, { Face = "+Z", U = 0, V = 5 })
	check("B a gate in the way", r == nil and why == "Something is in the way", why)

	clear()
	local deck = put(firstOf("Platform"), 0, 0, 0)
	check("B a platform's top", PR.MountPlacement(small, deck, { Face = "Top", U = 2, V = -1 }) ~= nil)
	check("B not a platform's side", PR.MountPlacement(small, deck, { Face = "+X", U = 0, V = 5 }) == nil)
end

---------------------------------------------------------------- C. fortresses
do
	for _, which in ipairs({ { "Room", "Epic" }, { "Room", "Infinite" }, { "Wall", "Epic" }, { "Barricade", "Infinite" } }) do
		do
			clear()
			local it = firstOf(which[1], which[2], true)
			local fort = put(it, 0, 0, 90)
			local hb, F = fort.PrimaryPart, it.Fortress
			local size = hb.Size
			local base = hb.CFrame * CF(0, -size.Y / 2, 0)
			for i, c in ipairs(F.Cells) do
				local name = ("C %s room %d"):format(it.Id, i)
				-- its roof
				local p, n = PR.MountHit(fort, base * V3(c.X, 200, c.Z), V3(0, -1, 0))
				check(name .. " roof is met at its own height", p and near(p.Y, c.H) and n.Y > 0.99, p and p.Y)
				local m = p and PR.MountAt(small, fort, p, n)
				local r, why = PR.MountPlacement(small, fort, m)
				check(name .. " a turret on its roof", r and near(r.CFrame.Y - r.Size.Y / 2, c.H) and PR.MountCell(fort, m) == i, why)
				-- its outer sides
				for _, f in ipairs(FACES) do
					local o = OUT[f]
					local half = o.X ~= 0 and size.X / 2 or size.Z / 2
					if near(c.X * o.X + c.Z * o.Z + F.Cell / 2, half, 0.1) then
						local from = base * V3(c.X + o.X * 100, 8, c.Z + o.Z * 100)
						p, n = PR.MountHit(fort, from, base:VectorToWorldSpace(-o))
						m = p and PR.MountAt(small, fort, p, n)
						check(name .. " side " .. f, m and m.Face == f and PR.MountCell(fort, m) == i, m and m.Face)
						r, why = PR.MountPlacement(small, fort, m)
						check(name .. " side " .. f .. " (or its door)", r ~= nil or why == "That would block the door", why)
						-- high on a tower: clear of its parapet
						if c.Tower or c.Keep then
							local hi = { Face = f, U = m.U, V = math.floor(c.H) }
							local floor, _, off = PR.MountFloor(small, fort, hi)
							check(name .. " clear of the parapet", floor and off == M.Parapet.Out, off)
						end
					end
				end
			end
			-- a fallen room
			fort:SetAttribute("CellsDown", "1")
			local c = F.Cells[1]
			local r, why = PR.MountRefit(small, fort, { Face = "Top", U = c.X, V = c.Z })
			check("C " .. it.Id .. " a fallen room's roof", r == nil and why == "That room has fallen", why)
			local p = PR.MountHit(fort, base * V3(c.X, 200, c.Z), V3(0, -1, 0))
			check("C " .. it.Id .. " the ray goes past a fallen room", p == nil)
			fort:SetAttribute("CellsDown", "")
		end
	end
	-- a turret on a tall room's side hangs over the low rooms of a fortress beside it, not into its towers
	clear()
	local fi = firstOf("Room", "Infinite", true)
	local lowRoom, tallRoom -- (3 x 3 rooms: towers at the corners, low rooms between them)
	for _, c in ipairs(fi.Fortress.Cells) do
		if not c.Tower and not c.Keep then lowRoom = c end
		if c.Tower then tallRoom = c end
	end
	local tall = put(item("StoneKeep"), 0, 0, 0, lowRoom.H - 3) -- on a rise beside the middle of its side
	put(fi, tall.PrimaryPart.Size.X / 2 + ItemModels.Size(fi).X / 2, 0, 0)
	local r, why = PR.MountPlacement(small, tall, { Face = "+X", U = 0, V = 5 })
	check("C over the low rooms of a fortress next to it", r ~= nil, why)
	tall:PivotTo(tall.PrimaryPart.CFrame + V3(0, 0, math.abs(tallRoom.Z)))
	r, why = PR.MountPlacement(small, tall, { Face = "+X", U = 0, V = 5 })
	check("C not into its tower", r == nil and why == "Another structure is in the way", why)

	-- a tower cut down to the deck
	clear()
	local it = firstOf("Room", "Infinite", true)
	local fort = put(it, 0, 0, 0)
	local F = it.Fortress
	local ti, tower
	for i, c in ipairs(F.Cells) do if c.Tower then ti, tower = i, c break end end
	check("C an Infinite room has towers", tower ~= nil)
	local f = tower.X > 0 and "+X" or "-X"
	local high = PR.MountRefit(small, fort, { Face = f, U = tower.Z, V = 99 })
	check("C as high as the tower", high and near(high.V, tower.H, 0.01), high and high.V)
	fort:SetAttribute("Decked", tostring(ti))
	local low = PR.MountRefit(small, fort, { Face = f, U = tower.Z, V = 99 })
	check("C as high as the cut-down tower", low and near(low.V, F.Deck, 0.01), low and low.V)
	-- where two rooms meet a turret belongs to one of them, on its own middle grid
	local m = PR.MountRefit(big, fort, { Face = f, U = F.Cell / 2 + 0.2, V = 10 })
	check("C a big one keeps to its room", m ~= nil and PR.MountCell(fort, m) ~= nil and MM.Same(m, PR.MountRefit(big, fort, m)))
end

---------------------------------------------------------------- D. brackets
do
	clear()
	for _, hostItem in ipairs({ firstOf("Wall"), firstOf("Room"), firstOf("Room", "Infinite", true), item("TimberShack") }) do
		local host = put(hostItem, 0, 0, 0)
		for _, tier in ipairs(TIERS) do
			local it = turrets[tier]
			for _, f in ipairs({ "+X", "-X", "+Z", "Top" }) do
				local fit = PR.MountRefit(it, host, { Face = f, U = 0, V = f == "Top" and 0 or 99 })
				local r = PR.MountPlacement(it, host, fit, nil, true)
				local b = r and PR.BracketFor(it, host, r)
				local name = ("D %s %s %s"):format(hostItem.Id, tier, f)
				local flat = f == "Top" and hostItem.Kind == "Room"
				check(name .. (flat and " none on a roof" or " has one"), r ~= nil and (b == nil) == flat)
				if b then
					local n, ok, top, lowest = 0, true, -math.huge, math.huge
					for _, d in ipairs(b:GetDescendants()) do
						if d:IsA("BasePart") then
							n += 1
							if d.CanCollide or d.CanQuery or d.CanTouch or not d.Anchored then ok = false end
							if d.Name == "Shelf" then top = d.CFrame.Y + d.Size.Y / 2 end
							lowest = math.min(lowest, d.CFrame.Y - d.Size.Y / 2)
						elseif d:IsA("Light") then
							ok = false
						end
					end
					check(name .. " at most 8 parts, nothing solid", ok and n <= 8, n)
					check(name .. " its shelf under the turret", near(top, r.CFrame.Y - r.Size.Y / 2, 0.01), top)
					if f ~= "Top" then
						local reach = r.CFrame.Y - r.Size.Y / 2 - lowest
						check(name .. " as deep as the rules count on", reach <= MM.Drop(r.Size.X) + 0.5, reach)
					end
				end
			end
		end
		host:Destroy()
	end
end

---------------------------------------------------------------- E. the server
do
	clear()
	local player = { Parent = true, UserId = 7, Attr = { InventoryMax = 99 } }
	function player:SetAttribute(k, val) self.Attr[k] = val end
	function player:GetAttribute(k) return self.Attr[k] end
	local st = { Inventory = {} }
	local uid = 0
	local RunPlayer = {
		Get = function(_, p) return p == player and st or nil end,
		AddItem = function(_, _, e)
			uid += 1
			local c = table.clone(e)
			c.Uid = "u" .. uid
			table.insert(st.Inventory, c)
			return c
		end,
		RemoveItems = function(_, _, uids)
			for i, e in ipairs(st.Inventory) do
				if e.Uid == uids[1] then return { table.remove(st.Inventory, i) } end
			end
			return {}
		end,
		AddCoins = function() end,
	}
	local quiet = setmetatable({}, { __index = function() return function() end end })
	local cap = 99 -- the turret cap
	local fakes = {
		EnemyService = quiet, RunPlayerService = RunPlayer, AugmentService = { Mult = function() return 1 end },
		LuckService = { PlaceLimits = function() return cap, 99 end, WaveSlots = function() return 0 end }, RateLimit = function() return true end,
	}
	-- (Init makes the Placed folder: here the test's own one is used)
	local src = L.fs.readFile("src/ServerScriptService/Services/PlacementService.lua")
	local PS
	do
		local e = table.clone(env)
		e.script = { Parent = setmetatable({}, { __index = function(_, k) return { Fake = fakes[k] or quiet } end }) }
		e.require = function(x) if x.Fake then return x.Fake end return requireInst(x) end
		e.TEST_FOLDER = placedFolder
		local text, n = string.gsub(src, "\nlocal folder\n", "\nlocal folder = TEST_FOLDER\n", 1)
		assert(n == 1, "PlacementService: no 'local folder' line")
		PS = L.luau.load(partPositions(text), { debugName = "PlacementService", environment = e })()
	end

	local function give(it) return RunPlayer:AddItem(player, { ItemId = it.Id, SellValue = 1 }).Uid end
	local function find(id)
		local list = {}
		for _, o in pairs(PS:GetAll()) do if o.Item.Id == id then table.insert(list, o) end end
		return list[1], #list
	end
	local function place(it, spec)
		local ok, why = PS:Place(player, give(it), spec)
		if not ok then table.remove(st.Inventory) end
		flush()
		return ok, why
	end
	local function reset()
		for _, o in pairs(PS:GetAll()) do if not o.Host then PS:Remove(o, false) end end
		flush()
		table.clear(st.Inventory)
		check("E nothing left after a reset", next(PS:GetAll()) == nil and #placedFolder:GetChildren() == 0)
	end

	local roomItem, wallItem = firstOf("Room"), firstOf("Wall")
	check("E a room", place(roomItem, { X = 0, Z = 0, Rotation = 90 }))
	local room = find(roomItem.Id)
	local ok, why = place(small, { HostId = room.Id, Mount = { Face = "+Z", U = 2, V = 6 } })
	check("E a turret on its side", ok, why)
	local t = find(small.Id)
	check("E it knows its host and mount", t.Host == room and t.Slot == nil and t.Mount.Face == "+Z" and t.Mount.U == 2 and t.Mount.V == 6)
	check("E the model tells clients", t.Model:GetAttribute("MountFace") == "+Z" and t.Model:GetAttribute("MountU") == 2 and t.Model:GetAttribute("MountV") == 6)
	check("E it has a bracket", t.Model:FindFirstChild("Bracket") ~= nil)
	check("E the room says it carries one", (function()
		for k, val in pairs(room.Model:GetAttributes()) do if string.sub(k, 1, 5) == "Used_" and val then return true end end
	end)())
	for name, bad in pairs({ nan = { Face = "+Z", U = 0 / 0, V = 6 }, str = "side", off = false, low = { Face = "-X", U = 0, V = 0 }, wide = { Face = "-X", U = 500, V = 6 } }) do
		check("E the server refuses " .. name, not place(small, { HostId = room.Id, Mount = bad }))
	end
	check("E the server refuses nothing at all", not place(small, { HostId = room.Id }))
	local owner = room.Owner
	room.Owner = { Parent = true }
	check("E not on someone else's", not place(small, { HostId = room.Id, Mount = { Face = "-X", U = 0, V = 6 } }))
	room.Owner = owner

	-- a bigger one takes its place, then the small one again
	ok, why = PS:Swap(player, give(big), t.Id)
	flush()
	local b = find(big.Id)
	check("E swap to a big one", ok and b and b.Mount and b.Mount.Face == "+Z" and b.Host == room, why)
	check("E the small one is in the bag", #st.Inventory == 1 and st.Inventory[1].ItemId == small.Id)
	PS:Swap(player, st.Inventory[1].Uid, b.Id)
	flush()
	t = find(small.Id)
	check("E and back", t ~= nil and t.Mount ~= nil and find(big.Id) == nil)
	table.clear(st.Inventory)

	-- the room moves: the turret comes along
	local rel = room.CFrame:ToObjectSpace(t.CFrame)
	ok, why = PS:Move(player, room.Id, { X = 40, Z = 20, Rotation = 180 })
	flush()
	room, t = find(roomItem.Id), find(small.Id)
	check("E moving the room", ok and t ~= nil and t.Host == room, why)
	check("E the turret moved with it", t and (room.CFrame:ToObjectSpace(t.CFrame).Position - rel.Position).Magnitude < 0.01)
	-- not where its turret would stick into something
	local keep = item("StoneKeep")
	check("E two different rooms", keep.Id ~= roomItem.Id, roomItem.Id)
	check("E a second room", place(keep, { X = -60, Z = 0, Rotation = 0 }))
	local gap = keep.Footprint.Z / 2 + room.Size.Z / 2
	ok, why = PS:Move(player, room.Id, { X = -60, Z = -gap, Rotation = 0 })
	flush()
	check("E not where its turret would hit the other room", not ok and why == "A turret on it would hit something there", why)
	check("E and it stayed", find(roomItem.Id) == room and find(small.Id) == t and t.Host == room)
	ok, why = PS:Move(player, room.Id, { X = -60, Z = gap, Rotation = 0 })
	flush()
	room, t = find(roomItem.Id), find(small.Id)
	check("E with its turret on the far side", ok and near(room.CFrame.Z, gap) and t and t.Host == room, why)

	-- save and load
	local saved = PS:Serialize(player)
	local before = {}
	for _, o in pairs(PS:GetAll()) do before[o.Item.Id] = o.CFrame end
	reset()
	PS:Restore(player, saved)
	flush()
	local same = 0
	for _, o in pairs(PS:GetAll()) do
		if before[o.Item.Id] and (before[o.Item.Id].Position - o.CFrame.Position).Magnitude < 0.05 then same += 1 end
	end
	check("E a checkpoint brings everything back", same == 3 and #st.Inventory == 0, same .. " of 3, bag " .. #st.Inventory)
	t = find(small.Id)
	check("E on its mount", t and t.Mount and t.Mount.Face == "+Z" and t.Mount.U == 2)
	check("E nothing floats", #(PS:FloatingTurrets(false) or {}) == 0)

	-- the room is destroyed: the turret drops
	room = find(roomItem.Id)
	PS:DestroyAndDrop(room)
	flush()
	t = find(small.Id)
	check("E the room is gone, the turret on the ground", t and t.Host == nil and near(t.CFrame.Y - t.Size.Y / 2, 0, 0.01), t and v(t.CFrame.Position))

	-- on top of a wall: the battlements under it give way and come back
	reset()
	place(wallItem, { X = 0, Z = 0, Rotation = 0 })
	wall = find(wallItem.Id)
	local function hidden()
		local n = 0
		for _, d in ipairs(wall.Model:GetDescendants()) do if d:IsA("BasePart") and d:GetAttribute("SeamT") ~= nil then n += 1 end end
		return n
	end
	local h0 = hidden()
	ok, why = place(small, { HostId = wall.Id, Mount = { Face = "Top", U = 0, V = 0 } })
	check("E on top of a wall", ok, why)
	t = find(small.Id)
	check("E it stands on the wall", t and near(t.CFrame.Y - t.Size.Y / 2, wall.Size.Y, 0.01))
	check("E the battlements under it are gone", hidden() > h0, hidden() .. " vs " .. h0)
	PS:Remove(t, false)
	flush()
	check("E the wall's trim is back", hidden() == h0, hidden() .. " vs " .. h0)
	-- an old save: slots only
	reset()
	place(roomItem, { X = 0, Z = 0, Rotation = 0 })
	room = find(roomItem.Id)
	ok, why = place(small, { HostId = room.Id, Slot = "Slot_Roof_1" })
	check("E a slot still works", ok, why)
	saved = PS:Serialize(player)
	reset()
	PS:Restore(player, saved)
	flush()
	t = find(small.Id)
	check("E an old checkpoint loads", t and t.Slot == "Slot_Roof_1" and t.Mount == nil and #st.Inventory == 0)
	-- every size in a wall slot
	for _, tier in ipairs(TIERS) do
		reset()
		place(roomItem, { X = 0, Z = 0, Rotation = 0 })
		room = find(roomItem.Id)
		local a
		for _, c in ipairs(room.Model.PrimaryPart:GetChildren()) do if string.find(c.Name, "^Slot_Wall") then a = c break end end
		if a and table.find(turrets[tier].Mounts, "Wall") then
			ok, why = place(turrets[tier], { HostId = room.Id, Slot = a.Name })
			check("E " .. tier .. " in a wall slot", ok, why)
		end
	end

	-- EQUIP BEST puts a better turret on the same mount
	reset()
	place(roomItem, { X = 0, Z = 0, Rotation = 0 })
	room = find(roomItem.Id)
	place(small, { HostId = room.Id, Mount = { Face = "+X", U = 1, V = 6 } })
	give(big)
	cap = 1
	PS:EquipBest(player)
	flush()
	cap = 99
	b = find(big.Id)
	check("E equip best on a mount", b and b.Host == room and b.Mount and b.Mount.Face == "+X" and find(small.Id) == nil)

	-- a stacked room falls with the turret on its side
	reset()
	place(roomItem, { X = 0, Z = 0, Rotation = 0 })
	room = find(roomItem.Id)
	place(item("TimberShack"), { X = 0, Z = 0, Rotation = 0 })
	local shack
	for _, o in pairs(PS:GetAll()) do if o.StackedOn then shack = o end end
	check("E a room on a room", shack ~= nil)
	if shack then
		ok, why = place(small, { HostId = shack.Id, Mount = { Face = "+X", U = 0, V = 5 } })
		check("E a turret on the upper one", ok, why)
		local under = shack.StackedOn
		PS:DestroyAndDrop(under)
		flush()
		t = find(small.Id)
		check("E it fell with its room", t and t.Host and t.Mount and near(t.CFrame.Y - t.Size.Y / 2, 5, 0.01), t and v(t.CFrame.Position))
	end

	-- fortress: a room falls and its turret drops; a tower cut down lowers the turret on its side
	reset()
	local fortItem = firstOf("Room", "Infinite", true)
	ok, why = place(fortItem, { X = 0, Z = 0, Rotation = 0 })
	check("E a fortress", ok, why)
	local fort = find(fortItem.Id)
	local F = fortItem.Fortress
	local ti
	for i, c in ipairs(F.Cells) do if c.Tower and c.X > 0 then ti = i break end end
	local c = F.Cells[ti]
	local spec = { HostId = fort.Id, Mount = PR.MountRefit(small, fort.Model, { Face = "+X", U = c.Z, V = 99 }) }
	ok, why = place(small, spec)
	check("E high on a tower", ok, why)
	t = find(small.Id)
	check("E as high as the tower", t and near(t.CFrame.Y - t.Size.Y / 2, c.H, 0.01))
	ok, why = place(wallItem, { X = c.X, Z = c.Z, Rotation = 0, })
	wall = find(wallItem.Id)
	if wall and wall.StackedOn then
		t = find(small.Id)
		check("E the tower is cut down, the turret comes down with it", t and t.Host == fort and near(t.CFrame.Y - t.Size.Y / 2, F.Deck, 0.01), t and v(t.CFrame.Position))
		check("E nothing floats beside it", #(PS:FloatingTurrets(false) or {}) == 0)
	else
		check("E a wall on the deck", false, why)
	end
	PS:CollapseCell(fort, fort.Cells[ti])
	flush()
	t = find(small.Id)
	check("E its room fell: the turret is somewhere else", t and not (t.Host == fort and PR.MountCell(fort.Model, t.Mount or {}) == ti)
		and t.CFrame.Y - t.Size.Y / 2 <= F.Deck + 0.01, t and v(t.CFrame.Position))
	check("E and it stands on something", #(PS:FloatingTurrets(false) or {}) == 0)

	-- picked up and sold hosts let their turrets down
	PS:RecallAll(player, "Structure")
	flush()
	t = find(small.Id)
	check("E recalled: the turret is on the ground", t and t.Host == nil and near(t.CFrame.Y - t.Size.Y / 2, 0, 0.01), t and v(t.CFrame.Position))
end

---------------------------------------------------------------- F. the build preview
do
	clear()
	local dir = "src/StarterPlayer/StarterPlayerScripts/Controllers/"
	local clientBuild = Instance.new("Folder")
	world.FindFirstChild = function(_, n) return n == "Placed" and placedFolder or n == "Map" and map or n == "ClientBuild" and clientBuild or nil end
	local e = table.clone(env)
	e.script = { Parent = { SightShade = { Fake = { ForItem = function() return false end, HostOf = function() end } } } }
	e.require = function(x) if x.Fake then return x.Fake end return requireInst(x) end
	local BuildGhost = L.luau.load(partPositions(L.fs.readFile(dir .. "BuildGhost.lua")), { debugName = "BuildGhost", environment = e })()

	local src = L.fs.readFile(dir .. "BuildController.lua")
	local function cut(from, to)
		local a = assert(string.find(src, from, 1, true), "no " .. from)
		local b = assert(string.find(src, to, a + #from, true), "no " .. to)
		return string.sub(src, a, b - 1)
	end
	local ray, status
	local player = { UserId = 7 }
	e = table.clone(env)
	for k, val in pairs({ PlacementRules = PR, ItemModels = ItemModels, ItemCatalog = ItemCatalog, BuildGhost = BuildGhost, GameConfig = GameConfig, P = GameConfig.Placement,
		player = player, ui = { SetStatus = function(ok, text) status = (ok and "ok " or "no ") .. text end }, gridOn = true,
		GRID = 2, SLOT_SNAP = 4, SLOT_MAGNET = M.SlotMagnet, SLOT_COLOR = roblox.Color3.new(1, 1, 0),
		placedFolder = function() return placedFolder end, clearDeckPreview = function() end, deckPreview = function() end,
		-- the first hitbox a ray meets, else the ground
		castRay = function(r, ignore)
			local o, d = r.Origin, r.Direction
			local best, at, n, part = math.huge, nil, nil, nil
			if d.Y < 0 then best = -o.Y / d.Y at, n, part = o + d * best, V3(0, 1, 0), map end
			for _, m in ipairs(placedFolder:GetChildren()) do
				local hb = m.PrimaryPart
				if not (ignore and PR.Ignored(hb, ignore)) then
					local base = hb.CFrame * CF(0, -hb.Size.Y / 2, 0)
					local lo, ld = base:PointToObjectSpace(o), base:VectorToObjectSpace(d)
					local t, nx, ny, nz = MM.Hit({ X = hb.Size.X, Y = hb.Size.Y, Z = hb.Size.Z }, lo.X, lo.Y, lo.Z, ld.X, ld.Y, ld.Z)
					if t and t < best then best, at, n, part = t, o + d * t, base:VectorToWorldSpace(V3(nx, ny, nz)), hb end
				end
			end
			return at and { Position = at, Normal = n, Instance = part }
		end }) do e[k] = val end
	local text = cut("-- the placed model a hit is on", "local function ringFor") .. cut("-- Free slots on placed rooms", "local SIDES = {")
		.. cut("-- the structure a placed turret is mounted on (its ManHost", "function targetRay(s)")
	local B = L.luau.load(partPositions(text) .. "\nreturn { lookAt = lookAt, evaluate = evaluate, freeSlots = freeSlots }",
		{ debugName = "BuildController", environment = e })()

	local function mine(m) m:SetAttribute("Owner", 7) return m end
	local function session(it)
		return { Item = it, Ghost = BuildGhost.new(it, nil, nil), Rot = 0 }
	end
	-- points from a spot at another and looks what the ghost says
	local function point(se, from, at)
		ray = { Origin = from, Direction = (at - from).Unit }
		se.Slots = B.freeSlots(se.Item, se.Ignore)
		se.Target, se.HitNormal, se.HitModel = B.lookAt(se, ray)
		B.evaluate(se)
	end
	local function bracketAt(se)
		local b = se.Ghost.Model:FindFirstChild("Bracket")
		local shelf = b and b:FindFirstChild("Shelf")
		return shelf and shelf.CFrame.Y + shelf.Size.Y / 2
	end

	local room = mine(put(item("StoneKeep"), 0, 0, 0)) -- 16 x 10 x 16
	local se = session(small)
	point(se, V3(60, 8, 0), V3(8, 8, 5))
	check("F pointing at a side", se.Valid and se.Spec.Mount and se.Spec.Mount.Face == "+X" and se.Spec.Mount.V == 8 and se.Spec.Mount.U == 5 and status == "ok Good spot!", status)
	check("F the ghost hangs there", near(se.Ghost.Target.X, 10) and near(se.Ghost.Target.Y, 8 + ItemModels.Size(small).Y / 2), v(se.Ghost.Target.Position))
	check("F on its bracket", near(bracketAt(se) or 0, 8, 0.01), bracketAt(se))
	check("F the server takes what the ghost sends", PR.MountPlacement(small, room, se.Spec.Mount) ~= nil)
	point(se, V3(0, 7, -60), V3(0, 7, -8))
	check("F red in front of the door, with the reason", not se.Valid and se.Spec == nil and status == "no That would block the door", status)
	check("F and still hanging there", near(se.Ghost.Target.Z, -10), v(se.Ghost.Target.Position))
	local slot
	for _, sl in ipairs(se.Slots) do if string.find(sl.Name, "Roof") then slot = sl break end end
	point(se, slot.Pos + V3(20, 40, 0), slot.Pos + V3(0.5, 0, 0.5))
	check("F a slot is a magnet", se.Valid and se.Spec.Slot == slot.Name, se.Spec and tostring(se.Spec.Slot))
	point(se, V3(20, 60, 0), V3(0, 10, 0))
	check("F the roof between the slots", se.Valid and se.Spec.Mount and se.Spec.Mount.Face == "Top", status)
	check("F no bracket on a roof", bracketAt(se) == nil)
	point(se, V3(60, 40, 60), V3(40, 0, 40))
	check("F the ground as before", se.Valid and se.Spec.X == 40 and se.Spec.Z == 40 and se.Spec.HostId == nil, status)
	room:SetAttribute("Owner", 8)
	point(se, V3(60, 8, 0), V3(8, 8, 5))
	check("F not on someone else's", not se.Valid and status == "no You can only mount on your own structures", status)
	room:SetAttribute("Owner", 7)

	-- a big one over a small one on a side: a swap, with a bigger bracket at the same height
	local r = PR.MountPlacement(small, room, { Face = "+X", U = 0, V = 6 })
	local t = mine(put(small, 0, 0))
	t:PivotTo(r.CFrame)
	for k, val in pairs({ MountFace = "+X", MountU = 0, MountV = 6, ManHost = room:GetAttribute("PlacedId") }) do t:SetAttribute(k, val) end
	se = session(big)
	point(se, V3(60, 8, 0), V3(12, 8, 0))
	check("F swap on a side", se.Valid and se.Spec.SwapId == t:GetAttribute("PlacedId"), status)
	check("F the big one's back is at the wall", near(se.Ghost.Target.X, 8 + ItemModels.Size(big).X / 2, 0.01), v(se.Ghost.Target.Position))
	check("F and its bracket is under it", near(bracketAt(se) or 0, 6, 0.01), bracketAt(se))

	-- moving the room with that turret on it
	local other = mine(put(item("StoneKeep"), 60, 0, 0))
	se = session(item("StoneKeep"))
	se.Ignore = { room, t }
	se.Move = { Model = room, Riders = { t }, Ignore = se.Ignore }
	point(se, V3(44, 60, 1), V3(44, 0, 0))
	check("F moving: red where its turret would hit", not se.Valid and status == "no A turret on it would hit something there", status)
	point(se, V3(76, 60, 1), V3(76, 0, 0))
	check("F moving: green on the other side", se.Valid, status)

	-- a fortress room by room
	clear()
	local fi = firstOf("Room", "Infinite", true)
	local fort = mine(put(fi, 0, 0, 0))
	local low
	for _, c in ipairs(fi.Fortress.Cells) do if not c.Tower and not c.Keep and c.X > 0 then low = c end end
	se = session(small)
	point(se, V3(low.X + 10, 50, low.Z), V3(low.X + 0.3, low.H, low.Z + 4))
	check("F a low roof, not the air over it", se.Valid and near(se.Ghost.Target.Y - ItemModels.Size(small).Y / 2, low.H, 0.01), v(se.Ghost.Target.Position) .. " " .. status)
	point(se, V3(low.X, low.H + 5, low.Z), V3(low.X + 3, low.H, low.Z + 4))
	check("F standing on it in first person", se.Valid and near(se.Ghost.Target.Y - ItemModels.Size(small).Y / 2, low.H, 0.01), v(se.Ghost.Target.Position) .. " " .. status)
	fort:SetAttribute("CellsDown", tostring(table.find(fi.Fortress.Cells, low)))
	point(se, V3(low.X + 10, 50, low.Z), V3(low.X, 0, low.Z))
	check("F not on a fallen room", not se.Valid, status)
end

print(("%d passed, %d failed"):format(pass, fail))
if fail > 0 then require("@lune/process").exit(1) end
