-- PoisonFog (Swamp): random fog banks; players outside shelter take damage while it lasts
-- (player attribute Poisoned).
local Players = game:GetService("Players")
local PoisonFog = {}
local cfg, weather

function PoisonFog.Start(c, ctx)
	cfg, weather = c, ctx.Weather
	weather:Cycle("PoisonFog", cfg)
end
function PoisonFog.Stop()
	cfg = nil
	for _, p in ipairs(Players:GetPlayers()) do p:SetAttribute("Poisoned", nil) end
end

function PoisonFog.Tick(dt)
	if not cfg then return end
	local storm = weather:IsStorm("PoisonFog")
	for _, p in ipairs(Players:GetPlayers()) do
		local hit = storm and not p:GetAttribute("Sheltered")
		p:SetAttribute("Poisoned", hit or nil)
		if hit then weather:HurtPlayer(p, cfg.DamagePerSecond * dt) end
	end
end

return PoisonFog
