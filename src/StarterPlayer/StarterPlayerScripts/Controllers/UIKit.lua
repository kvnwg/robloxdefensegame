-- Shared UI helpers for the rolling UI controllers (no Start needed).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local Mutations = require(ReplicatedStorage.Shared.Data.Mutations)
local Traits = require(ReplicatedStorage.Shared.Data.Traits)

local UIKit = {}

UIKit.Font = Enum.Font.FredokaOne
UIKit.Panel = Color3.fromRGB(58, 44, 88)
UIKit.Dark = Color3.fromRGB(40, 30, 60)
UIKit.Yellow = Color3.fromRGB(255, 214, 90)
UIKit.Green = Color3.fromRGB(120, 230, 110)
UIKit.Grey = Color3.fromRGB(105, 100, 125)
UIKit.Red = Color3.fromRGB(235, 90, 90)
UIKit.White = Color3.new(1, 1, 1)

function UIKit.new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

function UIKit.corner(parent, r)
	return UIKit.new("UICorner", { CornerRadius = UDim.new(0, r or 12) }, parent)
end

function UIKit.stroke(parent, thickness, color)
	return UIKit.new("UIStroke", {
		Thickness = thickness or 3,
		Color = color or UIKit.Dark,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

-- White FredokaOne text with dark outline. props.Max = max text size.
function UIKit.label(parent, props)
	props = props or {}
	local max = props.Max or 22
	props.Max = nil
	local base = {
		BackgroundTransparency = 1,
		Font = UIKit.Font,
		TextColor3 = UIKit.White,
		TextScaled = true,
		TextStrokeColor3 = UIKit.Dark,
		TextStrokeTransparency = 0.2,
		Text = "",
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	local l = UIKit.new("TextLabel", base, parent)
	UIKit.new("UITextSizeConstraint", { MaxTextSize = max, MinTextSize = 6 }, l)
	return l
end

function UIKit.button(parent, props)
	props = props or {}
	local max = props.Max or 22
	props.Max = nil
	local base = {
		Font = UIKit.Font,
		TextColor3 = UIKit.White,
		TextScaled = true,
		TextStrokeColor3 = UIKit.Dark,
		TextStrokeTransparency = 0.2,
		BackgroundColor3 = UIKit.Green,
		AutoButtonColor = true,
		Text = "",
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	local b = UIKit.new("TextButton", base, parent)
	UIKit.new("UITextSizeConstraint", { MaxTextSize = max, MinTextSize = 6 }, b)
	UIKit.corner(b, 12)
	UIKit.stroke(b, 3)
	UIKit.pressFx(b)
	return b
end

-- Press feedback: a quick squash-and-bounce on Activated (skipped if the button already has its own UIScale).
function UIKit.pressFx(button)
	button.Activated:Connect(function()
		local sc = button:FindFirstChildOfClass("UIScale")
		if not sc then
			sc = Instance.new("UIScale")
			sc.Name = "PressScale"
			sc.Parent = button
		elseif sc.Name ~= "PressScale" then
			return
		end
		sc.Scale = 0.9
		TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
end

function UIKit.panel(parent, props)
	local base = { BackgroundColor3 = UIKit.Panel, BorderSizePixel = 0 }
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	local p = UIKit.new("Frame", base, parent)
	UIKit.corner(p, 14)
	UIKit.stroke(p, 4)
	return p
end

function UIKit.gui(name)
	return Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild(name)
end

function UIKit.rarity(tier)
	return Rarities.ById[tier]
end

function UIKit.isRainbow(tier)
	local r = Rarities.ById[tier]
	return r ~= nil and r.Rainbow == true
end

function UIKit.tierColor(tier)
	local r = Rarities.ById[tier]
	return r and r.Color or UIKit.White
end

function UIKit.hue(t, speed)
	return Color3.fromHSV((t * (speed or 0.6)) % 1, 0.65, 1)
end

function UIKit.mutationInfo(id)
	local m = id and Mutations.ById[id]
	if not m then
		return nil
	end
	return string.upper(m.Name or tostring(id)) .. " x" .. tostring(m.Multiplier or 1), m.Color or UIKit.Yellow, m
end

function UIKit.traitName(id)
	local t = id and Traits.ById[id]
	return t and t.Name or (id and tostring(id)) or nil
end

function UIKit.mutationMult(id)
	local m = id and Mutations.ById[id]
	return m and m.Multiplier or 1
end

return UIKit
