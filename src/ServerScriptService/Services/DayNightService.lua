-- DayNightService: cycles Lighting.ClockTime during a run using the world's DayNight settings.
-- Day sweeps ClockTime across Lighting.DayClock (default 6 -> 18); night continues from dusk round to
-- the next morning. When day/night flips, LightingService tweens Lighting and the post effects between
-- Worlds.<w>.Lighting and its Night overrides. Exposes night multipliers.

local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")

local RunState = RS:WaitForChild("RunState")
local Announce = RS:WaitForChild("Remotes"):WaitForChild("Announce")
local LightingService = require(script.Parent.LightingService)

local DayNightService = {}

local TRANSITION_SECONDS = 6
local settings -- world.Mechanics.DayNight or nil
local dayStart, dayEnd = 6, 18
local phase = 0 -- 0..1 through the cycle
local running = false
local isNight = false

local function setNight(value, seconds)
	if value == isNight then return end
	isNight = value
	RunState:SetAttribute("IsNight", value)
	Announce:FireAllClients("Night", { IsNight = value })
	LightingService:TweenNight(value, seconds or TRANSITION_SECONDS)
end

local function apply(seconds)
	local dayFraction = 1 - settings.NightFraction
	if phase < dayFraction then
		Lighting.ClockTime = dayStart + (dayEnd - dayStart) * (phase / dayFraction)
		setNight(false, seconds)
	else
		local nightLength = 24 - (dayEnd - dayStart)
		Lighting.ClockTime = (dayEnd + nightLength * ((phase - dayFraction) / settings.NightFraction)) % 24
		setNight(true, seconds)
	end
end

function DayNightService:Init()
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
	local look = world.Lighting
	local clock = look and look.DayClock
	dayStart, dayEnd = clock and clock[1] or 6, clock and clock[2] or 18
	phase = 0.1 -- start in the morning
	running = settings ~= nil
	-- MapService already applied the day look; make sure we start from day without a tween
	isNight = false
	RunState:SetAttribute("IsNight", false)
	if not settings then
		Lighting.ClockTime = (look and look.ClockTime) or (world.Mechanics and world.Mechanics.ClockTime) or world.ClockTime or 14
	else
		apply()
	end
end

function DayNightService:Stop()
	running = false
end

-- Debug: jump to the start of night, or back to morning.
function DayNightService:Toggle()
	if not settings then return end
	phase = isNight and 0.05 or (1 - settings.NightFraction + 0.01)
	apply(2)
end

function DayNightService:IsNight(): boolean
	return isNight
end

function DayNightService:HealthMult(): number
	return (isNight and settings and settings.NightEnemyHealthMult) or 1
end

function DayNightService:SpeedMult(): number
	return (isNight and settings and settings.NightEnemySpeedMult) or 1
end

return DayNightService
