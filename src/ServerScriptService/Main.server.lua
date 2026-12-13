-- Main: server entry point. Initializes services in order.
local Services = script.Parent:WaitForChild("Services")

local ORDER = { "DataService", "AugmentService", "MovementService", "CoreService", "EnemyService", "DayNightService", "RunPlayerService", "PlacementService", "TurretService", "WeaponService", "CombatService", "ProgressionService", "MetaService", "CoopService", "RunUpgradeService", "RunManager", "RollService", "PartyService" }

for _, name in ipairs(ORDER) do
	local service = require(Services:WaitForChild(name))
	if service.Init then service:Init() end
end
print("[Main] Server started")
