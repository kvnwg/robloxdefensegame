-- WeatherController: draws world weather on the client from RunState Weather / WeatherFog
-- (fog + blowing particles around the camera) and warns the player when the environment hurts them
-- (player attributes HeatExposed, Frost (0-1), Poisoned).
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local UIKit = require(script.Parent.UIKit)

local WeatherController = {}

local LOOK = {
	Sandstorm = { Fog = Color3.fromRGB(225, 185, 120), Particle = Color3.fromRGB(230, 195, 130), Rate = 120, Speed = 60 },
	Blizzard  = { Fog = Color3.fromRGB(225, 235, 245), Particle = Color3.fromRGB(255, 255, 255), Rate = 160, Speed = 40 },
	PoisonFog = { Fog = Color3.fromRGB(120, 160, 80),  Particle = Color3.fromRGB(150, 200, 90),  Rate = 40,  Speed = 6 },
}

function WeatherController:Start()
	local player = Players.LocalPlayer
	local RunState = RS:WaitForChild("RunState")
	local baseFogEnd, baseFogColor = Lighting.FogEnd, Lighting.FogColor

	-- particles follow the camera
	local holder = Instance.new("Part")
	holder.Name = "WeatherFx"
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.new(80, 1, 80)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Lifetime = NumberRange.new(1.5, 2.5)
	emitter.Size = NumberSequence.new(0.6)
	emitter.Transparency = NumberSequence.new(0.3)
	emitter.SpreadAngle = Vector2.new(20, 20)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Parent = holder
	holder.Parent = workspace.CurrentCamera

	local function apply()
		local w = RunState:GetAttribute("Weather")
		local look = w and LOOK[w]
		if look then
			baseFogEnd = Lighting.FogEnd > 5000 and Lighting.FogEnd or baseFogEnd
			TweenService:Create(Lighting, TweenInfo.new(3), { FogEnd = RunState:GetAttribute("WeatherFog") or 150, FogColor = look.Fog }):Play()
			emitter.Color = ColorSequence.new(look.Particle)
			emitter.Rate = look.Rate
			emitter.Speed = NumberRange.new(look.Speed * 0.7, look.Speed)
			emitter.Enabled = true
		else
			TweenService:Create(Lighting, TweenInfo.new(3), { FogEnd = baseFogEnd, FogColor = baseFogColor }):Play()
			emitter.Enabled = false
		end
	end
	RunState:GetAttributeChangedSignal("Weather"):Connect(apply)
	-- Sky Realm wind gusts push the local character
	RS:WaitForChild("Remotes"):WaitForChild("Announce").OnClientEvent:Connect(function(kind, payload)
		if kind ~= "Weather" or type(payload) ~= "table" or payload.Name ~= "Wind" then return end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or typeof(payload.Dir) ~= "Vector3" then return end
		local att = Instance.new("Attachment")
		att.Parent = root
		local force = Instance.new("VectorForce")
		force.Attachment0 = att
		force.RelativeTo = Enum.ActuatorRelativeTo.World
		force.ApplyAtCenterOfMass = true
		force.Force = payload.Dir * (payload.Force or 60) * root.AssemblyMass * 10
		force.Parent = root
		task.delay(payload.Duration or 3, function() force:Destroy() att:Destroy() end)
	end)
	apply()
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		holder.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 25, 0))
	end)

	-- hazard warning pill (top center, under the HUD)
	local gui = Instance.new("ScreenGui")
	gui.Name = "WeatherUI"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local pill = UIKit.label(gui, {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.fromOffset(330, 30),
		BackgroundTransparency = 0.25, BackgroundColor3 = Color3.fromRGB(150, 40, 30), Text = "", Max = 18,
	})
	pill.Visible = false
	local function refresh()
		local frost = player:GetAttribute("Frost") or 0
		local text
		if player:GetAttribute("HeatExposed") then
			text = "☀ Scorching sun! Find shade or a room"
		elseif frost > 0.05 then
			text = ("❄ Frost %d%%  Get inside a room"):format(math.floor(frost * 100))
		elseif player:GetAttribute("Poisoned") then
			text = "☠ Poison fog! Take shelter"
		end
		pill.Visible = text ~= nil
		if text then pill.Text = text end
	end
	for _, a in ipairs({ "HeatExposed", "Frost", "Poisoned" }) do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	refresh()
end

return WeatherController
