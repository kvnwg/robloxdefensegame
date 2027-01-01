-- CastleHand: what a player has in their hand while they build, as a short text, so that the others see it coming (castle step 2,
-- docs/design-review/castle/BUILD.md part G). Plain maths, no Instances.
--   Write(parts) -> text      parts = { { Shape, X, Z, Level, Turn, Style?, Roof?, Trim? } } (steps, as in CastleGraph); seven letters a
--                             part, then the looks they have ("|Marble+|Stone+Dome/Red": + = a pointed roof), "" for none. What lies too
--                             far out is left out, and what is more than a castle may have
--   Read(text) -> parts or nil    nil: not such a text (never an error, whatever it is given)
local Shared = script.Parent.Parent
local GameConfig = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig"))
local B = require(Shared.Data:WaitForChild("CastleParts")).Build

local Style = require(script.Parent:WaitForChild("CastleStyle"))
local Trim = require(script.Parent:WaitForChild("CastleTrim"))

local CastleHand = {}

local MOST = GameConfig.Castle.Size.Max
local FAR = 200 -- steps
local LOW, WIDE = 40, 80 -- letters "(" to "w"
local LOOKS = 24 -- so many different ones at most (the rest: as the first)

local shapes = {}
for id in pairs(B.Shapes) do table.insert(shapes, id) end
table.sort(shapes)

function CastleHand.Write(parts): string
	local out, looks = {}, {}
	for _, p in ipairs(parts or {}) do
		local shape = table.find(shapes, p.Shape)
		local x, z = p.X + FAR, p.Z + FAR
		if shape and #out < MOST and x >= 0 and z >= 0 and x <= FAR * 2 and z <= FAR * 2 then
			local look = (p.Style or B.Styles[1]) .. (p.Roof == "Pointed" and "+" or "-") .. (p.Trim or "")
			local n = table.find(looks, look)
			if not n and #looks < LOOKS then
				table.insert(looks, look)
				n = #looks
			end
			table.insert(out, string.char(LOW + shape - 1, LOW + p.Level * 4 + p.Turn, LOW + x // WIDE, LOW + x % WIDE, LOW + z // WIDE, LOW + z % WIDE, LOW + (n or 1) - 1))
		end
	end
	return #out > 0 and table.concat(out) .. "|" .. table.concat(looks, "|") or ""
end

function CastleHand.Read(text: any)
	if type(text) ~= "string" or #text > MOST * 7 + LOOKS * 130 then return nil end
	local rows = string.split(text, "|")
	text = rows[1]
	if #text % 7 ~= 0 or #text > MOST * 7 or #rows > LOOKS + 1 then return nil end
	local looks = {}
	for i = 2, #rows do
		local style, roof, trim = string.match(rows[i], "^(%a+)([%+%-])(.*)$")
		looks[i - 1] = { Style.Known(style) and style or B.Styles[1], B.Roofs[roof == "+" and 2 or 1], Trim.Clean(trim) }
	end
	local out = {}
	for i = 1, #text, 7 do
		local s, l, x1, x0, z1, z0, n = string.byte(text, i, i + 6)
		local shape = shapes[s - LOW + 1]
		local level, x, z = (l - LOW) // 4, (x1 - LOW) * WIDE + x0 - LOW - FAR, (z1 - LOW) * WIDE + z0 - LOW - FAR
		if not shape or level < 0 or level >= B.Levels or math.abs(x) > FAR or math.abs(z) > FAR then return nil end
		local look = looks[n - LOW + 1]
		if not look then return nil end
		table.insert(out, { Shape = shape, X = x, Z = z, Level = level, Turn = (l - LOW) % 4, Style = look[1], Roof = look[2], Trim = look[3] })
	end
	return out
end

return CastleHand
