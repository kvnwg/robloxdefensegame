-- TurretTagController: a tag over every placed turret (user request 2026-12-14: "when turrets are put down, the rarity
-- and dps should be shown above it").
--   * tier name in its rarity colours (RarityText ramp: shine from Legendary, drifting / rainbow on the top tiers)
--   * DPS = Damage x shots per second (ItemStats with the turret's mutation and trait, the same numbers as its card)
--   * the turret's health bar while it is damaged (PlacedHealthController leaves turrets to this tag)
-- It sits just above the model's top and pops in when the placement assembly locks (PlaceAssemblyController).
-- Only turrets within UI.TurretTag.MaxDistance of the camera get one. Tunables: Data.UI.TurretTag.
-- Structures and traps get a smaller tag too (user request 2026-12-14: "wherever an item is, always have its rarity
-- shown"): tier name + what it is (WALL, ROOM, TRAP...) and the health bar, within StructureMaxDistance.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = require(RS.Shared.Data.UI)
local Rarities = require(RS.Shared.Data.Rarities)
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local ItemStats = require(RS.Shared.Util.ItemStats)
local NumberFormat = require(RS.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)
local RarityText = require(script.Parent.RarityText)
local PlaceAssembly = require(script.Parent.PlaceAssemblyController)

local CFG = UI.TurretTag
local TurretTagController = {}

local RED = Color3.fromRGB(240, 75, 70)
local YELLOW = Color3.fromRGB(255, 205, 70)
local GREEN = Color3.fromRGB(110, 230, 100)
local HP_TWEEN = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local tags = {} -- [model] = { Gui, Tier, Hp, Fill, Frac }
local firstSeen = {} -- [model] = os.clock() it was first in range (a new model waits one check, so the assembly hides it first)
local holder

local function healthColor(f)
	if f < 0.5 then return RED:Lerp(YELLOW, f / 0.5) end
	return YELLOW:Lerp(GREEN, (f - 0.5) / 0.5)
end

local function hex(c) return string.format("#%02X%02X%02X", c.R * 255, c.G * 255, c.B * 255) end

function TurretTagController.DpsOf(model)
	local item = ItemCatalog.Get(model:GetAttribute("ItemId") or "")
	if not item then return nil, nil end
	local st = ItemStats.Compute(item, model:GetAttribute("Mutation"), model:GetAttribute("Trait"))
	return (st.Damage or 0) * (st.FireRate or 0), item
end

local function make(model)
	local hb = model.PrimaryPart
	local dps, item = TurretTagController.DpsOf(model)
	if not hb or not item then return nil end
	local tier = Rarities.ById[item.Rarity]
	local isTurret = item.Category == "Turret"
	local SC = isTurret and 1 or (CFG.StructureScale or 0.8)

	local cf, size = model:GetBoundingBox()
	local top = (cf.Position.Y + size.Y / 2) - hb.Position.Y

	local bb = Instance.new("BillboardGui")
	bb.Name = "Tag_" .. tostring(model:GetAttribute("PlacedId"))
	bb.Adornee = hb
	bb.Size = UDim2.new(CFG.StudsW * SC, CFG.Width * SC, CFG.StudsH * SC, CFG.Height * SC)
	bb.StudsOffsetWorldSpace = Vector3.new(0, top + CFG.Lift, 0)
	bb.MaxDistance = isTurret and CFG.MaxDistance or (CFG.StructureMaxDistance or 90)
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	bb.ResetOnSpawn = false

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = bb
	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = root
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 1)
	list.Parent = root

	local tierLabel = Instance.new("TextLabel")
	tierLabel.Name = "Tier"
	tierLabel.LayoutOrder = 1
	tierLabel.BackgroundTransparency = 1
	tierLabel.Size = UDim2.new(1, 0, 0, math.floor((CFG.TierSize + 2) * SC + 0.5))
	tierLabel.FontFace = UIKit.Fonts.Display
	tierLabel.TextSize = math.floor(CFG.TierSize * SC + 0.5)
	tierLabel.Text = string.upper((tier and tier.Name) or item.Rarity or "")
	tierLabel.TextColor3 = (tier and tier.Color) or Color3.new(1, 1, 1)
	tierLabel.Parent = root
	local ts = Instance.new("UIStroke")
	ts.Color, ts.Thickness = CFG.Stroke, 1.6
	ts.Parent = tierLabel

	local dpsLabel = Instance.new("TextLabel")
	dpsLabel.Name = "Dps"
	dpsLabel.LayoutOrder = 2
	dpsLabel.BackgroundTransparency = 1
	dpsLabel.FontFace = UIKit.Fonts.Display
	dpsLabel.TextColor3 = Color3.new(1, 1, 1)
	dpsLabel.RichText = true
	if isTurret then
		dpsLabel.Size = UDim2.new(1, 0, 0, CFG.DpsSize + 2)
		dpsLabel.TextSize = CFG.DpsSize
		dpsLabel.Text = string.format('%s <font size="%d" color="%s">DPS</font>', NumberFormat.Short(math.floor(dps + 0.5)),
			CFG.UnitSize, hex(CFG.UnitColor))
	else
		-- what it is: WALL, ROOM, PLATFORM, LANTERN, BARRICADE or TRAP
		local what = item.Trap and "TRAP" or string.upper(tostring(item.Kind or item.Category))
		if item.LanternBoost then what = what .. "  +" .. math.floor(item.LanternBoost * 100 + 0.5) .. "% TURRETS" end
		dpsLabel.Size = UDim2.new(1, 0, 0, CFG.UnitSize + 3)
		dpsLabel.TextSize = CFG.UnitSize + 1
		dpsLabel.TextColor3 = CFG.UnitColor
		dpsLabel.Text = what
	end
	dpsLabel.Parent = root
	local ds = Instance.new("UIStroke")
	ds.Color, ds.Thickness = CFG.Stroke, 2
	ds.Parent = dpsLabel

	local hpBack = Instance.new("Frame")
	hpBack.Name = "Health"
	hpBack.LayoutOrder = 3
	hpBack.Visible = false
	hpBack.Size = UDim2.fromOffset(math.floor(CFG.Health.Width * SC), CFG.Health.Height)
	hpBack.BackgroundColor3 = Color3.fromRGB(45, 38, 62)
	hpBack.BackgroundTransparency = 0.15
	hpBack.BorderSizePixel = 0
	hpBack.Parent = root
	Instance.new("UICorner", hpBack).CornerRadius = UDim.new(0.5, 0)
	local hs = Instance.new("UIStroke")
	hs.Thickness, hs.Color = 1.5, Color3.fromRGB(20, 16, 30)
	hs.Parent = hpBack
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = GREEN
	fill.BorderSizePixel = 0
	fill.Parent = hpBack
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0.5, 0)

	bb.Parent = holder
	RarityText.Apply(tierLabel, item.Rarity)
	return { Gui = bb, Tier = tierLabel, Hp = hpBack, Fill = fill, Frac = 1, Scale = scale }
end

local function drop(model)
	local t = tags[model]
	if not t then return end
	tags[model] = nil
	RarityText.Clear(t.Tier)
	t.Gui:Destroy()
end

local function pop(t)
	t.Scale.Scale = 0.2
	TweenService:Create(t.Scale, TweenInfo.new(CFG.PopSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function refreshHealth(model, t)
	local hp = tonumber(model:GetAttribute("Health"))
	local max = tonumber(model:GetAttribute("MaxHealth"))
	local show = hp and max and max > 0 and hp > 0 and hp < max
	t.Hp.Visible = show and true or false
	if show then
		local f = math.clamp(hp / max, 0, 1)
		if math.abs(f - t.Frac) > 0.001 then
			t.Frac = f
			TweenService:Create(t.Fill, HP_TWEEN, { Size = UDim2.fromScale(math.max(f, 0.06), 1), BackgroundColor3 = healthColor(f) }):Play()
		end
	end
end

local function update()
	local placed = workspace:FindFirstChild("Placed")
	local cam = workspace.CurrentCamera
	if not placed or not cam then return end
	local camPos = cam.CFrame.Position
	local seen = {}
	for _, model in ipairs(placed:GetChildren()) do
		local cat = model:IsA("Model") and model:GetAttribute("Category")
		local hb = (cat == "Turret" or cat == "Structure") and model.PrimaryPart
		local maxD = cat == "Turret" and CFG.MaxDistance or (CFG.StructureMaxDistance or 90)
		local inRange = hb and (hb.Position - camPos).Magnitude <= maxD
		if inRange and not firstSeen[model] then firstSeen[model] = os.clock() end
		if inRange and os.clock() - firstSeen[model] >= CFG.Interval * 0.9 and PlaceAssembly.LockDelay(model) <= 0 then
			seen[model] = true
			local t = tags[model]
			if not t then
				t = make(model)
				if t then
					tags[model] = t
					if model:GetAttribute("TagPopped") == nil then
						model:SetAttribute("TagPopped", true) -- local only: pop once per turret, not on every re-entry
						pop(t)
					end
				end
			end
			if t then
				if t.Gui.Adornee ~= hb then t.Gui.Adornee = hb end
				refreshHealth(model, t)
			end
		end
	end
	for model in pairs(tags) do
		if not seen[model] then drop(model) end
	end
	for model in pairs(firstSeen) do
		if model.Parent ~= placed then firstSeen[model] = nil end
	end
end

function TurretTagController:Start()
	if not CFG or CFG.Enabled == false then return end
	holder = Instance.new("Folder")
	holder.Name = "TurretTags"
	holder.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(function()
		while true do
			local ok, err = pcall(update)
			if not ok then warn("[TurretTagController] " .. tostring(err)) end
			task.wait(CFG.Interval)
		end
	end)
end

return TurretTagController
