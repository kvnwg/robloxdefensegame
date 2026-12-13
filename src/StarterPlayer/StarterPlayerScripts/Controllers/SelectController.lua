-- SelectController: outside build mode, a short click / tap on one of your own placed turrets or
-- structures selects it (Highlight) and shows a small panel with its name, health and a Pick up
-- button (PickupRequest). Only short taps count, so camera dragging on mobile is untouched.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local NumberFormat = require(RS.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)
local BuildController = require(script.Parent.BuildController)
local BuildGhost = require(script.Parent.BuildGhost)

local CLICK_TIME = 0.35
local CLICK_MOVE = 10

local SelectController = {}

function SelectController:Start()
	local player = Players.LocalPlayer
	local pickupRequest = RS:WaitForChild("Remotes"):WaitForChild("PickupRequest")
	local gui = UIKit.gui("BuildUI")

	local panel = UIKit.panel(gui, {
		Name = "SelectPanel", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.45, 0),
		Size = UDim2.new(0, 220, 0, 128), Visible = false,
	})
	local nameLabel = UIKit.label(panel, {
		Name = "ItemName", Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -60, 0, 26), Max = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local close = UIKit.button(panel, {
		Name = "Close", Text = "X", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.new(0, 38, 0, 32), BackgroundColor3 = UIKit.Red, Max = 20,
	})
	local healthLabel = UIKit.label(panel, {
		Name = "Health", Position = UDim2.new(0, 10, 0, 38), Size = UDim2.new(1, -20, 0, 22), Max = 17,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UIKit.Green,
	})
	local pickup = UIKit.button(panel, {
		Name = "Pickup", Text = "Pick up", Position = UDim2.new(0, 10, 1, -58), Size = UDim2.new(1, -20, 0, 48),
		BackgroundColor3 = Color3.fromRGB(235, 160, 70), Max = 22,
	})

	local highlight = Instance.new("Highlight")
	highlight.Name = "SelectHighlight"
	highlight.FillTransparency = 0.75
	highlight.FillColor = UIKit.Yellow
	highlight.OutlineColor = UIKit.Yellow
	highlight.Enabled = false
	highlight.Parent = BuildGhost.Folder()

	local selected, conns = nil, {}

	local function deselect()
		selected = nil
		for _, c in ipairs(conns) do
			c:Disconnect()
		end
		conns = {}
		highlight.Adornee = nil
		highlight.Enabled = false
		panel.Visible = false
	end

	local function refresh()
		if not selected then
			return
		end
		local hp = tonumber(selected:GetAttribute("Health")) or 0
		local max = tonumber(selected:GetAttribute("MaxHealth")) or 0
		if max > 0 then
			healthLabel.Text = "❤ " .. NumberFormat.Short(math.ceil(hp)) .. " / " .. NumberFormat.Short(max)
			healthLabel.TextColor3 = (hp / max) > 0.35 and UIKit.Green or UIKit.Red
		else
			healthLabel.Text = ""
		end
	end

	local function select(model)
		deselect()
		selected = model
		local item = ItemCatalog.ById[model:GetAttribute("ItemId")]
		local mutText = UIKit.mutationInfo(model:GetAttribute("Mutation"))
		nameLabel.Text = (mutText and (mutText .. " ") or "") .. (item and item.Name or model.Name)
		nameLabel.TextColor3 = item and UIKit.tierColor(item.Rarity) or UIKit.White
		highlight.Adornee = model
		highlight.Enabled = true
		panel.Visible = true
		table.insert(conns, model:GetAttributeChangedSignal("Health"):Connect(refresh))
		table.insert(conns, model:GetAttributeChangedSignal("MaxHealth"):Connect(refresh))
		table.insert(conns, model.AncestryChanged:Connect(function()
			if not model:IsDescendantOf(workspace) then
				deselect()
			end
		end))
		refresh()
	end

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Include

	local function trySelect(ray: Ray)
		if BuildController.IsBuilding() then
			return
		end
		local placed = workspace:FindFirstChild("Placed")
		if not placed then
			return
		end
		rayParams.FilterDescendantsInstances = { placed }
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, rayParams)
		local model = hit and hit.Instance
		while model and model.Parent ~= placed do
			model = model.Parent
		end
		if model and model:GetAttribute("Owner") == player.UserId then
			select(model)
		else
			deselect()
		end
	end

	-- Mouse: short click without dragging.
	local downAt, downPos = 0, Vector2.zero
	UIS.InputBegan:Connect(function(input, processed)
		if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
			downAt, downPos = os.clock(), UIS:GetMouseLocation()
		end
	end)
	UIS.InputEnded:Connect(function(input, processed)
		if processed or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		local pos = UIS:GetMouseLocation()
		if os.clock() - downAt <= CLICK_TIME and (pos - downPos).Magnitude <= CLICK_MOVE then
			trySelect(workspace.CurrentCamera:ViewportPointToRay(pos.X, pos.Y))
		end
	end)

	-- Touch: TouchTapInWorld only fires for short taps (not drags).
	UIS.TouchTapInWorld:Connect(function(pos, processedByUI)
		if not processedByUI then
			trySelect(workspace.CurrentCamera:ScreenPointToRay(pos.X, pos.Y))
		end
	end)

	pickup.Activated:Connect(function()
		local id = selected and selected:GetAttribute("PlacedId")
		if id then
			pickupRequest:FireServer(id)
		end
		deselect()
	end)
	close.Activated:Connect(deselect)
end

return SelectController
