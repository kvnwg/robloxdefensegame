-- Stats: a tiny event hub with no dependencies, so any service can report progress without require
-- cycles. ProgressService listens and turns the events into daily quest / achievement progress.
--   Stats.Add(player, key, value?)   value defaults to 1. Keys (see Data.Quests):
--     Kills (by your turrets / weapons), BossKills, Rolls, RolledTier (value = Rarities Order of an item roll),
--     Wave (value = wave just passed), TurretsPlaced, StructuresPlaced, Coins (value = Coins earned),
--     WorldCleared (value = world order), Rebirth.
--   Stats.On(fn(player, key, value))
local Stats = {}
local listeners = {}

function Stats.On(fn)
	table.insert(listeners, fn)
end

function Stats.Add(player, key, value)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or type(key) ~= "string" then return end
	value = tonumber(value) or 1
	if value ~= value then return end
	for _, fn in ipairs(listeners) do
		local ok, err = pcall(fn, player, key, value)
		if not ok then warn("[Stats] " .. tostring(err)) end
	end
end

return Stats
