-- ShopPanel: the SHOP window. Rebuilt 2026-12-15 after the user's shop recording ("use that as the format and theme
-- for the shop, look at the animations, how frequent they are, the splash of colours"; docs/design-review/shop-restyle/).
-- Layout: sections of big colour cards with divider pills (Featured: Nonstop Rolling, the biggest card in a rainbow
-- frame, then Double Roll + VIP; Jackpot and Mega Jackpot spins;
-- Passes, Collect All among them since D31; Extras), a tab rail outside the window's right edge that scrolls to a section and follows the scroll, green
-- price buttons with the Robux mark. Products and prices: Data.Monetization; look and motion: Data.UI.Shop.
-- Also exposes ShopPanel.Buy / ButtonState / Focus for other UI (HUD offer, revive offer).
-- Build(gui) -> { Frame, Refresh } like the other menu panels.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local UIData = require(ReplicatedStorage.Shared.Data.UI)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local ShopOdds = require(script.Parent.ShopOdds)

local ShopPanel = {}
local player = Players.LocalPlayer
local SH = UIData.Shop
local INK = Color3.fromRGB(12, 12, 14)
local ROBUX = utf8.char(0xE002) -- the Robux mark (Roblox fonts draw it)

local function isStudio()
	local rs = ReplicatedStorage:FindFirstChild("RunState")
	return rs ~= nil and rs:GetAttribute("IsStudio") == true
end

local function inRun()
	local rs = ReplicatedStorage:FindFirstChild("RunState")
	if not rs then return false end
	local st = rs:GetAttribute("State")
	return (st == "Intermission" or st == "Wave") and rs:GetAttribute("Mode") ~= "Lobby"
end

local function commas(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- kind = "Pass" | "Product". Returns ok, message (message only for TEST grants).
-- Real purchases are prompted by the server ("Prompt"), which refuses paid random items where the rules restrict them.
function ShopPanel.Buy(kind, key, entry)
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MonetizationRequest")
	if entry.Id and entry.Id ~= 0 then
		local ok, success, msg = pcall(function() return remote:InvokeServer("Prompt", key) end)
		if not ok then return false, "Error" end
		return success, (not success) and msg or nil
	end
	if not isStudio() then
		return false, "Coming soon"
	end
	local ok, success, msg = pcall(function() return remote:InvokeServer("TestGrant", key) end)
	if not ok then return false, "Error" end
	return success, msg
end

-- Button text/colour for an entry: BUY / OWNED / TEST / Coming soon (the revive offer still reads this).
function ShopPanel.ButtonState(kind, key, entry)
	if kind == "Pass" and player:GetAttribute("Pass_" .. key) then
		return "OWNED", UIKit.T.Color.Neutral, false
	end
	if entry.Id and entry.Id ~= 0 then
		return "BUY " .. (entry.PriceLabel or ""), UIKit.T.Color.Gold, true
	end
	if isStudio() then
		return "TEST", UIKit.T.Color.Blue, true
	end
	return "Coming soon", UIKit.T.Color.Neutral, false
end

local function sortedIn(map, section)
	local list = {}
	for key, e in pairs(map) do
		if e.Section == section then list[#list + 1] = { Key = key, Entry = e } end
	end
	table.sort(list, function(a, b) return (a.Entry.Order or 99) < (b.Entry.Order or 99) end)
	return list
end

---------------------------------------------------------------- building blocks
local function stroked(l, thick, color)
	local st = l:FindFirstChild("TextStroke")
	if st then st.Color = color or INK; st.Thickness = thick or 2; st.Transparency = 0 end
	return l
end

local function grad(obj, top, bottom, rot)
	return UIKit.new("UIGradient", { Name = "Fill", Rotation = rot or 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top:Lerp(Color3.new(1, 1, 1), 0.08)), ColorSequenceKeypoint.new(0.5, top:Lerp(bottom, 0.45)),
		ColorSequenceKeypoint.new(1, bottom),
	}) }, obj)
end

-- A colour card: gradient fill, thick near-black outline, studs, a soft light band along the top.
local function card(parent, top, bottom, props)
	local c = UIKit.new("Frame", {
		Name = props.Name or "Card", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
		Size = props.Size or UDim2.new(1, 0, 0, 120), LayoutOrder = props.Order or 0, ZIndex = 3,
	}, parent)
	UIKit.corner(c, 12)
	UIKit.new("UIStroke", { Thickness = 3, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, c)
	grad(c, top, bottom)
	UIKit.checker(c, { Cell = 11, Transparency = 0.9, Radius = 12, ZIndex = 3 })
	local band = UIKit.new("Frame", {
		Name = "TopLight", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, BorderSizePixel = 0,
		Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0.36, 0), ZIndex = 3, Active = false,
	}, c)
	UIKit.corner(band, 9)
	UIKit.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1) }, band)
	return c
end

-- Turning light rays behind a piece of art (the featured card).
local function rays(parent, size, count, color, z)
	local holder = UIKit.new("Frame", {
		Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = z, Active = false,
	}, parent)
	for i = 1, count do
		local bar = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0.13, 0),
			Rotation = (i - 1) * 180 / count, BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z, Active = false,
		}, holder)
		UIKit.new("UIGradient", { Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.32, 0.62), NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(0.68, 0.62), NumberSequenceKeypoint.new(1, 1),
		}) }, bar)
	end
	local glow = UIKit.new("Frame", {
		Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = color, BackgroundTransparency = 0.7, ZIndex = z, Active = false,
	}, holder)
	UIKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }, glow)
	return holder
end

-- Small pill (value tags, perks): text on a colour (or a sliding rainbow) with a dark outline.
local function pill(parent, text, color, props)
	local p = UIKit.new("Frame", {
		Name = props.Name or "Pill", AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5), Position = props.Position,
		Size = props.Size or UDim2.fromOffset(104, 24), BackgroundColor3 = color == "Rainbow" and Color3.new(1, 1, 1) or color,
		BorderSizePixel = 0, ZIndex = props.ZIndex or 6, Rotation = props.Rotation or 0,
	}, parent)
	UIKit.corner(p, props.Radius or 8)
	UIKit.new("UIStroke", { Thickness = 2, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
	local g
	if color == "Rainbow" then
		g = UIKit.new("UIGradient", { Name = "Rainbow", Color = UIKit.rainbowSequence(0, 0.9, 0.7, 1) }, p)
	else
		UIKit.lip(p, 0.14)
	end
	local l = stroked(UIKit.label(p, {
		Text = text, Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), Max = props.Max or 14, ZIndex = (props.ZIndex or 6) + 1,
	}), 1.6)
	return p, g, l
end

---------------------------------------------------------------- the window
function ShopPanel.Build(gui)
	local frame, header, body = PanelKit.make(gui, "SHOP", "Shop")
	header.Visible = false
	local T = UIKit.T
	local rail = SH.RailWidth + SH.RailGap
	-- room for the tab rail on the right: the window and the rail are centred together
	frame.Size = UDim2.new(0.9, -rail, 0.86, 0)
	frame.Position = UDim2.new(0.5, -rail / 2, 0.5, 0)
	local sc = frame:FindFirstChildOfClass("UISizeConstraint")
	if sc then sc.MaxSize = SH.MaxSize end
	local top = PanelKit.TitleH + 6
	body.Position = UDim2.new(0, 10, 0, top)
	body.Size = UDim2.new(1, -14, 1, -top - 8)
	body.ScrollBarThickness = 6
	body.ScrollBarImageColor3 = Color3.fromRGB(120, 120, 134)
	body.ClipsDescendants = true
	UIKit.new("UIListLayout", { Padding = UDim.new(0, SH.Gap), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	UIKit.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 10) }, body)

	local order = 0
	local function nextOrder() order += 1; return order end
	local priceButtons = {} -- { Button, Kind, Key, Entry, Label, Shine }
	local bobbers = {} -- { obj, base, phase }
	local rainbows = {} -- UIGradients that slide
	local rayHolders = {}
	local sections = {} -- Id -> divider frame
	local popIns = {}
	local useButtons = {}

	local function flash(msg, ok)
		if not msg or msg == "" then return end
		-- the shop has no header line: a toast (NotifyController)
		local okN, NC = pcall(require, script.Parent.NotifyController)
		if okN and type(NC) == "table" and type(NC.Toast) == "function" then
			NC.Toast(tostring(msg), ok and "success" or "error")
		end
	end

	local function bob(obj, i)
		table.insert(bobbers, { obj = obj, base = obj.Position, phase = (i or #bobbers) * 0.7 })
	end

	-- green price button with the Robux mark; OWNED for owned passes
	local function priceButton(parent, kind, key, e, props)
		local b = UIKit.new("TextButton", {
			Name = "Price", Text = "", AutoButtonColor = false, AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 1),
			Position = props.Position or UDim2.new(0.5, 0, 1, -8), Size = props.Size or UDim2.new(1, -16, 0, SH.Price.Height),
			ZIndex = 7, ClipsDescendants = true,
		}, parent)
		UIKit.bevelFill(b, SH.Price.Color, { Radius = 9, Lip = 0.16, Checker = 0.88, Cell = 8, Thickness = 2.5, Outline = INK })
		local l = stroked(UIKit.label(b, {
			Name = "Text", Text = "", Size = UDim2.new(1, -10, 0.78, 0), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.46), Max = props.Max or 22, ZIndex = 9,
		}), 2, Color3.fromRGB(14, 70, 24))
		l.RichText = true
		local shine = UIKit.new("Frame", {
			Name = "Shine", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.35, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(-0.3, 0, 0.5, 0), Size = UDim2.new(0, 18, 2, 0),
			Rotation = 20, ZIndex = 8, Active = false,
		}, b)
		UIKit.new("UIGradient", { Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1),
		}) }, shine)
		UIKit.pressFx(b)
		local rec = { Button = b, Kind = kind, Key = key, Entry = e, Label = l, Shine = shine }
		table.insert(priceButtons, rec)
		b.Activated:Connect(function()
			if kind == "Pass" and player:GetAttribute("Pass_" .. key) then return end
			if e.Random and player:GetAttribute("PaidRandomRestricted") ~= false then
				flash("Sorry, this item is unavailable in your region", false)
				return
			end
			task.spawn(function()
				local ok, msg = ShopPanel.Buy(kind, key, e)
				if msg then flash(msg, ok) end
			end)
		end)
		UIKit.tooltip(b, e.Name .. ": " .. tostring(e.Description or ""))
		return b, rec
	end

	local function divider(id, text)
		local D = SH.Divider
		local d = UIKit.new("Frame", {
			Name = "Section_" .. id, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, D.Height), LayoutOrder = nextOrder(), ZIndex = 3,
		}, body)
		for _, side in ipairs({ 0, 1 }) do
			UIKit.new("Frame", {
				AnchorPoint = Vector2.new(side, 0.5), Position = UDim2.fromScale(side, 0.5), Size = UDim2.new(0.5, -84, 0, 2),
				BackgroundColor3 = D.Line, BorderSizePixel = 0, ZIndex = 3,
			}, d)
		end
		local p = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 156, 1, -4),
			BackgroundColor3 = D.Pill, BorderSizePixel = 0, ZIndex = 4,
		}, d)
		UIKit.corner(p, 14)
		UIKit.new("UIStroke", { Thickness = 2, Color = D.Line, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
		stroked(UIKit.label(p, { Text = text, Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Max = 18, ZIndex = 5 }), 2)
		sections[id] = d
		return d
	end

	local function rowOf(height, n)
		local r = UIKit.new("Frame", {
			Name = "Row", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height), LayoutOrder = nextOrder(), ZIndex = 3,
		}, body)
		-- centred: a short last row (5 passes since Collect All, D31) sits in the middle; full rows fill the width anyway
		UIKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, SH.Gap),
			SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, r)
		local w = UDim2.new(1 / n, -SH.Gap * (n - 1) / n, 1, 0)
		return r, w
	end

	---------------------------------------------------------------- Featured: Nonstop Rolling, Double Roll + VIP
	divider("Featured", "Featured")
	-- Nonstop Rolling (user request 2026-12-16, "this should be the most important purchasable that costs 1000 robux"):
	-- the first and biggest card, in a sliding rainbow frame (SH.Nonstop)
	do
		local key, e, N = "NonstopRolling", Monetization.GamePasses.NonstopRolling, SH.Nonstop
		if e and N then
			local halo = N.Halo or 0
			local wrap = UIKit.new("Frame", {
				Name = "NonstopHero", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = halo > 0 and 0 or 1,
				BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, N.Height), LayoutOrder = nextOrder(), ZIndex = 2,
			}, body)
			UIKit.corner(wrap, 12 + halo)
			if halo > 0 then
				UIKit.new("UIStroke", { Thickness = 2.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, wrap)
				table.insert(rainbows, UIKit.new("UIGradient", { Name = "Rainbow", Color = UIKit.rainbowSequence(0, 0.9, 0.6, 1) }, wrap))
			end
			table.insert(popIns, wrap)
			local c = card(wrap, N.Top, N.Bottom, { Name = "Hero", Size = UDim2.new(1, -2 * halo, 1, -2 * halo) })
			c.Position = UDim2.fromOffset(halo, halo)
			local artS = N.Height - 2 * halo - 24
			local art = UIKit.new("Frame", {
				Name = "Art", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 12), Size = UDim2.fromOffset(artS, artS), ZIndex = 4,
			}, c)
			table.insert(rayHolders, rays(art, artS + 10, 10, N.Rays, 4))
			local inf = UIKit.glossIcon(art, "Auto", {
				Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.7, 0.7),
				ZIndex = 6, Sparkles = false,
			})
			local gem1 = UIKit.glossIcon(art, "Roll", {
				Name = "Gem1", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.84, 0.18), Size = UDim2.fromScale(0.3, 0.3),
				ZIndex = 7, Sparkles = false,
			})
			gem1.Rotation = 14
			local gem2 = UIKit.glossIcon(art, "Roll", {
				Name = "Gem2", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.15, 0.82), Size = UDim2.fromScale(0.24, 0.24),
				ZIndex = 7, Sparkles = false,
			})
			gem2.Rotation = -12
			bob(inf, 1); bob(gem1, 3); bob(gem2, 5)
			local pw = N.Price.X
			local textX = artS + 18
			local col = UDim2.new(1, -textX - pw - 26, 0, 0) -- the text column's width
			stroked(UIKit.label(c, {
				Name = "Title", Text = N.Title, TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(textX, 14), Size = col + UDim2.fromOffset(0, 42), Max = 40, ZIndex = 6,
			}), 3)
			stroked(UIKit.label(c, {
				Name = "Sub", Text = N.Sub, TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(textX, 58), Size = col + UDim2.fromOffset(0, 24), Max = 21,
				TextColor3 = Color3.fromRGB(255, 220, 70), ZIndex = 6,
			}), 2)
			stroked(UIKit.label(c, {
				Name = "Line", Text = N.Line, TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(textX, 88), Size = col + UDim2.fromOffset(0, 18), Max = 15, ZIndex = 6,
			}), 1.6)
			local perks = UIKit.new("Frame", {
				Name = "Perks", BackgroundTransparency = 1, Position = UDim2.fromOffset(textX, 112), Size = col + UDim2.fromOffset(0, 52),
				ZIndex = 6,
			}, c)
			UIKit.new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 24), CellPadding = UDim2.fromOffset(6, 4),
				SortOrder = Enum.SortOrder.LayoutOrder }, perks)
			for i, txt in ipairs(N.Perks) do
				local p = pill(perks, txt, Color3.fromRGB(255, 186, 40), { AnchorPoint = Vector2.new(0, 0), Max = 13, ZIndex = 7 })
				p.LayoutOrder = i
			end
			priceButton(c, "Pass", key, e, {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 8), Size = UDim2.fromOffset(pw, N.Price.Y), Max = 28,
			})
			local rib = pill(c, N.Ribbon, N.RibbonColor, {
				Name = "Ribbon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(-10, 4), Size = UDim2.fromOffset(104, 28),
				Rotation = -10, Max = 16, ZIndex = 10,
			})
			bob(rib, 6)
		end
	end
	do
		local key, e = "DoubleRoll", Monetization.GamePasses.DoubleRoll
		local H = SH.Hero
		local c = card(body, H.Top, H.Bottom, { Name = "Hero", Size = UDim2.new(1, 0, 0, H.Height), Order = nextOrder() })
		table.insert(popIns, c)
		ShopOdds.Button(c, gui, key, e, { Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(60, 24), ZIndex = 9 })
		local art = UIKit.new("Frame", {
			Name = "Art", BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(0, H.Height - 12, 1, -12), ZIndex = 4,
		}, c)
		table.insert(rayHolders, rays(art, H.Height - 12, 9, H.Rays, 4))
		local dice = UIKit.glossIcon(art, "Dice", {
			Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.42, 0.5), Size = UDim2.fromScale(0.62, 0.62),
			ZIndex = 6, Sparkles = false,
		})
		local dice2 = UIKit.glossIcon(art, "Dice", {
			Name = "Icon2", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.66, 0.62), Size = UDim2.fromScale(0.46, 0.46),
			ZIndex = 7, Sparkles = false,
		})
		dice2.Rotation = 14
		bob(dice, 0); bob(dice2, 2)
		stroked(UIKit.label(art, {
			Name = "X2", Text = "x2", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 2, 1, 2), Size = UDim2.fromOffset(64, 40),
			Max = 34, TextColor3 = Color3.fromRGB(255, 220, 70), ZIndex = 9, Rotation = -8,
		}), 3)
		local textX = H.Height
		stroked(UIKit.label(c, {
			Name = "Title", Text = "DOUBLE ROLL", TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(textX, 14), Size = UDim2.new(1, -textX - 150, 0, 40), Max = 38, ZIndex = 6,
		}), 3)
		stroked(UIKit.label(c, {
			Name = "Sub", Text = "Every roll gives you 2 items!", TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(textX, 56), Size = UDim2.new(1, -textX - 150, 0, 22), Max = 19,
			TextColor3 = Color3.fromRGB(255, 220, 70), ZIndex = 6,
		}), 2)
		stroked(UIKit.label(c, {
			Name = "Plus", Text = "+ unlocks VIP forever:", TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(textX, 84), Size = UDim2.new(1, -textX - 150, 0, 18), Max = 15, ZIndex = 6,
		}), 1.6)
		local perks = UIKit.new("Frame", {
			Name = "Perks", BackgroundTransparency = 1, Position = UDim2.fromOffset(textX, 108), Size = UDim2.new(1, -textX - 150, 0, 48), ZIndex = 6,
		}, c)
		UIKit.new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 22), CellPadding = UDim2.fromOffset(6, 4),
			SortOrder = Enum.SortOrder.LayoutOrder }, perks)
		for i, txt in ipairs(H.Perks) do
			local p = pill(perks, txt, Color3.fromRGB(255, 186, 40), { AnchorPoint = Vector2.new(0, 0), Max = 13, ZIndex = 7 })
			p.LayoutOrder = i
		end
		priceButton(c, "Pass", key, e, {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 6), Size = UDim2.fromOffset(132, 52), Max = 26,
		})
		local rib = pill(c, H.Ribbon, Color3.fromRGB(232, 40, 52), {
			Name = "Ribbon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(-8, 2), Size = UDim2.fromOffset(64, 26),
			Rotation = -10, Max = 16, ZIndex = 10,
		})
		bob(rib, 4)
	end

	---------------------------------------------------------------- Jackpot / Mega Jackpot spins
	local function jackpotSection(id, tier)
		local J = SH[id]
		local def = Monetization.Jackpots[tier]
		divider(id, id == "Mega" and "Mega Jackpot" or "Jackpot Spins")
		-- band: what it does, how many you have, USE
		local band = card(body, J.Band[1], J.Band[2], { Name = id .. "Band", Size = UDim2.new(1, 0, 0, 74), Order = nextOrder() })
		table.insert(popIns, band)
		local icon = UIKit.glossIcon(band, J.Icon, {
			Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(62, 62), ZIndex = 6, Sparkles = false,
		})
		bob(icon, id == "Mega" and 3 or 1)
		local title = stroked(UIKit.label(band, {
			Name = "Title", Text = string.upper(def.Name) .. "  " .. J.Mult, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(78, 8), Size = UDim2.new(1, -78 - 238, 0, 32), Max = 30, ZIndex = 6,
		}), 3)
		if J.Rainbow then
			local g = UIKit.new("UIGradient", { Name = "Rainbow", Color = UIKit.rainbowSequence(0, 0.8, 0.55, 1) }, title)
			table.insert(rainbows, g)
		end
		stroked(UIKit.label(band, {
			Name = "Line", Text = J.Line, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(78, 42), Size = UDim2.new(1, -78 - 238, 0, 22), Max = 17, ZIndex = 6,
		}), 2)
		local have = stroked(UIKit.label(band, {
			Name = "Have", Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(140, 20),
			Max = 15, ZIndex = 6,
		}), 1.6)
		local use = UIKit.button(band, {
			Name = "Use", Text = "USE", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -8), Size = UDim2.fromOffset(140, 36),
			BackgroundColor3 = T.Color.Blue, Max = 18, ZIndex = 7,
		})
		use.Activated:Connect(function()
			local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MonetizationRequest")
			task.spawn(function()
				local ok, a, b = pcall(function() return remote:InvokeServer("UseJackpot", tier) end)
				if ok then flash(b, a) else flash("Error", false) end
			end)
		end)
		table.insert(useButtons, { Button = use, Have = have, Attr = def.Attr, Name = def.Name })
		-- the odds of one spin, before buying (paid random items rules)
		local firstKey = nil
		for _, it in ipairs(sortedIn(Monetization.Products, id)) do firstKey = firstKey or it end
		if firstKey then
			ShopOdds.Button(band, gui, firstKey.Key, firstKey.Entry, {
				AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -160, 1, -8), Size = UDim2.fromOffset(64, 36), ZIndex = 8,
			})
		end
		-- three offers
		local row, w = rowOf(SH.CardHeight, 3)
		for i, it in ipairs(sortedIn(Monetization.Products, id)) do
			local e = it.Entry
			local c = card(row, J.Card[1], J.Card[2], { Name = it.Key, Size = w, Order = i })
			table.insert(popIns, c)
			if e.Tag then
				local p, g = pill(c, e.Tag, SH.Tags[e.Tag] or T.Color.Blue, {
					Name = "Tag", Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(112, 24), Max = 14, ZIndex = 9,
				})
				if g then table.insert(rainbows, g) end
				local _ = p
			end
			local ic = UIKit.glossIcon(c, J.Icon, {
				Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 52), Size = UDim2.fromOffset(58, 58),
				ZIndex = 6, Sparkles = false,
			})
			bob(ic, i + (id == "Mega" and 3 or 0))
			-- bigger packs show a bigger pile (like the reference's value cards)
			local pile = (e.Count or 1) >= 10 and 2 or (e.Count or 1) > 1 and 1 or 0
			for k = 1, pile do
				local back = UIKit.glossIcon(c, J.Icon, {
					Name = "Icon" .. (k + 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, k == 1 and 28 or -28, 0, 46),
					Size = UDim2.fromOffset(44, 44), ZIndex = 5, Sparkles = false,
				})
				back.Rotation = k == 1 and 14 or -14
			end
			stroked(UIKit.label(c, {
				Name = "Count", Text = (e.Count or 1) .. (e.Count == 1 and " SPIN" or " SPINS"), AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 84), Size = UDim2.new(1, -12, 0, 24), Max = 21, ZIndex = 7,
			}), 2.4)
			priceButton(c, "Product", it.Key, e, {})
		end
	end
	jackpotSection("Jackpot", "Jackpot")
	jackpotSection("Mega", "Mega")

	---------------------------------------------------------------- Passes
	divider("Passes", "Passes")
	local passes = sortedIn(Monetization.GamePasses, "Passes")
	for i = 1, #passes, 2 do
		local row, w = rowOf(SH.PassHeight, 2)
		for j = i, math.min(i + 1, #passes) do
			local it = passes[j]
			local e = it.Entry
			local cols = SH.PassColors[it.Key] or SH.Extras
			local c = card(row, cols[1], cols[2], { Name = it.Key, Size = w, Order = j })
			table.insert(popIns, c)
			local ic = UIKit.glossIcon(c, SH.PassIcons[it.Key] or "Pass", {
				Name = "Icon", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(60, 60),
				ZIndex = 6, Sparkles = false,
			})
			bob(ic, j + 5)
			stroked(UIKit.label(c, {
				Name = "Big", Text = SH.PassBig[it.Key] or string.upper(e.Name), TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(74, 8), Size = UDim2.new(1, -82, 0, 32), Max = 28, ZIndex = 6,
			}), 3)
			local d = stroked(UIKit.label(c, {
				Name = "Desc", Text = e.Description, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
				Position = UDim2.fromOffset(74, 42), Size = UDim2.new(1, -82, 0, 34), Max = 13, Body = true, ZIndex = 6,
			}), 1.4)
			d.TextScaled = false -- one size for every card, whatever the length
			d.TextSize = 13
			d.TextWrapped = true
			priceButton(c, "Pass", it.Key, e, {})
			if e.Random then ShopOdds.Button(c, gui, it.Key, e, {}) end
		end
	end
	-- how the Luck passes stack (like the reference's "x5 + x20 = x100" strip)
	do
		local strip = UIKit.new("Frame", {
			Name = "LuckSum", BackgroundColor3 = Color3.fromRGB(28, 28, 33), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34),
			LayoutOrder = nextOrder(), ZIndex = 3,
		}, body)
		UIKit.corner(strip, 10)
		UIKit.new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(86, 86, 98), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, strip)
		local l = stroked(UIKit.label(strip, {
			Text = '<font color="#7CE27E">1.5x LUCK</font>  ×  <font color="#C98BFF">3x LUCK</font>  ×  <font color="#FFC21A">VIP 1.5x</font>  =  <font color="#FFE15A">x6.75 LUCK</font>',
			Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Max = 17, ZIndex = 4,
		}), 1.8)
		l.RichText = true
	end

	---------------------------------------------------------------- Extras
	divider("Extras", "Extras")
	local extras = {}
	for _, it in ipairs(sortedIn(Monetization.GamePasses, "Extras")) do table.insert(extras, { Kind = "Pass", It = it }) end
	for _, it in ipairs(sortedIn(Monetization.Products, "Extras")) do table.insert(extras, { Kind = "Product", It = it }) end
	for i = 1, #extras, 3 do
		local row, w = rowOf(SH.ExtraHeight, 3)
		for j = i, math.min(i + 2, #extras) do
			local x = extras[j]
			local it, e = x.It, x.It.Entry
			local c = card(row, SH.Extras[1], SH.Extras[2], { Name = it.Key, Size = w, Order = j })
			table.insert(popIns, c)
			local ic = UIKit.glossIcon(c, SH.ExtraIcons[it.Key] or "Gift", {
				Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(46, 46),
				ZIndex = 6, Sparkles = false,
			})
			bob(ic, j + 9)
			if e.Random then ShopOdds.Button(c, gui, it.Key, e, { Size = UDim2.fromOffset(46, 20) }) end
			stroked(UIKit.label(c, {
				Name = "Name", Text = e.Name, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 54),
				Size = UDim2.new(1, -12, 0, 20), Max = 16, ZIndex = 6,
			}), 1.8)
			priceButton(c, x.Kind, it.Key, e, { Max = 18, Size = UDim2.new(1, -14, 0, 32) })
		end
	end

	---------------------------------------------------------------- tab rail (outside the right edge)
	-- a dark rounded backing (it sits over the HUD's right column), as tall as its tabs; the tabs shrink to
	-- icons only when the window is short (phones), so all of them always fit
	local railFrame = UIKit.new("Frame", {
		Name = "TabRail", BackgroundColor3 = Color3.fromRGB(30, 30, 38), BackgroundTransparency = 0.08, AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(1, SH.RailGap + 4, 0, PanelKit.TitleH + 2), Size = UDim2.fromOffset(SH.RailWidth, 0),
		AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 4,
	}, frame)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0, 12) }, railFrame)
	UIKit.new("UIStroke", { Thickness = 2.5, Color = INK }, railFrame)
	UIKit.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, railFrame)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center }, railFrame)
	local tabs = {}
	local active = nil
	local function setActive(id)
		if active == id then return end
		active = id
		for tid, t in pairs(tabs) do
			local on = tid == id
			TweenService:Create(t.Scale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = on and 1.14 or 1 }):Play()
			t.Label.TextColor3 = on and Color3.fromRGB(255, 214, 64) or Color3.new(1, 1, 1)
			t.Glow.Visible = on
		end
	end
	local function scrollTo(id)
		local d = sections[id]
		if not d then return end
		local y = d.AbsolutePosition.Y - body.AbsolutePosition.Y + body.CanvasPosition.Y - 2
		local maxY = math.max(0, body.AbsoluteCanvasSize.Y - body.AbsoluteWindowSize.Y)
		TweenService:Create(body, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CanvasPosition = Vector2.new(0, math.clamp(y, 0, maxY)),
		}):Play()
		setActive(id)
	end
	for i, s in ipairs(SH.Sections) do
		local b = UIKit.new("TextButton", {
			Name = "Tab_" .. s.Id, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(SH.RailWidth, 62),
			LayoutOrder = i, ZIndex = 5,
		}, railFrame)
		local scale = UIKit.new("UIScale", {}, b)
		UIKit.growFx(b, scale)
		-- the active tab sits on a gold pill (the only cue when the labels hide on phones)
		local glow = UIKit.new("Frame", {
			Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, 0),
			BackgroundColor3 = Color3.fromRGB(255, 196, 40), BackgroundTransparency = 0.55, Visible = false, ZIndex = 5,
		}, b)
		UIKit.new("UICorner", { CornerRadius = UDim.new(0, 10) }, glow)
		UIKit.new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(255, 214, 64), Transparency = 0.1 }, glow)
		UIKit.glossIcon(b, s.Icon, {
			Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(42, 42),
			ZIndex = 6, Sparkles = false,
		})
		local l = stroked(UIKit.label(b, {
			Name = "Label", Text = s.Label, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2),
			Size = UDim2.new(1, 4, 0, 17), Max = 15, ZIndex = 7,
		}), 1.8)
		UIKit.pressFx(b)
		b.Activated:Connect(function() scrollTo(s.Id) end)
		tabs[s.Id] = { Button = b, Scale = scale, Label = l, Icon = b:FindFirstChild("Icon"), Glow = glow }
	end
	local function fitRail()
		-- the space beside the window under its title, in the window's own units (UIScale-free)
		local k = railFrame.AbsoluteSize.X / SH.RailWidth -- the rail is RailWidth wide in its own units
		local avail = frame.AbsoluteSize.Y / math.max(k, 0.01) - PanelKit.TitleH - 14
		local n = #SH.Sections
		local h = math.clamp(math.floor(avail / n) - 2, 30, 62)
		local compact = h < 56
		for _, t in pairs(tabs) do
			t.Button.Size = UDim2.fromOffset(SH.RailWidth, h)
			t.Label.Visible = not compact
			if t.Icon then
				local isz = compact and (h - 4) or 42
				t.Icon.Size = UDim2.fromOffset(isz, isz)
				t.Icon.AnchorPoint = Vector2.new(0.5, compact and 0.5 or 0)
				t.Icon.Position = compact and UDim2.fromScale(0.5, 0.5) or UDim2.new(0.5, 0, 0, 0)
			end
		end
	end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRail)
	task.defer(fitRail)
	-- the active tab follows the scroll
	body:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		local best = SH.Sections[1].Id
		for _, s in ipairs(SH.Sections) do
			local d = sections[s.Id]
			if d and d.AbsolutePosition.Y - body.AbsolutePosition.Y <= 40 then best = s.Id end
		end
		setActive(best)
	end)
	setActive(SH.Sections[1].Id)

	---------------------------------------------------------------- state
	local function refresh()
		local restricted = player:GetAttribute("PaidRandomRestricted") ~= false
		for _, r in ipairs(priceButtons) do
			local owned = r.Kind == "Pass" and player:GetAttribute("Pass_" .. r.Key)
			if not owned and r.Entry.Random and restricted then
				-- paid random items aren't sold where the rules restrict them (PolicyService, checked on the server too)
				r.Label.Text = "UNAVAILABLE"
				UIKit.bevelFill(r.Button, SH.Price.Owned, { Lip = 0.16, Thickness = 2.5, Outline = INK })
				local st = r.Label:FindFirstChild("TextStroke"); if st then st.Color = INK end
			elseif owned then
				r.Label.Text = "OWNED"
				UIKit.bevelFill(r.Button, SH.Price.Owned, { Lip = 0.16, Thickness = 2.5, Outline = INK })
				local st = r.Label:FindFirstChild("TextStroke"); if st then st.Color = INK end
			else
				r.Label.Text = ROBUX .. " " .. commas(r.Entry.Price or 0)
				UIKit.bevelFill(r.Button, SH.Price.Color, { Lip = 0.16, Thickness = 2.5, Outline = INK })
				local st = r.Label:FindFirstChild("TextStroke"); if st then st.Color = Color3.fromRGB(14, 70, 24) end
			end
		end
		local run = inRun()
		for _, u in ipairs(useButtons) do
			local n = tonumber(player:GetAttribute(u.Attr)) or 0
			u.Have.Text = "You have " .. n
			if n <= 0 then
				u.Button.Text = "BUY BELOW"
				u.Button.BackgroundColor3 = T.Color.Neutral
			elseif not run then
				u.Button.Text = "USE IN A RUN"
				u.Button.BackgroundColor3 = T.Color.Neutral
			elseif (ReplicatedStorage:FindFirstChild("RunState") or player):GetAttribute("IsCoop") == true then
				u.Button.Text = "SOLO RUNS ONLY"
				u.Button.BackgroundColor3 = T.Color.Neutral
			else
				u.Button.Text = "USE 1"
				u.Button.BackgroundColor3 = T.Color.Blue
			end
		end
	end

	---------------------------------------------------------------- motion (only while the window shows)
	local M = SH.Motion
	local conn
	local shineIndex = 0
	local nextShine = 0
	local function animate()
		if conn then return end
		local t0 = os.clock()
		conn = RunService.Heartbeat:Connect(function()
			if not frame.Visible then conn:Disconnect(); conn = nil; return end
			local t = os.clock() - t0
			for _, h in ipairs(rayHolders) do h.Rotation = (t * SH.Hero.RaySpeed) % 360 end
			for _, b in ipairs(bobbers) do
				local o = math.sin((t / M.BobSeconds) * math.pi * 2 + b.phase) * M.Bob
				b.obj.Position = b.base + UDim2.fromOffset(0, o)
			end
			local seq = UIKit.rainbowSequence((t * M.RainbowSpeed) % 1, 0.9, 0.6, 1)
			for _, g in ipairs(rainbows) do g.Color = seq end
			-- one price button at a time catches a shine (the next visible one)
			if os.clock() >= nextShine and #priceButtons > 0 then
				nextShine = os.clock() + M.ShineEvery
				for _ = 1, #priceButtons do
					shineIndex = shineIndex % #priceButtons + 1
					local r = priceButtons[shineIndex]
					local p, s = r.Button.AbsolutePosition, body.AbsolutePosition
					if p.Y > s.Y and p.Y < s.Y + body.AbsoluteSize.Y - 20 then
						r.Shine.Position = UDim2.new(-0.2, 0, 0.5, 0)
						TweenService:Create(r.Shine, TweenInfo.new(M.ShineTime, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
							Position = UDim2.new(1.2, 0, 0.5, 0),
						}):Play()
						break
					end
				end
			end
		end)
	end
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			refresh()
			animate()
			for i, c in ipairs(popIns) do
				if i <= 8 then UIKit.listIn(c, i) end
			end
		end
	end)

	-- HUD featured offer: scroll to the entry and outline it
	ShopPanel.Focus = function(kind, key)
		refresh()
		for _, r in ipairs(priceButtons) do
			if r.Key == key and r.Kind == kind then
				local c = r.Button.Parent
				-- the canvas spot that shows the card 40 px under the top, less when the body is short (phones), so
				-- the whole card shows (2026-12-17: on a phone the Nonstop card's bottom row of perks was cut off)
				local function spot()
					local y = c.AbsolutePosition.Y - body.AbsolutePosition.Y + body.CanvasPosition.Y
					local h, bodyH = c.AbsoluteSize.Y, body.AbsoluteSize.Y
					if y + h + 8 <= bodyH then return 0 end -- it shows whole from the top: keep its section heading
					local room = math.clamp((bodyH - h) / 2, 8, 40)
					return math.max(0, y - room)
				end
				task.delay(0.05, function()
					local set = spot()
					body.CanvasPosition = Vector2.new(0, set)
					-- the shop's open pop and the list's pop-in move the cards for ~0.4 s (a UIListLayout places its
					-- children by their scaled size), so glide to the exact spot once they are done, unless the
					-- player has scrolled meanwhile
					task.delay(0.5, function()
						if not frame.Visible or math.abs(body.CanvasPosition.Y - set) > 1 then return end
						local exact = spot()
						if math.abs(exact - set) > 1 then
							TweenService:Create(body, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
								{ CanvasPosition = Vector2.new(0, exact) }):Play()
						end
					end)
					UIKit.punch(c, 1.05, 0.4)
					local st = c:FindFirstChildOfClass("UIStroke")
					if st then
						local oldColor = st.Color
						st.Color = Color3.fromRGB(255, 230, 90)
						task.delay(1.6, function() st.Color = oldColor end)
					end
				end)
				return
			end
		end
	end
	player.AttributeChanged:Connect(function(name)
		if frame.Visible and (string.sub(name, 1, 5) == "Pass_" or name == "Jackpots" or name == "MegaJackpots"
			or name == "PaidRandomRestricted") then refresh() end
	end)
	local rs = ReplicatedStorage:FindFirstChild("RunState")
	if rs then rs:GetAttributeChangedSignal("State"):Connect(function() if frame.Visible then refresh() end end) end
	refresh()
	return { Frame = frame, Refresh = refresh }
end

return ShopPanel
