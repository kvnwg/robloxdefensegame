-- PullCode: a rarest pull as one whole number for the lobby leaderboard (an OrderedDataStore holds only numbers):
-- floor(log10(N) * 1000) * 1000 + a number made from the item's Id. So it sorts by odds, and Decode finds the item again
-- by its odds and its Id, not by its place in a list: items may join or leave the game.
-- Rows written before 2026-12-31 end in the item's place in that day's list (at most 206), below every Id number: they,
-- and rows of items that left the game, show their odds without a name, never a wrong one. A row is written anew the next
-- time its player joins.
local PullCode = {}

local FIRST, CODES = 300, 700 -- Id numbers are 300 to 999

local function oddsKey(n: number): number
	return math.floor(math.log10(n) * 1000)
end

-- the same on every server
function PullCode.IdCode(id: string): number
	local h = 7
	for i = 1, #id do h = (h * 31 + string.byte(id, i)) % 1000003 end
	return FIRST + h % CODES
end

-- 0: no pull yet
function PullCode.Encode(id: string?, n: number?): number
	local odds = tonumber(n) or 0
	if odds < 1 then return 0 end
	return oddsKey(odds) * 1000 + (type(id) == "string" and id ~= "" and PullCode.IdCode(id) or 0)
end

-- the item among items (or nil), and its "1 in N" (two figures of it when the item isn't known)
function PullCode.Decode(value: number, items)
	local key, code = math.floor(value / 1000), value % 1000
	for _, item in ipairs(items) do
		if oddsKey(item.Chance) == key and PullCode.IdCode(item.Id) == code then return item, item.Chance end
	end
	local n = 10 ^ ((key + 0.5) / 1000)
	local step = 10 ^ (math.floor(math.log10(n)) - 1)
	return nil, math.max(1, math.floor(n / step + 0.5) * step)
end

return PullCode
