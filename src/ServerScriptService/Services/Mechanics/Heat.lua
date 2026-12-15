-- Heat (Desert): players in direct sun lose DamagePerSecond x max health per second, unless sheltered
-- (inside a fortress room or under shade). Only during the run's active states.
local Players = game:GetService("Players")
local RunState = game:GetService("ReplicatedStorage"):WaitForChild("RunState")
local Heat = {}
local cfg, weather

function Heat.Start(c, ctx) cfg, weather = c, ctx.Weather end
function Heat.Stop()
	cfg = nil
	-- clear the flag, or the "Scorching sun" pill stays up in the next world's run
	for _, p in ipairs(Players:GetPlayers()) do p:SetAttribute("HeatExposed", nil) end
end

function Heat.Tick(dt)
	if not cfg then return end
	local st = RunState:GetAttribute("State")
	if st ~= "Wave" and st ~= "Intermission" then return end
	for _, p in ipairs(Players:GetPlayers()) do
		local exposed = p:GetAttribute("Sheltered") ~= true
		p:SetAttribute("HeatExposed", exposed or nil)
		if exposed then weather:HurtPlayer(p, cfg.DamagePerSecond * dt) end
	end
end

return Heat
