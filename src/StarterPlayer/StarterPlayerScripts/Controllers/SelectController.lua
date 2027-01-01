-- SelectController: outside build mode, a short click / tap on a placed turret or structure selects
-- it (Highlight), draws its range ring on the ground and shows an info card: name in its rarity
-- color, tier, mutation, trait, Damage / Fire rate / Health / Kills (live from attributes).
-- A turret's card shows the damage it has dealt this run where its Range was (user request 2026-12-19; the range ring
-- on the ground still shows its range): model attribute DamageDealt, written by RunStatsService (the same number as
-- the turret's line in Run Stats, kept when it is moved or picked up and placed again), counting up while the card is
-- open. Under the stats: "260K of it with" and the picture of the turret or castle room it did the most together with
-- (GameConfig.Combos; model attribute DealtWith = "<item id>|<damage>", RunStatsService).
-- A turret's ring also shades its blind spots, the parts of its range behind walls it can't shoot through
-- (Controllers.SightShade, D38).
-- Your own things get MOVE (BuildController.BeginMove -> PlaceRequest { MoveId }), SELL (tap twice to confirm;
-- SellPlacedRequest) and PICK UP (PickupRequest);
-- A turret that asks its player something (item.Act.Ask, 2026-12-31) has it over MOVE: a button for its second piece (the
-- blue one of the Two Doors: BuildController.BeginSpot), or its choices (the Weather Jar), the chosen one lit
-- (TurretAsk:InvokeServer(placedId, id); the model attribute Act_<Ask.State> says which it is).
-- other players' things show the card read-only. Tapping empty ground or X closes it.
-- Only short taps count, so camera dragging on mobile is untouched.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local ItemStats = require(RS.Shared.Util.ItemStats)
local PlacementRules = require(RS.Shared.Util.PlacementRules)
local BarracksMath = require(RS.Shared.Util.BarracksMath)
local NumberFormat = require(RS.Shared.Util.NumberFormat)
local Traits = require(RS.Shared.Data.Traits)
local UIKit = require(script.Parent.UIKit)
local RarityText = require(script.Parent.RarityText)
local RoomRules = require(RS.Shared.Util.RoomRules)
local TurretTagController = require(script.Parent.TurretTagController)
local BuildController = require(script.Parent.BuildController)
local BuildGhost = require(script.Parent.BuildGhost)
local SightShade = require(script.Parent.SightShade)
local GameConfig = require(RS.Shared.Data.GameConfig)
local SIGHT_EYE_UP = ((GameConfig.Placement or {}).Sight or {}).EyeUp or 1

local CLICK_TIME = 0.35
local CLICK_MOVE = 10
local CARD_W = 270
local RING_SEGMENTS = 56
local SELL_CONFIRM_SECONDS = 3
local WITH = { Height = 48, Gap = 6, Picture = 46, Fit = 0.76 } -- the "260K of it with" row, px

local RING_COLORS = {
	Range = Color3.fromRGB(110, 200, 255),
	Attract = Color3.fromRGB(255, 205, 80),
	Blast = Color3.fromRGB(255, 120, 70),
}

local SelectController = {}

-- stat key -> Data.Icons key and tooltip text
local STAT_ICONS = {
	Damage = "Damage", FireRate = "FireRate", Dps = "Damage", Dealt = "Trophy", Blast = "Range", Splash = "Damage",
	Chains = "FireRate", Slow = "Frost", Regen = "Heart", Attract = "Range", Kills = "Kills",
	Pierce = "Damage", Melt = "Damage", Spill = "Damage", SpikeDps = "Damage", SpikeTargets = "Damage",
	SquadDps = "Damage", Soldiers = "Turret", Train = "Timer", -- a barracks (Data.Barracks)
	Lure = "Range", Ring = "Timer", Stop = "Warning", Landing = "Damage", Reach = "Range", -- war bells, launch pads
	TrapHit = "Damage", TrapEvery = "FireRate", TrapTargets = "Damage", TrapBlades = "Damage", -- axe arches, fences,
	TrapChains = "FireRate", TrapAir = "Range", TrapReach = "Range", TrapRings = "Range",      -- braziers (TrapRules.Rows)
}
local STAT_TIPS = {
	Damage = "Damage per hit", FireRate = "Shots per second", Dps = "Damage a second, over everything it hits", Dealt = "Damage it has dealt this run",
	Blast = "Explosion radius (studs)", Splash = "Splash damage radius", Chains = "Lightning jumps to this many enemies",
	Slow = "Slows enemies it hits", Regen = "Health regenerated per second",
	Pierce = "Every enemy in the shot's line takes the full hit", Melt = "Every enemy in range takes every hit",
	Spill = "A kill passes its leftover damage on to this many more enemies",
	Attract = "Enemies within this radius attack it instead of you", Kills = "Enemies it has killed",
	SpikeDps = "Damage a second to every monster touching it", SpikeTargets = "How many monsters it hurts at once",
	SquadDps = "Damage a second of its whole squad", Soldiers = "Soldiers it keeps fighting in front of it",
	Train = "Seconds to train a fallen soldier again",
	Lure = "Ground monsters this close turn on it when it rings", Ring = "Seconds between rings",
	Stop = "Its ring stops the monsters it calls for this long (no damage)",
	Landing = "Damage a thrown monster takes when it lands", Reach = "How far it throws you onto a roof (studs)",
	TrapHit = "Damage of one hit", TrapEvery = "How often it hits", TrapTargets = "Monsters one swing can chop",
	TrapBlades = "Two blades, swinging in turn", TrapChains = "Each zap jumps on to this many more monsters",
	TrapAir = "Zaps flying monsters too", TrapReach = "How far its ring of fire runs (studs)",
	TrapRings = "A second, weaker ring follows the first",
}

local function fmt(n)
	return NumberFormat.Short(tonumber(n) or 0)
end

-- a turret's damage dealt, written as the Run Stats panel writes it: whole numbers under 1,000 (damage is fractional)
local function dealtText(n)
	n = tonumber(n) or 0
	return NumberFormat.Short(n < 1000 and math.floor(n + 0.5) or n) .. " dealt"
end

-- ... and how much of it together with the one it did the most with
local function withText(n)
	n = tonumber(n) or 0
	return NumberFormat.Short(n < 1000 and math.floor(n + 0.5) or n) .. " of it with"
end

-- Range ring: translucent disc + neon edge, client-only parts.
local function makeRing(folder)
	local ring = Instance.new("Model")
	ring.Name = "RangeRing"
	local function base(p)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = ring
		return p
	end
	local disc = base(Instance.new("Part"))
	disc.Name = "Disc"
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.Neon
	disc.Transparency = 0.86
	local segs = {}
	for i = 1, RING_SEGMENTS do
		local s = base(Instance.new("Part"))
		s.Name = "Edge"
		s.Material = Enum.Material.Neon
		s.Transparency = 0.15
		segs[i] = s
	end
	return {
		Model = ring,
		Show = function(center: Vector3, radius: number, color: Color3)
			disc.Color = color
			disc.Size = Vector3.new(0.12, radius * 2, radius * 2)
			disc.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
			local segLen = 2 * math.pi * radius / RING_SEGMENTS + 0.1
			for i, s in ipairs(segs) do
				local a = (i - 0.5) / RING_SEGMENTS * math.pi * 2
				s.Color = color
				s.Size = Vector3.new(0.45, 0.25, segLen)
				s.CFrame = CFrame.new(center + Vector3.new(math.cos(a) * radius, 0.05, math.sin(a) * radius))
					* CFrame.Angles(0, -a, 0)
			end
			ring.Parent = folder
		end,
		Hide = function()
			ring.Parent = nil
		end,
	}
end

function SelectController:Start()
	local player = Players.LocalPlayer
	local remotes = RS:WaitForChild("Remotes")
	local pickupRequest = remotes:WaitForChild("PickupRequest")
	local sellRequest = remotes:WaitForChild("SellPlacedRequest")
	local gui = UIKit.gui("BuildUI")

	local panel = UIKit.panel(gui, {
		Name = "SelectPanel", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.45, 0),
		Size = UDim2.new(0, CARD_W, 0, 230), Visible = false,
	})
	local uiScale = UIKit.new("UIScale", { Name = "FitScale" }, panel)
	UIKit.shadow(panel, 8, 14)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		uiScale.Scale = math.clamp(math.min(vp.Y / 520, vp.X / 700), 0.62, 1)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local nameLabel = UIKit.label(panel, {
		Name = "ItemName", Position = UDim2.new(0, 12, 0, 8), Size = UDim2.new(1, -66, 0, 28), Max = 24,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local close = UIKit.button(panel, {
		Name = "Close", Text = "X", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.new(0, 44, 0, 40), BackgroundColor3 = UIKit.Red, Max = 20, Tooltip = "Close",
	})
	local tierLabel = UIKit.label(panel, {
		Name = "Tier", Position = UDim2.new(0, 12, 0, 36), Size = UDim2.new(1, -66, 0, 18), Max = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local mutLabel = UIKit.label(panel, {
		Name = "Mutation", Position = UDim2.new(0, 12, 0, 56), Size = UDim2.new(1, -24, 0, 18), Max = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local traitLabel = UIKit.label(panel, {
		Name = "Trait", Position = UDim2.new(0, 12, 0, 76), Size = UDim2.new(1, -24, 0, 18), Max = 15,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(200, 225, 255),
	})

	-- health bar
	local hpBack = UIKit.new("Frame", {
		Name = "HealthBar", Position = UDim2.new(0, 12, 0, 100), Size = UDim2.new(1, -24, 0, 20),
		BackgroundColor3 = UIKit.T.Color.Well, BorderSizePixel = 0,
	}, panel)
	UIKit.corner(hpBack, 10)
	UIKit.stroke(hpBack, 2, UIKit.T.Color.Ink)
	local hpFill = UIKit.new("Frame", {
		Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UIKit.Green, BorderSizePixel = 0,
	}, hpBack)
	UIKit.corner(hpFill, 10)
	local hpText = UIKit.label(hpBack, {
		Name = "Text", Size = UDim2.fromScale(1, 1), Max = 14, ZIndex = 3,
	})

	-- stat grid
	local grid = UIKit.new("Frame", {
		Name = "Stats", Position = UDim2.new(0, 12, 0, 126), Size = UDim2.new(1, -24, 0, 66),
		BackgroundTransparency = 1,
	}, panel)
	UIKit.new("UIGridLayout", {
		CellSize = UDim2.new(0.5, -4, 0, 20), CellPadding = UDim2.new(0, 8, 0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)

	-- with whom it did the most: its picture, "260K of it with" and its name
	local withBox, withNumber, withName
	if GameConfig.Combos then
		withBox = UIKit.new("Frame", {
			Name = "With", Size = UDim2.new(1, -24, 0, WITH.Height), BackgroundColor3 = UIKit.T.Color.Well, BorderSizePixel = 0, Visible = false,
		}, panel)
		UIKit.corner(withBox, 10)
		UIKit.stroke(withBox, 2, UIKit.T.Color.Ink)
		withNumber = UIKit.label(withBox, {
			Name = "Number", Text = "", Max = 15, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
			Position = UDim2.fromOffset(WITH.Picture + 12, 4), Size = UDim2.new(1, -(WITH.Picture + 18), 0, 19),
		})
		withName = UIKit.label(withBox, {
			Name = "Partner", Text = "", Max = 16, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
			Position = UDim2.fromOffset(WITH.Picture + 12, 22), Size = UDim2.new(1, -(WITH.Picture + 18), 0, 20),
		})
		UIKit.tooltip(withBox, "The turret or castle room it has done the most damage together with")
	end

	local ownerLabel = UIKit.label(panel, {
		Name = "Owner", Position = UDim2.new(0, 12, 1, -28), Size = UDim2.new(1, -24, 0, 20), Max = 15,
		TextColor3 = UIKit.T.Color.TextDim, Visible = false,
	})
	-- your own things: MOVE (full width, user request 2026-12-14) over SELL / PICK UP
	local buttons = UIKit.new("Frame", {
		Name = "Buttons", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10),
		Size = UDim2.new(1, -20, 0, 98), BackgroundTransparency = 1,
	}, panel)
	local move = UIKit.button(buttons, {
		Name = "Move", Text = "MOVE", Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = UIKit.Green, Max = 20, Icon = "Place",
		Tooltip = "Pick a new spot for it (keeps its health and kills)",
	})
	local sell = UIKit.button(buttons, {
		Name = "Sell", Text = "SELL", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(0.5, -4, 0, 46),
		BackgroundColor3 = UIKit.Orange, Max = 20, Icon = "Sell", Tooltip = "Sell for Coins (tap twice to confirm)",
	})
	local pickup = UIKit.button(buttons, {
		Name = "Pickup", Text = "PICK UP", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 0),
		Size = UDim2.new(0.5, -4, 0, 46), BackgroundColor3 = UIKit.Blue, Max = 20, Icon = "Bag",
		Tooltip = "Put it back in your bag",
	})

	-- what it asks: rows over MOVE, filled when it is selected
	local askBox = UIKit.new("Frame", {
		Name = "Ask", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -116), Size = UDim2.new(1, -20, 0, 0),
		BackgroundTransparency = 1, Visible = false,
	}, panel)
	local askButtons = {} -- [option id] = its button

	local highlight = Instance.new("Highlight")
	highlight.Name = "SelectHighlight"
	highlight.FillTransparency = 0.75
	highlight.FillColor = UIKit.Yellow
	highlight.OutlineColor = UIKit.Yellow
	highlight.Enabled = false
	highlight.Parent = BuildGhost.Folder()

	local ring = makeRing(BuildGhost.Folder())
	local shade = SightShade.new(BuildGhost.Folder()) -- a turret ring's blind spots (D38)

	local selected, conns, statLabels = nil, {}, {}
	local sellArmedUntil = 0
	local rainbowConn
	local withId, withPicture, cardHigh = nil, nil, 0 -- (cardHigh = how high the card is without that row)

	local function clearStats()
		for _, l in pairs(statLabels) do
			l:Destroy()
		end
		statLabels = {}
	end

	local function addStat(key, icon, order)
		local l = UIKit.label(grid, {
			Name = key, LayoutOrder = order, Max = 15, TextXAlignment = Enum.TextXAlignment.Left,
		})
		if STAT_ICONS[key] then
			UIKit.icon(l, STAT_ICONS[key], {
				AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -22, 0.5, 0), Size = UDim2.fromOffset(18, 18),
			})
			-- children sit inside the padding, so the icon uses a negative offset
			UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 22) }, l)
			icon = ""
		end
		if STAT_TIPS[key] then
			UIKit.tooltip(l, STAT_TIPS[key])
		end
		l:SetAttribute("Icon", icon)
		statLabels[key] = l
		return l
	end

	local function setStat(key, text)
		local l = statLabels[key]
		if l then
			local icon = l:GetAttribute("Icon") or ""
			l.Text = icon ~= "" and (icon .. " " .. text) or text
		end
	end

	local function deselect()
		selected = nil
		for _, c in ipairs(conns) do
			c:Disconnect()
		end
		conns = {}
		if rainbowConn then
			rainbowConn:Disconnect()
			rainbowConn = nil
		end
		highlight.Adornee = nil
		highlight.Enabled = false
		panel.Visible = false
		ring.Hide()
		shade:Set(nil)
		clearStats()
	end

	-- the chosen one keeps its colour and gets a gold edge, the others are dimmed
	local function lightAsk(chosen)
		for _, b in pairs(askButtons) do
			local on = b.Id == chosen
			b.Button.BackgroundColor3 = on and b.Color or b.Color:Lerp(UIKit.T.Color.Well, 0.62)
			b.Edge.Color = on and UIKit.Yellow or UIKit.Stroke
			b.Edge.Thickness = on and 4 or 2.5
		end
	end
	-- returns how high it is
	local function showAsk(model, item, mine)
		for _, c in ipairs(askBox:GetChildren()) do c:Destroy() end
		askButtons = {}
		local ask = mine and item.Act and item.Act.Ask
		askBox.Visible = ask ~= nil and ask ~= false
		if not askBox.Visible then return 0 end
		if ask.Kind == "Spot" then
			local b = UIKit.button(askBox, {
				Name = "Spot", Text = ask.Text, Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = UIKit.Purple, Max = 20, Icon = "Place", Tooltip = ask.Tip,
			})
			b.Activated:Connect(function()
				deselect()
				if model.Parent then BuildController.BeginSpot(model) end
			end)
			askBox.Size = UDim2.new(1, -20, 0, 46)
			return 54
		end
		-- two a row, never lower than a finger on a phone (the card is scaled down there)
		local high = math.clamp(math.ceil(44 / math.max(uiScale.Scale, 0.1)), 48, 72)
		local id = model:GetAttribute("PlacedId")
		for i, o in ipairs(ask.Options) do
			local b = UIKit.button(askBox, {
				Name = o.Id, Text = o.Text, Size = UDim2.new(0.5, -4, 0, high), BackgroundColor3 = o.Color, Max = 20, Icon = o.Icon, Tooltip = o.Tip,
				Position = UDim2.new((i - 1) % 2 * 0.5, (i - 1) % 2 * 4, 0, math.floor((i - 1) / 2) * (high + 8)),
			})
			askButtons[o.Id] = { Id = o.Id, Button = b, Color = o.Color, Edge = b:FindFirstChild("UIStroke") }
			b.Activated:Connect(function()
				local remote = remotes:FindFirstChild("TurretAsk")
				if not remote or b:GetAttribute("Busy") then return end
				b:SetAttribute("Busy", true)
				lightAsk(o.Id) -- (at once; the server's answer comes with the attribute)
				local okCall, ok = pcall(remote.InvokeServer, remote, id, o.Id)
				b:SetAttribute("Busy", nil)
				if selected == model and not (okCall and ok) then lightAsk(model:GetAttribute("Act_" .. ask.State)) end
			end)
		end
		table.insert(conns, model:GetAttributeChangedSignal("Act_" .. ask.State):Connect(function() lightAsk(model:GetAttribute("Act_" .. ask.State)) end))
		lightAsk(model:GetAttribute("Act_" .. ask.State))
		local rows = math.ceil(#ask.Options / 2)
		askBox.Size = UDim2.new(1, -20, 0, rows * (high + 8) - 8)
		return rows * (high + 8)
	end

	-- the row under the stats; it comes while the card is open too (then the card grows upwards: the buttons stay where they are)
	local function showWith(first)
		if not withBox then
			if first then panel.Size = UDim2.new(0, CARD_W, 0, cardHigh) end
			return
		end
		local id, n = string.match(tostring(selected:GetAttribute("DealtWith") or ""), "^(.-)|(%d+)$")
		local other = id and ItemCatalog.ById[id]
		local new = first or id ~= withId
		if other and (id ~= withId or not withPicture) then
			if withPicture then withPicture:Destroy() end
			withPicture = UIKit.modelIcon(withBox, other, {
				Name = "Picture", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.fromOffset(WITH.Picture, WITH.Picture),
				ZIndex = 4, Fit = WITH.Fit, Fallback = other.Category == "Structure" and "Structure" or "Turret",
			})
			withName.Text = RoomRules.Label(other) or other.Name
			withName.TextColor3 = UIKit.tierColor(other.Rarity)
			RarityText.Apply(withName, other.Rarity)
			if withId and not first then UIKit.punch(withBox, 1.06, 0.25) end
		end
		withId = other and id or nil
		if other then UIKit.numberTo(withNumber, tonumber(n) or 0, withText, { Instant = new }) end
		if first or withBox.Visible ~= (other ~= nil) then
			withBox.Visible = other ~= nil
			local more = other and WITH.Height + WITH.Gap or 0
			panel.Size = UDim2.new(0, CARD_W, 0, cardHigh + more)
			panel.Position = UDim2.new(1, -12, 0.45, first and 0 or -more / 2 * uiScale.Scale)
		end
	end

	local function sellText()
		local v = selected and tonumber(selected:GetAttribute("SellValue")) or 0
		if os.clock() < sellArmedUntil then
			return "SURE? +" .. fmt(v)
		end
		return "SELL +" .. fmt(v)
	end

	local function refresh()
		if not selected then
			return
		end
		local hp = tonumber(selected:GetAttribute("Health")) or 0
		local max = tonumber(selected:GetAttribute("MaxHealth")) or 0
		if max > 0 then
			local f = math.clamp(hp / max, 0, 1)
			hpFill.Size = UDim2.fromScale(math.max(f, 0.02), 1)
			hpFill.BackgroundColor3 = Color3.fromRGB(235, 80, 70):Lerp(Color3.fromRGB(110, 230, 100), f)
			hpText.Text = fmt(math.ceil(hp)) .. " / " .. fmt(max)
			hpBack.Visible = true
		else
			hpBack.Visible = false
		end
		setStat("Kills", fmt(selected:GetAttribute("Kills") or 0) .. " kills")
		if statLabels.Dps then setStat("Dps", fmt((TurretTagController.DpsOf(selected))) .. " DPS") end
		local dealt = statLabels.Dealt
		if dealt then
			-- counts up to the server's number (it changes a few times a second while the turret fires); the first
			-- call after selecting shows it at once
			UIKit.numberTo(dealt, tonumber(selected:GetAttribute("DamageDealt")) or 0, dealtText)
			showWith()
		end
		sell.Text = sellText()
	end

	local function select(model)
		deselect()
		local item = ItemCatalog.ById[model:GetAttribute("ItemId")]
		if not item then
			return
		end
		selected = model
		local mine = model:GetAttribute("Owner") == player.UserId
		local mutationId = model:GetAttribute("Mutation")
		local traitId = model:GetAttribute("Trait")
		mutationId = (mutationId ~= "" and mutationId) or nil
		traitId = (traitId ~= "" and traitId) or nil
		local stats = ItemStats.Compute(item, mutationId, traitId)
		local kind = model:GetAttribute("Kind") or item.Kind or "Turret"

		-- header
		nameLabel.Text = item.Name
		local tierColor = UIKit.tierColor(item.Rarity)
		nameLabel.TextColor3 = tierColor
		tierLabel.TextColor3 = tierColor
		UIKit.rarityFrame(panel, item.Rarity, { Thickness = math.max(3, (require(RS.Shared.Data.UI).RarityFrame.Thickness[(UIKit.rarity(item.Rarity) or {}).Order or 1] or 3)) })
		local r = UIKit.rarity(item.Rarity)
		local tierName = string.upper((r and (r.Name or r.Id)) or tostring(item.Rarity))
		local catText = item.Category == "Turret" and string.upper(item.RoleLabel or "TURRET") or string.upper(tostring(item.RoleLabel or kind))
		local odds = "  ·  " .. NumberFormat.Odds(item.Chance or 0)
		tierLabel.Text = tierName .. " " .. catText .. odds
		-- the tier's own colour ramp; the name also glows / smokes from Epic up (Data.UI.RarityText)
		RarityText.Apply(nameLabel, item.Rarity, { Full = true })
		RarityText.Apply(tierLabel, item.Rarity)
		local mutText, mutColor = UIKit.mutationInfo(mutationId)
		mutLabel.Text = mutText and ("✨ " .. mutText .. " stats") or "No mutation"
		mutLabel.TextColor3 = mutText and mutColor or Color3.fromRGB(160, 155, 180)
		local trait = traitId and Traits.ById[traitId]
		traitLabel.Text = trait and ("◆ " .. trait.Name .. ": " .. (Traits.DescriptionFor(trait, item) or "")) or "◆ No trait"

		-- stats
		local order = 0
		local function stat(key, icon, text)
			order += 1
			addStat(key, icon, order)
			setStat(key, text)
		end
		local ringRadius, ringColor
		if item.Category == "Turret" then
			if item.Act then
				-- a new turret: its one number (refresh() keeps it live: growing, standing high)
				stat("Dps", "💥", "")
			else
				stat("Damage", "💥", fmt(stats.Damage) .. " dmg")
				stat("FireRate", "⚡", fmt(stats.FireRate or 1) .. "/s")
			end
			-- the damage it has dealt this run, in the place of its Range (user request 2026-12-19; the ring still shows
			-- the range); refresh() keeps it live
			stat("Dealt", "", dealtText(0))
			if (stats.Splash or 0) > 0 then
				stat("Splash", "✹", fmt(stats.Splash) .. " splash")
			end
			if item.Chains then
				stat("Chains", "ϟ", tostring(item.Chains) .. " chains")
			end
			if item.Hit == "Pierce" then
				stat("Pierce", "➤", "pierces")
			elseif item.Hit == "Aura" then
				stat("Melt", "✹", "hits all")
			elseif (item.Spill or 0) > 0 and not item.Act then
				stat("Spill", "↯", "+" .. item.Spill .. " ricochet")
			end
			if item.Slow then
				stat("Slow", "❄", math.floor((1 - (item.Slow.Factor or 1)) * 100 + 0.5) .. "% slow")
			end
			ringRadius, ringColor = stats.Range or 30, RING_COLORS.Range
		else
			if kind == "Barracks" and item.Barracks then
				-- barracks: the squad it keeps (BarracksMath with this one's mutation and trait, as its tag shows)
				local sq = BarracksMath.Squad(item, mutationId, traitId)
				stat("SquadDps", "", fmt(sq.SquadDps) .. " squad dps")
				stat("Soldiers", "", tostring(sq.Count) .. " soldiers")
				stat("Train", "", fmt(sq.Train) .. "s to train")
			end
			if kind == "Spikes" then
				-- spiked ring: hurts every monster touching it (GameConfig.Spikes, StructureEffectService)
				stat("SpikeDps", "💥", fmt(stats.Damage or 0) .. "/s each")
				stat("SpikeTargets", "✹", "hits " .. tostring(item.SpikeTargets or 1) .. " at once")
			end
			if kind == "Bell" and item.Bell then -- war bell (Data.Gadgets): monsters in reach turn on it when it rings
				stat("Lure", "◎", fmt(stats.LureRadius or 0) .. " lure")
				stat("Ring", "⚡", "rings every " .. tostring(item.Bell.Every) .. "s")
				if (item.Bell.Stop or 0) > 0 then stat("Stop", "!", "stops them " .. tostring(item.Bell.Stop) .. "s") end
				ringRadius, ringColor = stats.LureRadius, RING_COLORS.Attract
			elseif kind == "LaunchPad" and item.Pad then -- launch pad: throws you onto roofs, monsters back
				stat("Landing", "💥", fmt(stats.Damage or 0) .. " landing hit")
				stat("Reach", "➤", fmt(item.Pad.Range) .. " reach")
			end
			if item.TrapUnit then
				-- axe arch, lightning fence, flame brazier (Util.TrapRules, StructureEffectService)
				for _, row in ipairs(require(RS.Shared.Util.TrapRules).Rows(item, stats)) do stat(row[1], "", row[2]) end
				if item.Brazier then ringRadius, ringColor = item.Brazier.Radius, RING_COLORS.Blast end
			end
			if (stats.Regen or 0) > 0 then
				stat("Regen", "✚", fmt(stats.Regen) .. "/s regen")
			end
			if (stats.AttractRadius or 0) > 0 then
				stat("Attract", "◎", fmt(stats.AttractRadius) .. " attract")
				ringRadius, ringColor = stats.AttractRadius, RING_COLORS.Attract
			end
		end
		if item.Category == "Turret" or kind == "Spikes" or kind == "LaunchPad" or kind == "Barracks" or item.TrapUnit then
			stat("Kills", "☠", "0 kills")
		end
		local rows = math.ceil(order / 2)
		grid.Size = UDim2.new(1, -24, 0, rows * 22)

		-- owner / buttons
		buttons.Visible = mine
		ownerLabel.Visible = not mine
		if not mine then
			local owner = Players:GetPlayerByUserId(model:GetAttribute("Owner") or 0)
			ownerLabel.Text = "Placed by " .. (owner and owner.DisplayName or "another player")
		end
		cardHigh = 126 + rows * 22 + (mine and 116 or 36) + showAsk(model, item, mine)
		if withBox then withBox.Position = UDim2.fromOffset(12, 126 + rows * 22 + 2) end
		showWith(true)

		-- highlight + ring
		local hlColor = mine and UIKit.Yellow or Color3.fromRGB(140, 200, 255)
		highlight.FillColor = hlColor
		highlight.OutlineColor = hlColor
		highlight.Adornee = model
		highlight.Enabled = true
		if ringRadius and ringRadius > 0 then
			local cf, size = model:GetBoundingBox()
			local hb = model.PrimaryPart
			local baseY = hb and (hb.Position.Y - hb.Size.Y / 2) or (cf.Position.Y - size.Y / 2)
			local pos = hb and hb.Position or cf.Position
			local at = Vector3.new(pos.X, baseY + 0.15, pos.Z)
			-- (a turret that has become another one, attribute Copy: it says so, and has that one's reach)
			local function reach()
				local as = ItemCatalog.ById[model:GetAttribute("Copy") or ""]
				local radius = as and ringRadius * as.Stats.Range / item.Stats.Range or ringRadius
				if item.Act and item.Act.Copies then
					tierLabel.Text = tierName .. " " .. (as and "AS " .. string.upper(as.Name) or catText) .. odds
				end
				ring.Show(at, radius, ringColor)
				shade:Set(nil)
				shade:Set(hb and SightShade.ForItem(as or item) and { Eye = hb.Position + Vector3.new(0, SIGHT_EYE_UP, 0),
					Range = radius, Host = SightShade.HostOf(model), At = at } or nil)
			end
			reach()
			if item.Act and item.Act.Copies then table.insert(conns, model:GetAttributeChangedSignal("Copy"):Connect(reach)) end
		end
		sellArmedUntil = 0
		panel.Visible = true

		for _, attr in ipairs({ "Health", "MaxHealth", "Kills", "SellValue", "DamageDealt", "DealtWith", "DpsFactor" }) do
			table.insert(conns, model:GetAttributeChangedSignal(attr):Connect(refresh))
		end
		table.insert(conns, model.AncestryChanged:Connect(function()
			if not model:IsDescendantOf(workspace) then
				deselect()
			end
		end))
		refresh()
	end

	-- close the card if build mode starts; disarm SELL after the confirm window
	RunService.Heartbeat:Connect(function()
		if selected and BuildController.IsBuilding() then
			deselect()
		end
		if selected and sellArmedUntil > 0 and os.clock() >= sellArmedUntil then
			sellArmedUntil = 0
			sell.Text = sellText()
		end
	end)

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Include

	local function trySelect(ray: Ray)
		if BuildController.IsBuilding() or player:GetAttribute("Manning") ~= nil then
			return -- building, or manning a turret (clicks fire it: ManningController)
		end
		local placed = workspace:FindFirstChild("Placed")
		if not placed then
			return
		end
		rayParams.FilterDescendantsInstances = { placed }
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, rayParams)
		local function top(inst)
			local m = inst
			while m and m.Parent ~= placed do
				m = m.Parent
			end
			return m
		end
		local model = hit and top(hit.Instance)
		-- a spiked ring's hitbox is the square round it: a tap that goes on to a turret standing inside the ring
		-- (2026-12-17) picks the turret; a tap on the ring anywhere else picks the ring
		if model and model:GetAttribute("Kind") == "Spikes" then
			local on = workspace:Raycast(hit.Position + ray.Direction.Unit * 0.05, ray.Direction * 600, rayParams)
			local inner = on and top(on.Instance)
			local hb = inner and inner ~= model and inner:GetAttribute("Category") == "Turret" and inner.PrimaryPart
			if hb and PlacementRules.InRing(model, hb.CFrame, hb.Size) then model = inner end
		end
		if model and model:GetAttribute("PlacedId") then
			if model ~= selected then
				select(model)
			end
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

	move.Activated:Connect(function()
		local model = selected
		deselect()
		if model and model.Parent then
			BuildController.BeginMove(model)
		end
	end)
	pickup.Activated:Connect(function()
		local id = selected and selected:GetAttribute("PlacedId")
		if id then
			pickupRequest:FireServer(id)
		end
		deselect()
	end)
	sell.Activated:Connect(function()
		if not selected then
			return
		end
		if os.clock() >= sellArmedUntil then
			-- first tap arms it (avoids accidental sells on touch)
			sellArmedUntil = os.clock() + SELL_CONFIRM_SECONDS
			sell.Text = sellText()
			return
		end
		local id = selected:GetAttribute("PlacedId")
		if id then
			sellRequest:FireServer(id)
		end
		deselect()
	end)
	close.Activated:Connect(deselect)
end

return SelectController
