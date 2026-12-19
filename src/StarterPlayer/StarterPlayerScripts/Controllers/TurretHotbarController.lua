-- TurretHotbarController: the turret hotbar above the roll bar (user request 2026-12-14: "equip best should put the 3
-- best turrets in your inventory, and allow you to drag and drop it into the world").
--   * EQUIP BEST (RollController) calls EquipBest(): the strongest bag turrets (DPS with mutation and trait, splash
--     weighted like the server) fill the slots, one slot per turret you may place (TurretLimit, at least 3).
--   * Each card: 3D model, tier name in its rarity colours, rarity border, DPS, a green arrow when it beats your
--     weakest placed turret, and its slot key (1-3 on PC).
--   * Drag a card onto the map: BuildController's ghost follows the pointer (green/red, slot pads, a gold outline on
--     your own turret = swap); release places it, release back on the bar cancels. A tap (or 1/2/3, or gamepad A)
--     opens normal build mode with that turret.
--   * A slot empties when its turret leaves the bag (placed, sold). The hotbar hides when it is empty.
--   * A new slot (every 25 waves cleared in a run, user request 2026-12-18, LuckService:WaveSlots): it springs in with
--     a gold ring and a NEW SLOT tag, filled with your best bag turret that isn't on the bar yet (if you have one).
-- Tunables: Data.UI.Hotbar.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local UIData = require(RS.Shared.Data.UI)
local Rarities = require(RS.Shared.Data.Rarities)
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local ItemModels = require(RS.Shared.Util.ItemModels)
local ItemStats = require(RS.Shared.Util.ItemStats)
local NumberFormat = require(RS.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)
local RarityText = require(script.Parent.RarityText)

local CFG = UIData.Hotbar or {}
local CARD_W, CARD_H, GAP = CFG.CardWidth or 74, CFG.CardHeight or 88, CFG.Gap or 8
local DRAG_START = CFG.DragStartPixels or 10
local GREEN = Color3.fromHex("58CC6A")
local RED = Color3.fromHex("EF4E4E")

local TurretHotbarController = {}
local player = Players.LocalPlayer
local inventory = {}
local slots = {} -- [i] = Uid or nil
local cards = {} -- [i] = { Frame, Uid, ... }
local root, dragGui, dragChip
local drag = nil -- { Slot, Entry, Input, Start, Dragging, Touch }
local shownCount = nil -- slotCount() the bar last showed: a rise in a run is a new slot
local awaitingBase = false -- a run is starting: the caps the server syncs now are where the bar starts (no pop)
local fresh = {} -- [i] = true: slot i just unlocked, it pops in with unlockFx

---------------------------------------------------------------- helpers

local function score(e, it)
	local st = ItemStats.Compute(it, e.Mutation, e.Trait)
	return (st.Damage or 0) * (st.FireRate or 0) * (1 + 0.15 * (st.Splash or 0)), (st.Damage or 0) * (st.FireRate or 0)
end

local function entryByUid(uid)
	for _, e in ipairs(inventory) do
		if e.Uid == uid then return e end
	end
end

local function slotCount()
	return math.clamp(player:GetAttribute("TurretLimit") or 3, CFG.MinSlots or 3, CFG.MaxSlots or 6)
end

-- weakest DPS among your placed turrets (nil if you have free turret room)
local function weakestPlaced()
	local placed = workspace:FindFirstChild("Placed")
	local n, weakest = 0, math.huge
	if placed then
		for _, m in ipairs(placed:GetChildren()) do
			if m:GetAttribute("Owner") == player.UserId and m:GetAttribute("Category") == "Turret" then
				local it = ItemCatalog.Get(m:GetAttribute("ItemId") or "")
				if it then
					n += 1
					local _, dps = score({ Mutation = m:GetAttribute("Mutation"), Trait = m:GetAttribute("Trait") }, it)
					weakest = math.min(weakest, dps)
				end
			end
		end
	end
	if n < (player:GetAttribute("TurretLimit") or 3) then return nil end
	return weakest
end

-- viewport point of a pointer (mouse: GetMouseLocation; touch: input position + top-bar inset)
local function pointerPoint()
	if drag and drag.Touch and drag.Input then
		local p = drag.Input.Position
		return Vector2.new(p.X, p.Y) + GuiService:GetGuiInset()
	end
	return UIS:GetMouseLocation()
end

local function overBar(point)
	local pg = player:FindFirstChild("PlayerGui")
	local roll = pg and pg:FindFirstChild("RollUI")
	local bar = roll and roll.Enabled and roll:FindFirstChild("Bar")
	if not bar then return false end
	local gp = point - GuiService:GetGuiInset()
	for _, o in ipairs(pg:GetGuiObjectsAtPosition(gp.X, gp.Y)) do
		if o:IsDescendantOf(bar) then return true end
	end
	return false
end

local function buildIcon(parent, item, mutation)
	local vf = UIKit.new("ViewportFrame", {
		Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16),
		Size = UDim2.new(1, -10, 1, -40), Ambient = Color3.fromRGB(170, 170, 185), LightColor = Color3.fromRGB(255, 250, 235),
		LightDirection = Vector3.new(-1, -2, -1), ZIndex = 3,
	}, parent)
	local ok, model = pcall(ItemModels.Build, item, mutation)
	if not ok or not model then
		return vf
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail")
			or d:IsA("BillboardGui") or d:IsA("Sound") then
			d:Destroy()
		end
	end
	model:PivotTo(CFrame.new())
	model.Parent = vf
	local cf, size = model:GetBoundingBox()
	local r = math.max(size.X, size.Y, size.Z)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 38
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(1, 0.75, 1).Unit * r * 1.7, cf.Position)
	cam.Parent = vf
	vf.CurrentCamera = cam
	return vf
end

---------------------------------------------------------------- cards

local function clearCard(i, animate)
	local c = cards[i]
	if not c then return end
	cards[i] = nil
	if c.Name then RarityText.Clear(c.Name) end
	if animate and c.Frame.Parent then
		local sc = c.Frame:FindFirstChildOfClass("UIScale") or UIKit.new("UIScale", {}, c.Frame)
		UIKit.centerPivot(c.Frame)
		local t = TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
		t.Completed:Once(function() c.Frame:Destroy() end)
		t:Play()
	else
		c.Frame:Destroy()
	end
end

local function emptySlot(i)
	local f = UIKit.new("Frame", {
		Name = "Empty" .. i, Size = UDim2.fromOffset(CARD_W, CARD_H), BackgroundColor3 = UIKit.T.Color.Panel,
		BackgroundTransparency = 0.55, LayoutOrder = i, ZIndex = 2,
	}, root)
	UIKit.corner(f, UIKit.T.Radius.M)
	local st = UIKit.stroke(f, 2, UIKit.T.Color.Ink)
	st.Transparency = 0.35
	UIKit.label(f, {
		Text = tostring(i), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.3),
		Max = 22, TextTransparency = 0.6, NoStroke = true, ZIndex = 3,
	})
	cards[i] = { Frame = f, Empty = true }
end

local function makeCard(i, e)
	local it = ItemCatalog.Get(e.ItemId)
	if not it then return emptySlot(i) end
	local tier = Rarities.ById[it.Rarity]
	local tierColor = UIKit.tierColor(it.Rarity)
	local btn = UIKit.new("TextButton", {
		Name = "Slot" .. i, Size = UDim2.fromOffset(CARD_W, CARD_H), BackgroundColor3 = UIKit.T.Color.Panel:Lerp(tierColor, 0.12),
		BackgroundTransparency = 0.04, Text = "", AutoButtonColor = false, LayoutOrder = i, ZIndex = 2, Selectable = true,
	}, root)
	UIKit.corner(btn, UIKit.T.Radius.M)
	local rst = UIKit.new("UIStroke", { Thickness = 3, Color = tierColor, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, btn)
	UIKit.rarityFrame(btn, it.Rarity, { Stroke = rst })
	UIKit.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 165)),
	}, btn)
	-- tier name on top, in its rarity colours (user request: an item's rarity is always shown)
	local nameL = UIKit.label(btn, {
		Name = "Tier", Text = string.upper(tier and tier.Name or tostring(it.Rarity)), AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 3), Size = UDim2.new(1, -8, 0, 13), Max = 13, TextColor3 = tierColor, ZIndex = 5,
	})
	RarityText.Apply(nameL, it.Rarity)
	buildIcon(btn, it, e.Mutation)
	local _, dps = score(e, it)
	local dpsL = UIKit.label(btn, {
		Name = "Dps", RichText = true, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3),
		Size = UDim2.new(1, -6, 0, 20), Max = 18, ZIndex = 5,
		Text = NumberFormat.Short(dps >= 10 and math.floor(dps + 0.5) or math.floor(dps * 10 + 0.5) / 10) .. ' <font size="11" color="#C9D1E2">DPS</font>',
	})
	dpsL.TextScaled = false
	dpsL.TextSize = 18
	-- slot key (PC)
	local key = UIKit.label(btn, {
		Name = "Key", Text = tostring(i), AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(4, 17),
		Size = UDim2.fromOffset(14, 14), Max = 12, TextTransparency = 0.25, ZIndex = 5, Body = true,
		Visible = UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse,
	})
	-- mutation chip
	local mutText, mutColor = UIKit.mutationInfo(e.Mutation)
	if mutText then
		local m = UIKit.label(btn, {
			Name = "Mutation", Text = string.split(mutText, " ")[1], AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 17),
			Size = UDim2.fromOffset(44, 12), Max = 11, TextColor3 = mutColor, ZIndex = 5, TextXAlignment = Enum.TextXAlignment.Right,
		})
		m.TextScaled = true
	end
	-- upgrade arrow
	local up = UIKit.new("Frame", {
		Name = "Upgrade", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 2), Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = GREEN, Visible = false, ZIndex = 7,
	}, btn)
	UIKit.corner(up, 11)
	UIKit.stroke(up, 2, UIKit.T.Color.Ink)
	UIKit.label(up, { Text = "\u{25B2}", Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.06), Max = 14, ZIndex = 8, NoStroke = true })
	local sc = UIKit.new("UIScale", { Scale = 0 }, btn)
	TweenService:Create(sc, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	UIKit.tooltip(btn, function()
		return ("%s (%s, %s)\nDrag onto the map to place it. Drop it on one of your turrets to swap them."):format(
			it.Name, tier and tier.Name or tostring(it.Rarity), NumberFormat.Odds(it.Chance or 0))
	end)

	local c = { Frame = btn, Uid = e.Uid, Entry = e, Dps = dps, Up = up, Name = nameL, Key = key }
	cards[i] = c

	btn.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
		if drag then return end
		local entry = entryByUid(c.Uid)
		if not entry then return end
		drag = { Slot = i, Entry = entry, Input = input, Touch = t == Enum.UserInputType.Touch, Dragging = false }
		drag.Start = pointerPoint()
		input.Changed:Connect(function()
			if drag and drag.Input == input and input.UserInputState == Enum.UserInputState.End then
				TurretHotbarController.EndDrag()
			end
		end)
	end)
	btn.Activated:Connect(function()
		-- gamepad / keyboard selection: normal build mode
		if UIS.PreferredInput == Enum.PreferredInput.Gamepad then
			TurretHotbarController.Use(i)
		end
	end)
	return c
end

local function refreshUpgrades()
	local w = weakestPlaced()
	for _, c in pairs(cards) do
		if c.Up then c.Up.Visible = w ~= nil and c.Dps > w * 1.001 end
	end
end

-- a slot that just unlocked: it springs in from nothing, a gold ring swells out from it and fades, and a NEW SLOT tag
-- rises over it and fades (Data.UI.Hotbar.Unlock). While the tag shows, the player attribute HotbarNewSlot is set: the
-- roll gate pill ("Rolling resumes next wave") waits for it, since it opens at the same moment (the wave's end) right
-- over the tag and hid "NEW" on phones (Studio check 2026-12-18)
local newSlotToken = 0
local function unlockFx(frame)
	if not frame or not frame.Parent then return end
	local U = CFG.Unlock or {}
	newSlotToken += 1
	local myToken = newSlotToken
	player:SetAttribute("HotbarNewSlot", true)
	task.delay((U.TagSeconds or 2.6) + 0.4, function()
		if newSlotToken == myToken then player:SetAttribute("HotbarNewSlot", nil) end
	end)
	local gold = UIKit.T.Color.Gold
	if not frame:FindFirstChildOfClass("UIScale") then -- (a new card pops in by itself: makeCard)
		UIKit.centerPivot(frame)
		local sc = UIKit.new("UIScale", { Scale = 0.2 }, frame)
		TweenService:Create(sc, TweenInfo.new(U.PopSeconds or 0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	-- ring: its own frame (a GuiObject draws only one UIStroke, and the card's is its rarity border)
	local ring = UIKit.new("Frame", {
		Name = "UnlockRing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 6, 1, 6), BackgroundTransparency = 1, ZIndex = 9,
	}, frame)
	UIKit.corner(ring, UIKit.T.Radius.M + 3)
	local rs = UIKit.new("UIStroke", { Thickness = U.RingThickness or 4, Color = gold, Transparency = 0 }, ring)
	local grow = U.RingGrow or 22
	local ringInfo = TweenInfo.new(U.RingSeconds or 1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(ring, ringInfo, { Size = UDim2.new(1, 6 + grow, 1, 6 + grow) }):Play()
	TweenService:Create(rs, ringInfo, { Transparency = 1, Thickness = 1 }):Play()
	task.delay((U.RingSeconds or 1.1) + 0.05, function() ring:Destroy() end)
	-- tag
	local tag = UIKit.new("Frame", {
		Name = "NewSlot", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -4),
		Size = UDim2.fromOffset(U.TagWidth or 70, U.TagHeight or 20), BackgroundColor3 = gold, ZIndex = 10,
	}, frame)
	UIKit.corner(tag, (U.TagHeight or 20) / 2)
	UIKit.stroke(tag, 2, UIKit.T.Color.Ink)
	local tl = UIKit.label(tag, {
		Text = U.TagText or "NEW SLOT", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.new(1, -10, 1, -6), Max = 12, TextColor3 = UIKit.T.Color.Ink, NoStroke = true, ZIndex = 11,
	})
	local tsc = UIKit.new("UIScale", { Scale = 0 }, tag)
	TweenService:Create(tsc, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.12), { Scale = 1 }):Play()
	task.delay(U.TagSeconds or 2.6, function()
		if not tag.Parent then return end
		local out = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(tag, out, { Position = UDim2.new(0.5, 0, 0, -16), BackgroundTransparency = 1 }):Play()
		TweenService:Create(tl, out, { TextTransparency = 1 }):Play()
		local st = tag:FindFirstChildOfClass("UIStroke")
		if st then TweenService:Create(st, out, { Transparency = 1 }):Play() end
		task.delay(0.4, function() tag:Destroy() end)
	end)
	pcall(function() require(script.Parent.AudioController).Play(U.Sound or "LevelUp") end)
end

-- the bar has more slots than it showed (a run slot unlocked): mark them fresh and put the best bag turrets that
-- aren't on the bar yet into them. Also when the bar is empty (every turret placed): it shows with the new slot
-- filled, so the slot is seen when it opens; with no turret in the bag the slot pops the next time the bar shows.
local function grewTo(n)
	local old = shownCount
	shownCount = n
	if not old or n <= old then return end
	local runState = RS:FindFirstChild("RunState")
	if not runState or runState:GetAttribute("Mode") ~= "Run" then return end
	local onBar = {}
	for _, uid in pairs(slots) do onBar[uid] = true end
	local list = {}
	for _, e in ipairs(inventory) do
		local it = ItemCatalog.Get(e.ItemId)
		if it and it.Category == "Turret" and not onBar[e.Uid] then
			table.insert(list, { e = e, s = score(e, it) })
		end
	end
	table.sort(list, function(a, b) return a.s > b.s end)
	local k = 0
	for i = old + 1, n do
		fresh[i] = true
		if not slots[i] then
			k += 1
			slots[i] = list[k] and list[k].e.Uid or nil
		end
	end
end

local function render(popAll)
	local n = slotCount()
	grewTo(n)
	local any = false
	for i = 1, math.max(n, #slots) do
		local uid = i <= n and slots[i] or nil
		local c = cards[i]
		if uid then
			any = true
			if not c or c.Uid ~= uid then
				if c then clearCard(i, false) end
				local e = entryByUid(uid)
				if e then makeCard(i, e) else slots[i] = nil emptySlot(i) end
			end
		elseif i <= n then
			if not c or not c.Empty then
				if c then clearCard(i, c.Uid ~= nil) end
				emptySlot(i)
			end
		elseif c then
			clearCard(i, false)
		end
	end
	-- hidden while a menu is open: the roll bar slides away then, and the hotbar above it would be left half off
	-- the bottom of the screen
	root.Visible = any and player:GetAttribute("MenuOpen") ~= true and player:GetAttribute("CutsceneUp") ~= true
	if root.Visible then -- (behind a menu: they pop when it closes)
		for i in pairs(fresh) do
			fresh[i] = nil
			if i <= n and cards[i] then unlockFx(cards[i].Frame) end
		end
	end
	refreshUpgrades()
end

---------------------------------------------------------------- public

function TurretHotbarController.EquipBest()
	local list = {}
	for _, e in ipairs(inventory) do
		local it = ItemCatalog.Get(e.ItemId)
		if it and it.Category == "Turret" then
			table.insert(list, { e = e, s = score(e, it) })
		end
	end
	table.sort(list, function(a, b) return a.s > b.s end)
	local Notify = require(script.Parent.NotifyController)
	if #list == 0 then
		Notify.Toast("No turrets in your bag yet. Keep rolling!", "error")
		return false
	end
	local n = slotCount()
	local same = true
	for i = 1, n do
		local uid = list[i] and list[i].e.Uid or nil
		if slots[i] ~= uid then same = false end
		slots[i] = uid
	end
	for i = n + 1, #slots do slots[i] = nil end
	for i = 1, n do
		if cards[i] and not cards[i].Empty then clearCard(i, false) end
	end
	render(true)
	pcall(function() require(script.Parent.AudioController).Play("PowerUp") end)
	Notify.Toast(same and "These are already your best turrets" or "Best turrets ready: drag one onto the map!", "success")
	return true
end

-- normal build mode with the turret in slot i (tap, key 1-3, gamepad)
function TurretHotbarController.Use(i)
	local c = cards[i]
	local e = c and c.Uid and entryByUid(c.Uid)
	if e then
		require(script.Parent.BuildController).Begin(e)
	end
end

function TurretHotbarController.EndDrag()
	local d = drag
	drag = nil
	if dragChip then dragChip.Frame.Visible = false end
	local c = d and cards[d.Slot]
	if c and c.Frame.Parent then c.Frame.BackgroundTransparency = 0.04 end
	if not d then return end
	local Build = require(script.Parent.BuildController)
	if not d.Dragging then
		-- a tap: normal build mode with this turret
		TurretHotbarController.Use(d.Slot)
		return
	end
	if not Build.IsDragging() then return end
	if overBar(pointerPoint()) then
		Build.Stop()
	else
		Build.Drop()
	end
end

---------------------------------------------------------------- drag frame

local function dragStep()
	local d = drag
	if not d then return end
	local p = pointerPoint()
	local Build = require(script.Parent.BuildController)
	if not d.Dragging then
		if (p - d.Start).Magnitude < DRAG_START then return end
		d.Dragging = Build.BeginDrag(d.Entry, p)
		if not d.Dragging then
			drag = nil
			require(script.Parent.NotifyController).Toast("You can place turrets during a run", "error")
			return
		end
		pcall(function() require(script.Parent.HapticController).Play("PlaceTick") end)
		local c = cards[d.Slot]
		if c and c.Frame.Parent then
			c.Frame.BackgroundTransparency = 0.6
			-- the floating chip carries a copy of the card's model
			for _, ch in ipairs(dragChip.Icon:GetChildren()) do ch:Destroy() end
			local vf = c.Frame:FindFirstChild("Icon")
			if vf then
				for _, ch in ipairs(vf:GetChildren()) do ch:Clone().Parent = dragChip.Icon end
				local cam = dragChip.Icon:FindFirstChildOfClass("Camera")
				dragChip.Icon.CurrentCamera = cam
			end
			dragChip.Stroke.Color = UIKit.tierColor(ItemCatalog.Get(d.Entry.ItemId).Rarity)
		end
		dragChip.Frame.Visible = true
	end
	Build.SetDragPoint(p)
	-- chip above a finger, beside a cursor
	local off = d.Touch and Vector2.new(0, -(CFG.ChipLift or 78)) or Vector2.new(46, 34)
	dragChip.Frame.Position = UDim2.fromOffset(p.X + off.X, p.Y + off.Y)
	local over = overBar(p)
	local valid, text, swapping = Build.DragStatus()
	dragChip.Status.Text = over and "Release to cancel" or text
	dragChip.Status.TextColor3 = over and UIKit.T.Color.TextDim or (valid and (swapping and UIKit.Yellow or GREEN) or RED)
	dragChip.Icon.Visible = over
	if not Build.IsDragging() then
		-- the session ended by itself (run over, character died)
		drag = nil
		dragChip.Frame.Visible = false
	end
end

local function makeDragChip()
	dragGui = Instance.new("ScreenGui")
	dragGui.Name = "HotbarDragUI"
	dragGui.IgnoreGuiInset = true
	dragGui.ResetOnSpawn = false
	dragGui.DisplayOrder = 40
	dragGui.Parent = player:WaitForChild("PlayerGui")
	local f = UIKit.new("Frame", {
		Name = "Chip", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(240, 92), BackgroundTransparency = 1, Visible = false,
	}, dragGui)
	local iconBox = UIKit.new("ViewportFrame", {
		Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(58, 58),
		BackgroundColor3 = UIKit.T.Color.Panel, BackgroundTransparency = 0.15, Ambient = Color3.fromRGB(170, 170, 185),
		LightColor = Color3.fromRGB(255, 250, 235), LightDirection = Vector3.new(-1, -2, -1),
	}, f)
	UIKit.corner(iconBox, UIKit.T.Radius.M)
	local st = UIKit.new("UIStroke", { Thickness = 3, Color = UIKit.White, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, iconBox)
	local status = UIKit.label(f, {
		Name = "Status", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, 0, 0, 26), Max = 18,
	})
	status.TextStrokeTransparency = 0.2
	dragChip = { Frame = f, Icon = iconBox, Stroke = st, Status = status }
end

---------------------------------------------------------------- start

function TurretHotbarController:Start()
	local remotes = RS:WaitForChild("Remotes")
	local pg = player:WaitForChild("PlayerGui")
	local roll = pg:WaitForChild("RollUI")
	local bar = roll:WaitForChild("Bar", 20)
	if not bar then
		warn("[TurretHotbar] RollUI.Bar missing")
		return
	end
	root = UIKit.new("Frame", {
		Name = "TurretHotbar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -(CFG.Lift or 10)),
		Size = UDim2.fromOffset(CARD_W * 3 + GAP * 2, CARD_H), BackgroundTransparency = 1, Visible = false, ZIndex = 2,
		AutomaticSize = Enum.AutomaticSize.X,
	}, bar)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder,
	}, root)
	makeDragChip()

	remotes:WaitForChild("InventoryUpdate").OnClientEvent:Connect(function(list)
		inventory = type(list) == "table" and list or {}
		local changed = false
		for i, uid in pairs(slots) do
			if uid and not entryByUid(uid) then
				slots[i] = nil
				changed = true
			end
		end
		if changed or root.Visible then render(false) end
	end)
	for _, k in ipairs({ "TurretLimit", "TurretsPlaced" }) do
		player:GetAttributeChangedSignal(k):Connect(function()
			local rs = RS:FindFirstChild("RunState")
			local inRun = rs and rs:GetAttribute("Mode") == "Run"
			if k == "TurretLimit" and awaitingBase then
				shownCount = slotCount() -- (the caps a run starts with: a CONTINUE's run slots are not new)
			elseif root.Visible or (k == "TurretLimit" and (next(slots) or inRun)) then
				render(false) -- (a run slot opening shows the bar even when it is empty: grewTo)
			elseif k == "TurretLimit" then
				shownCount = slotCount() -- (outside a run: nothing to pop)
			end
		end)
	end
	for _, k in ipairs({ "MenuOpen", "CutsceneUp" }) do
		player:GetAttributeChangedSignal(k):Connect(function()
			if next(slots) then render(false) else root.Visible = false end
		end)
	end
	-- new run / back to the lobby: empty hotbar
	local runState = RS:WaitForChild("RunState")
	-- a run starts: its Mode is set first, then the server syncs the caps (a CONTINUE or an admin start at a later
	-- wave starts with the run slots its wave has earned: not new), then its loop sets the State. So the caps seen
	-- until that first State are where the bar starts; only a rise after it pops a NEW SLOT.
	runState:GetAttributeChangedSignal("Mode"):Connect(function()
		if runState:GetAttribute("Mode") == "Run" then
			shownCount = nil
			awaitingBase = true
			table.clear(fresh)
		end
	end)
	runState:GetAttributeChangedSignal("State"):Connect(function()
		local st = runState:GetAttribute("State")
		if st == "Idle" or st == "GameOver" or st == "Cleared" then
			table.clear(slots)
			table.clear(fresh)
			for i in pairs(cards) do clearCard(i, false) end
			root.Visible = false
			shownCount = nil
			awaitingBase = false
		elseif awaitingBase or shownCount == nil then -- the run's loop is going: its caps are synced (also a run
			awaitingBase = false                      -- started again after a game over, with no Mode change)
			shownCount = slotCount()
		end
	end)
	-- keys 1..N (PC): normal build mode with that slot
	UIS.InputBegan:Connect(function(input, processed)
		if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		local i = table.find({ Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six },
			input.KeyCode)
		if i and root.Visible and cards[i] and cards[i].Uid then
			TurretHotbarController.Use(i)
		end
	end)
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		for _, c in pairs(cards) do
			if c.Key then c.Key.Visible = UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse end
		end
	end)
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(dragStep)
		if not ok then
			warn("[TurretHotbar] " .. tostring(err))
			drag = nil
			if dragChip then dragChip.Frame.Visible = false end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			if root.Visible then refreshUpgrades() end
		end
	end)
end

return TurretHotbarController
