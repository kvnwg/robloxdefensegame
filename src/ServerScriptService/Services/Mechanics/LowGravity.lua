-- LowGravity (Sky Realm): workspace gravity is lowered for the run.
local LowGravity = {}
local DEFAULT = 196.2
function LowGravity.Start(cfg) workspace.Gravity = cfg.Gravity end
function LowGravity.Stop() workspace.Gravity = DEFAULT end
return LowGravity
