-- ComboSigns: little pictures on the cards of the bag that say what works together (user request 2026-12-31: "the structures don't work
-- togther and neither do the turrets, i want them to compliment eachother"; docs/design-review/castle/COMBOS.md part 13; helper, no Start).
-- The same picture on two cards: those two work together. Filled = it brings that (a Kitchen its food, a toaster its fire), hollow = it
-- can use it. Bright once you own one that goes with it, in the bag or placed; dark until then. Only with GameConfig.Combos.
-- Who has which: Util.RoomRules Signs. Sizes and words: Data.Combos Signs.
--   Row(parent, item id, props) -> row or nil      a turret's: in a row (props of the Frame; its height is Signs.Row)
--   Badge(parent, item id, props) -> row or nil    a room's: the one it is, bigger, for its picture
--       row = { Frame, Light(have) }
--   Have(bag entries, player) -> have              what one owns: { Gives = { [sign] = true }, Takes = { [sign] = true } }
--   Text(item id) -> "\nA Kitchen feeds it ..."     for the card's tooltip, "" without any
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Combos = require(Shared:WaitForChild("Data"):WaitForChild("Combos"))
local Rooms = require(Shared.Data:WaitForChild("CastleRooms"))
local RoomRules = require(Shared:WaitForChild("Util"):WaitForChild("RoomRules"))
local UIKit = require(script.Parent.UIKit)
local Glyphs = require(script.Parent.CastleGlyphs)
local CFG = Combos.Signs
local C, new = UIKit.T.Color, UIKit.new

local ComboSigns = {}

local function colour(sign) return Rooms.Rooms[sign] and Rooms.Rooms[sign].Color or Combos.CoatColours[sign] end
local function bright(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end

local function draw(parent, s, size, z)
	local own = colour(s.Sign)
	if not s.Gives and bright(own) < 0.5 then own = own:Lerp(C.Text, 0.35) end -- (tar on dark)
	local face = new("Frame", { Name = s.Sign, Size = UDim2.fromOffset(size, size), BorderSizePixel = 0, ZIndex = z }, parent)
	UIKit.corner(face, math.floor(size * 0.28))
	local edge = new("UIStroke", { Name = "Edge", Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, face)
	local glyph = Glyphs.Draw(face, s.Sign, size * 0.78, { Edge = 0, ZIndex = z + 1 })
	return function(lit)
		local c = lit and own or own:Lerp(C.Well, CFG.Dim)
		local dark = bright(own) >= 0.5 and C.Ink or C.Text -- (on a filled one)
		face.BackgroundColor3 = s.Gives and c or C.Well
		edge.Color = s.Gives and C.Ink or c
		Glyphs.Paint(glyph, s.Gives and (lit and dark or dark:Lerp(c, 0.35)) or c)
	end
end

local function make(list, frame, size, z)
	local lights, was = {}, {}
	for i, s in ipairs(list) do
		lights[i] = draw(frame, s, size, z)
		lights[i](false)
		frame[s.Sign].LayoutOrder = i
	end
	return { Frame = frame, Light = function(have)
		for i, s in ipairs(list) do
			local lit = (s.Gives and have.Takes or have.Gives)[s.Sign] == true
			if was[i] ~= lit then
				if was[i] == false and lit then UIKit.punch(frame[s.Sign], 1.35, 0.3) end
				was[i] = lit
				lights[i](lit)
			end
		end
	end }
end

function ComboSigns.Row(parent, id: string, props)
	local list = RoomRules.Signs(id)
	if #list == 0 then return nil end
	local p = { Name = "Signs", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, CFG.Size), ZIndex = 2 }
	for k, v in pairs(props or {}) do p[k] = v end
	local frame = new("Frame", p, parent)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, CFG.Gap), SortOrder = Enum.SortOrder.LayoutOrder,
	}, frame)
	return make(list, frame, CFG.Size, p.ZIndex)
end

function ComboSigns.Badge(parent, id: string, props)
	local list = RoomRules.Signs(id)
	if #list == 0 then return nil end
	local p = { Name = "Signs", BackgroundTransparency = 1, Size = UDim2.fromOffset(CFG.Big, CFG.Big), ZIndex = 4 }
	for k, v in pairs(props or {}) do p[k] = v end
	return make({ list[1] }, new("Frame", p, parent), CFG.Big, p.ZIndex)
end

function ComboSigns.Have(entries, player)
	local have = { Gives = {}, Takes = {} }
	local function add(id)
		for _, s in ipairs(type(id) == "string" and RoomRules.Signs(id) or {}) do have[s.Gives and "Gives" or "Takes"][s.Sign] = true end
	end
	for _, e in ipairs(entries) do add(e.ItemId) end
	local placed = workspace:FindFirstChild("Placed")
	for _, m in ipairs(placed and placed:GetChildren() or {}) do
		if m:GetAttribute("Owner") == player.UserId then
			local room = RoomRules.Read(m:GetAttribute("Room")) -- (a part of the castle that is one of the eight rooms)
			add(room and room.Id or m:GetAttribute("ItemId"))
		end
	end
	return have
end

function ComboSigns.Text(id: string): string
	local out = ""
	for _, s in ipairs(RoomRules.Signs(id)) do out ..= "\n" .. CFG[s.Sign][s.Gives and "Gives" or "Takes"] end
	return out
end

return ComboSigns
