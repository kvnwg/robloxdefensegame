--!nocheck
-- hunt_world.luau: fake_server.luau with the real EnemyService, CombatService's reach and Services.CastleHunt on top: monsters
-- that walk, hit and are held, on a clock of its own. For hunt_tests.luau. Run from the repo root.
--   local W = require("./hunt_world")
--   W.ES, W.CH, W.Spawn(x, z, { Speed, Size, Flying, Abilities, IsBoss, Hit }) -> state, W.Step(dt), W.Run(seconds, each)
local W = require("./fake_server")
local V3 = W.roblox.Vector3.new
W.time = 100
W.Moved = 0

local beats = {}
local env = W.L.env
local services = { RunService = { Heartbeat = { Connect = function(_, f) table.insert(beats, f) end }, IsStudio = function() return false end } }
local get = env.game.GetService
env.game.GetService = function(g, n) return services[n] or get(g, n) end
services.PathfindingService = { CreatePath = function() -- (straight on: castle parts let paths through)
	local pts
	return {
		Status = "Success",
		ComputeAsync = function(_, a, b) pts = { a, b } end,
		GetWaypoints = function()
			local out, n = {}, math.max(1, math.ceil((pts[2] - pts[1]).Magnitude / 8))
			for i = 0, n do out[i + 1] = { Position = pts[1]:Lerp(pts[2], i / n) } end
			return out
		end,
	}
end }
env.Enum = setmetatable({ PathStatus = { Success = "Success" }, BulkMoveMode = {} }, { __index = W.roblox.Enum })
env.workspace.Map = { FindFirstChild = function() return nil end, EnemySpawns = { GetChildren = function() return {} end } }
env.workspace.BulkMoveTo = function(_, parts) W.Moved += #parts end

local function attributes()
	local a = {}
	return { SetAttribute = function(_, k, v) a[k] = v end, GetAttribute = function(_, k) return a[k] end, PivotTo = function() end, Destroy = function() end,
		FindFirstChild = function() return nil end, PrimaryPart = { HealthBar = { Back = { Fill = {} } } } }
end
W.fakes.EnemyModels = {
	Create = attributes,
	RootHeight = function(e) return e.Flying and 8 + 2 * e.Size or 2.4 * e.Size end,
	Radius = function(e) return 1.3 * e.Size end,
}
W.fakes.SpawnRifts = setmetatable({}, { __index = function() return function() end end })
local ES = W.service("EnemyService", function(text)
	local out, n = string.gsub(text, "older%.Parent = workspace\n", "older.Parent = nil\n")
	assert(n == 2, "EnemyService: its two folders")
	return out
end, true)
for k, v in pairs(ES) do W.fakes.EnemyService[k] = v end -- (what PlacementService already holds)
local CS = W.service("CombatService", function(text)
	local out, n = string.gsub(text, "\nreturn CombatService%s*$", "\nCombatService.TestProvider, CombatService.TestHunt = provider, hunt\nreturn CombatService\n", 1)
	assert(n == 1, "CombatService: no 'return CombatService' line")
	return out
end, true)
ES:Init()
ES:AddTargetProvider(W.PS.TestProvider)
ES:SetSolidProvider(W.PS.TestSolids)
ES:AddTargetProvider(CS.TestProvider)
ES:SetHuntProvider(CS.TestHunt)
local CH = W.service("CastleHunt", nil, true)
W.Config.Castle.On = false
CH:Init()
W.OffHunt = #beats == 1 -- (with the switch off it does nothing)
W.Config.Castle.On = true
CH:Init()
W.ES, W.CH, W.Combat = ES, CH, CS

function W.Spawn(x, z, m)
	m = m or {}
	return ES:Spawn({ Id = "Mob", Name = "Mob", Size = m.Size or 1, AttackRate = m.Rate or 1, Flying = m.Flying, Abilities = m.Abilities, IsBoss = m.IsBoss }, nil,
		{ Health = 100, Damage = 1, HitMult = 1, StructureDamage = m.Hit or 10, Speed = m.Speed or 14, At = V3(x, 0, z) })
end
function W.Step(dt)
	W.time += dt
	for _, f in ipairs(beats) do f(dt) end
	W.ticks = (W.ticks or 0) + dt
	while W.ticks >= 0.1 do W.ticks -= 0.1 W.tick() end
end
function W.Run(seconds, each)
	local n = math.floor(seconds * 30 + 0.5)
	for i = 1, n do
		W.Step(1 / 30)
		if each and each(i / 30) then return i / 30 end
	end
	return nil
end
return W
