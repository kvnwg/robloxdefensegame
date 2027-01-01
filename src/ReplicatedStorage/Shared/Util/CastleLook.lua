-- CastleLook: the LOOK button of the castle's build screen (docs/design-review/castle/look-button/NOTE.md): how far a tap reaches and
-- what each part wears after it. Plain maths, no Instances; the same on the build screen (it shows at once) and on the server
-- (Services.CastleService:Look, which decides). A part's look = Style (Util.CastleStyle), Roof (Data.CastleParts Build.Roofs) and
-- Trim (Util.CastleTrim). It never changes strength.
--   change = { Style?, Top?, Paint?, Flag?, Sign? }, one or more of them: walls, what is on top, the colour of the roof, of the banners,
--       the sign on them (names of Data.CastleTrims). A rolled structure's look as Style brings all that it wears
--   Read(want, found) -> change       what a client asked for, only what this player may wear (found = their Index)
--   Reaches(ix, id, may?) -> { { Reach, Ids } }     how far it can reach from this part, no two the same: "One", "Row" = parts of its kind
--       that touch, side by side or on top of each other, "Kind" = all of its kind, "All". ix = CastleGraph.Index; may(id) = may it be changed?
--   Group(ix, id, reach, may?) -> { id }      one of them (a reach that is the same as a shorter one: that one)
--   Name(shape, reach, n) -> "THIS TOWER", "THIS ROW", "ALL TOWERS", "EVERYTHING"
--   Wear(part, change, kin, fight?) -> { Style, Roof, Trim } or nil: nothing changes. kin = it is of the kind of the part that was tapped:
--       then a roof or battlements can take each other's place, else each keeps the one it has. Not in a fight (ways go over battlements)
--   Change(ix, id, reach, change, may?, fight?) -> { { Id, Style, Roof, Trim } }        all that changes
--   Roofed(shape) -> can it have a roof?      Hangs(shape) -> has it room for banners or a flag?
--   New(last, shape) -> Style, Roof, Trim     what a new part of that shape looks like: last = { Style, Roof, Trim } that was picked last
--   Learn(last, change) -> last               ... with one more change
local Shared = script.Parent.Parent
local B = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts")).Build
local Tops = require(Shared.Data:WaitForChild("CastleTrims")).Tops
local Graph = require(script.Parent:WaitForChild("CastleGraph"))
local Style = require(script.Parent:WaitForChild("CastleStyle"))
local Trim = require(script.Parent:WaitForChild("CastleTrim"))

local CastleLook = {}

local KINDS = {
	Wall = "WALL", SlantWall = "WALL", TowerRound = "TOWER", TowerSquare = "TOWER", Room = "ROOM", Gate = "GATE", Bridge = "BRIDGE", Stairs = "STAIRS",
}
local function kindOf(shape) return KINDS[shape] or shape end

function CastleLook.Roofed(shape: string): boolean
	local S = B.Shapes[shape]
	return S ~= nil and (S.Body == "Hollow" or S.Body == "Round") and not S.Gate
end

function CastleLook.Hangs(shape: string): boolean
	local S = B.Shapes[shape]
	return S ~= nil and S.Body ~= "Arch" and S.Body ~= "Stairs"
end

function CastleLook.Read(want, found)
	local out = {}
	if type(want) ~= "table" then return out end
	if Style.May(found, want.Style) then out.Style = want.Style end
	for k, field in ipairs({ "Top", "Paint", "Flag", "Sign" }) do
		local v = want[field]
		if type(v) == "string" and v ~= "" and #v <= 40 then
			local text = ("/"):rep(k - 1) .. v
			if Trim.Read(text)[field] == v and Trim.May(found, text) then out[field] = v end
		end
	end
	return out
end

local function always() return true end
local function row(ix, id, may)
	local kind = kindOf(ix.Parts[id].Shape)
	local seen, list = { [id] = true }, { id }
	local function add(i)
		local p = not seen[i] and ix.Parts[i]
		if p and kindOf(p.Shape) == kind and may(i) then
			seen[i] = true
			table.insert(list, i)
		end
	end
	for _, i in list do -- (it grows while one goes through it)
		local p = ix.Parts[i]
		for _, t in ipairs(Graph.Touching(ix, p)) do add(t.Id) end
		for j in pairs((Graph.Below(ix, p))) do add(j) end
		local over = table.clone(p)
		over.Level += 2 -- (what lies on it is what lies right under a part two storeys up)
		for j in pairs((Graph.Below(ix, over))) do add(j) end
	end
	return list
end

function CastleLook.Reaches(ix, id: number, may)
	may = may or always
	local kind, alike, all = kindOf(ix.Parts[id].Shape), {}, {}
	for i, p in pairs(ix.Parts) do
		if i == id or may(i) then
			table.insert(all, i)
			if kindOf(p.Shape) == kind then table.insert(alike, i) end
		end
	end
	local out = { { Reach = "One", Ids = { id } } }
	for _, e in ipairs({ { "Row", row(ix, id, may) }, { "Kind", alike }, { "All", all } }) do
		if #e[2] > #out[#out].Ids then
			table.sort(e[2])
			table.insert(out, { Reach = e[1], Ids = e[2] })
		end
	end
	return out
end

local ORDER = { One = 1, Row = 2, Kind = 3, All = 4 }
function CastleLook.Group(ix, id: number, reach: any, may)
	local best
	for _, e in ipairs(CastleLook.Reaches(ix, id, may)) do
		if ORDER[e.Reach] <= (ORDER[reach] or 1) then best = e.Ids end
	end
	return best
end

function CastleLook.Name(shape: string, reach: string): string
	local kind = kindOf(shape)
	if reach == "Row" then return "THIS ROW" end
	if reach == "Kind" then return "ALL " .. kind .. (kind:sub(-1) == "S" and "" or "S") end
	return reach == "All" and "EVERYTHING" or (kind == "STAIRS" and "THESE " or "THIS ") .. kind
end

function CastleLook.Wear(part, change, kin: boolean, fight: boolean?)
	local style, roof, trim = change.Style or part.Style, part.Roof or B.Roofs[1], part.Trim
	if change.Style and not Style.Free(change.Style) then trim = nil end -- (all of that structure's look)
	local to = { Paint = change.Paint, Flag = change.Flag, Sign = change.Sign }
	if not CastleLook.Roofed(part.Shape) then to.Paint = nil end
	local top = change.Top and Tops[change.Top]
	if top then
		local pointed = CastleLook.Roofed(part.Shape) and roof == "Pointed"
		if (top.Kind == "Roof") ~= pointed and kin and not fight and CastleLook.Roofed(part.Shape) then
			pointed = not pointed
			roof = pointed and "Pointed" or B.Roofs[1]
		end
		if (top.Kind == "Roof") == pointed then to.Top = change.Top end
	end
	if to.Top or to.Paint or to.Flag or to.Sign then trim = Trim.Set(style, trim, to) end
	if style == part.Style and roof == (part.Roof or B.Roofs[1]) and trim == part.Trim then return nil end
	return { Style = style, Roof = roof, Trim = trim }
end

-- (battlements and roofs are kept apart: Teeth is for what has none)
function CastleLook.New(last, shape: string)
	local trim = last.Trim
	if last.Teeth and not (last.Roof == "Pointed" and CastleLook.Roofed(shape)) then trim = Trim.Set(last.Style, trim, { Top = last.Teeth }) end
	return last.Style, last.Roof, trim
end
function CastleLook.Learn(last, change)
	local to = CastleLook.Wear({ Shape = "TowerSquare", Style = last.Style, Roof = last.Roof, Trim = last.Trim }, change, true) or table.clone(last)
	to.Teeth = last.Teeth
	if change.Style and not Style.Free(change.Style) then to.Teeth = nil end
	if change.Top and Tops[change.Top].Kind == "Teeth" then to.Teeth = change.Top end
	return to
end

function CastleLook.Change(ix, id: number, reach: any, change, may, fight: boolean?)
	local list = {}
	local kind = kindOf(ix.Parts[id].Shape)
	for _, i in ipairs(CastleLook.Group(ix, id, reach, may)) do
		local to = CastleLook.Wear(ix.Parts[i], change, kindOf(ix.Parts[i].Shape) == kind, fight)
		if to then
			to.Id = i
			table.insert(list, to)
		end
	end
	return list
end

return CastleLook
