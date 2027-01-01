-- CastleLookUI: what LOOK opens on the castle's build screen (helper of CastleBuildUI, no Start; docs/design-review/castle/look-button/
-- NOTE.md; user, 2026-12-31: "what i also want to give the players is freedom. where they can build their unique looking castles").
-- Where the buttons of the chosen part were: BACK, three tabs and how far a tap reaches; over them a strip of cards, a tap puts it on.
--   WALLS  the part in every material, and in the outfit of each structure one has ever rolled
--   TOP    battlements and roofs, drawn in small squares; the brush: ten colours for the roof
--   FLAG   the signs on banners and flags, or none; the brush: ten colours for the cloth
-- Tokens: UIKit.T; sizes, glyphs: Data.CastleBuild Looks, Glyphs; colours, signs: Data.CastleTrims.
--   Create(kit) -> L      kit = { frame, plate, button, put, regl, rest, Wear(change), Reach(), Back(), Shown() } (CastleBuildUI's own hands)
--   L.Layout(geo, k, touch, x0, x1)      geo = the shelf's place; x0, x1 = how far the strip may go
--   L.Show(info or nil)     info = { Id, Shape, Style, Roof, Trim, Styles, Tops, Signs = what one has, Reach = { Reach, Name, Count, Many }, Fight }
--   L.Word() -> text, color         what the one it wears is called (the name over the strip)
--   L.Strip, L.Bar          the two plates
local RS = game:GetService("ReplicatedStorage")

local Shared = RS:WaitForChild("Shared")
local PARTS = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local TRIMS = require(Shared.Data:WaitForChild("CastleTrims"))
local BUILD = require(Shared.Data:WaitForChild("CastleBuild"))
local Util = Shared:WaitForChild("Util")
local Look = require(Util:WaitForChild("CastleLook"))
local Style = require(Util:WaitForChild("CastleStyle"))
local Trim = require(Util:WaitForChild("CastleTrim"))
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local UIKit = require(script.Parent.UIKit)
local picture = require(script.Parent.CastlePicture).Shape
local Glyphs = require(script.Parent.CastleGlyphs)

local T, C = UIKit.T, UIKit.T.Color
local LK, SH = BUILD.Looks, BUILD.Shelf
local WHITE = C.Text

local CastleLookUI = {}

function CastleLookUI.Create(kit)
	local L = { Tab = "Walls", Dyes = false }
	local frame, put, rest = kit.frame, kit.put, kit.rest
	local info, geo, k, touch, low, high = nil, nil, 1, false, 0, 0
	local pages = {} -- [which list] = the page that is open

	------------------------------------------------------------ the row of tabs
	local bar = kit.plate("LookBar")
	bar.Visible = false
	L.Bar = bar
	local tabs = {}
	local function tab(name, text, glyph, wide, fn)
		local b = kit.button("Look" .. name, C.Neutral, bar, fn)
		local l = UIKit.label(b, { Name = "Label", Text = text, Max = 14, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.new(1, -8, 0, 16), ZIndex = 6 })
		local t = { Name = name, Button = b, Label = l, Glyph = glyph, Wide = wide }
		table.insert(tabs, t)
		tabs[name] = t
	end
	local function open(name)
		L.Tab, L.Dyes = name, false
		L.Show(info, true)
	end
	tab("Back", "BACK", "Back", 0.8, function() kit.Back() end)
	tab("Walls", "WALLS", "Wall", 1, function() open("Walls") end)
	tab("Top", "TOP", "Top", 1, function() open("Top") end)
	tab("Flag", "FLAG", "Flag", 1, function() open("Flag") end)
	tab("Reach", "", "One", 2, function() kit.Reach() end)

	------------------------------------------------------------ the strip of cards
	local strip = kit.plate("Looks")
	strip.Visible = false
	L.Strip = strip
	local cards, dents = {}, {} -- as many as were ever needed at once (dents: where none lies on the last page, as on the shelf)
	local function card(i)
		local c = cards[i]
		if c then return c end
		c = {}
		c.Button = kit.button("Look" .. i, C.Neutral, strip, function() if c.Do then c.Do() end end)
		c.Button:FindFirstChildOfClass("UIStroke").Color = C.Ink
		c.Stage = frame("Stage", { BackgroundColor3 = C.Well, ZIndex = 3, ClipsDescendants = true, Position = UDim2.fromOffset(SH.Stage, SH.Stage), Size = UDim2.new(1, -SH.Stage * 2, 1, -SH.Stage * 2) }, c.Button)
		UIKit.corner(c.Stage, T.Radius.S)
		cards[i] = c
		return c
	end
	local brush = kit.button("LookBrush", C.Neutral, strip, function()
		L.Dyes = not L.Dyes
		L.Show(info, true)
	end)
	brush:FindFirstChildOfClass("UIStroke").Color = C.Ink
	local pot = frame("Pot", { ZIndex = 3, Position = UDim2.fromOffset(SH.Stage, SH.Stage), Size = UDim2.new(1, -SH.Stage * 2, 1, -SH.Stage * 2) }, brush) -- the colour it has now
	UIKit.corner(pot, T.Radius.S)
	local page = kit.button("LookPage", C.Neutral, strip, function()
		pages[L.List] = (pages[L.List] or 1) + 1
		L.Show(info, true)
	end)
	local pageText = UIKit.label(page, { Name = "Label", Max = 13, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.new(1, -4, 0, 14), ZIndex = 6 })

	-- a banner with a sign on it; none: the empty pole
	local function banner(stage, sign, dye, px)
		local D = TRIMS.Dyes[dye]
		local cell = math.max(math.floor(px / 12), 2)
		local wide = cell * 9
		local box = frame("Banner", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(wide, cell * 11), ZIndex = 4 }, stage)
		local function piece(x, y, w, h, color, z) frame("Piece", { BackgroundColor3 = color, Position = UDim2.fromOffset(x * cell, y * cell), Size = UDim2.fromOffset(w * cell, h * cell), ZIndex = z or 4 }, box) end
		piece(-1, 0, 11, 1, TRIMS.Mast[1], 5)
		if sign == Trim.None then return box end
		piece(0, 1, 9, 8, D.Cloth[1])
		piece(0, 9, 3, 1, D.Cloth[2])
		piece(6, 9, 3, 1, D.Cloth[2])
		Glyphs.Draw(box, nil, cell * 7, { Rows = string.split(TRIMS.Signs[sign] or TRIMS.Outfits[sign].Art, "/"), Edge = 0, Color = D.Mark[1], ZIndex = 5,
			Position = UDim2.fromOffset(cell * 4.5, cell * 5) })
		return box
	end

	-- a colour of stone as it is drawn in small squares: dark stone is made lighter, or it would not be seen on the dark card
	local function seen(color, least)
		local light = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
		return light < least and color:Lerp(WHITE, (least - light) / (1 - light)) or color
	end

	-- what lies on the strip now -> list of { Key, Mine, Draw(stage, px) -> what it drew, Tint, Off, Change }, is there a brush?, its colour
	local function lists()
		local now = Trim.Of(info.Style, info.Trim)
		local roofed = Look.Roofed(info.Shape)
		local pointed = roofed and info.Roof == "Pointed"
		local out = {}
		if L.Tab == "Walls" then
			for i, style in ipairs(info.Styles) do
				local item = not Style.Free(style) and ItemCatalog.Get(style)
				local trim = not item and info.Trim or nil
				out[i] = { Key = table.concat({ info.Shape, style, info.Roof or "", trim or "" }, "|"), Mine = style == info.Style, Tint = item and UIKit.tierColor(item.Rarity), Change = { Style = style },
					Draw = function(stage) return picture(stage, info.Shape, style, info.Roof, trim, LK.Fit) end }
			end
			return out
		end
		if L.Dyes then
			local field = L.Tab == "Top" and "Paint" or "Flag"
			for i, dye in ipairs(TRIMS.Paints) do
				local D = TRIMS.Dyes[dye]
				local tones = field == "Paint" and D.Roof or D.Cloth
				out[i] = { Key = field .. dye, Mine = now[field] == dye, Change = { [field] = dye }, Draw = function(stage)
					local f = frame("Dye", { BackgroundColor3 = tones[1], Size = UDim2.fromScale(1, 1), ZIndex = 4 }, stage)
					UIKit.corner(f, T.Radius.S)
					frame("Shade", { BackgroundColor3 = tones[2], Size = UDim2.fromScale(0.5, 0.5), ZIndex = 5 }, f)
					frame("Shade", { BackgroundColor3 = tones[2], Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5), ZIndex = 5 }, f)
					return f
				end }
			end
		elseif L.Tab == "Top" then
			local S = PARTS.Styles[Style.Drawn(info.Style)]
			for _, top in ipairs(info.Tops) do
				local roof = TRIMS.Tops[top].Kind == "Roof"
				if roofed or not roof then
					local color = roof and TRIMS.Dyes[now.Paint].Roof[1] or seen((S.Merlon or S.Wall)[1], LK.Light[1])
					table.insert(out, { Key = "Top" .. top .. color:ToHex(), Mine = roof == pointed and (pointed and now.Roof or now.Teeth) == top, Change = { Top = top },
						Off = info.Fight and roof ~= pointed, -- (the ways over it would change)
						Draw = function(stage, px) return Glyphs.Draw(stage, "Top" .. top, px * 0.9, { Color = color, Colors = { o = seen(S.Wall[1], LK.Light[2]) } }) end })
				end
			end
		else
			for _, sign in ipairs(info.Signs) do
				table.insert(out, { Key = "Sign" .. sign .. now.Flag, Mine = sign == (now.Sign or Trim.None), Change = { Sign = sign },
					Tint = TRIMS.Outfits[sign] and UIKit.tierColor(ItemCatalog.Get(sign).Rarity), Draw = function(stage, px) return banner(stage, sign, now.Flag, px) end })
			end
		end
		local brushed = L.Tab == "Flag" and now.Sign or L.Tab == "Top" and pointed
		return out, brushed and (L.Tab == "Top" and TRIMS.Dyes[now.Paint].Roof[1] or TRIMS.Dyes[now.Flag].Cloth[1])
	end

	function L.Word()
		local now = Trim.Of(info.Style, info.Trim)
		if L.Tab == "Top" then
			if L.Dyes then return TRIMS.Dyes[now.Paint].Name, WHITE end
			return TRIMS.Tops[Look.Roofed(info.Shape) and info.Roof == "Pointed" and now.Roof or now.Teeth].Name, WHITE
		elseif L.Tab == "Flag" then
			if L.Dyes then return TRIMS.Dyes[now.Flag].Name, WHITE end
			return Trim.SignName(now.Sign or Trim.None), WHITE
		end
		local item = not Style.Free(info.Style) and ItemCatalog.Get(info.Style)
		return string.upper(item and item.Name or info.Style or PARTS.Build.Styles[1]), item and UIKit.tierColor(item.Rarity) or WHITE
	end

	function L.Layout(g, scale, isTouch, x0, x1)
		geo, k, touch, low, high = g, scale, isTouch, x0, x1
		put(bar, g.X, g.Y, g.W, g.H)
		if info then L.Show(info) end
	end

	local function row() -- BACK, the tabs this part has, how far
		local list, units = {}, 0
		for _, t in ipairs(tabs) do
			t.Button.Visible = t.Name ~= "Flag" or Look.Hangs(info.Shape)
			if t.Button.Visible then
				table.insert(list, t)
				units += t.Wide
			end
		end
		local unit = (geo.W - geo.Pad * 2 - geo.Gap * (#list - 1)) / units
		local x = geo.Pad
		for _, t in ipairs(list) do
			put(t.Button, x, geo.Pad, unit * t.Wide, geo.Card)
			x += unit * t.Wide + geo.Gap
			t.Label.Position = UDim2.new(0.5, 0, 1, touch and -5 or -8)
			local on = t.Name == L.Tab
			t.Button.BackgroundColor3 = on and C.Teal or C.Neutral
			local glyph, color = t.Glyph, WHITE
			if t.Name == "Reach" then
				local R = info.Reach
				glyph = R.Reach
				t.Label.Text = R.Count > 1 and ("%s: %d"):format(R.Name, R.Count) or R.Name
				color = not R.Many and C.TextFaint or R.Count > 1 and C.Gold or WHITE
				t.Button.BackgroundColor3 = R.Many and C.Neutral or C.NeutralDeep
				t.Label.TextColor3 = color
			end
			local key = glyph .. geo.Card .. tostring(touch)
			if t.Drawn ~= key then
				t.Drawn = key
				kit.regl(t.Button, glyph, geo.Card * 0.36, { Position = UDim2.new(0.5, 0, touch and 0.3 or 0.36, 0) })
			end
			Glyphs.Paint(t.Button:FindFirstChild("Glyph"), color)
		end
	end

	function L.Show(new, turned) -- (turned: a tab, a page or the brush was pressed)
		local was = info
		info = new
		strip.Visible, bar.Visible = info ~= nil, info ~= nil
		if not info then
			L.Dyes = false
			return
		end
		if L.Tab == "Flag" and not Look.Hangs(info.Shape) then L.Tab, L.Dyes = "Walls", false end
		local list, pool = lists()
		if L.Dyes and not pool and L.Tab == "Top" and info.Roof ~= "Pointed" or L.Dyes and L.Tab == "Flag" and not Trim.Of(info.Style, info.Trim).Sign then
			L.Dyes = false -- (it has none any more)
			list, pool = lists()
		end
		if L.Dyes then
			local now = Trim.Of(info.Style, info.Trim)
			pool = L.Tab == "Top" and TRIMS.Dyes[now.Paint].Roof[1] or TRIMS.Dyes[now.Flag].Cloth[1]
		end
		row()
		-- how many there is room for
		local size = touch and math.max(geo.Card * LK.Card, T.Touch) or geo.Card * LK.Card
		local gap, extra = geo.Gap, pool and size + LK.Apart * 2 or 0
		local room = math.floor((high - low - geo.Pad * 2 - extra + gap) / (size + gap))
		if L.Tab == "Walls" then room = math.min(room, LK.Most + 1) end -- (each is a picture of its own)
		room = math.min(room, LK.Wide)
		local many = #list <= room and 1 or math.ceil(#list / (room - 1))
		local each = many == 1 and #list or room - 1
		L.List = L.Tab .. tostring(L.Dyes)
		if not was or not turned and was.Id ~= info.Id or not pages[L.List] then -- where the one it wears is
			pages[L.List] = 1
			for i, e in ipairs(list) do if e.Mine then pages[L.List] = math.ceil(i / each) end end
		end
		local at = (pages[L.List] - 1) % many + 1
		pages[L.List] = at
		local w = each * (size + gap) - gap + (many > 1 and size + gap or 0) + extra + geo.Pad * 2
		local h = size + geo.Pad * 2
		local mid = geo.X + geo.W / 2
		put(strip, math.clamp(mid - w / 2, low, high - w), geo.Y - LK.Gap * k - h, w, h)
		local x = geo.Pad
		for i = 1, math.max(each, #cards, LK.Wide) do
			local e = i <= each and list[(at - 1) * each + i]
			if e then
				local c = card(i)
				c.Button.Visible = true
				c.Button.BackgroundColor3 = e.Mine and C.Gold or e.Off and C.NeutralDeep or C.Neutral
				c.Button.ZIndex = e.Mine and 3 or 2
				c.Stage.BackgroundColor3 = e.Tint and C.Well:Lerp(e.Tint, LK.Tint) or C.Well
				c.Do = function() kit.Wear(e.Change) end
				put(c.Button, x, geo.Pad, size, size)
				local key = e.Key .. size
				if c.Key ~= key then
					c.Key = key
					if c.Picture then c.Picture:Destroy() end
					c.Picture = e.Draw(c.Stage, size - SH.Stage * 2)
				end
			elseif cards[i] then
				cards[i].Button.Visible = false
			end
			if i <= each and not e and not dents[i] then
				dents[i] = frame("Socket", { BackgroundColor3 = C.Well }, strip)
				UIKit.corner(dents[i], T.Radius.S)
			end
			if dents[i] then
				dents[i].Visible = i <= each and not e
				if dents[i].Visible then put(dents[i], x + 3, geo.Pad + 3, size - 6, size - 6) end
			end
			if i <= each then x += size + gap end
		end
		page.Visible = many > 1
		if many > 1 then
			put(page, x, geo.Pad, size, size)
			kit.regl(page, "Up", size * 0.34, { Position = UDim2.fromScale(0.5, 0.38) }).Rotation = 90
			pageText.Text = ("%d/%d"):format(at, many)
			x += size + gap
		end
		brush.Visible = pool and true or false
		if pool then
			put(brush, x - gap + LK.Apart * 2, geo.Pad, size, size)
			brush.BackgroundColor3 = L.Dyes and C.Teal or C.Neutral
			pot.BackgroundColor3 = pool
			kit.regl(brush, "Look", size * 0.5, { ZIndex = 5 })
		end
		if not was then
			UIKit.popIn(strip)
			UIKit.popIn(bar)
		end
		kit.Shown()
	end

	return L
end

return CastleLookUI
