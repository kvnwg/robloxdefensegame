-- AdminAuth (D32): who may use the admin panel. Everyone in a Studio playtest; in a live server the game's owner (the
-- user who owns the game, or members of the owning group at Data.Admin.GroupRank or above) and the user ids in
-- Data.Admin.UserIds. No other services: AdminService, PartyService and RunManager all ask it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local Admin = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Admin"))

local AdminAuth = {}
local cache = {} -- [Player] = boolean (only answers that didn't fail)

function AdminAuth.IsAdmin(player): boolean
	if typeof(player) ~= "Instance" or not player:IsA("Player") then return false end
	if cache[player] ~= nil then return cache[player] end
	local ok, known = false, true
	if RunService:IsStudio() and Admin.Studio ~= false then
		ok = true
	elseif table.find(Admin.UserIds or {}, player.UserId) then
		ok = true
	elseif game.CreatorType == Enum.CreatorType.User then
		ok = game.CreatorId ~= 0 and player.UserId == game.CreatorId
	elseif game.CreatorType == Enum.CreatorType.Group then
		local s, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
		known = s
		ok = s and type(rank) == "number" and rank >= (Admin.GroupRank or 255)
	end
	if known then cache[player] = ok end
	return ok
end

Players.PlayerRemoving:Connect(function(p) cache[p] = nil end)

return AdminAuth
