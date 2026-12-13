-- Sandstorm (Desert): random storms; while one blows, turret range x TurretRangeMult.
local Sandstorm = {}
local cfg, weather

function Sandstorm.Start(c, ctx)
	cfg, weather = c, ctx.Weather
	weather:Cycle("Sandstorm", cfg)
end

function Sandstorm.TurretRangeMult()
	return (weather and weather:IsStorm("Sandstorm")) and cfg.TurretRangeMult or 1
end

function Sandstorm.Stop() weather = nil end

return Sandstorm
