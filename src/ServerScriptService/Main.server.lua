-- Main: server entry point. Initializes services in order.
local Services = script.Parent:WaitForChild("Services")

local ORDER = { "DataService", "CoreService", "EnemyService", "DayNightService", "RunManager" }

for _, name in ipairs(ORDER) do
	local service = require(Services:WaitForChild(name))
	if service.Init then service:Init() end
end
print("[Main] Server started")
