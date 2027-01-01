-- Main: server entry point. Initializes services in order.
local Services = script.Parent:WaitForChild("Services")

local ORDER = { "DataService", "MapService", "AugmentService", "MovementService", "EnemyService", "DayNightService", "ShelterService", "WeatherService", "RunPlayerService", "CoinDropService", "RunBuffService", "PlacementService", "CastleService", "CastleHunt", "TurretService", "TurretActs", "CastleRooms", "BossPets", "StructureEffectService", "BarracksService", "CombatService", "ManningService", "MonsterPowers", "ProgressionService", "MetaService", "MonetizationService", "CoopService", "RunStatsService", "RunManager", "WaveGamble", "RollService", "PartyService", "LeaderboardService", "LobbyService", "ProgressService", "AdminService", "PlayLog" }

for _, name in ipairs(ORDER) do
	local service = require(Services:WaitForChild(name))
	if service.Init then service:Init() end
end
print("[Main] Server started")
