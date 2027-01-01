-- CastleTough: what a rolled structure is worth to the castle (GameConfig.Castle; user, 2026-12-31: "with the stuctures u get"): the
-- best one of the run is how tough the whole castle is. Server (CastleService) and client (the numbers on screen) read it here.
--   Of(item, mutation, trait) -> what a wall takes if this is the best roll (rarer, mutated and sturdier ones: more)
--   Write(item, mutation, trait) -> "ItemId|Mutation|Trait" (RunState CastleToughFrom, CastleNextFrom)      Read(that) -> item or nil, mutation, trait
--   Says(item, mutation or trait) -> "+30% castle toughness": what a mutation or trait does on a structure that is a special room (or isn't placed any
--       more); nil on everything else
--   On() -> is the castle on?      Replaced(item) -> is it one of today's walls, barricades, rooms and platforms, which aren't placed any more?
--       (the special rooms that are in the game are: Util.RoomRules)
local Util = script.Parent
local GameConfig = require(Util.Parent:WaitForChild("Data"):WaitForChild("GameConfig"))
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local ItemStats = require(Util:WaitForChild("ItemStats"))
local State = require(Util:WaitForChild("CastleState"))
local Rooms = require(Util:WaitForChild("RoomRules"))

local CastleTough = {}

function CastleTough.On(): boolean return GameConfig.Castle.On == true end

function CastleTough.Of(item, mutation: string?, trait: string?): number
	local mult = ItemStats.Compute({ Category = "Structure", Stats = { Health = 1 } }, mutation, trait).Health
	return State.ToughOf(item.Chance, mult)
end

function CastleTough.Write(item, mutation: string?, trait: string?): string
	return ("%s|%s|%s"):format(item.Id, mutation or "", trait or "")
end

function CastleTough.Read(from: string?)
	local id, mutation, trait = string.match(from or "", "^([^|]*)|([^|]*)|([^|]*)$")
	local item = id and ItemCatalog.Get(id)
	if not item then return nil end
	return item, mutation ~= "" and mutation or nil, trait ~= "" and trait or nil
end

function CastleTough.Replaced(item): boolean
	return GameConfig.Castle.On == true and item ~= nil and item.Category == "Structure" and GameConfig.Castle.Replaces[item.Kind] == true and Rooms.Of(item) == nil
end

function CastleTough.Says(item, what): string?
	if GameConfig.Castle.On ~= true or not item or not what or not (Rooms.Of(item) or CastleTough.Replaced(item)) then return nil end
	local mult = what.Multiplier or (what.Modifiers or {}).Health or 1
	if mult == 1 then return nil end
	return what.Multiplier and ("x%s castle toughness"):format(tostring(mult)) or ("+%d%% castle toughness"):format(math.floor((mult - 1) * 100 + 0.5))
end

return CastleTough
