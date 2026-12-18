-- AudioController: all game audio on the client with the Audio API.
--   2D (UI, music, ambience): AudioPlayer -> Wire -> AudioFader (Sfx / Music -> MusicDuck) -> Wire -> AudioDeviceOutput
--   3D (shots, hits, deaths): AudioPlayer -> Wire -> AudioEmitter on a small pooled part under the camera
--   (SoundService.DefaultListenerLocation = Camera is set in Studio; clients can't write it).
-- Asset ids, volumes, pitch spread, variants and rate limits come from Shared.Data.Audio.
--
-- PUBLIC API (other controllers / the Settings panel):
--   AudioController.Play(name, opts?)          2D one-shot. opts = { Speed, Volume (multiplier), NoLayer }
--   AudioController.PlayAt(name, pos, opts?)   3D one-shot at a world position (falloff, max Audio.Max3D at once)
--   AudioController.PlayTier(rarityId, opts?)  reveal sound for a rarity tier (+ music duck for the big tiers)
--   AudioController.PlayShot(projectile, pos)  shot sound for a TurretFx projectile (Bullet, Arrow, Rocket, ...)
--   AudioController.Duck(amount, seconds)      lower the music by amount (0..1) for seconds, then fade back
--   AudioController.SetVolume("Music"|"Sfx", 0..1) / AudioController.GetVolume(kind)
--   AudioController.SetToggleButtonsVisible(bool)   show/hide the bottom-right MUSIC / SFX buttons
--   Roll presentation (Luxury pass 1):
--   AudioController.PlayReveal(result, opts?)  tier sound + accent + duck for an item RollResult (opts.Skipped = quiet,
--                                              opts.Landing = it landed in the roll slot: louder, Audio.Landing)
--   AudioController.SetRevealDriven(bool)      true = RevealController calls PlayReveal itself (at the burst);
--                                              the RollResult hook then stays silent for items
--   AudioController.PlayHeartbeat(speed?, volume?)   one heartbeat (build-up)
--   AudioController.PlayBuildUp(seconds)       noise riser whose hard stop lands `seconds` from now
--   AudioController.StopBuildUp()              cut the riser (reveal replaced / cleared)
--   AudioController.PlayBurst(tierId, big?)    burst impact at the end of a build-up (+ glitch for Infinite)
--   AudioController.SetMusicPitch(pitch, seconds?)   music PlaybackSpeed multiplier (chain), eased over seconds
--
-- SOUNDS THIS CONTROLLER ALREADY PLAYS FROM ITS OWN HOOKS (other controllers must NOT play these too):
--   * item reveal tier sounds + reveal duck   (Remotes.RollResult; RevealController's old Play("RevealPop") /
--     Play("RareChime") / Play("EpicStinger") calls without opts are swallowed for item results)
--   * turret / mine / slash shots, splash explosions (Remotes.TurretFx) and enemy hit thuds (Remotes.DamageFx)
--   * Core hit + low-health heartbeat, Coins going up, Sell (Notify "Sold ..."), Checkpoint, errors (Notify)
--   * wave horn, boss wave horn, boss roar, game over, world cleared, Core revive, weather (Remotes.Announce)
--   * augment offer, upgrade / die bought, rebirth (ProfileUpdate), place / pickup / break of your own items
--   * build mode open / close (Inputs.BuildContext.Enabled), every GuiButton click + hover tick
-- Still played by their own controllers: RollWhoosh (RollController), AugmentPick (AugmentController),
--   SpinTick / SpinWin (SpinPanel), EnemyDeath (PolishFxController), Multiplier reveal pops.
--
-- Luxury pass 6 (small details):
--   * World ambience: a quiet looping bed per world + lobby (Audio.WorldAmbience: Bed, optional Layer and
--     Night bed) on an AmbFader under the SFX bus, ducked to Audio.AmbienceWeatherDuck while a weather loop
--     plays, plus random quiet one-shots (Sfx "Amb_<World>_<n>") every OneShotEvery seconds.
--   * Music intensity (Audio.MusicIntensity): music bus = MusicFader -> MusicEQ (AudioEqualizer) -> MusicDuck
--     -> MusicIntensity (AudioFader) -> Output. Lobby / Intermission / Wave / Busy (EnemiesAlive) / Boss
--     each set the intensity volume, EQ gains and a pitch lift (multiplied with SetMusicPitch).
--     Boss spawn plays BossStinger (drum boom). Optional percussion loop on busy / boss waves.
--   * Footsteps: FootstepController plays Sfx "Step_<Surface>" with Play (local) / PlayAt (others).
--
-- Volume settings live in local player attributes MusicVolume / SfxVolume (0..1) and MusicOn / SfxOn.
-- SetVolume also sends Remotes.SettingsRequest("MusicVolume"/"SfxVolume", v) so the server can save it in
-- profile.Settings once RollService accepts those keys (and sets the attributes on load).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Audio = require(RS.Shared.Data.Audio)
local Haptics = require(RS.Shared.Data.Haptics)
local Haptic = require(script.Parent.HapticController)

local AudioController = {}

local player = Players.LocalPlayer
local rng = Random.new()
local root -- Folder in SoundService holding the client audio graph
local sfxFader, musicFader, duckFader
local musicEq, intensityFader, ambFader
-- rare-pull cutscenes (AudioController.Moment): their sounds play on momentFader (Audio.Sfx Bus = "Moment"); the
-- game's own sounds pass worldGate, its music musicFilter (low-pass) and musicGate, so a cutscene can muffle,
-- tape-stop or cut them while its own sounds go on
local momentFader, worldGate, musicGate, musicFilter
local tapeMul = 1
local intensityPitch = 1
local pools2D = {} -- name -> { list, i }
local pools3D = {} -- name -> { list of { Player, Part }, i }
local lastPlayed = {} -- name -> os.clock()
local active3D = {} -- end times of 3D sounds still playing
local DEFAULT_VOL = Audio.DefaultVolume or { Music = 0.5, Sfx = 0.7 }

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
	duckFader = Instance.new("AudioFader")
	duckFader.Name = "MusicDuck"
	duckFader.Parent = root
	intensityFader = Instance.new("AudioFader")
	intensityFader.Name = "MusicIntensity"
	intensityFader.Parent = root
	ambFader = Instance.new("AudioFader")
	ambFader.Name = "AmbFader"
	ambFader.Parent = root
	local okEq, eq = pcall(function()
		local e = Instance.new("AudioEqualizer")
		e.Name = "MusicEQ"
		e.Parent = root
		return e
	end)
	musicEq = okEq and eq or nil
	momentFader = Instance.new("AudioFader")
	momentFader.Name = "MomentSfx"
	momentFader.Parent = root
	worldGate = Instance.new("AudioFader")
	worldGate.Name = "WorldGate"
	worldGate.Parent = root
	musicGate = Instance.new("AudioFader")
	musicGate.Name = "MusicGate"
	musicGate.Parent = root
	local okF, flt = pcall(function()
		local f = Instance.new("AudioFilter")
		f.Name = "MusicMuffle"
		f.FilterType = Enum.AudioFilterType.Lowpass12dB
		f.Frequency = 20000
		f.Parent = root
		return f
	end)
	musicFilter = okF and flt or nil
	wire(momentFader, out)
	wire(worldGate, out)
	wire(sfxFader, worldGate)
	wire(ambFader, sfxFader)
	if musicEq then
		wire(musicFader, musicEq)
		wire(musicEq, duckFader)
	else
		wire(musicFader, duckFader)
	end
	wire(duckFader, intensityFader)
	if musicFilter then
		wire(intensityFader, musicFilter)
		wire(musicFilter, musicGate)
	else
		wire(intensityFader, musicGate)
	end
	wire(musicGate, out)
	if player:GetAttribute("MusicOn") == nil then player:SetAttribute("MusicOn", true) end
	if player:GetAttribute("SfxOn") == nil then player:SetAttribute("SfxOn", true) end
	if player:GetAttribute("MusicVolume") == nil then player:SetAttribute("MusicVolume", DEFAULT_VOL.Music) end
	if player:GetAttribute("SfxVolume") == nil then player:SetAttribute("SfxVolume", DEFAULT_VOL.Sfx) end
end

local function volumeOf(kind)
	local v = tonumber(player:GetAttribute(kind .. "Volume"))
	return math.clamp(v or DEFAULT_VOL[kind] or 0.5, 0, 1)
end

local function sfxOn()
	return player:GetAttribute("SfxOn") ~= false and volumeOf("Sfx") > 0
end

local function assetsOf(info)
	local list = { info.Id }
	for _, v in ipairs(info.Variants or {}) do
		table.insert(list, v)
	end
	return list
end

local function newPlayer(asset, info, parent, looping)
	local p = Instance.new("AudioPlayer")
	p.Asset = asset
	p.Volume = info.Volume or 0.5
	p.PlaybackSpeed = info.Speed or 1
	p.Looping = looping == true
	p.Parent = parent
	return p
end

local function speedFor(info, opts)
	local s = (opts and opts.Speed) or info.Speed or 1
	local spread = info.Pitch or 0
	if spread > 0 then
		s *= 1 + rng:NextNumber(-spread, spread)
	end
	return s
end

local function gapOk(name, info)
	local now = os.clock()
	if now - (lastPlayed[name] or 0) < (info.Gap or 0.03) then
		return false
	end
	lastPlayed[name] = now
	return true
end

local function nextIndex(pool)
	local n = #pool.list
	if pool.variants > 1 then
		-- random variant, never the same player twice in a row
		local i = rng:NextInteger(1, n)
		if i == pool.i then
			i = i % n + 1
		end
		pool.i = i
	else
		pool.i = pool.i % n + 1
	end
	return pool.list[pool.i]
end

------------------------------------------------------------------ 2D one-shots
-- RevealController still calls these for item reveals; the tier sound from the RollResult hook replaces them.
local LEGACY_REVEAL = { RevealPop = true, RareChime = true, EpicStinger = true }
local lastItemResultAt = -1

local fading2D = {} -- pooled player -> its fade-out tween (FadeSound); a new play on it cancels the fade

local function play2D(name, info, opts)
	init()
	local pool = pools2D[name]
	if not pool then
		local assets = assetsOf(info)
		pool = { list = {}, i = 0, variants = #assets }
		for k = 1, math.max(info.Pool or Audio.Pool2D or 3, #assets) do
			local p = newPlayer(assets[(k - 1) % #assets + 1], info, root)
			p.Name = name
			wire(p, info.Bus == "Moment" and momentFader or sfxFader)
			table.insert(pool.list, p)
		end
		pools2D[name] = pool
	end
	local p = nextIndex(pool)
	if fading2D[p] then
		fading2D[p]:Cancel()
		fading2D[p] = nil
	end
	p.Volume = (info.Volume or 0.5) * ((opts and opts.Volume) or 1)
	p.PlaybackSpeed = speedFor(info, opts)
	p.TimePosition = (opts and tonumber(opts.StartAt)) or 0
	p:Play()
	if info.Layer and not (opts and opts.NoLayer) then
		AudioController.Play(info.Layer, { Volume = opts and opts.Volume, NoLayer = true })
	end
end

function AudioController.Play(name, opts)
	-- feel pass F5: sounds listed in Data.Haptics.BySound also vibrate (phones, gamepads), even with SFX muted
	local hap = Haptics.BySound and Haptics.BySound[name]
	if hap then
		Haptic.Play(hap)
	end
	local info = Audio.Sfx[name]
	if not info or not sfxOn() then
		return
	end
	if LEGACY_REVEAL[name] and opts == nil then
		-- deferred: lets the RollResult hook mark an item result first, whatever the connection order
		task.defer(function()
			if os.clock() - lastItemResultAt < 0.6 then
				return
			end
			if gapOk(name, info) then
				play2D(name, info, nil)
			end
		end)
		return
	end
	if not gapOk(name, info) then
		return
	end
	play2D(name, info, opts)
end

------------------------------------------------------------------ 3D one-shots
local function free3DSlots()
	local now = os.clock()
	for i = #active3D, 1, -1 do
		if active3D[i] <= now then
			table.remove(active3D, i)
		end
	end
	return (Audio.Max3D or 12) - #active3D
end

function AudioController.PlayAt(name, pos, opts)
	local info = Audio.Sfx[name]
	local cam = workspace.CurrentCamera
	if not info or typeof(pos) ~= "Vector3" or not cam or not sfxOn() then
		return
	end
	if (cam.CFrame.Position - pos).Magnitude > (Audio.MaxSfxDistance or 220) then
		return
	end
	if free3DSlots() <= 0 or not gapOk(name, info) then
		return
	end
	init()
	local pool = pools3D[name]
	if not pool then
		local assets = assetsOf(info)
		pool = { list = {}, i = 0, variants = #assets }
		for k = 1, math.max(Audio.Pool3D or 4, #assets) do
			local part = Instance.new("Part")
			part.Name = "Sfx3D_" .. name
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.Transparency = 1
			part.Size = Vector3.new(0.2, 0.2, 0.2)
			local emitter = Instance.new("AudioEmitter")
			emitter.Parent = part
			pcall(function()
				emitter:SetDistanceAttenuation({ [0] = 1, [30] = 0.7, [90] = 0.3, [160] = 0.1, [220] = 0 })
			end)
			local p = newPlayer(assets[(k - 1) % #assets + 1], info, part)
			wire(p, emitter)
			part.Parent = cam
			table.insert(pool.list, { Player = p, Part = part })
		end
		pools3D[name] = pool
	end
	local e = nextIndex(pool)
	if e.Part.Parent ~= cam then
		e.Part.Parent = cam
	end
	e.Part.CFrame = CFrame.new(pos)
	local speed = speedFor(info, opts)
	e.Player.Volume = (info.Volume or 0.5) * ((opts and opts.Volume) or 1)
	e.Player.PlaybackSpeed = speed
	e.Player.TimePosition = 0
	e.Player:Play()
	local len = e.Player.TimeLength
	table.insert(active3D, os.clock() + math.min(len > 0 and len / speed or 1.5, 3))
end

function AudioController.PlayShot(projectile, pos)
	local name = (Audio.Shots or {})[tostring(projectile)] or "Shot_Retro"
	AudioController.PlayAt(name, pos)
end

------------------------------------------------------------------ music duck
local duckToken = 0
local duckTarget = 1
function AudioController.Duck(amount, seconds)
	init()
	amount = math.clamp(tonumber(amount) or 0.5, 0, 0.95)
	seconds = math.max(tonumber(seconds) or 1.5, 0.1)
	local target = 1 - amount
	if target > duckTarget then
		-- a stronger duck is already running: only extend it if this one lasts longer
		target = duckTarget
	end
	duckTarget = target
	duckToken += 1
	local my = duckToken
	TweenService:Create(duckFader, TweenInfo.new(0.15), { Volume = target }):Play()
	task.delay(seconds, function()
		if my ~= duckToken then
			return
		end
		duckTarget = 1
		TweenService:Create(duckFader, TweenInfo.new(0.9, Enum.EasingStyle.Sine), { Volume = 1 }):Play()
	end)
end

------------------------------------------------------------------ tier reveals
local lastTier, lastTierAt = nil, -1
function AudioController.PlayTier(tierId, opts)
	tierId = tostring(tierId)
	local name = (Audio.Tiers or {})[tierId] or "Tier_Common"
	local now = os.clock()
	if lastTier == tierId and now - lastTierAt < 0.4 then
		return -- already played for this reveal (hook + a second caller)
	end
	lastTier, lastTierAt = tierId, now
	AudioController.Play(name, opts)
	local d = (Audio.TierDuck or {})[tierId]
	if d and not (opts and opts.NoDuck) then
		AudioController.Duck(d[1], d[2])
	end
end

------------------------------------------------------------------ roll presentation
local revealDriven = false
function AudioController.SetRevealDriven(on)
	revealDriven = on == true
end

-- CoinFlyController: fn() -> true while coins are flying to the counter (it plays "Coin" on landing instead).
local coinSoundFilter = nil
function AudioController.SetCoinSoundFilter(fn)
	coinSoundFilter = fn
end

-- A countdown second: secondsLeft of `last` ticks, each a little higher (Audio.Countdown).
function AudioController.CountdownTick(secondsLeft, last)
	local cd = Audio.Countdown or {}
	local step = (last or 3) - (secondsLeft or 1)
	AudioController.Play("CountTick", { Speed = (Audio.Sfx.CountTick and Audio.Sfx.CountTick.Speed or 1) * (1 + (cd.PitchStep or 0.07) * step) })
end

function AudioController.PlayHeartbeat(speed, volume)
	AudioController.Play("Heartbeat", { Speed = speed or 1, Volume = volume or 1 })
end

function AudioController.PlayBuildUp(seconds)
	local info = Audio.Sfx.BuildUp
	if not info then
		return
	end
	seconds = math.max(tonumber(seconds) or 1, 0.2)
	local len = info.Length or 4
	-- start late so the riser's hard stop lands on the burst; short build-ups play a quieter tail
	AudioController.Play("BuildUp", { StartAt = math.max(0, len - seconds), Volume = math.clamp(seconds / 1.5, 0.5, 1) })
end

function AudioController.StopBuildUp()
	local pool = pools2D.BuildUp
	if pool then
		for _, p in ipairs(pool.list) do
			if p.IsPlaying then
				p:Stop()
			end
		end
	end
end

function AudioController.PlayBurst(tierId, big)
	AudioController.Play("RevealBurst")
	if big then
		AudioController.Play("RevealBurstBig")
	end
	if tostring(tierId) == "Infinite" then
		AudioController.Play("Glitch")
	end
end

------------------------------------------------------------------ music / ambience loops
local musicPlayers = {} -- trackName -> AudioPlayer
local currentTrack
local musicPitch = 1
local pitchTweens = {}

local function applyPitch(seconds)
	for name, p in pairs(musicPlayers) do
		local info = Audio.Music[name]
		local target = ((info and info.Speed) or 1) * musicPitch * intensityPitch * tapeMul
		if pitchTweens[p] then
			pitchTweens[p]:Cancel()
			pitchTweens[p] = nil
		end
		if seconds and seconds > 0 and p.IsPlaying then
			local tw = TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { PlaybackSpeed = target })
			pitchTweens[p] = tw
			tw:Play()
		else
			p.PlaybackSpeed = target
		end
	end
end

function AudioController.SetMusicPitch(pitch, seconds)
	musicPitch = math.clamp(tonumber(pitch) or 1, 0.5, 2)
	applyPitch(tonumber(seconds) or 0.4)
end

function AudioController.GetMusicPitch()
	return musicPitch
end

-- Rare-pull cutscenes (Controllers.PullCutscene): shape the game's own sound while the cutscene plays its own.
--   opts = { Music = volume 0..1, World = volume 0..1 (every other game sound), Muffle = low-pass Hz (false = open),
--            Tape = music speed multiplier (0.05 = a tape stop), Seconds = how long the change takes }
local momentTweens = {}
local function momentTween(obj, seconds, props, style)
	if not obj then
		return
	end
	if momentTweens[obj] then
		momentTweens[obj]:Cancel()
	end
	if seconds <= 0 then
		for k, v in pairs(props) do
			obj[k] = v
		end
		momentTweens[obj] = nil
		return
	end
	local tw = TweenService:Create(obj, TweenInfo.new(seconds, style or Enum.EasingStyle.Sine, Enum.EasingDirection.Out), props)
	momentTweens[obj] = tw
	tw:Play()
end
function AudioController.Moment(opts)
	init()
	opts = opts or {}
	local t = math.max(tonumber(opts.Seconds) or 0.3, 0)
	if opts.Music ~= nil then
		momentTween(musicGate, t, { Volume = math.clamp(opts.Music, 0, 1) })
	end
	if opts.World ~= nil then
		momentTween(worldGate, t, { Volume = math.clamp(opts.World, 0, 1) })
	end
	if opts.Muffle ~= nil and musicFilter then
		local hz = opts.Muffle == false and 20000 or math.clamp(tonumber(opts.Muffle) or 20000, 40, 20000)
		pcall(momentTween, musicFilter, t, { Frequency = hz }, Enum.EasingStyle.Quad)
	end
	if opts.Tape ~= nil then
		tapeMul = math.clamp(tonumber(opts.Tape) or 1, 0.01, 1)
		applyPitch(t)
	end
end
-- everything back to normal (end of a cutscene, or its cleanup)
function AudioController.MomentReset(seconds)
	AudioController.Moment({ Music = 1, World = 1, Muffle = false, Tape = 1, Seconds = tonumber(seconds) or 0.6 })
end
-- Swap a sound's fields while the game runs (the admin TOOLS "Gold sound" picker tries candidates); Data.Audio stays as
-- saved. The sound's players are rebuilt on its next play.
function AudioController.Override(name, fields)
	local info = Audio.Sfx[name]
	if not info or type(fields) ~= "table" then return end
	for k, v in pairs(fields) do
		info[k] = v
	end
	local pool = pools2D[name]
	if not pool then return end
	pools2D[name] = nil
	for _, p in ipairs(pool.list) do
		for _, f in ipairs({ sfxFader, momentFader }) do
			if f then
				for _, w in ipairs(f:GetChildren()) do
					if w:IsA("Wire") and w.SourceInstance == p then w:Destroy() end
				end
			end
		end
		p:Destroy()
	end
end

-- No "Coin" chime when your Coins go up in the next `seconds` (gold you pick up clinks instead, CoinDropController).
local coinHoldUntil = 0
function AudioController.HoldCoinChime(seconds)
	coinHoldUntil = math.max(coinHoldUntil, os.clock() + (tonumber(seconds) or 0.5))
end

function AudioController.StopSound(name)
	local pool = pools2D[name]
	if pool then
		for _, p in ipairs(pool.list) do
			if p.IsPlaying then
				p:Stop()
			end
		end
	end
end
-- fades the playing copies of a 2D sound out over `seconds`, then stops them (a long tail ending with its moment)
function AudioController.FadeSound(name, seconds)
	local pool = pools2D[name]
	if not pool then return end
	for _, p in ipairs(pool.list) do
		if p.IsPlaying then
			if fading2D[p] then fading2D[p]:Cancel() end
			local tw = TweenService:Create(p, TweenInfo.new(seconds or 0.6, Enum.EasingStyle.Quad), { Volume = 0 })
			fading2D[p] = tw
			tw.Completed:Connect(function(state)
				if fading2D[p] == tw then fading2D[p] = nil end
				if state == Enum.TweenStatus.Completed then p:Stop() end
			end)
			tw:Play()
		end
	end
end

local ambPlayers = {}
local currentAmb
local alarmPlayers = {}
local currentAlarm

local function fadeTo(p, vol, stopAfter, seconds)
	local tw = TweenService:Create(p, TweenInfo.new(seconds or Audio.CrossfadeSeconds or 1.5), { Volume = vol })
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
		p = newPlayer(info.Id, info, root, true)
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
	if musicPitch ~= 1 then
		applyPitch(0)
	end
	local w = runState:GetAttribute("Weather")
	local amb = (state == "Wave" or state == "Intermission") and w and Audio.Weather[w] or nil
	currentAmb = setLoop(ambPlayers, Audio.Ambience, currentAmb, amb, sfxFader)
	AudioController._refreshWorldAmbience(runState, amb ~= nil)
	AudioController._refreshIntensity(runState)
end

------------------------------------------------------------------ world ambience (Luxury 6)
-- Flat table of loop infos keyed "<World>|Bed" / "<World>|Layer" / "<World>|Night" for setLoop.
local ambInfo = {}
for world, w in pairs(Audio.WorldAmbience or {}) do
	for _, slot in ipairs({ "Bed", "Layer", "Night" }) do
		if w[slot] then
			ambInfo[world .. "|" .. slot] = w[slot]
		end
	end
end
local bedPlayers, layerPlayers = {}, {}
local currentBed, currentLayer
local currentAmbWorld -- world key whose one-shots may play (nil = none)

local function ambienceWorld(runState)
	local state = runState:GetAttribute("State")
	if runState:GetAttribute("Mode") == "Lobby" or state == "Idle" or state == nil then
		return "Lobby"
	end
	if state == "GameOver" then
		return nil
	end
	return worldTrack(runState)
end

function AudioController._refreshWorldAmbience(runState, weatherOn)
	init()
	local world = ambienceWorld(runState)
	local w = world and (Audio.WorldAmbience or {})[world]
	local bedKey, layerKey
	if w then
		if runState:GetAttribute("IsNight") and w.Night then
			bedKey = world .. "|Night"
		elseif w.Bed then
			bedKey = world .. "|Bed"
		end
		layerKey = w.Layer and (world .. "|Layer") or nil
	end
	currentAmbWorld = w and world or nil
	currentBed = setLoop(bedPlayers, ambInfo, currentBed, bedKey, ambFader)
	currentLayer = setLoop(layerPlayers, ambInfo, currentLayer, layerKey, ambFader)
	local target = weatherOn and (Audio.AmbienceWeatherDuck or 0.45) or 1
	TweenService:Create(ambFader, TweenInfo.new(Audio.AmbienceFade or 2.5), { Volume = target }):Play()
end

-- Random quiet one-shots for the current world (birds, crows, waves...).
local function oneShotLoop()
	while true do
		local w = currentAmbWorld and Audio.WorldAmbience[currentAmbWorld]
		local every = (w and w.OneShotEvery) or { 15, 30 }
		task.wait(rng:NextNumber(every[1], every[2]))
		w = currentAmbWorld and Audio.WorldAmbience[currentAmbWorld]
		local n = w and w.OneShots and #w.OneShots or 0
		if n > 0 then
			AudioController.Play("Amb_" .. currentAmbWorld .. "_" .. rng:NextInteger(1, n), { Volume = rng:NextNumber(0.6, 1) })
		end
	end
end

------------------------------------------------------------------ music intensity (Luxury 6)
local percPlayers = {}
local currentPerc
local intensityLevel

function AudioController._refreshIntensity(runState)
	init()
	local MI = Audio.MusicIntensity
	if not MI then
		return
	end
	local state = runState:GetAttribute("State")
	local level
	if runState:GetAttribute("Mode") == "Lobby" or state == "Idle" or state == nil then
		level = "Lobby"
	elseif (runState:GetAttribute("BossName") or "") ~= "" then
		level = "Boss"
	elseif state == "Wave" then
		local alive = tonumber(runState:GetAttribute("EnemiesAlive")) or 0
		level = alive >= (MI.BusyEnemies or 18) and "Busy" or "Wave"
	else
		level = "Intermission"
	end
	if level == intensityLevel then
		return
	end
	intensityLevel = level
	local cfg = MI[level] or {}
	local ti = TweenInfo.new(MI.TweenSeconds or 2, Enum.EasingStyle.Sine)
	TweenService:Create(intensityFader, ti, { Volume = cfg.Volume or 1 }):Play()
	if musicEq then
		pcall(function()
			TweenService:Create(musicEq, ti, { HighGain = cfg.HighGain or 0, MidGain = cfg.MidGain or 0 }):Play()
		end)
	end
	local pitch = cfg.Pitch or 1
	if pitch ~= intensityPitch then
		intensityPitch = pitch
		applyPitch(MI.TweenSeconds or 2)
	end
	local perc = MI.Percussion
	local wantPerc = perc and perc.Enabled and (level == "Busy" or level == "Boss") and "Percussion" or nil
	currentPerc = setLoop(percPlayers, { Percussion = perc }, currentPerc, wantPerc, musicFader)
end

function AudioController.GetIntensity()
	return intensityLevel
end

local function refreshAlarm(runState)
	init()
	-- your own health (D7: enemies hunt the players)
	local ch = game:GetService("Players").LocalPlayer.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local h = hum and hum.Health or 0
	local max = hum and hum.MaxHealth or 0
	local st = runState:GetAttribute("State")
	local want = (st == "Wave" or st == "Intermission") and max > 0 and h > 0 and h / max < (Audio.LowHealthAlarmAt or 0.25)
	currentAlarm = setLoop(alarmPlayers, Audio.Ambience, currentAlarm, want and "LowHealthAlarm" or nil, sfxFader)
end

------------------------------------------------------------------ volume settings
local function applyVolumes()
	init()
	local m = player:GetAttribute("MusicOn") == false and 0 or volumeOf("Music") / math.max(DEFAULT_VOL.Music, 0.05)
	local s = player:GetAttribute("SfxOn") == false and 0 or volumeOf("Sfx") / math.max(DEFAULT_VOL.Sfx, 0.05)
	musicFader.Volume = math.clamp(m, 0, 2)
	sfxFader.Volume = math.clamp(s, 0, 2)
	momentFader.Volume = sfxFader.Volume
end

local saveTokens = {}
function AudioController.SetVolume(kind, value)
	if kind ~= "Music" and kind ~= "Sfx" then
		return
	end
	init()
	value = math.clamp(tonumber(value) or 0, 0, 1)
	player:SetAttribute(kind .. "Volume", value)
	applyVolumes()
	-- debounce: a slider drag sends one request when it settles
	saveTokens[kind] = (saveTokens[kind] or 0) + 1
	local my = saveTokens[kind]
	task.delay(0.6, function()
		if saveTokens[kind] ~= my then
			return
		end
		local remotes = RS:FindFirstChild("Remotes")
		local req = remotes and remotes:FindFirstChild("SettingsRequest")
		if req then
			req:FireServer(kind .. "Volume", value)
		end
	end)
end

function AudioController.GetVolume(kind)
	if kind ~= "Music" and kind ~= "Sfx" then
		return 0
	end
	return volumeOf(kind)
end

------------------------------------------------------------------ MUSIC / SFX toggle buttons
local toggleGui
local togglesVisible = true
function AudioController.SetToggleButtonsVisible(visible)
	togglesVisible = visible ~= false
	if toggleGui then
		toggleGui.Enabled = togglesVisible
	end
end

local function buildToggles()
	local UIKit = require(script.Parent.UIKit)
	local gui = Instance.new("ScreenGui")
	gui.Name = "AudioToggles"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Enabled = togglesVisible
	gui.Parent = player:WaitForChild("PlayerGui")
	toggleGui = gui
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
		player:GetAttributeChangedSignal(attr):Connect(refresh)
		refresh()
	end
	toggle("MusicOn", "MUSIC")
	toggle("SfxOn", "SFX")
end

------------------------------------------------------------------ event hooks
local function mouseUser()
	local ok, pref = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and pref ~= nil then
		return pref == Enum.PreferredInput.KeyboardAndMouse
	end
	return UserInputService.MouseEnabled and not UserInputService.TouchEnabled
end

local STING_TIERS = { Divine = true, Celestial = true, Cosmic = true, Infinite = true }
local LOW_TIERS = { Common = true, Uncommon = true, Rare = true }

local function countKeys(t)
	local n = 0
	if type(t) == "table" then
		for _, v in pairs(t) do
			if v then
				n += 1
			end
		end
	end
	return n
end

local function sumLevels(t)
	local n = 0
	if type(t) == "table" then
		for _, v in pairs(t) do
			n += tonumber(v) or 0
		end
	end
	return n
end

local function RevealCfg()
	return require(RS.Shared.Data.GameConfig).Reveal or {}
end

-- Do regular items make a sound when they land (Audio.Landing.Sound)? Off since 2026-12-16: only the ticks, the Luck
-- badges and the cutscenes are heard. RevealController asks before every item landing sound.
function AudioController.ItemLandingSound()
	return (Audio.Landing or {}).Sound == true
end

function AudioController.PlayReveal(result, opts)
	if type(result) ~= "table" then
		return
	end
	lastItemResultAt = os.clock()
	local odds = tonumber(result.EffectiveOdds or result.Chance) or 1
	local glowAt = RevealCfg().GlowAt or 1e3
	local cutAt = RevealCfg().CutsceneAt or 1e6
	local tier = tostring(result.Rarity or "Common")
	if opts and opts.Skipped then
		if tier ~= "Common" and tier ~= "Uncommon" then
			AudioController.PlayTier(tier, { Volume = 0.5, NoDuck = true })
		end
		return
	end
	-- an item landing in the roll slot (opts.Landing, only while Audio.Landing.Sound is on): its tier sound louder,
	-- over the ReelStop ding
	local L = Audio.Landing or {}
	AudioController.PlayTier(tier, opts and opts.Landing and { Volume = (L.ByTier and L.ByTier[tier]) or L.TierVolume or 1.8 } or nil)
	-- a pull that was rare for this player's Luck gets an extra accent when its tier sound is a small one
	if odds >= cutAt and not STING_TIERS[tier] then
		AudioController.Play("EpicStinger", { Volume = 0.85 })
	elseif odds >= glowAt and odds < cutAt and LOW_TIERS[tier] then
		AudioController.Play("RareChime", { Volume = 0.7 })
	end
	local rd = Audio.RevealDuck or {}
	local d = (odds >= cutAt and rd.Cutscene) or (odds >= glowAt and rd.Glow) or nil
	if d then
		AudioController.Duck(d[1], d[2])
	end
end

function AudioController:Start()
	init()
	applyVolumes()
	for _, a in ipairs({ "MusicOn", "SfxOn", "MusicVolume", "SfxVolume" }) do
		player:GetAttributeChangedSignal(a):Connect(applyVolumes)
	end
	task.spawn(buildToggles)

	local runState = RS:WaitForChild("RunState")
	local remotes = RS:WaitForChild("Remotes")
	local GameConfig = require(RS.Shared.Data.GameConfig)
	local revealCfg = GameConfig.Reveal or {}

	for _, a in ipairs({ "Mode", "State", "WorldOrder", "WorldName", "BossName", "Weather", "IsNight" }) do
		runState:GetAttributeChangedSignal(a):Connect(function()
			refreshMusic(runState)
		end)
	end
	runState:GetAttributeChangedSignal("EnemiesAlive"):Connect(function()
		AudioController._refreshIntensity(runState)
	end)
	refreshMusic(runState)
	task.spawn(oneShotLoop)
	runState:GetAttributeChangedSignal("State"):Connect(function()
		refreshAlarm(runState)
	end)
	refreshAlarm(runState)

	-- You get hurt (hurt sound, low-health heartbeat)
	local function watchHumanoid(ch)
		local hum = ch:WaitForChild("Humanoid", 10)
		if not hum then return end
		local last = hum.Health
		hum.HealthChanged:Connect(function(h)
			if h < last - 0.5 and h > 0 and runState:GetAttribute("State") == "Wave" then
				AudioController.Play("PlayerHurt")
			end
			last = h
			refreshAlarm(runState)
		end)
		hum.Died:Connect(function() refreshAlarm(runState) end)
		refreshAlarm(runState)
	end
	local lp = game:GetService("Players").LocalPlayer
	lp.CharacterAdded:Connect(function(ch) task.spawn(watchHumanoid, ch) end)
	if lp.Character then task.spawn(watchHumanoid, lp.Character) end

	-- Coins going up (kills, wave bonus); a sale plays the register instead
	local coinMuteUntil = 0
	local lastCoins = player:GetAttribute("Coins") or 0
	player:GetAttributeChangedSignal("Coins"):Connect(function()
		local c = player:GetAttribute("Coins") or 0
		if c > lastCoins and os.clock() > coinMuteUntil and os.clock() > coinHoldUntil then
			-- deferred: the coin fly (PolishFxController -> CoinFlyController) starts in the same frame, and gold you pick up
			-- (CoinDropController holds the chime: it clinks instead) may be told a moment after the Coins change
			task.delay(0.06, function()
				if coinSoundFilter and coinSoundFilter() then
					return
				end
				if os.clock() <= coinHoldUntil then
					return
				end
				AudioController.Play("Coin")
			end)
		end
		lastCoins = c
	end)

	remotes:WaitForChild("Notify").OnClientEvent:Connect(function(text, kind)
		text = tostring(text or "")
		if kind == "error" or kind == "bad" or kind == "warn" then
			AudioController.Play("Error")
		elseif text:sub(1, 4) == "Sold" then
			coinMuteUntil = os.clock() + 0.6
			AudioController.Play("Sell")
		elseif text:find("^Checkpoint saved") then
			AudioController.Play("Checkpoint")
		elseif kind == "gold" or text:find("^Rebirth unlocked") then -- achievement, rebirth step
			AudioController.Play("LevelUp")
		elseif kind == "trophy" then -- quest complete, new title or roll skin
			AudioController.Play("Checkpoint")
		end
	end)

	-- a soft sweep when a menu opens, a light whoosh when the last one closes (UIKit.trackMenu -> MenuOpen)
	local menuWas = player:GetAttribute("MenuOpen") == true
	player:GetAttributeChangedSignal("MenuOpen"):Connect(function()
		local now = player:GetAttribute("MenuOpen") == true
		if now ~= menuWas then
			menuWas = now
			AudioController.Play(now and "PanelOpen" or "PanelClose")
		end
	end)

	-- Item reveals: one sound per rarity tier, music duck scaled by how rare the pull was for this player.
	-- RevealController drives this itself (SetRevealDriven) so the tier sound lands on the burst after a build-up.
	remotes:WaitForChild("RollResult").OnClientEvent:Connect(function(result)
		if type(result) ~= "table" or result.Kind == "Multiplier" then
			return
		end
		lastItemResultAt = os.clock()
		if revealDriven then
			return
		end
		local odds = tonumber(result.EffectiveOdds or result.Chance) or 1
		local skipBelow = tonumber(player:GetAttribute("SkipRevealBelow")) or 0
		local skipped = odds < skipBelow or (result.Auto and odds < (revealCfg.GlowAt or 1e3))
		AudioController.PlayReveal(result, { Skipped = skipped })
	end)

	remotes:WaitForChild("Announce").OnClientEvent:Connect(function(kind, payload)
		payload = type(payload) == "table" and payload or {}
		if kind == "WaveStart" then
			AudioController.Play(payload.IsBoss and "BossWaveHorn" or "WaveHorn")
		elseif kind == "BossSpawn" then
			AudioController.Play("BossStinger")
			task.delay(0.35, function()
				AudioController.Play("BossRoar")
			end)
		elseif kind == "GameOver" then
			AudioController.Duck(0.8, 4)
			AudioController.Play("GameOver")
		elseif kind == "Cleared" then
			AudioController.Duck(0.85, 8)
			AudioController.Play("Cleared")
		elseif kind == "SecondWind" then
			AudioController.Play("Revive")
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
		local first = type(targets) == "table" and typeof(targets[1]) == "Vector3" and targets[1] or nil
		AudioController.PlayShot(projectile, (projectile == "Mine" and first) or from)
		if first then
			if (tonumber(splash) or 0) > 0 and projectile ~= "Mine" then
				AudioController.PlayAt("Explosion", first)
			end
		end
	end)

	-- Enemy hit thuds: the nearest hit of each damage batch (rate-limited by EnemyHit.Gap)
	local dmg = remotes:FindFirstChild("DamageFx")
	if dmg then
		dmg.OnClientEvent:Connect(function(batch)
			local cam = workspace.CurrentCamera
			if type(batch) ~= "table" or not cam then
				return
			end
			local camPos = cam.CFrame.Position
			local best, bestD
			for _, e in ipairs(batch) do
				local pos = type(e) == "table" and e[1]
				if typeof(pos) == "Vector3" then
					local d = (pos - camPos).Magnitude
					if not bestD or d < bestD then
						best, bestD = e, d
					end
				end
			end
			if best then
				local big = (math.floor(tonumber(best[3]) or 0) // 8) % 2 == 1
				AudioController.PlayAt("EnemyHit", best[1], big and { Volume = 1.4, Speed = 0.85 } or nil)
			end
		end)
	end

	remotes:WaitForChild("AugmentOffer").OnClientEvent:Connect(function()
		AudioController.Play("AugmentOffer")
	end)

	-- Upgrades / dice / rebirth from profile snapshots
	local prof
	remotes:WaitForChild("ProfileUpdate").OnClientEvent:Connect(function(p)
		if type(p) ~= "table" then
			return
		end
		if prof then
			if (tonumber(p.Rebirths) or 0) > (tonumber(prof.Rebirths) or 0) then
				AudioController.Duck(0.8, 6)
				AudioController.Play("Rebirth")
			elseif countKeys(p.OwnedDice) > countKeys(prof.OwnedDice) then
				AudioController.Play("BuyDie")
			elseif sumLevels(p.Upgrades) > sumLevels(prof.Upgrades) then
				AudioController.Play("Upgrade")
			end
		end
		prof = { Rebirths = p.Rebirths, OwnedDice = table.clone(p.OwnedDice or {}), Upgrades = table.clone(p.Upgrades or {}) }
	end)

	-- Build mode open / close (BuildController enables the BuildContext while placing or the tray is up)
	task.spawn(function()
		local inputs = RS:WaitForChild("Inputs", 30)
		local ctx = inputs and inputs:WaitForChild("BuildContext", 30)
		if not ctx then
			return
		end
		local was = ctx.Enabled
		ctx:GetPropertyChangedSignal("Enabled"):Connect(function()
			if ctx.Enabled ~= was then
				was = ctx.Enabled
				AudioController.Play(was and "BuildOpen" or "BuildClose")
			end
		end)
	end)

	-- Click + hover tick on every button in the player's UI
	local pg = player:WaitForChild("PlayerGui")
	local function hook(d)
		if d:IsA("GuiButton") then
			d.Activated:Connect(function()
				AudioController.Play("UIClick")
			end)
			d.MouseEnter:Connect(function()
				if mouseUser() and d.Active and d.Visible then
					AudioController.Play("UIHover")
				end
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
			-- the place sounds (assembly ticks, lock clunk + "Place") are played by PlaceAssemblyController
		end)
		placed.ChildRemoved:Connect(function(m)
			if m:GetAttribute("Owner") ~= player.UserId or runState:GetAttribute("State") == "Idle" then
				return
			end
			-- rebuilt somewhere else by the server (a stack that fell, a turret carried by a fortress room): no pickup sound
			if m:GetAttribute("Replaced") then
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
				-- a sold item also leaves workspace.Placed: the register plays instead of the pickup
				task.delay(0.3, function()
					if os.clock() >= coinMuteUntil then
						AudioController.Play("Pickup")
					end
				end)
			end
		end)
	end)
end

return AudioController
