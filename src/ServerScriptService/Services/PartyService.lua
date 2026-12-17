-- PartyService: lobby PLAY menu parties and run servers (Phase 8; pads replaced by the PLAY menu).
-- Two modes (RunState.Mode):
--   "Lobby": public servers and Studio. From the PLAY menu a player starts a solo run, or creates a
--            party (leader picks size 2-4 and the world: only worlds every member unlocked) that other
--            players in the server join from the menu's list. Public servers reserve a server and
--            teleport the party; Studio playtests can't teleport, so the run starts in place (Mode
--            switches to "Run" until ReturnToLobby).
--   "Run":   reserved servers. The party arrives with TeleportData {World, Party, Continue}; the run
--            starts when everyone arrived (or after GameConfig.Lobby.ArrivalTimeout).
-- Remotes.PartyRequest (RemoteEvent) actions: "Solo" {World, Continue}, "Create" {World, MaxSize},
-- "Join" partyId, "Leave"; leader only: "SetSize" n, "SetWorld" id, "Start", "Cancel".
-- Parties are replicated as ReplicatedStorage.Parties.<id> (Configuration) with attributes
-- Leader, Members ("uid,uid"), MaxSize, World, AllowedMaxWorld, StartAt.
-- Player attributes: PartyId, InLobby.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Worlds = require(Data:WaitForChild("Worlds"))
local LobbyData = require(Data:WaitForChild("Lobby"))

local DataService = require(script.Parent.DataService)
local RunManager = require(script.Parent.RunManager)
local RateLimit = require(script.Parent.RateLimit)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")
local L = GameConfig.Lobby
local IS_STUDIO = RunService:IsStudio()

local PartyService = {}
local parties = {}   -- [id] = { Id, Members = {Player}, MaxSize, World, StartAt, Obj }
local partyOf = {}   -- [Player] = id
local nextId = 0
local folder        -- ReplicatedStorage.Parties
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

-- Parties -------------------------------------------------------------------

local function allowedFor(members)
	local allowed = math.huge
	for _, p in ipairs(members) do allowed = math.min(allowed, highestWorld(p)) end
	return allowed == math.huge and 1 or allowed
end

-- a world can be started: enabled and not COMING SOON (Data.Lobby.ComingSoon)
local function playable(w)
	return w ~= nil and w.Enabled == true and not (LobbyData.ComingSoon and LobbyData.ComingSoon[w.Id])
end

-- clamp a world id to the highest playable world <= allowed
local function clampWorld(worldId, allowed)
	local w = Worlds.ById[worldId]
	if playable(w) and w.Order <= allowed then return w.Id end
	local best = Worlds.List[1]
	for _, cand in ipairs(Worlds.List) do
		if playable(cand) and cand.Order <= allowed and cand.Order > best.Order then best = cand end
	end
	return best.Id
end

local function publish(st)
	local ids = {}
	for _, p in ipairs(st.Members) do table.insert(ids, tostring(p.UserId)) end
	local allowed = allowedFor(st.Members)
	st.World = clampWorld(st.World, allowed)
	local o = st.Obj
	o:SetAttribute("Leader", st.Members[1] and st.Members[1].UserId or 0)
	o:SetAttribute("Members", table.concat(ids, ","))
	o:SetAttribute("MaxSize", st.MaxSize)
	o:SetAttribute("World", st.World)
	o:SetAttribute("AllowedMaxWorld", allowed)
	o:SetAttribute("StartAt", st.StartAt)
end

local function disband(st)
	parties[st.Id] = nil
	for _, p in ipairs(st.Members) do
		partyOf[p] = nil
		p:SetAttribute("PartyId", nil)
	end
	st.Obj:Destroy()
end

local function leave(player)
	local id = partyOf[player]
	if not id then return end
	local st = parties[id]
	partyOf[player] = nil
	player:SetAttribute("PartyId", nil)
	if not st then return end
	local i = table.find(st.Members, player)
	if i then table.remove(st.Members, i) end
	st.StartAt = 0
	if #st.Members == 0 then disband(st) else publish(st) end
end

local function create(player, worldId, maxSize)
	leave(player)
	nextId += 1
	local id = tostring(nextId)
	local obj = Instance.new("Configuration")
	obj.Name = id
	local st = {
		Id = id, Members = { player }, StartAt = 0, Obj = obj,
		MaxSize = math.clamp(math.floor(tonumber(maxSize) or 2), 2, L.MaxPartySize),
		World = clampWorld(worldId, highestWorld(player)),
	}
	parties[id] = st
	partyOf[player] = id
	player:SetAttribute("PartyId", id)
	publish(st)
	obj.Parent = folder
	return st
end

local function join(player, id)
	local st = parties[id]
	if not st then return false, "That party is gone" end
	if partyOf[player] == id then return true end
	if #st.Members >= st.MaxSize then return false, "That party is full" end
	if st.StartAt > 0 then return false, "That party is starting" end
	leave(player)
	table.insert(st.Members, player)
	partyOf[player] = id
	player:SetAttribute("PartyId", id)
	publish(st)
	return true
end

-- Starting a run -------------------------------------------------------------

local function startInPlace(st)
	inPlaceRun = true
	setMode("Run")
	-- an admin start (D32) loads its map first, so players land on the new world's spawn
	if st.Admin then
		local w = Worlds.ById[st.World or ""]
		if w then require(script.Parent.MapService):Load(w) end
	end
	local spawnPart = mapSpawn()
	for _, p in ipairs(Players:GetPlayers()) do moveTo(p, spawnPart) end
	RunManager:StartRun({ World = st.World, Continue = st.Continue, PartySize = #st.Members, Leader = st.Members[1] and st.Members[1].UserId or nil,
		Admin = st.Admin, StartWave = st.StartWave })
end

-- Studio "Start Solo" shortcut: same in-place start as the PLAY menu (Mode Run, players moved to the map).
function PartyService:StartSoloInPlace(player, opts)
	opts = type(opts) == "table" and opts or {}
	local w = type(opts.World) == "string" and Worlds.ById[opts.World]
	if w and not playable(w) then notify(player, w.Name .. " is coming soon", "error") return end
	startInPlace({ World = opts.World, Continue = opts.Continue, Members = { player } })
end

-- returns ok. extra (optional): { Admin = true, StartWave = n } for an admin start (D32); the run server checks again
-- that the player is an admin before it uses them (teleport data passes through the client).
local function teleport(members, world, continue, extra)
	local ok, err = pcall(function()
		local code = TeleportService:ReserveServer(game.PlaceId)
		local options = Instance.new("TeleportOptions")
		options.ReservedServerAccessCode = code
		local ids = {}
		for _, p in ipairs(members) do table.insert(ids, p.UserId) end
		local data = { World = world, Party = ids, Continue = continue == true }
		if type(extra) == "table" then data.Admin, data.StartWave = extra.Admin == true, tonumber(extra.StartWave) end
		options:SetTeleportData(data)
		TeleportService:TeleportAsync(game.PlaceId, members, options)
	end)
	if not ok then
		warn("[PartyService] Teleport failed: " .. tostring(err))
		for _, p in ipairs(members) do notify(p, "Teleport failed, try again", "error") end
	end
	return ok
end

local function launchParty(st)
	st.StartAt = 0
	if #st.Members == 0 then disband(st) return end
	local snapshot = { World = st.World, Continue = false, Members = table.clone(st.Members) }
	if IS_STUDIO then
		disband(st)
		startInPlace(snapshot)
	else
		publish(st)
		if teleport(snapshot.Members, snapshot.World, false) then
			st.Launched = true
		end
	end
end

local soloBusy = {}
local function startSolo(player, arg)
	arg = type(arg) == "table" and arg or {}
	if soloBusy[player] then return end
	local w = type(arg.World) == "string" and Worlds.ById[arg.World]
	if not w or not w.Enabled then notify(player, "Pick a world", "error") return end
	if not playable(w) then notify(player, w.Name .. " is coming soon", "error") return end
	if w.Order > highestWorld(player) then notify(player, "That world is locked", "error") return end
	leave(player)
	local cont = arg.Continue == true
	if IS_STUDIO then
		startInPlace({ World = w.Id, Continue = cont, Members = { player } })
	else
		soloBusy[player] = true
		teleport({ player }, w.Id, cont)
		task.delay(10, function() soloBusy[player] = nil end)
	end
end

function PartyService:Request(player, action, arg)
	if RunState:GetAttribute("Mode") ~= "Lobby" then return end
	if action == "Solo" then return startSolo(player, arg) end
	if action == "Create" then
		arg = type(arg) == "table" and arg or {}
		create(player, arg.World, arg.MaxSize)
		return
	end
	if action == "Join" then
		local ok, msg = join(player, tostring(arg))
		if not ok and msg then notify(player, msg, "error") end
		return
	end
	if action == "Leave" then leave(player) return end
	local st = parties[partyOf[player] or ""]
	if not st or st.Members[1] ~= player then return end -- leader only
	if action == "SetSize" then
		local n = math.clamp(math.floor(tonumber(arg) or 2), 2, L.MaxPartySize)
		if n < #st.Members then return end
		st.MaxSize = n
	elseif action == "SetWorld" then
		local w = type(arg) == "string" and Worlds.ById[arg]
		if not playable(w) then return end
		st.World = w.Id
	elseif action == "Start" then
		if st.StartAt > 0 then return end
		if #st.Members < 2 then notify(player, "Wait for another player, or play solo", "error") return end
		st.StartAt = workspace:GetServerTimeNow() + L.StartCountdown
	elseif action == "Cancel" then
		st.StartAt = 0
	end
	publish(st)
end

-- Admin panel PLAY (D32, AdminService checks who asks): a solo run in any world (locked or coming soon too, if its
-- map is stored) from wave `startWave`. In the lobby: in place in Studio, a reserved server live. In a run: the run
-- ends and the new one starts in this server (Studio or a live run server). Returns ok, message.
function PartyService:AdminStart(player, worldId, startWave)
	local w = type(worldId) == "string" and Worlds.ById[worldId]
	if not w then return false, "Pick a world" end
	local maps = game:GetService("ServerStorage"):FindFirstChild("WorldMaps")
	if not (maps and maps:FindFirstChild(w.Id)) then return false, w.Name .. " has no map in this place yet" end
	startWave = math.clamp(math.floor(tonumber(startWave) or 1), 1, GameConfig.Run.WavesToClear)
	local mode = RunState:GetAttribute("Mode")
	if mode == "Lobby" and RunState:GetAttribute("State") == "Idle" then
		leave(player)
		if IS_STUDIO then
			startInPlace({ World = w.Id, Continue = false, Members = { player }, Admin = true, StartWave = startWave })
		else
			if soloBusy[player] then return false, "Teleporting..." end
			soloBusy[player] = true
			task.delay(10, function() soloBusy[player] = nil end)
			if not teleport({ player }, w.Id, false, { Admin = true, StartWave = startWave }) then return false, "Teleport failed" end
		end
		return true, ("Starting %s at wave %d"):format(w.Name, startWave)
	end
	-- in a run: end it here and start the new one in this server
	RunManager:StopToIdle()
	if not isRunServer() then inPlaceRun = true end
	setMode("Run")
	require(script.Parent.MapService):Load(w)
	local spawnPart = mapSpawn()
	for _, p in ipairs(Players:GetPlayers()) do moveTo(p, spawnPart) end
	RunManager:StartRun({ World = w.Id, PartySize = #Players:GetPlayers(), Leader = player.UserId, Admin = true, StartWave = startWave })
	return true, ("Starting %s at wave %d"):format(w.Name, startWave)
end

-- Admin panel: back to the lobby from any run state (Studio in-place runs: the lobby island; live run servers: a
-- teleport to a lobby server).
function PartyService:AdminToLobby(player)
	if RunState:GetAttribute("Mode") ~= "Run" then return false, "You are in the lobby" end
	if not inPlaceRun then
		pcall(function() TeleportService:TeleportAsync(game.PlaceId, { player }) end)
		return true, "Teleporting to the lobby"
	end
	inPlaceRun = false
	RunManager:StopToIdle()
	setMode("Lobby")
	local lobbySpawn = workspace:FindFirstChild("Lobby") and workspace.Lobby:FindFirstChild("LobbySpawn", true)
	for _, p in ipairs(Players:GetPlayers()) do moveTo(p, lobbySpawn) end
	return true, "Back in the lobby"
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
	-- an admin start (D32): only if the leader who arrived really is an admin (teleport data passes through the client)
	local leader = leaderId and Players:GetPlayerByUserId(leaderId)
	local admin = info.Admin == true and leader ~= nil and require(script.Parent.AdminAuth).IsAdmin(leader)
	RunManager:StartRun({ World = info.World, Continue = info.Continue == true, PartySize = expected or 1, Leader = leaderId,
		Admin = admin or nil, StartWave = admin and tonumber(info.StartWave) or nil })
end

function PartyService:Init()
	RunState:SetAttribute("Mode", "Lobby")
	Remotes.PartyRequest.OnServerEvent:Connect(function(player, action, arg)
		if type(action) ~= "string" then return end
		if not RateLimit(player, "PartyRequest", 0.25) then return end
		self:Request(player, action, arg)
	end)
	Players.PlayerRemoving:Connect(function(p) leave(p); soloBusy[p] = nil end)
	Players.PlayerAdded:Connect(function(p)
		p:SetAttribute("InLobby", RunState:GetAttribute("Mode") == "Lobby" or nil)
	end)
	for _, p in ipairs(Players:GetPlayers()) do p:SetAttribute("InLobby", true) end

	if isRunServer() then
		task.spawn(runServerMain)
		return
	end

	setMode("Lobby")
	folder = RS:FindFirstChild("Parties") or Instance.new("Folder")
	folder.Name = "Parties"
	folder.Parent = RS
	DataService.ProfileLoaded.Event:Connect(function(p)
		local st = parties[partyOf[p] or ""]
		if st then publish(st) end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			if RunState:GetAttribute("Mode") == "Lobby" then
				local now = workspace:GetServerTimeNow()
				for _, st in pairs(parties) do
					if st.StartAt > 0 and now >= st.StartAt then launchParty(st) end
				end
			end
		end
	end)
end

return PartyService
