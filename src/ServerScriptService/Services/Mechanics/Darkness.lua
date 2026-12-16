-- Darkness (Haunted Forest): turrets only see TurretRangeMult of their range unless a placed room or fortress (its
-- windows light the dark) stands within LightRadius of them, measured flat to the edge of its footprint. This was the
-- lanterns' job until they were removed (user request 2026-12-16).
local Darkness = {}
local cfg
function Darkness.Start(c) cfg = c end
function Darkness.Stop() cfg = nil end

-- flat distance from pos to obj's footprint rectangle (0 on or inside it)
local function footprintDistance(obj, pos)
	local lp = obj.CFrame:PointToObjectSpace(Vector3.new(pos.X, obj.CFrame.Y, pos.Z))
	local dx = math.max(math.abs(lp.X) - obj.Size.X / 2, 0)
	local dz = math.max(math.abs(lp.Z) - obj.Size.Z / 2, 0)
	return math.sqrt(dx * dx + dz * dz)
end

function Darkness.TurretRangeMult(pos)
	if not cfg then return 1 end
	local PlacementService = require(script.Parent.Parent.PlacementService)
	local r = cfg.LightRadius or 35
	for _, obj in pairs(PlacementService:GetAll()) do
		if (obj.Kind == "Room" or (obj.Item and obj.Item.Fortress)) and not obj.Dead and obj.Size
			and footprintDistance(obj, pos) <= r then
			return 1
		end
	end
	return cfg.TurretRangeMult
end
return Darkness
