-- PlacedHealthController: small client-side health bars over damaged placed turrets/structures
-- (from their Health / MaxHealth attributes). Shown only while Health < MaxHealth and the object is
-- within SHOW_DISTANCE studs of the camera. Checked a few times per second, not every frame.

local Players = game:GetService("Players")

local UIKit = require(script.Parent.UIKit)

local SHOW_DISTANCE = 120
local INTERVAL = 0.3

local PlacedHealthController = {}

function PlacedHealthController:Start()
	local holder = Instance.new("Folder")
	holder.Name = "PlacedHealthBars"
	holder.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local bars = {} -- model -> { Gui, Fill }

	local function makeBar(model)
		local hb = model.PrimaryPart
		local bb = Instance.new("BillboardGui")
		bb.Name = "HP_" .. tostring(model:GetAttribute("PlacedId"))
		bb.Adornee = hb
		bb.Size = UDim2.fromOffset(64, 9)
		bb.StudsOffsetWorldSpace = Vector3.new(0, hb.Size.Y / 2 + 1.5, 0)
		bb.MaxDistance = SHOW_DISTANCE
		bb.ResetOnSpawn = false
		local back = UIKit.new("Frame", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = UIKit.Dark, BorderSizePixel = 0,
		}, bb)
		UIKit.corner(back, 4)
		local fill = UIKit.new("Frame", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = UIKit.Green, BorderSizePixel = 0,
		}, back)
		UIKit.corner(fill, 4)
		bb.Parent = holder
		return { Gui = bb, Fill = fill }
	end

	local function update()
		local placed = workspace:FindFirstChild("Placed")
		local camPos = workspace.CurrentCamera.CFrame.Position
		local seen = {}
		if placed then
			for _, model in ipairs(placed:GetChildren()) do
				local hp = tonumber(model:GetAttribute("Health"))
				local max = tonumber(model:GetAttribute("MaxHealth"))
				local hb = model:IsA("Model") and model.PrimaryPart
				if hb and hp and max and max > 0 and hp < max and (hb.Position - camPos).Magnitude <= SHOW_DISTANCE then
					seen[model] = true
					local bar = bars[model] or makeBar(model)
					bars[model] = bar
					local f = math.clamp(hp / max, 0, 1)
					bar.Fill.Size = UDim2.fromScale(f, 1)
					bar.Fill.BackgroundColor3 = f > 0.35 and UIKit.Green or UIKit.Red
				end
			end
		end
		for model, bar in pairs(bars) do
			if not seen[model] then
				bar.Gui:Destroy()
				bars[model] = nil
			end
		end
	end

	task.spawn(function()
		while true do
			local ok, err = pcall(update)
			if not ok then
				warn("[PlacedHealthController] " .. tostring(err))
			end
			task.wait(INTERVAL)
		end
	end)
end

return PlacedHealthController
