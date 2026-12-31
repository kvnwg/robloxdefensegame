--!nocheck
-- fake_server.luau: the real PlacementService and CastleService (with GameConfig.Castle.On) in a small fake world, for
-- service_tests.luau and the tests of saving. Paths are read from the current folder: run from the repo root.
--   local W = require("./fake_server")
--   W.PS, W.CS, W.State (RunState), W.Players (list), W.Player(id, x, y, z), W.flush() (what was deferred), W.tick(seconds)
--   (the services' own loops), W.give(player, item) -> Uid, W.item(tier) a turret of that rarity, W.placed (the folder)
local L = require("../gadgets/loader")
local roblox, env, requireInst, shared = L.roblox, L.env, L.requireInst, L.shared
local V3 = roblox.Vector3.new
local W = { L = L, roblox = roblox, shared = shared, require = requireInst }

roblox.implementMethod("Model", "GetBoundingBox", function(self) return self.PrimaryPart.CFrame, self.PrimaryPart.Size end)
local function partPositions(src) -- (Lune's parts have a CFrame but no Position, its Attachments no WorldCFrame)
	for _, n in ipairs({ "hb", "PrimaryPart", "part", "q", "p", "src", "root", "hrp" }) do
		src = string.gsub(src, "%f[%w]" .. n .. "%.Position", n .. ".CFrame.Position")
	end
	src = string.gsub(src, "%f[%w](%w+)%.WorldCFrame", "(%1.Parent.CFrame * %1.CFrame)")
	return (string.gsub(src, "%f[%w](%w+)%.WorldPosition", "(%1.Parent.CFrame * %1.CFrame).Position"))
end
L.patch["PlacementRules.lua"], L.patch["FortressDeck.lua"] = partPositions, partPositions

-- things with attributes that can be listened to
local function signals(o)
	local attrs, heard = {}, {}
	function o:SetAttribute(k, v)
		if attrs[k] == v then return end
		attrs[k] = v
		for _, f in ipairs(heard[k] or {}) do f() end
	end
	function o:GetAttribute(k) return attrs[k] end
	function o:GetAttributes() return attrs end
	function o:GetAttributeChangedSignal(k)
		return { Connect = function(_, f)
			heard[k] = heard[k] or {}
			table.insert(heard[k], f)
		end }
	end
	return o
end

local placed = roblox.Instance.new("Folder")
placed.Name = "Placed"
W.placed = placed
W.now = 100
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
env.workspace = {
	Terrain = {}, Folders = {},
	FindFirstChild = function(_, n) return n == "Placed" and placed or nil end,
	GetServerTimeNow = function() return W.now end,
	Raycast = function(_, from, dir)
		if dir.Y < 0 and from.Y >= 0 and from.Y + dir.Y <= 0 then return { Position = V3(from.X, 0, from.Z) } end
	end,
	GetPartBoundsInBox = function(_, cf, size)
		local list = {}
		for _, m in ipairs(placed:GetChildren()) do
			local p = m:IsA("Model") and m.PrimaryPart
			if p and boxesMeet(cf, size, p.CFrame, p.Size) then table.insert(list, p) end
		end
		return list
	end,
}
env.os = setmetatable({ clock = function() return W.time or os.clock() end }, { __index = os }) -- (W.time: the tests' own clock)
env.RaycastParams = { new = function() return {} end }
env.OverlapParams = env.RaycastParams
env.Random = { new = function(seed)
	local r = (seed or 7) % 233280
	return { NextNumber = function(_, a, b)
		r = (r * 9301 + 49297) % 233280
		return (a or 0) + ((b or 1) - (a or 0)) * r / 233280
	end }
end }

W.State = signals({ Name = "RunState" })
W.State:SetAttribute("State", "Intermission")
W.State:SetAttribute("WaveLive", false)
W.Players = {}
W.Remotes = { FindFirstChild = function() return nil end, WaitForChild = function(s, n) return s[n] end }
setmetatable(W.Remotes, { __index = function() return { FireClient = function() end, FireAllClients = function() end } end })
local RS = {
	Shared = shared,
	FindFirstChild = function(_, n) return n == "RunState" and W.State or nil end,
	WaitForChild = function(s, n) return n == "RunState" and W.State or n == "Remotes" and W.Remotes or s[n] end,
}
local guid = 0
local services = {
	ReplicatedStorage = RS,
	Players = {
		PlayerRemoving = { Connect = function() end }, PlayerAdded = { Connect = function() end },
		GetPlayers = function() return W.Players end,
		GetPlayerByUserId = function(_, id) for _, p in ipairs(W.Players) do if p.UserId == id then return p end end end,
	},
	HttpService = { GenerateGUID = function() guid += 1 return "id-" .. guid end },
	RunService = { IsStudio = function() return false end },
}
env.game = { GetService = function(_, n) return services[n] or setmetatable({}, { __index = function() return function() end end }) end }

local later, loops = {}, {}
env.task = {
	wait = function(s) return coroutine.yield(s) end,
	spawn = function(f, ...)
		local co = coroutine.create(f)
		local ok, why = coroutine.resume(co, ...)
		if not ok then error(why) end
		if coroutine.status(co) ~= "dead" then table.insert(loops, co) end
	end,
	defer = function(f, ...) local a = { ... } table.insert(later, function() f(table.unpack(a)) end) end,
	delay = function(_, f) table.insert(later, f) end,
}
function W.flush()
	for _ = 1, 20 do
		if #later == 0 then return end
		local now = later
		later = {}
		for _, f in ipairs(now) do f() end
	end
end
function W.tick(n)
	for _ = 1, n or 1 do
		W.now += 0.1
		for i = #loops, 1, -1 do
			local ok, why = coroutine.resume(loops[i])
			if not ok then error(why) end
			if coroutine.status(loops[i]) == "dead" then table.remove(loops, i) end
		end
		W.flush()
	end
end

W.Config = requireInst(shared.Data.GameConfig)
W.Config.Castle.On = true
local ItemCatalog = requireInst(shared.Util.ItemCatalog)
function W.item(tier)
	for _, it in ipairs(ItemCatalog.All) do
		if it.Category == "Turret" and it.Rarity == tier and table.find(it.Mounts, "Wall") then return it end
	end
end

local bags = {}
W.saves = {} -- [UserId] = profile
W.bags = bags
local uid = 0
local RunPlayer = {
	Get = function(_, p) return bags[p] end,
	AddItem = function(_, p, e)
		uid += 1
		local c = table.clone(e)
		c.Uid = "u" .. uid
		table.insert(bags[p].Inventory, c)
		return c
	end,
	RemoveItems = function(_, p, uids)
		for i, e in ipairs(bags[p].Inventory) do if e.Uid == uids[1] then return { table.remove(bags[p].Inventory, i) } end end
		return {}
	end,
	AddCoins = function() end,
}
local quiet = setmetatable({}, { __index = function() return function() end end })
local fakes = {
	EnemyService = setmetatable({}, getmetatable(quiet)), RunPlayerService = RunPlayer, AugmentService = { Mult = function() return 1 end },
	DataService = { GetData = function(_, p) return W.saves[p.UserId] end },
	LuckService = { PlaceLimits = function() return 99, 99 end, WaveSlots = function() return 0 end, WavesCleared = function() return 0 end }, RateLimit = function() return true end,
}
W.fakes = fakes
local real = {}
-- raw = true: its source as it is (no .Position / .WorldCFrame changed)
local function service(name, fix, raw)
	local e = table.clone(env)
	e.script = { Parent = setmetatable({}, { __index = function(_, k)
		if k == "WaitForChild" then return function(s, n) return s[n] end end
		return { Fake = real[k] or fakes[k] or quiet }
	end }) }
	e.require = function(x) if x.Fake then return x.Fake end return requireInst(x) end
	e.TEST_FOLDER = placed
	e.Instance = { new = function(class)
		if class == "RemoteFunction" then return {} end
		if class == "RemoteEvent" then return { OnServerEvent = { Connect = function(_, f) W.OnHand = f end } } end -- (CastleHand)
		if class == "BindableEvent" then return { Event = { Connect = function() end }, Fire = function() end } end
		return roblox.Instance.new(class)
	end }
	local src = L.fs.readFile("src/ServerScriptService/Services/" .. name .. ".lua")
	if not raw then src = partPositions(src) end
	if fix then src = fix(src) end
	real[name] = L.luau.load(src, { debugName = name, environment = e })()
	return real[name]
end
W.service = service
W.PS = service("PlacementService", function(text)
	local out, n = string.gsub(text, "\nlocal folder\n", "\nlocal folder = TEST_FOLDER\n", 1)
	assert(n == 1, "PlacementService: no 'local folder' line")
	-- (its Init isn't run here: the providers it gives to EnemyService)
	out, n = string.gsub(out, "\nreturn PlacementService%s*$", "\nPlacementService.TestProvider, PlacementService.TestSolids = provider, solidProvider\nreturn PlacementService\n", 1)
	assert(n == 1, "PlacementService: no 'return PlacementService' line")
	return out
end)
W.CS = service("CastleService", function(text) -- (workspace is a table here)
	local out, n = string.gsub(text, "ruins%.Parent = workspace\n", "\n", 1)
	assert(n == 1, "CastleService: no 'ruins.Parent' line")
	return out
end)
W.Config.Castle.On = false
W.CS:Init()
W.Off = W.PS.OnCleared == nil and W.CS:Build({ UserId = 1 }, {}) == false -- (with the switch off nothing is hooked up)
W.Config.Castle.On = true
W.CS:Init()

function W.Player(id, x, y, z)
	local p = signals({ UserId = id, Name = "p" .. id, Parent = true })
	bags[p] = { Inventory = {} }
	W.saves[id] = W.saves[id] or { CastleDesigns = {} }
	local root = setmetatable({ CFrame = roblox.CFrame.new(x or 0, y or 3, z or 90), Size = V3(2, 2, 1) }, { __index = function(t, k)
		return k == "Position" and t.CFrame.Position or nil
	end })
	function root:IsDescendantOf() return self.Parent ~= nil end
	local ch = { Root = root }
	local hum = { Health = 100, MaxHealth = 100, HipHeight = 2, Hits = 0 }
	function hum:TakeDamage() self.Hits += 1 end
	ch.Humanoid, root.Parent = hum, ch
	function ch:FindFirstChild(n) return n == "HumanoidRootPart" and root or nil end
	function ch:FindFirstChildOfClass() return hum end
	function ch:GetPivot() return root.CFrame end
	function ch:PivotTo(cf) root.CFrame = cf end
	p.Character = ch
	table.insert(W.Players, p)
	return p
end
function W.give(player, it) return RunPlayer:AddItem(player, { ItemId = it.Id, SellValue = 1 }).Uid end

return W
