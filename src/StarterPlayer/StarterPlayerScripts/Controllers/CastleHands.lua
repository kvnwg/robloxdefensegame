-- CastleHands: two who build at once see what the other is about to build (helper of CastleBuildController, no Start; castle step 2,
-- docs/design-review/castle/BUILD.md part G). What is in your hand goes to the server (Remotes.CastleHand), which writes it on you
-- as the attribute CastleHand (Util.CastleHand); while your own screen is open the others' show: fainter than your own, in a colour for
-- each player, with their name over it.
--   Mine(key, get)     every frame while the screen is open: get() -> { { Shape, X, Z, Level, Turn, Style, Roof, Trim } } or nil, asked when key changes
--   Step(onScreen) -> { { Point, Text, Color } }     before CastleGhost.Step: draws the others'; the names for ui.Names.
--                      onScreen(Vector3) -> Vector2, seen
--   Color(player) -> Color3     that player's colour: the same on every screen
--   Clear()            the screen is closed: the others' go, and nobody sees yours any more
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Shared = RS:WaitForChild("Shared")
local BUILD = require(Shared:WaitForChild("Data"):WaitForChild("CastleBuild"))
local CastleHand = require(Shared:WaitForChild("Util"):WaitForChild("CastleHand"))
local UIKit = require(script.Parent.UIKit)
local Ghost = require(script.Parent.CastleGhost)

local CastleHands = {}
local H = BUILD.Hands
local player = Players.LocalPlayer
local COLORS = { UIKit.T.Color.Blue, UIKit.T.Color.Violet, UIKit.Orange, UIKit.Pink } -- (pink last: it is near the red of what can't go there)

local told, asked, due = "", nil, 0 -- what the server has, the key it is of, when the next may go
local drawn = {} -- [UserId] = the text and the colour it is drawn in

local function tell(text)
	if text == told then return end
	local remote = RS:FindFirstChild("Remotes") and RS.Remotes:FindFirstChild("CastleHand")
	if not remote then return end
	told, due = text, os.clock() + H.Every
	remote:FireServer(text)
end

local function others()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.UserId ~= player.UserId then table.insert(list, p) end end
	return list
end

function CastleHands.Color(who)
	local ids = {}
	for _, p in ipairs(Players:GetPlayers()) do table.insert(ids, p.UserId) end
	table.sort(ids)
	return COLORS[((table.find(ids, who.UserId) or 1) - 1) % #COLORS + 1]
end

function CastleHands.Mine(key, get)
	if key == asked or os.clock() < due or #others() == 0 then return end
	asked = key
	tell(CastleHand.Write(get()))
end

function CastleHands.Step(onScreen)
	local names, seen = {}, {}
	for _, p in ipairs(others()) do
		local text = p:GetAttribute("CastleHand") or ""
		if text ~= "" then
			seen[p.UserId] = true
			local color = CastleHands.Color(p)
			local key = text .. color:ToHex()
			if drawn[p.UserId] ~= key then
				drawn[p.UserId] = key
				Ghost.Other(p.UserId, color, CastleHand.Read(text))
			end
			local at = Ghost.OtherAt(p.UserId)
			if at then
				local point, on = onScreen(at)
				if on then table.insert(names, { Point = point, Text = p.DisplayName or p.Name, Color = color }) end
			end
		end
	end
	for id in pairs(drawn) do
		if not seen[id] then
			drawn[id] = nil
			Ghost.Other(id, nil, nil)
		end
	end
	return names
end

function CastleHands.Clear()
	for id in pairs(drawn) do Ghost.Other(id, nil, nil) end
	table.clear(drawn)
	asked = nil
	tell("")
end

return CastleHands
