-- TurretTagController: a tag over every placed turret (user request 2026-12-14: "when turrets are put down, the rarity
-- and dps should be shown above it").
--   * tier name in its rarity colours (RarityText ramp: shine from Legendary, drifting / rainbow on the top tiers)
--   * DPS = Damage x shots per second (ItemStats with the turret's mutation and trait, the same numbers as its card)
--   * the turret's health bar while it is damaged (PlacedHealthController leaves turrets to this tag)
-- It sits just above the model's top and pops in when the placement assembly locks (PlaceAssemblyController).
-- Only turrets within UI.TurretTag.MaxDistance of the camera get one. Tunables: Data.UI.TurretTag.
-- Structures get a smaller tag too (user request 2026-12-14: "wherever an item is, always have its rarity
-- shown"): tier name + what it is (WALL, ROOM...) and the health bar, within StructureMaxDistance. A spiked ring shows
-- the damage a second it deals to every monster touching it instead, like a turret's DPS. A barracks (Data.Barracks)
-- shows its squad's DPS and a SQUAD pill: soldiers alive / kept, filling in the tier colour while one trains (LIMIT
-- when a soldier cap holds it back; model attributes from BarracksService).
-- Tags that overlap on screen (turrets mounted side by side on a platform, a crowd seen from afar) don't pile up:
-- the most important one stays (damaged first, then rarer, turrets before structures, then nearer) and the others fade out
-- until they separate again (declutter, every frame; tuning UI.TurretTag.Declutter). A platform or room with
-- turrets mounted on it hides its own tag while it is undamaged: its turrets' tags sit right there. When it is hit,
-- its tag (with the health bar) rises to its turrets' tag height, so their models don't cover it, and wins there.
-- A structure with another structure stacked on it (a fortress carrying pieces on its deck, 2026-12-16) does the same:
-- the tag of the piece on top shows, and the lower one's tag rises above it while the lower one is damaged.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = require(RS.Shared.Data.UI)
local Rarities = require(RS.Shared.Data.Rarities)
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local ItemStats = require(RS.Shared.Util.ItemStats)
local BarracksMath = require(RS.Shared.Util.BarracksMath)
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
	if item.Kind == "Spikes" then return st.Damage or 0, item end -- per monster touching it, every second
	if item.TrapUnit then return st.Damage or 0, item end -- an axe arch, lightning fence or brazier: per CHOP, ZAP or BURST
	if item.Kind == "Barracks" then -- the whole squad's
		local dps = model:GetAttribute("SquadDps")
		if type(dps) == "number" then return dps, item end
		return BarracksMath.Squad(item, model:GetAttribute("Mutation"), model:GetAttribute("Trait")).SquadDps or 0, item
	end
	-- (DpsFactor: a new turret that grows or stands high does more or less than its card, Services.TurretActs)
	return (st.Damage or 0) * (st.FireRate or 0) * (tonumber(model:GetAttribute("DpsFactor")) or 1), item
end

-- "254K DPS" at a tag's scale
local function dpsText(dps, unit, scale)
	return string.format('%s <font size="%d" color="%s">%s</font>', NumberFormat.Short(math.floor(dps + 0.5)),
		math.floor(CFG.UnitSize * scale + 0.5), hex(CFG.UnitColor), unit)
end

local function make(model)
	local hb = model.PrimaryPart
	local dps, item = TurretTagController.DpsOf(model)
	if not hb or not item then return nil end
	local tier = Rarities.ById[item.Rarity]
	local isTurret = item.Category == "Turret"
	local isBarracks = item.Kind == "Barracks"
	local SC = isTurret and 1 or (CFG.StructureScale or 0.8)
	local extraH = isBarracks and math.floor(17 * SC + 0.5) or 0 -- the SQUAD pill (and the list's padding)

	local cf, size = model:GetBoundingBox()
	local top = (cf.Position.Y + size.Y / 2) - hb.Position.Y

	local bb = Instance.new("BillboardGui")
	bb.Name = "Tag_" .. tostring(model:GetAttribute("PlacedId"))
	bb.Adornee = hb
	bb.Size = UDim2.new(CFG.StudsW * SC, CFG.Width * SC, CFG.StudsH * SC, CFG.Height * SC + extraH)
	bb.StudsOffsetWorldSpace = Vector3.new(0, top + CFG.Lift, 0)
	bb.MaxDistance = isTurret and CFG.MaxDistance or (CFG.StructureMaxDistance or 90)
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	bb.ResetOnSpawn = false

	local root = Instance.new("CanvasGroup") -- one GroupTransparency fades the whole tag (declutter)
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
	if isTurret or item.Kind == "Spikes" or isBarracks or item.TrapUnit then
		-- a spiked ring's number is the damage a second to each monster touching it, drawn at the structure tag's scale;
		-- a trap's is the damage of one hit: "1.3K PER CHOP"
		local size = math.floor(CFG.DpsSize * SC + 0.5)
		dpsLabel.Size = UDim2.new(1, 0, 0, size + 2)
		dpsLabel.TextSize = size
		dpsLabel.Text = dpsText(dps, item.TrapUnit and ("PER " .. item.TrapUnit) or "DPS", SC)
	else
		-- what it is: WALL, ROOM, PLATFORM or BARRICADE
		local what = string.upper(tostring(item.RoleLabel or item.Kind or item.Category)) -- (war bells, launch pads: RoleLabel)
		dpsLabel.Size = UDim2.new(1, 0, 0, CFG.UnitSize + 3)
		dpsLabel.TextSize = CFG.UnitSize + 1
		dpsLabel.TextColor3 = CFG.UnitColor
		dpsLabel.Text = what
	end
	dpsLabel.Parent = root
	local ds = Instance.new("UIStroke")
	ds.Color, ds.Thickness = CFG.Stroke, 2
	ds.Parent = dpsLabel

	-- a barracks' squad: SQUAD alive/kept on a dark pill that fills in the tier colour while a soldier trains
	local squad
	if isBarracks then
		local pill = Instance.new("Frame")
		pill.Name = "Squad"
		pill.LayoutOrder = 3
		pill.Size = UDim2.fromOffset(math.floor(CFG.Health.Width * SC + 0.5), math.floor(15 * SC + 0.5))
		pill.BackgroundColor3 = Color3.fromRGB(45, 38, 62)
		pill.BackgroundTransparency = 0.15
		pill.BorderSizePixel = 0
		pill.ClipsDescendants = true
		pill.Parent = root
		Instance.new("UICorner", pill).CornerRadius = UDim.new(0.5, 0)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness, stroke.Color = 1.5, Color3.fromRGB(20, 16, 30)
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = pill
		local train = Instance.new("Frame")
		train.Name = "Train"
		train.Size = UDim2.fromScale(0, 1)
		train.BackgroundColor3 = (tier and tier.Color) or Color3.new(1, 1, 1)
		train.BackgroundTransparency = 0.2
		train.BorderSizePixel = 0
		train.Parent = pill
		Instance.new("UICorner", train).CornerRadius = UDim.new(0.5, 0)
		local text = Instance.new("TextLabel")
		text.Name = "Text"
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(1, 1)
		text.FontFace = UIKit.Fonts.Display
		text.TextSize = math.floor(CFG.UnitSize * SC + 0.5)
		text.TextColor3 = Color3.new(1, 1, 1)
		text.Text = "SQUAD"
		text.ZIndex = 2
		text.Parent = pill
		local tstroke = Instance.new("UIStroke")
		tstroke.Color, tstroke.Thickness = CFG.Stroke, 1.5
		tstroke.Parent = text
		squad = { Pill = pill, Train = train, Text = text, Stroke = stroke, TrainEnd = -1, Label = "" }
	end

	local hpBack = Instance.new("Frame")
	hpBack.Name = "Health"
	hpBack.LayoutOrder = 4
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
	return {
		Gui = bb, Root = root, Tier = tierLabel, Hp = hpBack, Fill = fill, Frac = 1, Scale = scale, Alpha = 1, Want = 1,
		Lift = top + CFG.Lift, BaseLift = top + CFG.Lift, PxW = CFG.Width * SC, PxH = CFG.Height * SC + extraH, StW = CFG.StudsW * SC, StH = CFG.StudsH * SC,
		Squad = squad, Dps = dpsLabel, Factor = model:GetAttribute("DpsFactor"),
		Rank = ((tier and tier.Order) or 0) * 2 + (isTurret and 1 or 0),
	}
end

local function drop(model)
	local t = tags[model]
	if not t then return end
	tags[model] = nil
	RarityText.Clear(t.Tier)
	if t.Squad and t.Squad.Tween then t.Squad.Tween:Cancel() end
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

-- a barracks' SQUAD pill (attributes from BarracksService): alive / kept, the fill runs over the soldier's training
local GOLD = Color3.fromRGB(255, 194, 26)
local function refreshSquad(model, t)
	local q = t.Squad
	if not q then return end
	local alive = tonumber(model:GetAttribute("SoldiersAlive")) or 0
	local max = tonumber(model:GetAttribute("SoldiersMax")) or 0
	local capped = model:GetAttribute("SquadCapped") == true
	local label = string.format("%s %d/%d", capped and "LIMIT" or "SQUAD", alive, max)
	if label ~= q.Label then
		q.Label = label
		q.Text.Text = label
		q.Stroke.Color = capped and GOLD or Color3.fromRGB(20, 16, 30)
	end
	local t0 = tonumber(model:GetAttribute("TrainStart")) or 0
	local t1 = tonumber(model:GetAttribute("TrainEnd")) or 0
	local training = t1 > 0 and t1 > t0 and not capped
	local key = training and t1 or 0
	if key ~= q.TrainEnd then
		q.TrainEnd = key
		if q.Tween then q.Tween:Cancel() q.Tween = nil end
		if training then
			local now = workspace:GetServerTimeNow()
			local f = math.clamp((now - t0) / (t1 - t0), 0, 1)
			q.Train.Size = UDim2.fromScale(f, 1)
			q.Tween = TweenService:Create(q.Train, TweenInfo.new(math.max(0.05, t1 - now), Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) })
			q.Tween:Play()
		else
			q.Train.Size = UDim2.fromScale(0, 1)
		end
	end
end

-- is the structure with hitbox ohb stacked on the one with hitbox hb (over its footprint, its floor above hb's middle)?
local function stackedOn(hb, ohb)
	local rel = hb.CFrame:PointToObjectSpace(ohb.Position)
	local half, oh = hb.Size * 0.5, ohb.Size * 0.5
	local m = math.min(oh.X, oh.Z) - 0.3
	return math.abs(rel.X) < half.X + m and math.abs(rel.Z) < half.Z + m and ohb.Position.Y - oh.Y >= hb.Position.Y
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
				refreshSquad(model, t)
				local factor = model:GetAttribute("DpsFactor")
				if factor ~= t.Factor then -- a new turret that grew: the DPS of the moment
					t.Factor = factor
					t.Dps.Text = dpsText(TurretTagController.DpsOf(model) or 0, "DPS", 1)
				end
				local carries = false
				local half = hb.Size * 0.5
				if cat == "Structure" then
					for name, v in pairs(model:GetAttributes()) do
						if v and string.sub(name, 1, 5) == "Used_" then
							carries = true
							break
						end
					end
					if not carries then
						for other, o in pairs(tags) do
							local ohb = o.Gui.Adornee
							if o ~= t and ohb and other:GetAttribute("Category") == "Structure" and stackedOn(hb, ohb) then
								carries = true
								break
							end
						end
					end
				end
				-- a host's tag sits among its turrets: hidden while undamaged; when it is hit it rises above them
				-- (not AlwaysOnTop: a CanvasGroup doesn't draw in an AlwaysOnTop billboard)
				t.Mounted = carries and not t.Hp.Visible
					or model:GetAttribute("MannedBy") == Players.LocalPlayer.UserId -- the turret you man (ManningController)
				local lift = t.BaseLift
				if carries and t.Hp.Visible then
					for other, o in pairs(tags) do
						local ohb = o.Gui.Adornee
						local ocat = o ~= t and ohb and other:GetAttribute("Category")
						if ocat == "Turret" then
							local rel = hb.CFrame:PointToObjectSpace(ohb.Position)
							if math.abs(rel.X) <= half.X and math.abs(rel.Z) <= half.Z and rel.Y > 0 then
								lift = math.max(lift, (ohb.Position.Y + o.BaseLift) - hb.Position.Y)
							end
						elseif ocat == "Structure" and stackedOn(hb, ohb) then
							lift = math.max(lift, (ohb.Position.Y + o.BaseLift) - hb.Position.Y)
						end
					end
				end
				if lift ~= t.Lift then
					t.Lift = lift
					t.Gui.StudsOffsetWorldSpace = Vector3.new(0, lift, 0)
				end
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

-- Declutter: every frame, tags are ranked and placed in turn; one whose screen box overlaps an already placed
-- one by more than Hide of the smaller box fades out (it comes back below Show, so it doesn't flicker at the edge).
local DC = CFG and CFG.Declutter or {}
local order = {}
local function declutter(dt)
	local cam = workspace.CurrentCamera
	if not cam or next(tags) == nil then return end
	local vpH = cam.ViewportSize.Y
	local k = 2 * math.tan(math.rad(cam.FieldOfView) / 2)
	table.clear(order)
	for model, t in pairs(tags) do
		local hb = t.Gui.Adornee
		t.Box = nil
		if hb and hb.Parent then
			local sp, onScreen = cam:WorldToViewportPoint(hb.Position + Vector3.new(0, t.Lift, 0))
			if onScreen and sp.Z > 0 then
				local pps = vpH / (k * sp.Z) -- pixels per stud at its depth
				local s = t.Scale.Scale
				-- width: the widest line as drawn (a long DPS line can be wider than its tag), measured as a share of the
				-- tag while it shows, so it holds at any distance
				if t.Gui.Enabled then
					local rw = t.Root.AbsoluteSize.X
					if rw > 0 then
						if not t.Labels then
							t.Labels = {}
							for _, l in ipairs(t.Root:GetChildren()) do
								if l:IsA("TextLabel") then table.insert(t.Labels, l) end
							end
						end
						local tw = 0
						for _, l in ipairs(t.Labels) do
							if l.Visible then tw = math.max(tw, l.TextBounds.X) end
						end
						t.TextFrac = math.max(tw / rw, DC.MinFill or 0.35)
					end
				end
				local w = (t.PxW + t.StW * pps) * (t.TextFrac or DC.Fill or 0.7) * s
				local h = (t.PxH + t.StH * pps) * (DC.FillH or 0.8) * s
				t.Box = { sp.X - w / 2, sp.Y - h / 2, sp.X + w / 2, sp.Y + h / 2, w * h }
				t.Depth = sp.Z
				table.insert(order, t)
			end
		end
	end
	table.sort(order, function(a, b)
		-- a damaged thing's health bar wins over undamaged neighbours
		local ra, rb = a.Rank + (a.Hp.Visible and 100 or 0), b.Rank + (b.Hp.Visible and 100 or 0)
		if ra ~= rb then return ra > rb end
		return a.Depth < b.Depth
	end)
	local kept = {}
	for _, t in ipairs(order) do
		local b, worst = t.Box, 0
		for _, o in ipairs(kept) do
			local ix = math.min(b[3], o[3]) - math.max(b[1], o[1])
			local iy = math.min(b[4], o[4]) - math.max(b[2], o[2])
			if ix > 0 and iy > 0 then
				worst = math.max(worst, ix * iy / math.max(math.min(b[5], o[5]), 1))
			end
		end
		if t.Mounted then
			t.Want = 0
		elseif t.Want == 1 and worst > (DC.Hide or 0.2) then
			t.Want = 0
		elseif t.Want == 0 and worst < (DC.Show or 0.06) then
			t.Want = 1
		end
		if t.Want == 1 then
			table.insert(kept, b)
		end
	end
	local step = math.min(dt * (DC.FadeSpeed or 9), 1)
	for _, t in pairs(tags) do
		-- hidden also when its anchor is off screen: on a phone the tag of the turret you man hangs into the top of the
		-- view while its anchor point is just above it (2026-12-17)
		if t.Mounted then t.Want = 0 end
		t.Alpha += (t.Want - t.Alpha) * step
		if math.abs(t.Want - t.Alpha) < 0.01 then t.Alpha = t.Want end
		t.Root.GroupTransparency = 1 - t.Alpha
		t.Gui.Enabled = t.Alpha > 0.01
	end
end

function TurretTagController:Start()
	if not CFG or CFG.Enabled == false then return end
	-- A ScreenGui, not a Folder: a respawn clears every PlayerGui child but a ResetOnSpawn = false gui, and a Folder
	-- took its billboards with it (no tags or numbers after the first death).
	holder = Instance.new("ScreenGui")
	holder.ResetOnSpawn = false
	holder.Name = "TurretTags"
	holder.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	RunService.RenderStepped:Connect(function(dt)
		local ok, err = pcall(declutter, dt)
		if not ok then warn("[TurretTagController] declutter: " .. tostring(err)) end
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(update)
			if not ok then warn("[TurretTagController] " .. tostring(err)) end
			task.wait(CFG.Interval)
		end
	end)
end

return TurretTagController
