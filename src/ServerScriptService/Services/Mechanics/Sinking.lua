-- Sinking (Swamp): structures on the ground slowly sink into the mud and lose health, unless they
-- are platforms or mounted on a platform/room (raised). Max sink depth MaxSink studs.
local Sinking = {}
local cfg
local sunk = {} -- [obj] = studs

function Sinking.Start(c) cfg = c table.clear(sunk) end
function Sinking.Stop() cfg = nil table.clear(sunk) end

function Sinking.Tick(dt)
	if not cfg then return end
	local PlacementService = require(script.Parent.Parent.PlacementService)
	for _, obj in pairs(PlacementService:GetAll()) do
		if obj.Category == "Structure" and obj.Kind ~= "Platform" and obj.Host == nil and not obj.Dead then
			local s = sunk[obj] or 0
			if s < cfg.MaxSink then
				local step = math.min(cfg.SinkPerSecond * dt, cfg.MaxSink - s)
				sunk[obj] = s + step
				obj.Model:PivotTo(obj.Model:GetPivot() - Vector3.new(0, step, 0))
			end
			PlacementService:Damage(obj, obj.MaxHealth * cfg.HealthLossPerSecond * dt)
		end
	end
	for obj in pairs(sunk) do if obj.Dead then sunk[obj] = nil end end
end

return Sinking
