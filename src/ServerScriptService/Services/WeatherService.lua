-- WeatherService: runs the current world's environmental mechanics (Worlds.<w>.Mechanics) during a run.
-- Each mechanic is a module in Services.Mechanics named like its Mechanics key (Sandstorm, Heat, ...)
-- with Start(cfg, ctx) / Stop() and optional TurretRangeMult(pos) / Tick(dt).
-- ctx = { World, Weather = this service }. Storms use :Cycle() which sets RunState Weather / WeatherUntil
-- (clients draw fog and particles from those). Player attribute Sheltered is kept up to date.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunState = RS:WaitForChild("RunState")
local ShelterService = require(script.Parent.ShelterService)

local WeatherService = {}
local active = {}   -- [name] = module
local runId = 0

function WeatherService:Active(name) return active[name] end

-- Random storm cycle: waits MinGap..MaxGap, then the storm lasts Duration seconds.
function WeatherService:Cycle(name, cfg, onStart, onStop)
	local id = runId
	task.spawn(function()
		local rng = Random.new()
		while id == runId do
			task.wait(rng:NextNumber(cfg.MinGap or 60, cfg.MaxGap or 120))
			if id ~= runId then return end
			local state = RunState:GetAttribute("State")
			if state == "Wave" or state == "Intermission" then
				RunState:SetAttribute("Weather", name)
				RunState:SetAttribute("WeatherUntil", workspace:GetServerTimeNow() + (cfg.Duration or 20))
				RunState:SetAttribute("WeatherFog", cfg.FogEnd)
				local ann = RS.Remotes:FindFirstChild("Announce")
				if ann then ann:FireAllClients("Weather", { Name = name }) end
				if onStart then onStart() end
				task.wait(cfg.Duration or 20)
				if RunState:GetAttribute("Weather") == name then RunState:SetAttribute("Weather", nil) end
				if onStop then onStop() end
			end
		end
	end)
end

function WeatherService:IsStorm(name) return RunState:GetAttribute("Weather") == name end

function WeatherService:TurretRangeMult(pos)
	local m = 1
	for _, mod in pairs(active) do
		if mod.TurretRangeMult then m *= mod.TurretRangeMult(pos) end
	end
	return m
end

function WeatherService:Start(world)
	self:Stop()
	runId += 1
	local ctx = { World = world, Weather = self, RunId = runId }
	for name, cfg in pairs(world.Mechanics or {}) do
		local modScript = script.Parent.Mechanics:FindFirstChild(name)
		if modScript then
			local mod = require(modScript)
			active[name] = mod
			task.spawn(mod.Start, cfg, ctx)
		end
	end
end

function WeatherService:Stop()
	runId += 1
	for _, mod in pairs(active) do pcall(mod.Stop) end
	table.clear(active)
	RunState:SetAttribute("Weather", nil)
	RunState:SetAttribute("WeatherFog", nil)
end

-- damage a player by a fraction of max health (environment)
function WeatherService:HurtPlayer(player, fraction)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		hum:TakeDamage(hum.MaxHealth * fraction)
		player:SetAttribute("EnvHurtAt", os.clock()) -- blocks out-of-combat regen
	end
end

function WeatherService:Init()
	task.spawn(function()
		while true do
			local dt = task.wait(0.5)
			local running = next(active) ~= nil
			for _, p in ipairs(Players:GetPlayers()) do
				local sheltered = running and ShelterService:PlayerSheltered(p) or nil
				p:SetAttribute("Sheltered", sheltered)
			end
			if running then
				for _, mod in pairs(active) do
					if mod.Tick then
						local ok, err = pcall(mod.Tick, dt)
						if not ok then warn("[WeatherService] " .. tostring(err)) end
					end
				end
			end
		end
	end)
end

return WeatherService
