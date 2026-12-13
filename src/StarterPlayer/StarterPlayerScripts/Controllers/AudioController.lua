-- AudioController: all game audio on the client with the Audio API.
--   2D (UI, music, ambience): AudioPlayer -> Wire -> AudioFader (Sfx / Music) -> Wire -> AudioDeviceOutput
--   3D (turret shots, deaths): AudioPlayer -> Wire -> AudioEmitter on a small part in the camera;
	-- SoundService.DefaultListenerLocation = Camera is set in Studio (clients may not write it)
-- Asset ids and volumes come from Shared.Data.Audio. Other controllers call AudioController.Play(name)
-- or AudioController.PlayAt(name, position). Music follows RunState (Mode, WorldOrder, BossName) with a
-- volume crossfade. MUSIC / SFX toggles (bottom-right) are kept in local player attributes MusicOn / SfxOn.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Audio = require(RS.Shared.Data.Audio)

local AudioController = {}

local player = Players.LocalPlayer
local root -- Folder in SoundService holding the client audio graph
local sfxFader, musicFader
local pools2D = {} -- name -> { players, i }
local pools3D = {} -- name -> { { Player, Part }, i }
local lastPlayed = {} -- name -> os.clock()
local POOL_2D, POOL_3D = 3, 4

local function wire(src, dst)
	local w = Instance.new("Wire")
	w.SourceInstance = src
	w.TargetInstance = dst
	w.Parent = dst
	return w
end

local function init()
	if root then
		return
	end
	root = Instance.new("Folder")
	root.Name = "ClientAudio"
	root.Parent = SoundService
	local out = Instance.new("AudioDeviceOutput")
	out.Name = "Output"
	out.Parent = root
	sfxFader = Instance.new("AudioFader")
	sfxFader.Name = "SfxFader"
	sfxFader.Parent = root
	musicFader = Instance.new("AudioFader")
	musicFader.Name = "MusicFader"
	musicFader.Parent = root
	wire(sfxFader, out)
	wire(musicFader, out)
	if player:GetAttribute("MusicOn") == nil then player:SetAttribute("MusicOn", true) end
	if player:GetAttribute("SfxOn") == nil then player:SetAttribute("SfxOn", true) end
end

local function sfxOn()
	return player:GetAttribute("SfxOn") ~= false
end

local function newPlayer(info, parent, looping)
	local p = Instance.new("AudioPlayer")
	p.Asset = info.Id
	p.Volume = info.Volume or 0.5
	p.PlaybackSpeed = info.Speed or 1
	p.Looping = looping == true
	p.Parent = parent
	return p
end

local function gapOk(name, info)
	local now = os.clock()
	if now - (lastPlayed[name] or 0) < (info.Gap or 0.03) then
		return false
	end
	lastPlayed[name] = now
	return true
end

-- 2D one-shot (UI and global events). opts.Speed overrides the PlaybackSpeed.
function AudioController.Play(name, opts)
	local info = Audio.Sfx[name]
	if not info or not sfxOn() or not gapOk(name, info) then
		return
	end
	init()
	local pool = pools2D[name]
	if not pool then
		pool = { list = {}, i = 0 }
		for _ = 1, POOL_2D do
			local p = newPlayer(info, root)
			p.Name = name
			wire(p, sfxFader)
			table.insert(pool.list, p)
		end
		pools2D[name] = pool
	end
	pool.i = pool.i % #pool.list + 1
	local p = pool.list[pool.i]
	p.PlaybackSpeed = (opts and opts.Speed) or info.Speed or 1
	p.TimePosition = 0
	p:Play()
end

-- 3D one-shot at a world position (skipped when far from the camera).
function AudioController.PlayAt(name, pos)
	local info = Audio.Sfx[name]
	local cam = workspace.CurrentCamera
	if not info or typeof(pos) ~= "Vector3" or not cam or not sfxOn() then
		return
	end
	if (cam.CFrame.Position - pos).Magnitude > (Audio.MaxSfxDistance or 220) or not gapOk(name, info) then
		return
	end
	init()
	local pool = pools3D[name]
	if not pool then
		pool = { list = {}, i = 0 }
		for _ = 1, POOL_3D do
			local part = Instance.new("Part")
			part.Name = "Sfx3D_" .. name
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.Transparency = 1
			part.Size = Vector3.new(0.2, 0.2, 0.2)
			local emitter = Instance.new("AudioEmitter")
			emitter.Parent = part
			pcall(function()
				emitter:SetDistanceAttenuation({ [0] = 1, [40] = 0.6, [120] = 0.2, [220] = 0 })
			end)
			local p = newPlayer(info, part)
			wire(p, emitter)
			part.Parent = workspace.CurrentCamera
			table.insert(pool.list, { Player = p, Part = part })
		end
		pools3D[name] = pool
	end
	pool.i = pool.i % #pool.list + 1
	local e = pool.list[pool.i]
	if e.Part.Parent ~= workspace.CurrentCamera then
		e.Part.Parent = workspace.CurrentCamera
	end
	e.Part.CFrame = CFrame.new(pos)
	e.Player.TimePosition = 0
	e.Player:Play()
end

------------------------------------------------------------------ music / ambience
local musicPlayers = {} -- trackName -> AudioPlayer
local currentTrack
local ambPlayers = {}
local currentAmb

local function fadeTo(p, vol, stopAfter)
	local tw = TweenService:Create(p, TweenInfo.new(Audio.CrossfadeSeconds or 1.5), { Volume = vol })
	if stopAfter then
		tw.Completed:Connect(function(state)
			if state == Enum.TweenStatus.Completed then
				p:Stop()
			end
		end)
	end
	tw:Play()
end

local function setLoop(cache, tableData, current, name, fader)
	if current == name then
		return current
	end
	if current and cache[current] then
		fadeTo(cache[current], 0, true)
	end
	local info = name and tableData[name]
	if not info then
		return nil
	end
	local p = cache[name]
	if not p then
		p = newPlayer(info, root, true)
		p.Name = "Loop_" .. name
		wire(p, fader)
		cache[name] = p
	end
	p.Volume = 0
	if not p.IsPlaying then
		p.TimePosition = 0
		p:Play()
	end
	fadeTo(p, info.Volume or 0.3)
	return name
end

local function worldTrack(runState)
	local Worlds = require(RS.Shared.Data.Worlds)
	local order = tonumber(runState:GetAttribute("WorldOrder")) or 1
	local w = Worlds.List and Worlds.List[order]
	if w and Audio.Music[w.Id] then
		return w.Id
	end
	local name = runState:GetAttribute("WorldName")
	for _, ww in ipairs(Worlds.List or {}) do
		if ww.Name == name or ww.Id == name then
			return ww.Id
		end
	end
	return "Grasslands"
end

local function refreshMusic(runState)
	init()
	local want
	local state = runState:GetAttribute("State")
	if runState:GetAttribute("Mode") == "Lobby" or state == "Idle" or state == nil then
		want = "Lobby"
	elseif (runState:GetAttribute("BossName") or "") ~= "" then
		want = "Boss"
	else
		want = worldTrack(runState)
	end
	currentTrack = setLoop(musicPlayers, Audio.Music, currentTrack, want, musicFader)
	local w = runState:GetAttribute("Weather")
	local amb = (state == "Wave" or state == "Intermission") and w and Audio.Weather[w] or nil
	currentAmb = setLoop(ambPlayers, Audio.Ambience, currentAmb, amb, sfxFader)
end

------------------------------------------------------------------ settings toggles
local function applyToggles()
	init()
	musicFader.Volume = player:GetAttribute("MusicOn") == false and 0 or 1
	sfxFader.Volume = sfxOn() and 1 or 0
end

local function buildToggles()
	local UIKit = require(script.Parent.UIKit)
	local gui = Instance.new("ScreenGui")
	gui.Name = "AudioToggles"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")
	local holder = UIKit.new("Frame", {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.fromOffset(150, 30),
		BackgroundTransparency = 1,
	}, gui)
	UIKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right }, holder)
	local function toggle(attr, label)
		local b = UIKit.button(holder, { Size = UDim2.fromOffset(72, 30), Max = 14 })
		local function refresh()
			local on = player:GetAttribute(attr) ~= false
			b.Text = label .. (on and " ON" or " OFF")
			b.BackgroundColor3 = on and UIKit.Green or UIKit.Grey
		end
		b.Activated:Connect(function()
			player:SetAttribute(attr, player:GetAttribute(attr) == false)
		end)
		player:GetAttributeChangedSignal(attr):Connect(function()
			refresh()
			applyToggles()
		end)
		refresh()
	end
	toggle("MusicOn", "MUSIC")
	toggle("SfxOn", "SFX")
end

------------------------------------------------------------------ event hooks
local TURRET_SFX = {
	Bullet = "TurretShot", Arrow = "TurretShot", Frost = "TurretShot",
	Laser = "Laser", Beam = "Laser",
	Cannonball = "Cannon", Rocket = "Cannon",
	Lightning = "Zap", Mine = "Explosion", Slash = "Swing",
}

function AudioController:Start()
	init()
	-- (DefaultListenerLocation = Camera is set on SoundService in Studio)
	applyToggles()
	task.spawn(buildToggles)

	local runState = RS:WaitForChild("RunState")
	local remotes = RS:WaitForChild("Remotes")
	for _, a in ipairs({ "Mode", "State", "WorldOrder", "WorldName", "BossName", "Weather" }) do
		runState:GetAttributeChangedSignal(a):Connect(function()
			refreshMusic(runState)
		end)
	end
	refreshMusic(runState)

	-- Core damage
	local lastCore = runState:GetAttribute("CoreHealth") or 0
	runState:GetAttributeChangedSignal("CoreHealth"):Connect(function()
		local h = runState:GetAttribute("CoreHealth") or 0
		if h < lastCore and runState:GetAttribute("State") == "Wave" then
			AudioController.Play("CoreHit")
		end
		lastCore = h
	end)

	-- Coins going up (kills, wave bonus)
	local lastCoins = player:GetAttribute("Coins") or 0
	player:GetAttributeChangedSignal("Coins"):Connect(function()
		local c = player:GetAttribute("Coins") or 0
		if c > lastCoins then
			AudioController.Play("Coin")
		end
		lastCoins = c
	end)

	remotes:WaitForChild("Notify").OnClientEvent:Connect(function(_, kind)
		if kind == "error" or kind == "bad" or kind == "warn" then
			AudioController.Play("Error")
		end
	end)

	remotes:WaitForChild("Announce").OnClientEvent:Connect(function(kind, payload)
		payload = type(payload) == "table" and payload or {}
		if kind == "WaveStart" then
			AudioController.Play("WaveHorn")
		elseif kind == "BossSpawn" then
			AudioController.Play("BossRoar")
		elseif kind == "GameOver" then
			AudioController.Play("GameOver")
		elseif kind == "Cleared" then
			AudioController.Play("Cleared")
		elseif kind == "CoreRevive" then
			AudioController.Play("RareChime")
		elseif kind == "Weather" then
			local s = Audio.WeatherEvents[payload.Name]
			if s then AudioController.Play(s) end
		end
	end)

	remotes:WaitForChild("TurretFx").OnClientEvent:Connect(function(from, targets, projectile, _, splash)
		if typeof(from) ~= "Vector3" then
			return
		end
		projectile = tostring(projectile)
		local at = from
		if projectile == "Mine" and type(targets) == "table" and typeof(targets[1]) == "Vector3" then
			at = targets[1]
		end
		AudioController.PlayAt(TURRET_SFX[projectile] or "TurretShot", at)
		if type(targets) == "table" and typeof(targets[1]) == "Vector3" then
			if (tonumber(splash) or 0) > 0 and projectile ~= "Mine" then
				AudioController.PlayAt("Explosion", targets[1])
			elseif projectile == "Slash" then
				AudioController.PlayAt("EnemyHit", targets[1])
			end
		end
	end)

	remotes:WaitForChild("AugmentOffer").OnClientEvent:Connect(function()
		AudioController.Play("RareChime")
	end)

	-- Click sound on every button in the player's UI
	local pg = player:WaitForChild("PlayerGui")
	local function hook(d)
		if d:IsA("GuiButton") then
			d.Activated:Connect(function()
				AudioController.Play("UIClick")
			end)
		end
	end
	for _, d in ipairs(pg:GetDescendants()) do
		hook(d)
	end
	pg.DescendantAdded:Connect(hook)

	-- Placing / picking up / losing your own turrets and structures
	task.spawn(function()
		local placed = workspace:WaitForChild("Placed", 60)
		if not placed then
			return
		end
		-- Atomic models are re-added when they stream back in: play once per PlacedId.
		local seenPlaced = {}
		for _, m in ipairs(placed:GetChildren()) do
			seenPlaced[m:GetAttribute("PlacedId") or m] = true
		end
		placed.ChildAdded:Connect(function(m)
			local id = m:GetAttribute("PlacedId") or m
			if seenPlaced[id] then
				return
			end
			seenPlaced[id] = true
			if m:GetAttribute("Owner") == player.UserId then
				AudioController.Play("Place")
			end
		end)
		placed.ChildRemoved:Connect(function(m)
			if m:GetAttribute("Owner") ~= player.UserId or runState:GetAttribute("State") == "Idle" then
				return
			end
			-- far away = streamed out, not picked up or destroyed
			local cam = workspace.CurrentCamera
			local pivot = m:IsA("Model") and m.PrimaryPart and m.PrimaryPart.Position
			if cam and pivot and (pivot - cam.Focus.Position).Magnitude > workspace.StreamingMinRadius * 0.9 then
				return
			end
			seenPlaced[m:GetAttribute("PlacedId") or m] = nil
			if (tonumber(m:GetAttribute("Health")) or 1) <= 0 then
				AudioController.Play("Break")
			else
				AudioController.Play("Pickup")
			end
		end)
	end)
end

return AudioController
