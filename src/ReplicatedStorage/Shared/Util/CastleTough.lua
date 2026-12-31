-- CastleTough: what a rolled structure is worth to the castle (GameConfig.Castle; user, 2026-12-31: "with the stuctures u get"): the
-- best one of the run is how tough the whole castle is. Server (CastleService) and client (the numbers on screen) read it here.
--   Of(item, mutation, trait) -> what a wall takes if this is the best roll (rarer, mutated and sturdier ones: more)
--   Write(item, mutation, trait) -> "ItemId|Mutation|Trait" (RunState CastleToughFrom, CastleNextFrom)      Read(that) -> item or nil, mutation, trait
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

return CastleTough
