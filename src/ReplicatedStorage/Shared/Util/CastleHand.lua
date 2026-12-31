-- CastleHand: what a player has in their hand while they build, as a short text, so that the others see it coming (castle step 2,
-- docs/design-review/castle/BUILD.md part G). Plain maths, no Instances.
--   Write(parts) -> text      parts = { { Shape, X, Z, Level, Turn } } (steps, as in CastleGraph); six letters a part, "" for none. What lies
--                             too far out is left out, and what is more than a castle may have
--   Read(text) -> parts or nil    nil: not such a text (never an error, whatever it is given)
local Shared = script.Parent.Parent
local GameConfig = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig"))
local B = require(Shared.Data:WaitForChild("CastleParts")).Build

local CastleHand = {}

local MOST = GameConfig.Castle.Size.Max
local FAR = 200 -- steps
local LOW, WIDE = 40, 80 -- letters "(" to "w"

local shapes = {}
for id in pairs(B.Shapes) do table.insert(shapes, id) end
table.sort(shapes)

function CastleHand.Write(parts): string
	local out = {}
	for _, p in ipairs(parts or {}) do
		local shape = table.find(shapes, p.Shape)
		local x, z = p.X + FAR, p.Z + FAR
		if shape and #out < MOST and x >= 0 and z >= 0 and x <= FAR * 2 and z <= FAR * 2 then
			table.insert(out, string.char(LOW + shape - 1, LOW + p.Level * 4 + p.Turn, LOW + x // WIDE, LOW + x % WIDE, LOW + z // WIDE, LOW + z % WIDE))
		end
	end
	return table.concat(out)
end

function CastleHand.Read(text: any)
	if type(text) ~= "string" or #text % 6 ~= 0 or #text > MOST * 6 then return nil end
	local out = {}
	for i = 1, #text, 6 do
		local s, l, x1, x0, z1, z0 = string.byte(text, i, i + 5)
		local shape = shapes[s - LOW + 1]
		local level, x, z = (l - LOW) // 4, (x1 - LOW) * WIDE + x0 - LOW - FAR, (z1 - LOW) * WIDE + z0 - LOW - FAR
		if not shape or level < 0 or level >= B.Levels or math.abs(x) > FAR or math.abs(z) > FAR then return nil end
		table.insert(out, { Shape = shape, X = x, Z = z, Level = level, Turn = (l - LOW) % 4 })
	end
	return out
end

return CastleHand
