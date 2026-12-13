-- RateLimit: RateLimit(player, key, gap) -> true if allowed (at most one call per gap seconds per player and key).
local Players = game:GetService("Players")
local last = {}
Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
return function(player, key, gap)
	local t = os.clock()
	local m = last[player]
	if not m then m = {} last[player] = m end
	if m[key] and t - m[key] < gap then return false end
	m[key] = t
	return true
end
