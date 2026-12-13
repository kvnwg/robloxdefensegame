-- PartyService: lobby party pads and run servers (Phase 8).
-- Two modes (RunState.Mode):
--   "Lobby": public servers and Studio. Players gather on workspace.Lobby.Pads. The first player on a
--            pad is the leader: picks party size (1-4), the world (only worlds every member unlocked)
--            and starts. Public servers reserve a server and teleport the party; Studio playtests
--            can't teleport, so the run starts in place (Mode switches to "Run" until ReturnToLobby).
--   "Run":   reserved servers. The party arrives with TeleportData {World, Party, Continue}; the run
--            starts when everyone arrived (or after GameConfig.Lobby.ArrivalTimeout).
-- Pad attributes (read by the client): Leader, Members, MaxSize, World, AllowedMaxWorld, StartAt.
-- Player attributes: PartyPad, InLobby.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Worlds = require(Data:WaitForChild("Worlds"))

local DataService = require(script.Parent.DataService)
local RunManager = require(script.Parent.RunManager)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")
local L = GameConfig.Lobby
local IS_STUDIO = RunService:IsStudio()

local PartyService = {}
local pads = {}      -- [Part] = { Members = {Player}, MaxSize, World, StartAt, Continue }
local padOf = {}     -- [Player] = Part
local inPlaceRun = false

local function isRunServer()
	return game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
end

local function notify(player, text, kind)
	local n = Remotes:FindFirstChild("Notify")
	if n then n:FireClient(player, text, kind or "info") end
end

local function highestWorld(player)
	local d = DataService:GetData(player)
	return d and d.HighestUnlockedWorld or 1
end

-- Spawns: lobby spawn while in the lobby, the map's spawn during a run
local function setSpawns(lobby)
	local lobbySpawn = workspace:FindFirstChild("Lobby") and workspace.Lobby:FindFirstChild("LobbySpawn", true)
	if lobbySpawn then lobbySpawn.Enabled = lobby end
	local map = workspace:FindFirstChild("Map")
	if map then
		for _, d in ipairs(map:GetDescendants()) do
			if d:IsA("SpawnLocation") then d.Enabled = not lobby end
		end
	end
end

local function moveTo(player, part)
	local char = player.Character
	if char and part then char:PivotTo(part.CFrame + Vector3.new(0, 4, 0)) end
end

local function mapSpawn()
	local map = workspace:FindFirstChild("Map")
	return map and (map:FindFirstChild("PlayerSpawn", true))
end

local function setMode(mode)
	RunState:SetAttribute("Mode", mode)
	for _, p in ipairs(Players:GetPlayers()) do p:SetAttribute("InLobby", mode == "Lobby" or nil) end
	setSpawns(mode == "Lobby")
end

-- Pads -----------------------------------------------------------------------

local function publish(pad)
	local st = pads[pad]
	local ids, allowed = {}, math.huge
	for _, p in ipairs(st.Members) do
		table.insert(ids, tostring(p.UserId))
		allowed = math.min(allowed, highestWorld(p))
	end
	if allowed == math.huge then allowed = 1 end
	-- clamp the world to what everyone has unlocked
	local w = Worlds.ById[st.World]
	if not w or w.Order > allowed or not w.Enabled then
		local best = Worlds.List[1]
		for _, cand in ipairs(Worlds.List) do
			if cand.Enabled and cand.Order <= allowed and cand.Order > best.Order then best = cand end
		end
		st.World = best.Id
	end
	pad:SetAttribute("Leader", st.Members[1] and st.Members[1].UserId or 0)
	pad:SetAttribute("Members", table.concat(ids, ","))
	pad:SetAttribute("MaxSize", st.MaxSize)
	pad:SetAttribute("World", st.World)
	pad:SetAttribute("AllowedMaxWorld", allowed)
	pad:SetAttribute("StartAt", st.StartAt)
	pad:SetAttribute("Continue", st.Continue)
	-- billboard
	local label = pad:FindFirstChild("Label")
	local gui = label and label:FindFirstChild("PadGui")
	if gui then
		local leader = st.Members[1]
		local text = leader and ("%s's party  %d/%d\n%s"):format(leader.DisplayName, #st.Members, st.MaxSize, Worlds.ById[st.World].Name)
			or "PARTY PAD\nStep on to lead a run"
		if st.StartAt > 0 then text ..= ("\nStarting in %d"):format(math.max(0, math.ceil(st.StartAt - workspace:GetServerTimeNow()))) end
		gui.Text.Text = text
	end
end

local function makeBillboard(pad)
	local label = pad:FindFirstChild("Label")
	if not label or label:FindFirstChild("PadGui") then return end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PadGui"
	gui.Size = UDim2.fromOffset(240, 90)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 140
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.2
	t.Parent = gui
	gui.Parent = label
end

local function cancelStart(pad)
	local st = pads[pad]
	if st.StartAt > 0 then st.StartAt = 0 end
end

local function leave(player)
	local pad = padOf[player]
	if not pad then return end
	padOf[player] = nil
	player:SetAttribute("PartyPad", nil)
	local st = pads[pad]
	local i = table.find(st.Members, player)
	if i then table.remove(st.Members, i) end
	cancelStart(pad)
	if #st.Members == 0 then
		st.MaxSize, st.Continue = 1, false
	end
	publish(pad)
end

local function join(player, pad)
	local st = pads[pad]
	if #st.Members >= st.MaxSize or st.StartAt > 0 then return false end
	table.insert(st.Members, player)
	padOf[player] = pad
	player:SetAttribute("PartyPad", pad.Name)
	if #st.Members == 1 then st.MaxSize = 1 end
	publish(pad)
	return true
end

local function standingOn(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	for pad in pairs(pads) do
		local rel = pad.CFrame:PointToObjectSpace(root.Position)
		if math.abs(rel.X) <= pad.Size.X / 2 and math.abs(rel.Z) <= pad.Size.Z / 2
			and rel.Y >= 0 and rel.Y <= L.PadHeight then
			return pad
		end
	end
	return nil
end

-- Starting a run -------------------------------------------------------------

local function startInPlace(st)
	inPlaceRun = true
	setMode("Run")
	local spawnPart = mapSpawn()
	for _, p in ipairs(Players:GetPlayers()) do moveTo(p, spawnPart) end
	RunManager:StartRun({ World = st.World, Continue = st.Continue, PartySize = #st.Members, Leader = st.Members[1] and st.Members[1].UserId or nil })
end

-- Studio "Start Solo" shortcut: same in-place start as a pad (Mode Run, players moved to the map).
function PartyService:StartSoloInPlace(player, opts)
	opts = type(opts) == "table" and opts or {}
	startInPlace({ World = opts.World, Continue = opts.Continue, Members = { player } })
end

local function teleportParty(pad, st)
	local members = table.clone(st.Members)
	local ok, err = pcall(function()
		local code = TeleportService:ReserveServer(game.PlaceId)
		local options = Instance.new("TeleportOptions")
		options.ReservedServerAccessCode = code
		local ids = {}
		for _, p in ipairs(members) do table.insert(ids, p.UserId) end
		options:SetTeleportData({ World = st.World, Party = ids, Continue = st.Continue == true })
		TeleportService:TeleportAsync(game.PlaceId, members, options)
	end)
	if not ok then
		warn("[PartyService] Teleport failed: " .. tostring(err))
		for _, p in ipairs(members) do notify(p, "Teleport failed, try again", "error") end
		st.StartAt = 0
		publish(pad)
	end
end

local function launch(pad)
	local st = pads[pad]
	st.StartAt = 0
	if #st.Members == 0 then publish(pad) return end
	if IS_STUDIO then
		local snapshot = { World = st.World, Continue = st.Continue, Members = table.clone(st.Members) }
		for _, p in ipairs(table.clone(st.Members)) do leave(p) end
		startInPlace(snapshot)
	else
		publish(pad)
		teleportParty(pad, st)
	end
end

function PartyService:Request(player, action, arg)
	local pad = padOf[player]
	if not pad then return end
	local st = pads[pad]
	if st.Members[1] ~= player then return end -- leader only
	if action == "SetSize" then
		local n = math.clamp(math.floor(tonumber(arg) or 1), 1, L.MaxPartySize)
		if n < #st.Members then return end
		st.MaxSize = n
	elseif action == "SetWorld" then
		local w = type(arg) == "string" and Worlds.ById[arg]
		if not w or not w.Enabled then return end
		st.World = w.Id
	elseif action == "SetContinue" then
		st.Continue = arg == true
	elseif action == "Start" then
		if st.StartAt > 0 then return end
		st.StartAt = workspace:GetServerTimeNow() + L.StartCountdown
	elseif action == "Cancel" then
		cancelStart(pad)
	end
	publish(pad)
end

-- Lobby portals (LobbyService): put the player on an empty pad as its leader with that world picked.
-- Returns ok, message.
function PartyService:JoinFreePad(player, worldId)
	if RunState:GetAttribute("Mode") ~= "Lobby" then return false, "Not in the lobby" end
	local w = type(worldId) == "string" and Worlds.ById[worldId]
	if not w or not w.Enabled then return false, "Unknown world" end
	if w.Order > highestWorld(player) then return false, "World locked" end
	if padOf[player] then leave(player) end
	local best, bestName
	for pad, st in pairs(pads) do
		if #st.Members == 0 and st.StartAt == 0 and (not bestName or pad.Name < bestName) then
			best, bestName = pad, pad.Name
		end
	end
	if not best then return false, "All party pads are busy" end
	moveTo(player, best)
	if not join(player, best) then return false, "Pad is busy" end
	pads[best].World = w.Id
	publish(best)
	return true, "Party pad ready: press START"
end

-- Return to the lobby after a run
function PartyService:ReturnToLobby(players)
	local state = RunState:GetAttribute("State")
	if state ~= "GameOver" and state ~= "Cleared" then return end
	if RunState:GetAttribute("Mode") == "Run" and not inPlaceRun then
		pcall(function() TeleportService:TeleportAsync(game.PlaceId, players) end)
		return
	end
	-- Studio in-place run: back to the lobby island
	inPlaceRun = false
	RunManager:StopToIdle()
	setMode("Lobby")
	local lobbySpawn = workspace:FindFirstChild("Lobby") and workspace.Lobby:FindFirstChild("LobbySpawn", true)
	for _, p in ipairs(Players:GetPlayers()) do moveTo(p, lobbySpawn) end
end

-- Run servers ------------------------------------------------------------------

local function runServerMain()
	setMode("Run")
	local lobby = workspace:FindFirstChild("Lobby")
	if lobby then lobby:Destroy() end
	local expected, info = nil, nil
	local function onJoin(player)
		local jd = player:GetJoinData()
		local td = jd and jd.TeleportData
		if type(td) == "table" and not info then
			info = td
			expected = type(td.Party) == "table" and #td.Party or 1
		end
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, p in ipairs(Players:GetPlayers()) do onJoin(p) end
	local t0 = os.clock()
	while os.clock() - t0 < L.ArrivalTimeout do
		if expected and #Players:GetPlayers() >= expected then
			-- wait for profiles so unlocked worlds are known
			local ready = true
			for _, p in ipairs(Players:GetPlayers()) do if not DataService:GetData(p) then ready = false end end
			if ready then break end
		end
		task.wait(0.5)
	end
	while #Players:GetPlayers() == 0 do task.wait(0.5) end
	info = info or {}
	local leaderId = type(info.Party) == "table" and tonumber(info.Party[1]) or nil
	RunManager:StartRun({ World = info.World, Continue = info.Continue == true, PartySize = expected or 1, Leader = leaderId })
end

function PartyService:Init()
	RunState:SetAttribute("Mode", "Lobby")
	Remotes.PartyRequest.OnServerEvent:Connect(function(player, action, arg)
		if type(action) ~= "string" then return end
		self:Request(player, action, arg)
	end)
	Players.PlayerRemoving:Connect(leave)
	Players.PlayerAdded:Connect(function(p)
		p:SetAttribute("InLobby", RunState:GetAttribute("Mode") == "Lobby" or nil)
	end)
	for _, p in ipairs(Players:GetPlayers()) do p:SetAttribute("InLobby", true) end

	if isRunServer() then
		task.spawn(runServerMain)
		return
	end

	setMode("Lobby")
	local folder = workspace:WaitForChild("Lobby", 10)
	folder = folder and folder:FindFirstChild("Pads")
	if not folder then warn("[PartyService] workspace.Lobby.Pads missing") return end
	for _, pad in ipairs(folder:GetChildren()) do
		if pad:IsA("BasePart") and pad.Name:match("^Pad%d+$") then
			pads[pad] = { Members = {}, MaxSize = 1, World = Worlds.List[1].Id, StartAt = 0, Continue = false }
			makeBillboard(pad)
			publish(pad)
		end
	end
	DataService.ProfileLoaded.Event:Connect(function(p)
		if padOf[p] then publish(padOf[p]) end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			if RunState:GetAttribute("Mode") == "Lobby" then
				for _, p in ipairs(Players:GetPlayers()) do
					local on = standingOn(p)
					if padOf[p] and on ~= padOf[p] then leave(p) end
					if on and not padOf[p] then join(p, on) end
				end
				local now = workspace:GetServerTimeNow()
				for pad, st in pairs(pads) do
					if st.StartAt > 0 then
						if now >= st.StartAt then launch(pad) else publish(pad) end
					end
				end
			end
		end
	end)
end

return PartyService
