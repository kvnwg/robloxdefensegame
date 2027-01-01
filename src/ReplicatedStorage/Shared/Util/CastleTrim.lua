-- CastleTrim: what a castle part wears besides its walls (Data.CastleTrims): what is on top, the roof's colour, the colour of its banners
-- and the sign on them. A part keeps only what its player chose, as a short text: "top/roof colour/banner colour/sign", a blank = as
-- the look it wears has it (Util.CastleStyle), nil = nothing chosen. Looks never change strength. Plain maths, no Instances.
--   Read(text) -> { Top, Paint, Flag, Sign }      only words that are known
--   Set(style, text, { Top, Paint, Flag, Sign }) -> text or nil      with these changed ("" = the look's own again)
--   Clean(text) -> text or nil                     what a saved text is worth now
--   Of(style, text) -> what it is drawn with: { Teeth, Roof = names of Data Tops, Paint, Flag = dyes, Sign = name or nil (no banners),
--       Full = the player chose it (or wears a rolled look without stonework of its own): banners wherever there is room, Own = what the baked looks have }
--   SignName(sign) -> what the screen calls it (its picture: Data.CastleTrims Art)
--   Free(top), Free(sign)      is it everybody's?      May(found, text) -> may that player wear it?
--   Allowed(found, text) -> text or nil            only what of it that player may wear
--   Tops(found) -> { name }, Signs(found) -> { name }     what that player can choose from (found = the player's Index)
local Shared = script.Parent.Parent
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleTrims"))
local Style = require(script.Parent:WaitForChild("CastleStyle"))

local CastleTrim = { None = "None" }

local FIELDS = { "Top", "Paint", "Flag", "Sign" }
local has = {
	Top = function(v) return Data.Tops[v] ~= nil end,
	Paint = function(v) return Data.Dyes[v] ~= nil end,
	Flag = function(v) return Data.Dyes[v] ~= nil end,
	Sign = function(v) return v == CastleTrim.None or Data.Signs[v] ~= nil or Data.Outfits[v] ~= nil end,
}

function CastleTrim.Read(text: any)
	local out = {}
	if type(text) ~= "string" or #text > 120 then return out end
	for k, v in ipairs(string.split(text, "/")) do
		local field = FIELDS[k]
		if field and v ~= "" and has[field](v) then out[field] = v end
	end
	return out
end
local function write(t): string?
	local list, any = {}, false
	for k, field in ipairs(FIELDS) do
		list[k] = t[field] or ""
		any = any or list[k] ~= ""
	end
	return any and (table.concat(list, "/"):gsub("/+$", "")) or nil
end
function CastleTrim.Clean(text: any): string? return write(CastleTrim.Read(text)) end

-- what a look has by itself
local function base(style: string?)
	local own = Data.Own[Style.Near(style)]
	return own, style and Data.Outfits[style] or nil
end

function CastleTrim.Set(style: string?, text: string?, change): string?
	local t = CastleTrim.Read(text)
	local own, outfit = base(style)
	for _, field in ipairs(FIELDS) do
		local v = change[field]
		if v == "" then t[field] = nil elseif v ~= nil and has[field](v) then t[field] = v end
	end
	-- (what looks the same is written the same. Not so with banners: chosen, they hang wherever there is room)
	if t.Paint == (outfit and outfit.Paint or own.Paint) then t.Paint = nil end
	return write(t)
end

local drawn = {}
function CastleTrim.Of(style: string?, text: string?)
	local key = (style or "") .. "|" .. (text or "")
	local r = drawn[key]
	if r then return r end
	local t = CastleTrim.Read(text)
	local own, outfit = base(style)
	local o = outfit or own
	local top = t.Top and Data.Tops[t.Top]
	local sign = t.Sign or outfit and style or own.Sign
	r = {
		Teeth = top and top.Kind == "Teeth" and t.Top or o.Teeth or own.Teeth,
		Roof = top and top.Kind == "Roof" and t.Top or o.Roof or own.Roof,
		Paint = t.Paint or o.Paint, Flag = t.Flag or o.Flag,
		Sign = sign ~= CastleTrim.None and sign or nil,
		Full = t.Flag ~= nil or t.Sign ~= nil or outfit ~= nil and Style.Drawn(style) ~= style, Own = own,
	}
	drawn[key] = r
	return r
end

function CastleTrim.SignName(sign: string): string
	return sign == CastleTrim.None and "NO BANNERS" or Data.Signs[sign] and sign:upper() or Data.Outfits[sign].SignName
end

---------------------------------------------------------------- whose is it?
local function worn(found, top: string): boolean -- by a structure that player has rolled
	for id, o in pairs(Data.Outfits) do if (o.Teeth == top or o.Roof == top) and Style.May(found, id) then return true end end
	return false
end
function CastleTrim.Free(name: string): boolean
	return Data.Tops[name] ~= nil and Data.Tops[name].Free == true or Data.Signs[name] ~= nil or name == CastleTrim.None
end
function CastleTrim.May(found, text: any): boolean
	local t = CastleTrim.Read(text)
	if t.Top and not CastleTrim.Free(t.Top) and not worn(found, t.Top) then return false end
	return t.Sign == nil or CastleTrim.Free(t.Sign) or Style.May(found, t.Sign)
end
function CastleTrim.Allowed(found, text: any): string?
	local t = CastleTrim.Read(text)
	for _, field in ipairs(FIELDS) do
		local v = t[field]
		if v then
			t[field] = nil
			if CastleTrim.May(found, write({ [field] = v })) then t[field] = v end
		end
	end
	return write(t)
end
function CastleTrim.Tops(found): { string }
	local list = {}
	for _, top in ipairs(Data.TopOrder) do if CastleTrim.Free(top) or worn(found, top) then table.insert(list, top) end end
	return list
end
function CastleTrim.Signs(found): { string }
	local list = table.clone(Data.SignOrder)
	for _, id in ipairs(Style.Owned(found)) do if Data.Outfits[id] then table.insert(list, id) end end
	return list
end

return CastleTrim
