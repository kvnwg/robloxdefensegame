-- CastleGlyphs: pictures of small squares, like the cubes the castle is made of, for what the icon pack has no picture of (helper, no
-- Start; Data.CastleBuild.Glyphs). White with an ink edge.
--   Draw(parent, name, px, o) -> Frame "Glyph", px high; o: Position, ZIndex, Edge (pixels), EdgeColor, Color, Mirror = true (the other
--       way round)        Paint(glyph, color)
local RS = game:GetService("ReplicatedStorage")
local BUILD = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("CastleBuild"))
local UIKit = require(script.Parent.UIKit)
local C, new = UIKit.T.Color, UIKit.new

local CastleGlyphs = {}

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
	for y, row in ipairs(rows) do
		if o.Mirror then row = string.reverse(row) end
		local x = 1
		while x <= wide do
			local e = x
			while string.sub(row, e, e) == "#" do e += 1 end
			if e > x then
				local at, size = UDim2.fromOffset((x - 1) * cell, (y - 1) * cell), UDim2.fromOffset((e - x) * cell, cell)
				new("Frame", { Name = "Edge", BorderSizePixel = 0, BackgroundColor3 = o.EdgeColor or C.Ink, Position = at - UDim2.fromOffset(edge, edge),
					Size = size + UDim2.fromOffset(edge * 2, edge * 2), ZIndex = box.ZIndex }, box)
				new("Frame", { Name = "Dot", BorderSizePixel = 0, BackgroundColor3 = o.Color or C.Text, Position = at, Size = size, ZIndex = box.ZIndex + 1 }, box)
				x = e
			else
				x += 1
			end
		end
	end
	return box
end

function CastleGlyphs.Paint(box, color)
	for _, d in ipairs(box:GetChildren()) do if d.Name == "Dot" then d.BackgroundColor3 = color end end
end

return CastleGlyphs
