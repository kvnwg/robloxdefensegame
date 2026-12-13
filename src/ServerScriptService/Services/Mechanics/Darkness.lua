-- Darkness (Haunted Forest): turrets only see TurretRangeMult of their range unless a Lantern
-- (placed structure with Kind = "Lantern") stands within LanternRadius of them.
local Darkness = {}
local cfg
function Darkness.Start(c) cfg = c end
function Darkness.Stop() cfg = nil end
function Darkness.TurretRangeMult(pos)
	if not cfg then return 1 end
	local PlacementService = require(script.Parent.Parent.PlacementService)
	for _, obj in pairs(PlacementService:GetAll()) do
		if obj.Kind == "Lantern" then
			local r = obj.Item.LightRadius or cfg.LanternRadius
			if (obj.CFrame.Position - pos).Magnitude <= r then return 1 end
		end
	end
	return cfg.TurretRangeMult
end
return Darkness
