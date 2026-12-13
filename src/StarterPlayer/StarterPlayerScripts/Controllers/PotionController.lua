-- Phase 7: Luck potion button (under the left menu) showing the count, and an active-boost timer.
-- Server owns everything: this only calls MetaRequest("UsePotion", "Luck2x").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIKit = require(script.Parent.UIKit)

local PotionController = {}

function PotionController:Start()
	local player = Players.LocalPlayer
	local meta = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MetaRequest")
	local gui = UIKit.gui("MetaUI")
	local def = GameConfig.Potions and GameConfig.Potions.Luck2x or {}
	local potionName = def.Name or "2x Luck"

	local btn = UIKit.button(gui, {
		Name = "PotionButton", Position = UDim2.fromOffset(8, 216), Size = UDim2.fromOffset(100, 40),
		BackgroundColor3 = Color3.fromRGB(110, 200, 255), Max = 20, Visible = false,
	})
	local timer = UIKit.panel(gui, {
		Name = "BoostTimer", Position = UDim2.fromOffset(8, 262), Size = UDim2.fromOffset(132, 30), Visible = false,
		BackgroundColor3 = Color3.fromRGB(30, 80, 70),
	})
	local timerText = UIKit.label(timer, {
		Position = UDim2.fromOffset(4, 2), Size = UDim2.new(1, -8, 1, -4), TextColor3 = UIKit.Green, Max = 17,
	})

	-- Small toast for the result message
	local toast = UIKit.label(gui, {
		Name = "Toast", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(320, 30),
		Visible = false, Max = 20,
	})
	local toastToken = 0
	local function say(text, ok)
		toastToken += 1
		local my = toastToken
		toast.Text = tostring(text)
		toast.TextColor3 = ok and UIKit.Green or UIKit.Red
		toast.Visible = true
		task.delay(2.5, function()
			if my == toastToken then
				toast.Visible = false
			end
		end)
	end

	local endAt = 0
	local function count()
		return tonumber(player:GetAttribute("Potion_Luck2x")) or 0
	end
	local function refresh()
		btn.Visible = count() > 0
		btn.Text = "\u{1F9EA} x" .. count()
		local left = endAt - os.clock()
		timer.Visible = left > 0
		if left > 0 then
			local s = math.ceil(left)
			timerText.Text = string.format("%s %d:%02d", potionName, s // 60, s % 60)
		end
	end
	local function onBoost()
		endAt = os.clock() + (tonumber(player:GetAttribute("Boost_Luck2x")) or 0)
		refresh()
	end

	local busy = false
	btn.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local s, ok, msg = pcall(function()
				return meta:InvokeServer("UsePotion", "Luck2x")
			end)
			say(s and msg or "Could not use potion", s and ok)
			busy = false
		end)
	end)

	player:GetAttributeChangedSignal("Potion_Luck2x"):Connect(refresh)
	player:GetAttributeChangedSignal("Boost_Luck2x"):Connect(onBoost)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.25 then
			acc = 0
			refresh()
		end
	end)
	onBoost()
end

return PotionController
