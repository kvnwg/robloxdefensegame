-- CameraShakeController: subtle camera shake.
--   CameraShakeController.Shake(intensity, duration)            -- intensity ~0.2 (light) .. 1.5 (huge)
--   CameraShakeController.ShakeAt(pos, intensity, duration, radius) -- falls off with camera distance
-- Shakes add up (strongest wins per moment) and are applied as a small CFrame offset after the
-- camera scripts run (BindToRenderStep at Camera + 1). Off when LocalPlayer attribute
-- "CameraShakeOn" is false (nil = on). Tunables in Shared.Data.Fx.Shake.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Fx = require(RS.Shared.Data.Fx)

local CameraShakeController = { Offset = CFrame.identity } -- Offset: this frame's shake, for a camera that is written after it (PilotKit)

local shakes = {} -- { Intensity, Start, Duration }
local bound = false
local seed = math.random() * 100

local function enabled()
	local p = Players.LocalPlayer
	return p ~= nil and p:GetAttribute("CameraShakeOn") ~= false
end

local function step()
	local now = os.clock()
	local amount = 0
	for i = #shakes, 1, -1 do
		local s = shakes[i]
		local a = 1 - (now - s.Start) / s.Duration
		if a <= 0 then
			table.remove(shakes, i)
		else
			amount = math.max(amount, s.Intensity * a * a)
		end
	end
	CameraShakeController.Offset = CFrame.identity
	if #shakes == 0 then
		RunService:UnbindFromRenderStep("FxCameraShake")
		bound = false
		return
	end
	local cam = workspace.CurrentCamera
	if not cam or amount <= 0 or not enabled() then
		return
	end
	local cfg = Fx.Shake
	amount = math.min(amount, 1.5) / 1.5
	local t = now * cfg.Frequency
	local x = math.noise(seed, t) * 2
	local y = math.noise(seed + 10, t) * 2
	local r = math.noise(seed + 20, t) * 2
	local m = cfg.MaxIntensity * amount
	local offset = CFrame.new(x * m, y * m, 0) * CFrame.Angles(0, 0, math.rad(r * cfg.MaxAngle * amount))
	CameraShakeController.Offset = offset
	cam.CFrame = cam.CFrame * offset
end

function CameraShakeController.Shake(intensity: number, duration: number)
	intensity = tonumber(intensity) or 0
	duration = tonumber(duration) or 0.3
	if intensity <= 0 or duration <= 0 or not enabled() then
		return
	end
	if #shakes >= 8 then
		table.remove(shakes, 1)
	end
	table.insert(shakes, { Intensity = intensity, Start = os.clock(), Duration = duration })
	if not bound then
		bound = true
		RunService:BindToRenderStep("FxCameraShake", Enum.RenderPriority.Camera.Value + 1, step)
	end
end

function CameraShakeController.ShakeAt(pos: Vector3, intensity: number, duration: number, radius: number)
	local cam = workspace.CurrentCamera
	if not cam or typeof(pos) ~= "Vector3" then
		return
	end
	radius = radius or 60
	local d = (cam.Focus.Position - pos).Magnitude
	if d >= radius then
		return
	end
	CameraShakeController.Shake(intensity * (1 - d / radius), duration)
end

function CameraShakeController:Start()
	local p = Players.LocalPlayer
	if p:GetAttribute("CameraShakeOn") == nil then
		p:SetAttribute("CameraShakeOn", true)
	end
end

return CameraShakeController
