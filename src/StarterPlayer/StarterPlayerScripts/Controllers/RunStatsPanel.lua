-- RunStatsPanel (user request 2026-12-16, "replace runshop with current stats, like how much ur luck is currently at,
-- how much uve made. ur strongest turret so far in terms of damage done, how many mobs u killed"): this run's numbers.
-- Opened by the gold Stats tile on the left rail during a run, by tapping the Coin chip on the roll bar, and in co-op
-- by the RUN STATS button at the roll station. While it is open it asks the server for fresh numbers about once a
-- second (remote RunStats, Services.RunStatsService); the server decides every number.
--   header line   world, wave reached, time in the run (co-op: players)
--   LUCK | COINS  your Luck right now (and what it is made of, plus the chain of Luck badges waiting for the next roll)
--                 | the Coins this run paid you (and the gold still on the ground)
--   STRONGEST     your turret with the most damage done this run: its 3D model on a stage in its tier colour, name,
--                 damage and kills; the next two beside it (below it in narrow windows)
--   BEST PAIR     the turret of yours and the turret or castle room that did the most damage together (GameConfig.Combos;
--                 hidden until two have)
--   tiles         kills, bosses, damage, rolls, deaths
--   BEST PULL     your rarest roll of the run, with its own "1 in N" (at no Luck, as every roll shows its odds)
-- Sizes and colours: Data.RunStats.Panel.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local RarityText = require(script.Parent.RarityText)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local RoomRules = require(ReplicatedStorage.Shared.Util.RoomRules)
local CFG = require(ReplicatedStorage.Shared.Data.RunStats)
local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIData = require(ReplicatedStorage.Shared.Data.UI)

local RunStatsPanel = {}

local P = CFG.Panel
local T = UIKit.T
local BAG = UIData.Bag or {}
local ROW = (UIData.Theme and UIData.Theme.Row) or { Radius = 10 }
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local DOT = "  \u{00B7}  "
local RUNNER_SHARE = 0.38 -- share of the turret row the runner-up list takes in wide windows

-- whole numbers under 1,000 (turret damage is fractional: a runner-up read "593.63 damage" until 2026-12-17)
local function short(n)
	n = tonumber(n) or 0
	return NumberFormat.Short(n < 1000 and math.floor(n + 0.5) or n)
end
local function plural(n, word) return short(n) .. " " .. word .. ((math.floor((tonumber(n) or 0) + 0.5) == 1) and "" or "s") end
local function times(n) return "x" .. NumberFormat.Short(tonumber(n) or 1) end

-- a mutation's name and colour, the colour lifted when it is too dark to read on the dark cards (Shadow)
local function mutationLook(mutation)
	local text, color = UIKit.mutationInfo(mutation)
	if not text then return nil end
	local lum = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
	if lum < 0.35 then color = color:Lerp(WHITE, 0.5) end
	return text, color
end
local function mutationRich(mutation)
	local text, color = mutationLook(mutation)
	if not text then return nil end
	return ('<font color="#%s">%s</font>'):format(color:ToHex(), text)
end

local function stroke(label, thickness, color)
	local st = label:FindFirstChild("TextStroke")
	if st then
		st.Color = color or T.Color.Ink
		st.Thickness = thickness or 2
	end
	return label
end

-- small capitals over a number ("LUCK", "COINS MADE")
local function caption(parent, text, props)
	local p = {
		Name = props.Name or "Caption", Text = text, TextColor3 = T.Color.TextDim, Max = P.CaptionText,
		TextXAlignment = props.Align or LEFT, Position = props.Position, Size = props.Size,
		AnchorPoint = props.AnchorPoint, ZIndex = props.ZIndex or 4,
	}
	return stroke(UIKit.label(parent, p), 1.5)
end

-- a big number in its colour, lit from the top, with a heavy dark outline
local function bigNumber(parent, color, props)
	local l = UIKit.label(parent, {
		Name = props.Name or "Value", Text = "0", TextColor3 = WHITE, Max = props.Max, TextXAlignment = props.Align or LEFT,
		Position = props.Position, Size = props.Size, AnchorPoint = props.AnchorPoint, ZIndex = props.ZIndex or 4,
	})
	stroke(l, props.Max >= 30 and 2.5 or 2)
	-- light at the top, the full colour at the bottom (white numbers: a faint shade)
	local bottom = color == WHITE and Color3.fromRGB(222, 226, 236) or color
	UIKit.new("UIGradient", { Name = "Lit", Rotation = 90, Color = ColorSequence.new(color:Lerp(WHITE, 0.45), bottom) }, l)
	return l
end

-- a small dark pill with one line of text (mutation, "IN BAG", the chain)
local function pill(parent, name, props)
	local c = UIKit.new("Frame", {
		Name = name, AnchorPoint = props.AnchorPoint or Vector2.zero, Position = props.Position, Size = UDim2.fromOffset(0, props.Height or 18),
		AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = props.Color or T.Color.Ink, BackgroundTransparency = props.Transparency or 0.25,
		BorderSizePixel = 0, ZIndex = props.ZIndex or 6, Visible = false,
	}, parent)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, c)
	UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, c)
	if props.Outline then UIKit.stroke(c, 2, props.Outline) end
	local l = UIKit.label(c, {
		Name = "Text", Text = "", TextColor3 = props.TextColor or WHITE, Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X, Max = props.TextSize or 12, ZIndex = (props.ZIndex or 6) + 1,
	})
	l.TextScaled = false
	l.TextSize = props.TextSize or 12
	return c, l
end

-- opts.Page: built as the Stats tab of the Index window (ProgressMenuController, user request 2026-12-17)
function RunStatsPanel.Build(gui, opts)
	local frame, header, body = PanelKit.make(gui, "RUN STATS", "Damage", opts)
	header.Text = "Your numbers for this run"
	PanelKit.list(body)
	local sizeLimit = frame:FindFirstChildOfClass("UISizeConstraint")
	if sizeLimit and P.MaxSize then sizeLimit.MaxSize = P.MaxSize end

	local last = nil -- the latest snapshot from the server
	local remote = nil

	-- a transparent row in the list; cards sit inside it
	local function slot(name, order, height)
		return UIKit.new("Frame", {
			Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height), LayoutOrder = order, ZIndex = 2,
		}, body)
	end
	-- a card (UI theme row: near-black, studs, dark outline) with a wash of its colour fading out from the left
	local function card(parent, name, color)
		local c = PanelKit.row(parent, 0, 0)
		c.Name = name
		c.Size = UDim2.fromScale(1, 1)
		if color then
			local wash = UIKit.new("Frame", {
				Name = "Wash", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2, Active = false,
			}, c)
			UIKit.corner(wash, ROW.Radius or 10)
			UIKit.new("UIGradient", { Transparency = NumberSequence.new(P.Tint, 1) }, wash)
		end
		return c
	end

	---------------------------------------------------------------- LUCK | COINS
	local heroRow = slot("Hero", 1, P.HeroHeight)
	local function heroCard(name, color, iconKey, captionText)
		local c = card(heroRow, name, color)
		c.Size = UDim2.new(0.5, -P.Gap / 2, 1, 0)
		UIKit.glossIcon(c, iconKey, {
			Name = "Icon", AnchorPoint = Vector2.zero, Position = UDim2.fromOffset(10, 10),
			Size = UDim2.fromOffset(P.IconSize, P.IconSize), ZIndex = 4,
		})
		local x = P.IconSize + 18
		caption(c, captionText, { Position = UDim2.fromOffset(x + 2, 12), Size = UDim2.new(1, -(x + 12), 0, 16) })
		local value = bigNumber(c, color, {
			Max = P.BigText, Position = UDim2.fromOffset(x, 28), Size = UDim2.new(1, -(x + 10), 0, P.BigText + 4),
		})
		local sub = stroke(UIKit.label(c, {
			Name = "Sub", Text = "", TextColor3 = T.Color.TextDim, Max = 14, TextXAlignment = LEFT,
			Position = UDim2.new(0, 12, 1, -28), Size = UDim2.new(1, -24, 0, 18), ZIndex = 4,
		}), 1.5)
		return c, value, sub
	end
	local luckCard, luckValue, luckSub = heroCard("Luck", P.LuckColor, "Luck", "LUCK")
	local coinCard, coinValue, coinSub = heroCard("Coins", P.CoinColor, "Coin", "COINS MADE")
	coinCard.Position = UDim2.new(0.5, P.Gap / 2, 0, 0)
	local chainPill, chainText = pill(luckCard, "Chain", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 9), Height = 22, Color = P.ChainColor:Lerp(BLACK, 0.55),
		Transparency = 0, Outline = T.Color.Ink, TextColor = WHITE, TextSize = 13,
	})

	local function luckTip()
		local L = last and last.Luck
		if not L then return "Your Luck right now" end
		local lines = {}
		for _, part in ipairs(L.Parts or {}) do
			table.insert(lines, part.Name .. " " .. times(part.Mult))
		end
		table.insert(lines, "Luck " .. times(L.Base))
		if (tonumber(L.Chain) or 1) > 1.0001 then
			table.insert(lines, "Luck badges " .. times(L.Chain) .. ": your next roll is at " .. times(L.Total) .. " Luck")
		end
		return table.concat(lines, "\n")
	end
	UIKit.tooltip(luckCard, luckTip)
	UIKit.tooltip(coinCard, function()
		local g = last and tonumber(last.Ground) or 0
		return "Coins this run paid you (kills, wave clears, selling)"
			.. (g >= 1 and (". " .. short(g) .. " more is lying on the ground: walk over it to collect it.") or ".")
	end)

	-- the biggest Luck factors, e.g. "Gold die x12  ·  Rebirths x2"
	local function partsLine(parts)
		local list = {}
		for _, part in ipairs(parts or {}) do
			local m = tonumber(part.Mult) or 1
			if part.Key == "Die" or part.Key == "Coop" or m >= (CFG.MinPartShown or 1.005) then table.insert(list, part) end
		end
		table.sort(list, function(a, b) return (tonumber(a.Mult) or 1) > (tonumber(b.Mult) or 1) end)
		local bits = {}
		for i = 1, math.min(#list, CFG.LuckParts or 3) do
			table.insert(bits, list[i].Name .. " " .. times(list[i].Mult))
		end
		return table.concat(bits, DOT)
	end

	---------------------------------------------------------------- STRONGEST TURRET
	local turretRow = slot("Strongest", 2, P.TurretHeight)
	local turretCard = card(turretRow, "Turret", P.TurretColor)
	local stage = UIKit.new("Frame", {
		Name = "Stage", Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, P.StageWidth, 1, -16),
		BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 3,
	}, turretCard)
	UIKit.corner(stage, 7)
	UIKit.stroke(stage, 2, T.Color.Ink)
	local stageTint = UIKit.new("UIGradient", { Name = "Tint", Rotation = 90 }, stage)
	local stageShade = UIKit.new("Frame", {
		Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 3, Visible = false,
	}, stage)
	UIKit.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.85, BAG.RainbowShade or 0.3) }, stageShade)
	local glows = {}
	for i, k in ipairs({ 1, 0.7, 0.42 }) do
		local g = UIKit.new("Frame", {
			Name = "Glow" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.95 * k, 1.05 * k), BackgroundColor3 = WHITE,
			BackgroundTransparency = 1 - (BAG.StageGlow or 0.55) * (i == 1 and 0.22 or i == 2 and 0.28 or 0.36),
			BorderSizePixel = 0, ZIndex = 3,
		}, stage)
		UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, g)
		UIKit.new("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.4), NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(0.65, 0.4), NumberSequenceKeypoint.new(1, 1),
			}),
		}, g)
		glows[i] = g
	end
	local emptyIcon = UIKit.glossIcon(stage, "Turret", {
		Name = "Empty", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(54, 54),
		ZIndex = 4, Sparkles = false,
	})
	local mutChip, mutText = pill(stage, "Mutation", { Position = UDim2.fromOffset(5, 5), ZIndex = 7 })
	local whereChip, whereText = pill(stage, "Where", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), ZIndex = 7, TextColor = T.Color.TextDim,
	})

	-- the stage in a tier's colour (as the bag cards: darker towards the bottom, a soft light behind the model)
	local function paintStage(tier)
		local tierColor = tier and UIKit.tierColor(tier) or T.Color.Neutral
		local tint = (tier and (BAG.StageTint or {})[tier]) or tierColor
		if tint == "Rainbow" then
			stageTint.Rotation = 20
			stageTint.Color = UIKit.rainbowSequence(0.02, 0.85, 0.75, 0.62)
			stageShade.Visible = true
		else
			stageTint.Rotation = 90
			stageTint.Color = ColorSequence.new(tint:Lerp(BLACK, BAG.StageTop or 0.38), tint:Lerp(BLACK, BAG.StageBottom or 0.8))
			stageShade.Visible = false
		end
		for _, g in ipairs(glows) do
			g.BackgroundColor3 = tierColor:Lerp(WHITE, 0.45)
			g.Visible = tier ~= nil
		end
	end

	-- one 3D model (UIKit.modelIcon), rebuilt only when the strongest turret changes
	local modelHolder, modelKey = nil, nil
	local function showModel(itemId, mutation)
		local key = itemId and (tostring(itemId) .. "|" .. tostring(mutation or "")) or nil
		if key == modelKey and (key == nil or (modelHolder and modelHolder.Parent)) then return end
		if modelHolder then modelHolder:Destroy() end
		modelHolder, modelKey = nil, key
		if not itemId then return end
		modelHolder = UIKit.modelIcon(stage, itemId, {
			Name = "Model", Mutation = mutation, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1), ZIndex = 5, Yaw = P.ModelYaw, Pitch = P.ModelPitch, Fov = BAG.Fov or 34,
			Fit = P.ModelFit, Sway = P.ModelSway, Fallback = "Turret",
		})
	end

	local info = UIKit.new("Frame", {
		Name = "Info", BackgroundTransparency = 1, Position = UDim2.fromOffset(P.StageWidth + 20, 0),
		Size = UDim2.new(1, -(P.StageWidth + 30), 1, 0), ZIndex = 3,
	}, turretCard)
	caption(info, "STRONGEST TURRET", { Position = UDim2.fromOffset(0, 9), Size = UDim2.new(1, 0, 0, 15) })
	local tName = UIKit.label(info, {
		Name = "TurretName", Text = "", Max = 24, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, 25),
		Size = UDim2.new(1, 0, 0, 26), ZIndex = 4,
	})
	stroke(tName, 2)
	local tLine = stroke(UIKit.label(info, {
		Name = "TierLine", Text = "", Max = 13, TextColor3 = T.Color.TextDim, TextXAlignment = LEFT,
		Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 0, 15), ZIndex = 4,
	}), 1.5)
	local numbers = UIKit.new("Frame", {
		Name = "Numbers", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 72), Size = UDim2.new(1, 0, 0, 50), ZIndex = 3,
	}, info)
	local dmgValue = bigNumber(numbers, P.TurretColor, {
		Name = "Damage", Max = P.TurretText, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(0.58, -6, 0, P.TurretText + 2),
	})
	local dmgCap = caption(numbers, "DAMAGE", { Position = UDim2.fromOffset(1, P.TurretText + 3), Size = UDim2.new(0.58, -6, 0, 14) })
	local killValue = bigNumber(numbers, WHITE, {
		Name = "Kills", Max = P.TurretText, Position = UDim2.new(0.58, 0, 0, 0), Size = UDim2.new(0.42, 0, 0, P.TurretText + 2),
	})
	caption(numbers, "KILLS", { Position = UDim2.new(0.58, 1, 0, P.TurretText + 3), Size = UDim2.new(0.42, -1, 0, 14) })
	UIKit.tooltip(turretCard, function()
		local t = last and last.Top and last.Top[1]
		if not t then return "Your turret that did the most damage this run" end
		local total = last and tonumber(last.Damage) or 0
		local share = total > 0 and math.floor((tonumber(t.Damage) or 0) / total * 100 + 0.5) or 0
		return ("The most damage of your turrets this run: %s (%d%% of all your turrets' damage), %s kills"):format(
			NumberFormat.Commas(tonumber(t.Damage) or 0), share, NumberFormat.Commas(tonumber(t.Kills) or 0))
	end)

	-- runner-up turrets: beside the strongest (wide windows) or in their own row under it
	local runnersRow = slot("Runners", 3, 0)
	runnersRow.Visible = false
	local runners = card(turretRow, "Runners", nil)
	caption(runners, "NEXT STRONGEST", { Position = UDim2.fromOffset(12, 9), Size = UDim2.new(1, -24, 0, 15) })
	local runnersEmpty = stroke(UIKit.label(runners, {
		Name = "Empty", Text = "Your other turrets show up here", TextColor3 = T.Color.TextFaint, Max = 13, Body = true,
		TextXAlignment = LEFT, Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 16), ZIndex = 4,
	}), 1.5)
	local runnerLines = {}
	for i = 1, math.max(0, (CFG.TopTurrets or 3) - 1) do
		local f = UIKit.new("Frame", {
			Name = "Runner" .. i, BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 28 + (i - 1) * P.RunnerHeight),
			Size = UDim2.new(1, -22, 0, P.RunnerHeight - 2), ZIndex = 3, Visible = false,
		}, runners)
		local rank = stroke(UIKit.label(f, {
			Name = "Rank", Text = "#" .. (i + 1), TextColor3 = T.Color.TextFaint, Max = 16, TextXAlignment = LEFT,
			Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(28, 20), ZIndex = 4,
		}), 1.5)
		local name = stroke(UIKit.label(f, {
			Name = "Name", Text = "", Max = 16, TextXAlignment = LEFT, Position = UDim2.fromOffset(30, 2), Size = UDim2.new(1, -30, 0, 20), ZIndex = 4,
		}), 1.5)
		local stats = stroke(UIKit.label(f, {
			Name = "Stats", Text = "", TextColor3 = T.Color.TextDim, Max = 12, TextXAlignment = LEFT, RichText = true,
			Position = UDim2.fromOffset(30, 22), Size = UDim2.new(1, -30, 0, 15), ZIndex = 4,
		}), 1.2)
		runnerLines[i] = { Frame = f, Rank = rank, Name = name, Stats = stats }
	end

	---------------------------------------------------------------- BEST PAIR
	local pairRow, pairCard, pairPlus, pairValue
	local pairNames = {}
	if GameConfig.Combos then
		pairRow = slot("BestPair", 4, P.PairHeight)
		pairRow.Visible = false
		pairCard = card(pairRow, "Pair", P.PairColor)
		local pairX = P.PairPicture * 2 + 42
		pairPlus = stroke(UIKit.label(pairCard, {
			Name = "Plus", Text = "+", Max = 24, TextColor3 = P.PairColor, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 10 + P.PairPicture + 9, 0.5, 0), Size = UDim2.fromOffset(20, 28), ZIndex = 6,
		}), 2)
		caption(pairCard, "BEST PAIR", { Position = UDim2.fromOffset(pairX, 8), Size = UDim2.new(1, -(pairX + 160), 0, 14) })
		for i = 1, 2 do
			pairNames[i] = stroke(UIKit.label(pairCard, {
				Name = "Name" .. i, Text = "", Max = 17, TextXAlignment = LEFT, Position = UDim2.fromOffset(pairX, 23 + (i - 1) * 21),
				Size = UDim2.new(1, -(pairX + 160), 0, 20), ZIndex = 4,
			}), 2)
		end
		pairValue = bigNumber(pairCard, P.PairColor, {
			Name = "Together", Max = P.TurretText, Align = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 10),
			Size = UDim2.fromOffset(138, P.TurretText + 2),
		})
		caption(pairCard, "TOGETHER", { Align = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, P.TurretText + 15), Size = UDim2.fromOffset(138, 14) })
		UIKit.tooltip(pairCard, "The two that did the most damage together this run")
	end
	local pairPictures, pairKeys = {}, {}

	---------------------------------------------------------------- tiles
	local tilesRow = slot("Tiles", pairRow and 5 or 4, P.TileHeight)
	local tileGrid = UIKit.new("UIGridLayout", {
		CellPadding = UDim2.fromOffset(P.Gap, P.Gap), SortOrder = Enum.SortOrder.LayoutOrder,
		CellSize = UDim2.new(1 / 5, -math.ceil(P.Gap * 4 / 5), 0, P.TileHeight),
	}, tilesRow)
	local tiles = {}
	for i, def in ipairs(P.Tiles) do
		local t = card(tilesRow, "Tile_" .. def.Key, def.Color)
		t.LayoutOrder = i
		UIKit.glossIcon(t, def.Icon, {
			Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.fromOffset(P.TileIconSize, P.TileIconSize), ZIndex = 4, Sparkles = false,
		})
		-- icon on top, the number under it, the caption at the bottom
		local value = bigNumber(t, WHITE, {
			Max = P.TileText, Align = CENTER, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, P.TileIconSize + 6), Size = UDim2.new(1, -10, 0, P.TileText),
		})
		local cap = caption(t, def.Text, {
			Align = CENTER, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -8, 0, 13),
		})
		tiles[def.Key] = { Value = value, Caption = cap, Def = def }
		UIKit.tooltip(t, function()
			local s = last
			if def.Key == "Kills" and s and s.Run and s.Run.Coop then
				return def.Tip .. ". The whole team: " .. NumberFormat.Commas(tonumber(s.TeamKills) or 0)
			elseif def.Key == "Damage" and s and s.Run and s.Run.Coop then
				return def.Tip .. ". The whole team: " .. short(s.TeamDamage)
			end
			return def.Tip
		end)
	end
	local function setTile(key, value, captionText)
		local t = tiles[key]
		if not t then return end
		UIKit.numberTo(t.Value, tonumber(value) or 0, short)
		t.Caption.Text = captionText or t.Def.Text
	end

	---------------------------------------------------------------- BEST PULL
	local pullRow = slot("BestPull", pairRow and 6 or 5, P.PullHeight)
	local pull = card(pullRow, "Pull", P.PullColor)
	UIKit.glossIcon(pull, "Roll", {
		Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(44, 44),
		ZIndex = 4, Sparkles = false,
	})
	local oddsPill = UIKit.new("Frame", {
		Name = "Odds", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(150, 38),
		BackgroundColor3 = T.Color.Well, BorderSizePixel = 0, ZIndex = 4, Visible = false,
	}, pull)
	UIKit.corner(oddsPill, 19)
	UIKit.stroke(oddsPill, 2, T.Color.Ink)
	local oddsText = stroke(UIKit.label(oddsPill, {
		Name = "Text", Text = "", TextColor3 = T.Color.Gold, Max = 18, Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -20, 1, -8), ZIndex = 5,
	}), 2)
	UIKit.tooltip(oddsPill, "The item's own odds, at no Luck")
	local pullTextW = -(64 + 172)
	caption(pull, "BEST PULL", { Position = UDim2.fromOffset(64, 7), Size = UDim2.new(1, pullTextW, 0, 14) })
	local pName = UIKit.label(pull, {
		Name = "PullName", Text = "", Max = 22, TextXAlignment = LEFT, Position = UDim2.fromOffset(64, 21),
		Size = UDim2.new(1, pullTextW, 0, 24), ZIndex = 4,
	})
	stroke(pName, 2)
	local pLine = stroke(UIKit.label(pull, {
		Name = "TierLine", Text = "", Max = 12, TextColor3 = T.Color.TextDim, TextXAlignment = LEFT, RichText = true,
		Position = UDim2.fromOffset(64, 46), Size = UDim2.new(1, pullTextW, 0, 13), ZIndex = 4,
	}), 1.2)

	---------------------------------------------------------------- render
	local tiered = setmetatable({}, { __mode = "k" }) -- label -> tier its RarityText style is for
	local function tierText(label, tier)
		if tiered[label] == (tier or false) then return end
		tiered[label] = tier or false
		RarityText.Apply(label, tier)
		label.TextColor3 = tier and WHITE or T.Color.TextDim
	end
	local function setMutation(chip, text, mutation)
		local mText, mColor = mutationLook(mutation)
		chip.Visible = mText ~= nil
		if mText then
			text.Text = mText
			text.TextColor3 = mColor
		end
	end
	local function itemLine(item)
		if not item then return "" end
		local bits = { string.upper(tostring(item.Rarity or "")) }
		if item.RoleLabel then table.insert(bits, string.upper(item.RoleLabel)) end
		return table.concat(bits, DOT)
	end

	local lastTopKey = nil
	local function renderTurret(list, total)
		local t = list and list[1]
		if not t then
			showModel(nil)
			paintStage(nil)
			emptyIcon.Visible = true
			tName.Text = "No damage yet"
			tierText(tName, nil)
			tLine.Text = "Place a turret and start a wave"
			numbers.Visible = false
			mutChip.Visible, whereChip.Visible = false, false
			lastTopKey = nil
			return
		end
		local item = ItemCatalog.Get(t.ItemId)
		local tier = item and item.Rarity
		emptyIcon.Visible = false
		paintStage(tier)
		showModel(t.ItemId, t.Mutation)
		tName.Text = item and item.Name or tostring(t.ItemId)
		tierText(tName, tier)
		tLine.Text = itemLine(item)
		numbers.Visible = true
		UIKit.numberTo(dmgValue, tonumber(t.Damage) or 0, short)
		UIKit.numberTo(killValue, tonumber(t.Kills) or 0, short)
		total = tonumber(total) or 0
		local share = total > 0 and math.floor((tonumber(t.Damage) or 0) / total * 100 + 0.5) or 0
		dmgCap.Text = (share > 0 and share < 100) and ("DAMAGE" .. DOT .. share .. "%") or "DAMAGE"
		setMutation(mutChip, mutText, t.Mutation)
		whereChip.Visible = t.Where == "Bag" or t.Where == "Gone"
		whereText.Text = t.Where == "Bag" and "IN BAG" or "GONE"
		local key = tostring(t.ItemId) .. "|" .. tostring(t.Mutation)
		if lastTopKey and key ~= lastTopKey and frame.Visible then UIKit.punch(turretCard, 1.03, 0.3) end
		lastTopKey = key
	end

	local wide = true
	local function renderRunners(list)
		local n = 0
		for i, L in ipairs(runnerLines) do
			local t = list and list[i + 1]
			L.Frame.Visible = t ~= nil
			if t then
				n += 1
				local item = ItemCatalog.Get(t.ItemId)
				local mText = mutationRich(t.Mutation)
				L.Name.Text = (item and item.Name or tostring(t.ItemId))
				tierText(L.Name, item and item.Rarity)
				local bits = { short(t.Damage) .. " damage", plural(t.Kills, "kill") }
				if mText then table.insert(bits, 1, mText) end
				if t.Where == "Bag" then table.insert(bits, "in bag") elseif t.Where == "Gone" then table.insert(bits, "gone") end
				L.Stats.Text = table.concat(bits, DOT)
			end
		end
		runnersEmpty.Visible = n == 0
		runnersRow.Visible = not wide and n > 0
		runnersRow.Size = UDim2.new(1, 0, 0, 30 + n * P.RunnerHeight)
	end

	local function renderPull(best)
		local item = best and ItemCatalog.Get(best.ItemId)
		if not item then
			pName.Text = "Nothing rolled yet"
			tierText(pName, nil)
			pLine.Text = ""
			oddsPill.Visible = false
			return
		end
		pName.Text = item.Name
		tierText(pName, item.Rarity)
		local bits = { string.upper(tostring(item.Rarity)), string.upper(item.RoleLabel or item.Category or "") }
		local m = mutationRich(best.Mutation)
		if m then table.insert(bits, m) end
		pLine.Text = table.concat(bits, DOT)
		oddsPill.Visible = true
		oddsText.Text = NumberFormat.Odds(tonumber(best.Chance) or tonumber(item.Chance) or 1)
	end

	local function renderPair(pair)
		if not pairRow then return end
		local ids = pair and { pair.ItemId, pair.With } or {}
		local there = ItemCatalog.Get(ids[1]) ~= nil and ItemCatalog.Get(ids[2]) ~= nil
		if sizeLimit and P.MaxSize then sizeLimit.MaxSize = P.MaxSize + Vector2.new(0, there and P.PairHeight + P.Gap or 0) end
		pairRow.Visible = there
		if not there then return end
		for i, id in ipairs(ids) do
			local item = ItemCatalog.Get(id)
			local mutation = i == 1 and pair.Mutation or nil
			local key = id .. "|" .. tostring(mutation or "")
			if pairKeys[i] ~= key then
				pairKeys[i] = key
				if pairPictures[i] then pairPictures[i]:Destroy() end
				pairPictures[i] = UIKit.modelIcon(pairCard, id, {
					Name = "Picture" .. i, Mutation = mutation, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10 + (i - 1) * (P.PairPicture + 18), 0.5, 0),
					Size = UDim2.fromOffset(P.PairPicture, P.PairPicture), ZIndex = 4, Yaw = P.ModelYaw, Pitch = P.ModelPitch,
					Fit = P.PairFit, Fallback = item.Category == "Structure" and "Structure" or "Turret",
				})
				pairNames[i].Text = RoomRules.Label(item) or item.Name
				tierText(pairNames[i], item.Rarity)
				if i == 2 and frame.Visible then UIKit.punch(pairPlus, 1.4, 0.3) end
			end
		end
		UIKit.numberTo(pairValue, tonumber(pair.Damage) or 0, short)
	end

	local function clockText(secs)
		secs = math.max(0, math.floor(secs))
		local h, m, s = secs // 3600, (secs % 3600) // 60, secs % 60
		if h > 0 then return ("%d:%02d:%02d"):format(h, m, s) end
		return ("%d:%02d"):format(m, s)
	end
	local function headerText()
		local R = last and last.Run
		if not R then return "Your numbers for this run" end
		local now = workspace:GetServerTimeNow()
		local bits = {}
		if R.Ended then table.insert(bits, R.Result == "Cleared" and "World cleared!" or "Run over") end
		if R.World and R.World ~= "" then table.insert(bits, R.World) end
		table.insert(bits, "Wave " .. tostring(R.Wave or 0))
		table.insert(bits, clockText((R.Ended or now) - (R.Started or now)))
		if R.Coop then table.insert(bits, ("Co-op, %d players"):format(tonumber(R.Players) or 2)) end
		return table.concat(bits, DOT)
	end

	local function coinsSubText(s)
		local ground = tonumber(s.Ground) or 0
		if ground >= 1 then return "+" .. short(ground) .. " on the ground" end
		local R = s.Run
		local coins = tonumber(s.Coins) or 0
		if R and R.Started and coins > 0 then
			local minutes = ((R.Ended or workspace:GetServerTimeNow()) - R.Started) / 60
			if minutes >= 1 then return short(coins / minutes) .. " a minute" end
		end
		return ""
	end

	local function render(s)
		local L = s.Luck
		if L then
			UIKit.numberTo(luckValue, tonumber(L.Base) or 1, times)
			luckSub.Text = partsLine(L.Parts)
			local chain = tonumber(L.Chain) or 1
			chainPill.Visible = chain > 1.0001
			if chainPill.Visible then chainText.Text = times(chain) .. " CHAIN" end
		end
		UIKit.numberTo(coinValue, tonumber(s.Coins) or 0, short)
		local ground = tonumber(s.Ground) or 0
		coinSub.Text = coinsSubText(s)
		coinSub.TextColor3 = ground >= 1 and P.CoinColor or T.Color.TextDim
		renderTurret(s.Top, s.Damage)
		renderRunners(s.Top)
		local coop = s.Run and s.Run.Coop
		setTile("Kills", s.Kills, coop and ("KILLS" .. DOT .. "TEAM " .. short(s.TeamKills)) or nil)
		setTile("Bosses", s.Bosses)
		setTile("Damage", s.Damage, coop and ("DAMAGE" .. DOT .. "TEAM " .. short(s.TeamDamage)) or nil)
		setTile("Rolls", s.Rolls)
		setTile("Deaths", s.Deaths)
		renderPull(s.Best)
		renderPair(s.Pair)
		header.Text = headerText()
	end

	---------------------------------------------------------------- layout (wide / narrow windows)
	local function contentWidth()
		local sc = frame:FindFirstChild("OpenScale")
		local scale = sc and sc.Scale or 1
		if scale <= 0 then return 0 end
		return body.AbsoluteSize.X / scale - 14 -- PanelKit.list pads the body 2 px left and 12 px right
	end
	local function layout()
		local w = contentWidth()
		if w <= 0 then return end
		local nowWide = w >= P.RunnersWideAt
		if nowWide ~= wide or runners.Parent == nil then
			wide = nowWide
			if wide then
				turretCard.Size = UDim2.new(1 - RUNNER_SHARE, -P.Gap / 2, 1, 0)
				runners.Parent = turretRow
				runners.Position = UDim2.new(1 - RUNNER_SHARE, P.Gap / 2, 0, 0)
				runners.Size = UDim2.new(RUNNER_SHARE, -P.Gap / 2, 1, 0)
			else
				turretCard.Size = UDim2.fromScale(1, 1)
				runners.Parent = runnersRow
				runners.Position = UDim2.new()
				runners.Size = UDim2.fromScale(1, 1)
			end
		end
		local cols = w >= P.TileWideAt and P.TileColumnsWide or P.TileColumnsNarrow
		local rows = math.ceil(#P.Tiles / cols)
		-- UDim offsets are whole pixels: -6.4 became -6 and the fifth tile wrapped under BEST PULL (2026-12-17)
		tileGrid.CellSize = UDim2.new(1 / cols, -math.ceil(P.Gap * (cols - 1) / cols), 0, P.TileHeight)
		tilesRow.Size = UDim2.new(1, 0, 0, rows * P.TileHeight + (rows - 1) * P.Gap)
		renderRunners(last and last.Top)
	end
	turretCard.Size = UDim2.new(1 - RUNNER_SHARE, -P.Gap / 2, 1, 0)
	runners.Position = UDim2.new(1 - RUNNER_SHARE, P.Gap / 2, 0, 0)
	runners.Size = UDim2.new(RUNNER_SHARE, -P.Gap / 2, 1, 0)
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if frame.Visible then layout() end
	end)

	---------------------------------------------------------------- data
	local lastAsk = 0
	local function request()
		if not remote then return end
		lastAsk = os.clock()
		remote:FireServer("Get")
	end
	task.spawn(function()
		remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RunStats")
		remote.OnClientEvent:Connect(function(snap)
			if type(snap) ~= "table" then return end
			last = snap
			render(snap)
		end)
		if frame.Visible then request() end
	end)

	-- empty look until the first numbers arrive (Luck from the roll bar's number)
	render({ Coins = 0, Kills = 0, Bosses = 0, Damage = 0, Rolls = 0, Deaths = 0 })
	luckValue.Text = times(Players.LocalPlayer:GetAttribute("Luck") or 1)
	header.Text = "Your numbers for this run"

	local function refresh()
		layout()
		request()
	end

	local rows = { heroRow, turretRow, runnersRow, tilesRow, pullRow }
	if pairRow then table.insert(rows, 4, pairRow) end
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not frame.Visible then return end
		layout()
		if os.clock() - lastAsk > 0.3 then request() end -- the menu's Refresh may have just asked
		for i, r in ipairs(rows) do
			if r.Visible then UIKit.listIn(r, i) end
		end
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		if not frame.Visible then return end
		acc += dt
		if acc < 0.25 then return end
		acc = 0
		if last and last.Run then header.Text = headerText() end
		if os.clock() - lastAsk >= (CFG.RefreshSeconds or 1) then request() end
	end)

	return { Frame = frame, Refresh = refresh }
end

return RunStatsPanel
