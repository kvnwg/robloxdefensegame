-- Meteors (Sky Realm): meteor showers strike random spots (about half aimed at placed things).
local Impacts = require(script.Parent.Impacts)
local Meteors = {}
function Meteors.Start(cfg, ctx)
	ctx.Weather:Cycle("Meteors", { MinGap = cfg.MinGap, MaxGap = cfg.MaxGap, Duration = 6 }, function()
		for i, pos in ipairs(Impacts.PickTargets(5, 320)) do
			task.delay(i * 0.5, Impacts.Strike, pos, cfg.Radius, cfg.StructureDamage, cfg.PlayerDamage, Color3.fromRGB(255, 170, 80))
		end
	end)
end
function Meteors.Stop() end
return Meteors
