-- TurretHotbarController: the turret hotbar above the roll bar (user request 2026-12-14: "equip best should put the 3
-- best turrets in your inventory, and allow you to drag and drop it into the world").
--   * EQUIP BEST (RollController) calls EquipBest(): the strongest bag turrets fill the slots, one slot per turret you
--     may place (TurretLimit, at least 3). Strongest = power (Util.TurretPower: DPS with mutation and trait x the
--     monsters one shot hits in a crowd), so a blast, a chain, a pierce line or an aura counts for more than its DPS.
--   * Each card: 3D model, tier name in its rarity colours, rarity border, its quirk tag under the model ("SPLASH x3.4",
--     "CHAIN x2.6", "SINGLE": what it does beyond its DPS and the crowd factor the ranking counts; user request
--     2026-12-19, "turrets should say their quriks ... so they know why a lower dps turret is placed above a higher
--     one"), DPS, a green arrow when it beats your weakest placed turret, and its slot key (1-3 on PC).
--   * Your best are placed (user request 2026-12-19, "also if the 3 best turrets are already in the field, it should
--     say that"): once every turret slot holds a turret, the bar only offers turrets that beat your weakest placed one
--     (the others leave it, and its empty slots hide). EQUIP BEST with none to offer shows a notice where the bar goes,
--     "YOUR BEST 3 ARE PLACED" (or "NO TURRETS IN YOUR BAG"), and the button's line reads "Best 3 placed" (client
--     player attribute BestTurretsPlaced). A turret you roll that beats your weakest placed one comes onto the bar by
--     itself, with its arrow.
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
local TurretPower = require(RS.Shared.Util.TurretPower)
local UIKit = require(script.Parent.UIKit)
local RarityText = require(script.Parent.RarityText)

local CFG = UIData.Hotbar or {}
local CARD_W, CARD_H, GAP = CFG.CardWidth or 74, CFG.CardHeight or 88, CFG.Gap or 8
local DRAG_START = CFG.DragStartPixels or 10
local UP_MARGIN = CFG.UpgradeMargin or 1.001 -- an upgrade beats your weakest placed turret's power by at least this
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
local seen = nil -- [Uid] = true: bag entries the bar has looked at (nil until the first bag update of a run)
local notice -- EQUIP BEST's "best are placed" / "no turrets" notice (makeNotice)
local noticeToken = 0

---------------------------------------------------------------- helpers

-- what the bar ranks by: power = DPS x the monsters one shot hits in a crowd (Util.TurretPower), and the DPS shown
local function score(e, it)
	return TurretPower.Power(it, e.Mutation, e.Trait)
end

local function entryByUid(uid)
	for _, e in ipairs(inventory) do
		if e.Uid == uid then return e end
	end
end

local function slotCount()
	return math.clamp(player:GetAttribute("TurretLimit") or 3, CFG.MinSlots or 3, CFG.MaxSlots or 6)
end

-- the weakest power among your placed turrets once every turret slot is used (nil while there is room on the field)
local function weakestPlaced()
	local placed = workspace:FindFirstChild("Placed")
	local n, weakest = 0, math.huge
	if placed then
		for _, m in ipairs(placed:GetChildren()) do
			if m:GetAttribute("Owner") == player.UserId and m:GetAttribute("Category") == "Turret" then
				local it = ItemCatalog.Get(m:GetAttribute("ItemId") or "")
				if it then
					n += 1
					weakest = math.min(weakest, (score({ Mutation = m:GetAttribute("Mutation"), Trait = m:GetAttribute("Trait") }, it)))
				end
			end
		end
	end
	if n == 0 or n < (player:GetAttribute("TurretLimit") or 3) then return nil end
	return weakest
end

-- bag turrets, strongest first: { e = entry, s = power }
local function bagTurrets()
	local list = {}
	for _, e in ipairs(inventory) do
		local it = ItemCatalog.Get(e.ItemId)
		if it and it.Category == "Turret" then
			table.insert(list, { e = e, s = (score(e, it)) })
		end
	end
	table.sort(list, function(a, b)
		if a.s ~= b.s then return a.s > b.s end
		return tostring(a.e.Uid) < tostring(b.e.Uid)
	end)
	return list
end

-- a bag entry's power (0 when it isn't a turret)
local function powerOf(e)
	local it = e and ItemCatalog.Get(e.ItemId)
	return (it and it.Category == "Turret") and (score(e, it)) or 0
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
		Size = UDim2.new(1, -10, 1, -(16 + (CFG.IconBottom or 24))), Ambient = Color3.fromRGB(170, 170, 185), LightColor = Color3.fromRGB(255, 250, 235),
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

-- quirk colours are UIKit colour names (Util.TurretPower); grey reads as the muted text grey
local function quirkColor(name)
	local c = name ~= "Grey" and UIKit[name] or nil
	return typeof(c) == "Color3" and c or UIKit.Muted
end

-- the quirk pill under the model: the turret's main tag in its colour and, when the ranking counts it, its crowd
-- factor in white ("SPLASH x3.4", "CHAIN x2.6", "SINGLE")
local function quirkPill(parent, it, st, crowd)
	local Q = CFG.Quirk or {}
	local q = TurretPower.Quirks(it, st)[1]
	if not q then return nil end
	local factor = q.Counted and TurretPower.FactorText(crowd) or nil
	local color = quirkColor(q.Color)
	local h = Q.Height or 15
	local pill = UIKit.new("Frame", {
		Name = "Quirk", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -(Q.Bottom or 23)),
		Size = UDim2.fromOffset(0, h), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = UIKit.T.Color.Ink,
		BackgroundTransparency = Q.BackAlpha or 0.15, ZIndex = 6,
	}, parent)
	UIKit.corner(pill, h / 2)
	UIKit.new("UIStroke", {
		Thickness = 1, Color = color, Transparency = Q.StrokeAlpha or 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, pill)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, Q.Pad or 4), PaddingRight = UDim.new(0, Q.Pad or 4) }, pill)
	UIKit.new("TextLabel", {
		Name = "Text", BackgroundTransparency = 1, RichText = true, FontFace = UIKit.Fonts.Display, TextScaled = false,
		TextSize = Q.TextSize or 10, TextColor3 = color:Lerp(UIKit.White, Q.TextLighten or 0.2),
		Text = factor and ('%s <font color="#FFFFFF">%s</font>'):format(q.Label, factor) or q.Label,
		Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 7,
	}, pill)
	return pill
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
	local dps, st = TurretPower.Dps(it, e.Mutation, e.Trait)
	local crowd = TurretPower.Crowd(it, st)
	local power = dps * crowd
	quirkPill(btn, it, st, crowd)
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
	-- tooltip: what each quirk does, and why it is ranked where it is
	UIKit.tooltip(btn, function()
		local lines = { ("%s (%s, %s)"):format(it.Name, tier and tier.Name or tostring(it.Rarity), NumberFormat.Odds(it.Chance or 0)) }
		for _, q in ipairs(TurretPower.Quirks(it, st)) do
			table.insert(lines, q.Label .. ": " .. q.Detail)
		end
		local f = TurretPower.FactorText(crowd)
		if f then
			table.insert(lines, ("Ranked by its damage in a crowd: %s DPS %s = %s"):format(NumberFormat.Short(math.floor(dps + 0.5)), f,
				NumberFormat.Short(math.floor(power + 0.5))))
		end
		table.insert(lines, "Drag onto the map to place it. Drop it on one of your turrets to swap them.")
		return table.concat(lines, "\n")
	end)

	local c = { Frame = btn, Uid = e.Uid, Entry = e, Dps = dps, Power = power, Up = up, Name = nameL, Key = key }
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
		if c.Up then c.Up.Visible = w ~= nil and (c.Power or 0) > w * UP_MARGIN end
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

-- a turret you roll that beats your weakest placed one comes onto the bar by itself, with its arrow (only once every
-- turret slot is used: before that, EQUIP BEST fills the bar). It takes a free slot, else the weakest card weaker than
-- it. The first bag of a run is only noted, so a CONTINUE doesn't offer its whole bag.
local function offerUpgrades()
	if not seen then
		seen = {}
		for _, e in ipairs(inventory) do seen[e.Uid] = true end
		return false
	end
	local new = {}
	for _, e in ipairs(inventory) do
		if not seen[e.Uid] then
			seen[e.Uid] = true
			table.insert(new, e)
		end
	end
	local runState = RS:FindFirstChild("RunState")
	if #new == 0 or not runState or runState:GetAttribute("Mode") ~= "Run" then return false end
	local w = weakestPlaced()
	if not w then return false end
	local n, changed = slotCount(), false
	for _, e in ipairs(new) do
		local p = powerOf(e)
		if p > w * UP_MARGIN then
			local spot
			for i = 1, n do
				if not slots[i] then spot = i break end
			end
			if not spot then
				local low
				for i = 1, n do
					local q = powerOf(entryByUid(slots[i]))
					if q < p and (not low or q < low) then low, spot = q, i end
				end
			end
			if spot then
				slots[spot] = e.Uid
				changed = true
			end
		end
	end
	return changed
end

-- client player attribute BestTurretsPlaced: every turret slot is used and no bag turret beats your weakest placed
-- one (RollController's EQUIP BEST line then reads "Best 3 placed")
local function refreshBest()
	local best = false
	local runState = RS:FindFirstChild("RunState")
	if runState and runState:GetAttribute("Mode") == "Run" then
		local w = weakestPlaced()
		if w then
			best = true
			for _, e in ipairs(inventory) do
				if powerOf(e) > w * UP_MARGIN then
					best = false
					break
				end
			end
		end
	end
	if (player:GetAttribute("BestTurretsPlaced") == true) ~= best then
		player:SetAttribute("BestTurretsPlaced", best or nil)
	end
end

local function render(popAll)
	local n = slotCount()
	grewTo(n)
	-- every turret slot is used (user request 2026-12-19, "if the 3 best turrets are already in the field, it should
	-- say that"): only turrets that beat your weakest placed one stay on the bar (dropped on it, they swap), and the
	-- empty slots hide, since nothing more can be placed. Not while a card is being dragged.
	local full = weakestPlaced()
	if full and not drag then
		for i, uid in pairs(slots) do
			if powerOf(entryByUid(uid)) <= full * UP_MARGIN then slots[i] = nil end
		end
	end
	local top = n
	for i in pairs(slots) do top = math.max(top, i) end
	for i in pairs(cards) do top = math.max(top, i) end
	local any = false
	for i = 1, top do
		local uid = i <= n and slots[i] or nil
		local c = cards[i]
		if uid then
			any = true
			if not c or c.Uid ~= uid then
				if c then clearCard(i, false) end
				local e = entryByUid(uid)
				if e then
					makeCard(i, e)
				else
					slots[i] = nil
					if not full then emptySlot(i) end
				end
			end
		elseif i <= n and not full then
			if not c or not c.Empty then
				if c then clearCard(i, c.Uid ~= nil) end
				emptySlot(i)
			end
		elseif c then
			clearCard(i, c.Uid ~= nil)
		end
	end
	-- hidden while a menu is open: the roll bar slides away then, and the hotbar above it would be left half off
	-- the bottom of the screen
	root.Visible = any and player:GetAttribute("MenuOpen") ~= true and player:GetAttribute("CutsceneUp") ~= true
	if root.Visible and notice and notice.Frame.Visible then
		TurretHotbarController.HideNotice(false) -- (cards took its place)
	end
	if root.Visible then -- (behind a menu: they pop when it closes)
		for i in pairs(fresh) do
			fresh[i] = nil
			if i <= n and cards[i] then unlockFx(cards[i].Frame) end
		end
	end
	refreshUpgrades()
end

---------------------------------------------------------------- public

-- EQUIP BEST's answer when it has nothing to put on the bar, shown where the bar goes: "YOUR BEST 3 ARE PLACED"
-- (gold, trophy) or "NO TURRETS IN YOUR BAG" (teal, roll gem). It pops in, hides after Notice.Seconds, on a tap, when
-- cards show and when a menu opens. (Toasts are off, D34; this answers a press, it doesn't pop up by itself.)
local function makeNotice(bar)
	local N = CFG.Notice or {}
	local w, h, b = N.Width or 252, N.Height or 52, N.Badge or 32
	local f = UIKit.new("TextButton", {
		Name = "HotbarNotice", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -((CFG.Lift or 10) + h / 2)),
		Size = UDim2.fromOffset(w, h), BackgroundColor3 = UIKit.T.Color.Panel, BackgroundTransparency = 0.04, Text = "",
		AutoButtonColor = false, Visible = false, ZIndex = 8, Selectable = false,
	}, bar)
	UIKit.corner(f, UIKit.T.Radius.M)
	local st = UIKit.new("UIStroke", { Thickness = 2, Color = UIKit.T.Color.Gold, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	local badge = UIKit.new("Frame", {
		Name = "Badge", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(b, b),
		BackgroundColor3 = UIKit.T.Color.Raised, ZIndex = 9,
	}, f)
	UIKit.corner(badge, b / 2)
	local bst = UIKit.new("UIStroke", { Thickness = 2, Color = UIKit.T.Color.Gold, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, badge)
	local icons = {}
	for _, key in ipairs({ "Trophy", "Roll" }) do
		icons[key] = UIKit.icon(badge, key, {
			Name = key, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.64, 0.64),
			ZIndex = 10, Visible = false,
		})
	end
	local x = 10 + b + 10
	local title = UIKit.label(f, {
		Name = "Title", Position = UDim2.fromOffset(x, 8), Size = UDim2.new(1, -(x + 10), 0, 20), Max = 16,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9,
	})
	local sub = UIKit.label(f, {
		Name = "Sub", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x, 1, -8), Size = UDim2.new(1, -(x + 10), 0, 14),
		Max = 12, Body = true, NoStroke = true, TextColor3 = UIKit.Muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9,
	})
	local sc = UIKit.new("UIScale", { Scale = 1 }, f)
	f.Activated:Connect(function() TurretHotbarController.HideNotice(true) end)
	notice = { Frame = f, Stroke = st, BadgeStroke = bst, Icons = icons, Title = title, Sub = sub, Scale = sc }
end

function TurretHotbarController.HideNotice(animate)
	if not notice or not notice.Frame.Visible then return end
	noticeToken += 1
	if not animate then
		notice.Frame.Visible = false
		return
	end
	local my = noticeToken
	local t = TweenService:Create(notice.Scale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
	t.Completed:Once(function()
		if noticeToken == my then notice.Frame.Visible = false end
	end)
	t:Play()
end

-- kind: "Best" (every turret slot holds one of your best) or "Empty" (no turret in the bag)
function TurretHotbarController.Notice(kind)
	if not notice then return end
	local N = CFG.Notice or {}
	local best = kind == "Best"
	local tone = best and UIKit.T.Color.Gold or UIKit.Teal
	notice.Stroke.Color = tone
	notice.BadgeStroke.Color = tone
	notice.Icons.Trophy.Visible = best
	notice.Icons.Roll.Visible = not best
	notice.Title.Text = best and ("YOUR BEST %d ARE PLACED"):format(slotCount()) or "NO TURRETS IN YOUR BAG"
	notice.Sub.Text = best and "Roll a stronger turret to upgrade" or "Turrets come from your rolls"
	if player:GetAttribute("MenuOpen") == true or player:GetAttribute("CutsceneUp") == true then return end
	noticeToken += 1
	local my = noticeToken
	notice.Frame.Visible = true
	notice.Scale.Scale = N.PopFrom or 0.6
	TweenService:Create(notice.Scale, TweenInfo.new(N.PopSeconds or 0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	pcall(function() require(script.Parent.AudioController).Play(best and "PanelOpen" or "Error") end)
	task.delay(N.Seconds or 3.2, function()
		if noticeToken == my then TurretHotbarController.HideNotice(true) end
	end)
end

function TurretHotbarController.EquipBest()
	local list = bagTurrets()
	if #list == 0 then
		-- an empty bag says so first, also when every slot is used (D4: "NO TURRETS IN YOUR BAG" with an empty bag)
		TurretHotbarController.Notice("Empty")
		return false
	end
	local w = weakestPlaced()
	if w then
		-- every turret slot is used: only turrets that beat your weakest placed one are worth the bar
		local ups = {}
		for _, x in ipairs(list) do
			if x.s > w * UP_MARGIN then table.insert(ups, x) end
		end
		if #ups == 0 then
			table.clear(slots)
			render(false)
			TurretHotbarController.Notice("Best")
			return false
		end
		list = ups
	end
	local n = slotCount()
	for i = 1, n do
		slots[i] = list[i] and list[i].e.Uid or nil
	end
	for i in pairs(slots) do
		if i > n then slots[i] = nil end
	end
	for i = 1, n do
		if cards[i] and not cards[i].Empty then clearCard(i, false) end
	end
	TurretHotbarController.HideNotice(false)
	render(true)
	pcall(function() require(script.Parent.AudioController).Play("PowerUp") end)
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
	makeNotice(bar)

	remotes:WaitForChild("InventoryUpdate").OnClientEvent:Connect(function(list)
		inventory = type(list) == "table" and list or {}
		local changed = false
		for i, uid in pairs(slots) do
			if uid and not entryByUid(uid) then
				slots[i] = nil
				changed = true
			end
		end
		if offerUpgrades() then changed = true end
		if changed or root.Visible then render(false) end
		refreshBest()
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
			refreshBest()
		end)
	end
	for _, k in ipairs({ "MenuOpen", "CutsceneUp" }) do
		player:GetAttributeChangedSignal(k):Connect(function()
			if player:GetAttribute(k) == true then TurretHotbarController.HideNotice(false) end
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
			seen = nil -- (the run's first bag, a CONTINUE's included, is only noted: offerUpgrades)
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
			seen = nil
			TurretHotbarController.HideNotice(false)
			player:SetAttribute("BestTurretsPlaced", nil)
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
	-- once a second: a turret placed or lost (its model may arrive after TurretsPlaced changes) can fill the field,
	-- and then the cards that no longer beat your weakest placed turret leave the bar; the arrows and the
	-- BestTurretsPlaced flag follow too
	task.spawn(function()
		while true do
			task.wait(1)
			if root.Visible then render(false) end
			refreshBest()
		end
	end)
end

return TurretHotbarController
