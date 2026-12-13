-- DayNightService: cycles Lighting.ClockTime during a run using the world's DayNight settings.
-- Day maps to ClockTime 6 -> 18, night to 18 -> 30 (6). Exposes night multipliers.

local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")

local RunState = RS:WaitForChild("RunState")
local Announce = RS:WaitForChild("Remotes"):WaitForChild("Announce")

local DayNightService = {}

local settings -- world.Mechanics.DayNight or nil
local phase = 0 -- 0..1 through the cycle
local running = false
local isNight = false

local function setNight(value)
	if value == isNight then return end
	isNight = value
	RunState:SetAttribute("IsNight", value)
	Announce:FireAllClients("Night", { IsNight = value })
end

local function apply()
	local dayFraction = 1 - settings.NightFraction
	if phase < dayFraction then
		Lighting.ClockTime = 6 + 12 * (phase / dayFraction)
		setNight(false)
	else
		Lighting.ClockTime = (18 + 12 * ((phase - dayFraction) / settings.NightFraction)) % 24
		setNight(true)
	end
end

function DayNightService:Init()
	Lighting.ClockTime = 14
	task.spawn(function()
		while true do
			local dt = task.wait(0.1)
			if running and settings then
				phase = (phase + dt / settings.CycleSeconds) % 1
				apply()
			end
		end
	end)
end

function DayNightService:Start(world)
	settings = world.Mechanics and world.Mechanics.DayNight
	phase = 0.1 -- start in the morning
	running = settings ~= nil
	if not settings then
		Lighting.ClockTime = (world.Mechanics and world.Mechanics.ClockTime) or world.ClockTime or 14
		setNight(false)
	end
end

function DayNightService:Stop()
	running = false
end

-- Debug: jump to the start of night, or back to morning.
function DayNightService:Toggle()
	if not settings then return end
	phase = isNight and 0.05 or (1 - settings.NightFraction + 0.01)
	apply()
end

function DayNightService:HealthMult(): number
	return (isNight and settings and settings.NightEnemyHealthMult) or 1
end

function DayNightService:SpeedMult(): number
	return (isNight and settings and settings.NightEnemySpeedMult) or 1
end

return DayNightService
