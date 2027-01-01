-- CastleGlyphs: pictures of small squares, like the cubes the castle is made of, for what the icon pack has no picture of (helper, no
-- Start; Data.CastleBuild.Glyphs). White with an ink edge.
--   Draw(parent, name, px, o) -> Frame "Glyph", px high; o: Position, ZIndex, Edge (pixels), EdgeColor, Color, Mirror = true (the other
--       way round)        Paint(glyph, color)
local RS = game:GetService("ReplicatedStorage")
local BUILD = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("CastleBuild"))
local UIKit = require(script.Parent.UIKit)
local C, new = UIKit.T.Color, UIKit.new

local CastleGlyphs = {}

-- a picture as blocks { x, y, wide, high } (in squares, from its top left corner), as big as they go. Any two squares side by side lie
-- in one block together: no seam between them, whatever the size on the screen.
local known = {}
local function blocks(name)
	if known[name] then return known[name] end
	local rows, out = BUILD.Glyphs[name], {}
	local function full(x, y, w, h)
		for j = y, y + h - 1 do
			for i = x, x + w - 1 do if string.sub(rows[j] or "", i, i) ~= "#" then return false end end
		end
		return true
	end
	local function cover(x, y, w, h) -- (these squares: the biggest block round them, unless one holds them already)
		if not full(x, y, w, h) then return end
		for _, b in ipairs(out) do
			if b[1] < x and b[2] < y and b[1] + b[3] >= x + w - 1 and b[2] + b[4] >= y + h - 1 then return end
		end
		local best, most = nil, 0
		for x0 = 1, x do
			for y0 = 1, y do
				for x1 = x + w - 1, #rows[1] do
					for y1 = y + h - 1, #rows do
						local a, b = x1 - x0 + 1, y1 - y0 + 1
						if a * b > most and full(x0, y0, a, b) then best, most = { x0 - 1, y0 - 1, a, b }, a * b end
					end
				end
			end
		end
		table.insert(out, best)
	end
	for y = 1, #rows do for x = 1, #rows[1] do cover(x, y, 2, 1) cover(x, y, 1, 2) end end
	for y = 1, #rows do for x = 1, #rows[1] do cover(x, y, 1, 1) end end
	known[name] = out
	return out
end

-- a picture of small squares, white with an ink edge, px high; mirrored: the other way round
function CastleGlyphs.Draw(parent, name, px, o)
	o = o or {}
	local rows = BUILD.Glyphs[name]
	local wide = #rows[1]
	local cell = math.max(math.floor(px / math.max(#rows, wide) + 0.5), 1) -- (whole pixels: no seams)
	local box = new("Frame", {
		Name = "Glyph", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = o.Position or UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(cell * wide, cell * #rows), ZIndex = o.ZIndex or 5,
	}, parent)
	local edge = o.Edge or 2
	for _, r in ipairs(blocks(name)) do
		local at, size = UDim2.fromOffset((o.Mirror and wide - r[1] - r[3] or r[1]) * cell, r[2] * cell), UDim2.fromOffset(r[3] * cell, r[4] * cell)
		if edge > 0 then
			new("Frame", { Name = "Edge", BorderSizePixel = 0, BackgroundColor3 = o.EdgeColor or C.Ink, Position = at - UDim2.fromOffset(edge, edge),
				Size = size + UDim2.fromOffset(edge * 2, edge * 2), ZIndex = box.ZIndex }, box)
		end
		new("Frame", { Name = "Dot", BorderSizePixel = 0, BackgroundColor3 = o.Color or C.Text, Position = at, Size = size, ZIndex = box.ZIndex + 1 }, box)
	end
	return box
end

function CastleGlyphs.Paint(box, color)
	for _, d in ipairs(box:GetChildren()) do if d.Name == "Dot" then d.BackgroundColor3 = color end end
end

return CastleGlyphs
