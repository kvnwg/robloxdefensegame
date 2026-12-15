-- Eruption (Volcano): random eruptions throw lava rocks; about half land on placed things.
local Impacts = require(script.Parent.Impacts)
local Eruption = {}
function Eruption.Start(cfg, ctx)
	ctx.Weather:Cycle("Eruption", { MinGap = cfg.MinGap, MaxGap = cfg.MaxGap, Duration = cfg.Duration or 9 }, function()
		for i, pos in ipairs(Impacts.PickTargets(cfg.Rocks, 300)) do
			task.delay(i * 0.35, Impacts.Strike, pos, cfg.Radius, cfg.StructureDamage, cfg.PlayerDamage, Color3.fromRGB(255, 110, 30))
		end
	end)
end
function Eruption.Stop() end
return Eruption
