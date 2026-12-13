-- Blizzard (Snow): random blizzards (fog + snow particles on clients). Frost builds faster during one.
local Blizzard = {}
function Blizzard.Start(cfg, ctx) ctx.Weather:Cycle("Blizzard", cfg) end
function Blizzard.Stop() end
return Blizzard
