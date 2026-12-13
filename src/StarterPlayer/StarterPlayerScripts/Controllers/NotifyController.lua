local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)

local NotifyController = {}

local KIND_COLORS = {
	error = Color3.fromRGB(235, 90, 90),
	info = Color3.fromRGB(150, 170, 255),
	success = Color3.fromRGB(120, 230, 110),
}
local KIND_ICONS = { error = "Warning", info = "Star", success = "Star" }

function NotifyController:Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local gui = UIKit.gui("NotifyUI")

	local holder = UIKit.new("Frame", {
		Name = "Toasts", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 235),
		Size = UDim2.new(0.5, 0, 0, 200), BackgroundTransparency = 1,
	}, gui)
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(240, 100), MaxSize = Vector2.new(420, 400) }, holder)
	UIKit.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, holder)

	-- keep the toasts just under the HUD stack (wave card / boss bar / hazard pill) on every screen size
	task.spawn(function()
		local hud = UIKit.gui("HUD")
		local stack = hud:WaitForChild("TopStack", 15)
		if not stack then return end
		local function place()
			local bottom = stack.AbsolutePosition.Y + stack.AbsoluteSize.Y
			holder.Position = UDim2.new(0.5, 0, 0, math.max(8, bottom - gui.AbsolutePosition.Y + 10))
		end
		stack:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
		stack:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
		place()
	end)

	local counter = 0

	local function toast(text, color, gold, iconKey)
		counter += 1
		local order = counter
		local h = gold and 42 or 34
		local t = UIKit.new("Frame", {
			Size = UDim2.new(1, 0, 0, h), LayoutOrder = order,
			BackgroundColor3 = gold and Color3.fromRGB(120, 84, 14) or UIKit.Panel,
		}, holder)
		UIKit.corner(t, 10)
		local st = UIKit.stroke(t, gold and 4 or 3, gold and UIKit.Yellow or color)
		UIKit.gradient(t, Color3.fromRGB(160, 155, 180))
		local ic = UIKit.icon(t, iconKey or (gold and "Trophy" or "Star"), {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.fromOffset(h - 8, h - 8),
		})
		local l = UIKit.label(t, {
			Text = text, TextColor3 = gold and UIKit.Yellow or color,
			Position = UDim2.new(0, h, 0, 3), Size = UDim2.new(1, -h - 8, 1, -6), Max = gold and 20 or 17,
		})
		UIKit.listIn(t, 0)
		for _, c in ipairs(holder:GetChildren()) do
			if c:IsA("Frame") and c.LayoutOrder < order - 3 then
				c:Destroy()
			end
		end
		task.delay(gold and 4 or 2.5, function()
			if not t.Parent then
				return
			end
			local info = TweenInfo.new(0.4)
			TweenService:Create(t, info, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(st, info, { Transparency = 1 }):Play()
			TweenService:Create(l, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			if ic:IsA("ImageLabel") then
				TweenService:Create(ic, info, { ImageTransparency = 1 }):Play()
			end
			task.wait(0.45)
			t:Destroy()
		end)
	end

	remotes:WaitForChild("Notify").OnClientEvent:Connect(function(text, kind)
		toast(tostring(text), KIND_COLORS[kind] or KIND_COLORS.info, false, KIND_ICONS[kind] or "Star")
	end)

	remotes:WaitForChild("Announce").OnClientEvent:Connect(function(kind, payload)
		if kind ~= "BigPull" or type(payload) ~= "table" then
			return
		end
		local text = tostring(payload.PlayerName) .. " rolled " .. tostring(payload.ItemName)
		if payload.Mutation then
			text = tostring(payload.PlayerName) .. " rolled " .. tostring(payload.Mutation) .. " " .. tostring(payload.ItemName)
		end
		text ..= " (" .. NumberFormat.Odds(tonumber(payload.EffectiveOdds) or 1) .. ")!"
		if payload.Scope == "global" then
			text = "[GLOBAL] " .. text
		end
		toast(text, UIKit.Yellow, true)
	end)
end

return NotifyController
