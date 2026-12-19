-- Sinking (Swamp): structures on the ground slowly sink into the mud, at most MaxSink studs; platforms don't. Every
-- structure that isn't mounted in a slot loses health in the mud (stacked pieces too, as before).
-- A piece stacked on another structure doesn't sink by itself: it goes down with what it stands on, and so do the
-- turrets mounted on a sinking structure (PlacementService:Sink). Until 2026-12-19 only the structure itself moved, so
-- its turrets and the pieces on it hung in the air over it (user report 2026-12-19, "there''s three turrets in the
-- skym remove them").
local Sinking = {}
local cfg

function Sinking.Start(c) cfg = c end
function Sinking.Stop() cfg = nil end

function Sinking.Tick(dt)
	if not cfg then return end
	local PlacementService = require(script.Parent.Parent.PlacementService)
	local drops = {} -- [structure on the ground] = studs it sinks this tick (obj.Sunk: how far it went, PlacementService)
	for _, obj in pairs(PlacementService:GetAll()) do
		if obj.Category == "Structure" and obj.Kind ~= "Platform" and obj.Host == nil and not obj.Dead then
			local s = obj.Sunk or 0
			if obj.StackedOn == nil and s < cfg.MaxSink then
				drops[obj] = math.min(cfg.SinkPerSecond * dt, cfg.MaxSink - s)
			end
			PlacementService:Damage(obj, obj.MaxHealth * cfg.HealthLossPerSecond * dt)
		end
	end
	if next(drops) then PlacementService:Sink(drops) end
end

return Sinking
