-- LobbyService: requests from the lobby hub (Remotes.LobbyRequest, RemoteFunction).
--   "GoToPad", worldId -> ok, message: a world portal's GO button puts the player on a free party pad
--   as leader with that world picked (PartyService:JoinFreePad checks the world is unlocked).
-- Everything else in the lobby (dice shop cards, museum, portal art, leaderboard screens) is client-side
-- and uses the existing remotes (ShopRequest for dice).

local RS = game:GetService("ReplicatedStorage")

local RateLimit = require(script.Parent.RateLimit)

local LobbyService = {}

function LobbyService:Request(player, action, arg)
	if type(action) ~= "string" then return false, "Bad request" end
	if not RateLimit(player, "LobbyRequest", 0.5) then return false, "Slow down" end
	if action == "GoToPad" then
		return require(script.Parent.PartyService):JoinFreePad(player, arg)
	end
	return false, "Unknown action"
end

function LobbyService:Init()
	local remote = RS:WaitForChild("Remotes"):WaitForChild("LobbyRequest")
	remote.OnServerInvoke = function(player, action, arg)
		local ok, a, b = pcall(self.Request, self, player, action, arg)
		if not ok then
			warn("[LobbyService] " .. tostring(a))
			return false, "Something went wrong"
		end
		return a, b
	end
end

return LobbyService
