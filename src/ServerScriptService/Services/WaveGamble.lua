-- WaveGamble (user request 2026-12-19, "allow them to gamble levels foward. they can jump forward 5 levels, but if
-- they lose they go back ten levels. and there's a 5 minute cooldown on the gamble"; docs/design-review/wave-gamble/):
-- in a solo run's break a coin flip moves the run. Win: the next wave is GameConfig.WaveGamble.Forward waves later.
-- Lose: it is Back waves earlier (RunManager:ShiftWave). Either way the gamble then waits CooldownSeconds of real time.
-- The rules (when it is offered, the stakes near the last wave) are Util.WaveGambleRules, shared with the GAMBLE chip
-- (Controllers.WaveGambleController).
-- Remotes.WaveGamble (RemoteFunction): ("Flip") -> { Ok = true, Won, Shift, From, To, ReadyAt }
--                                              or { Ok = false, Reason } (a WaveGambleRules.Why reason, "Cooldown",
--                                                 "Loading", "Slow", "Error")
-- The cooldown is kept in the save (GambleReadyAt, os.time), so leaving and coming back doesn't reset it. The player
-- attribute GambleReadyAt mirrors it in server time (workspace:GetServerTimeNow) for the chip's countdown; 0 = ready.
-- What a gamble does to the rest of the run:
--   * skipped waves pay nothing and give no rolls (they are never played: no WavePassed, no wave-clear Coins)
--   * replayed waves pay again, but a boss wave offers its augment pick once a run (RunState AugmentsUpTo, RunManager)
--   * the run keeps the turret and structure slots of the highest wave it reached (RunState WavePeak, D4)
--   * the checkpoint moves with the run when it would otherwise undo the gamble (moveCheckpoint below)
-- RunState GambleShift (+5 / -10) and GambleAt (server time) tell the play log (Services.PlayLog) a gamble happened.
-- Admin TOOLS (Data.Admin.Tools "Wave gamble", RunManager DEBUG GambleForce / GambleCooldown): force the next flip,
-- clear the cooldown.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local GameConfig = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("GameConfig"))
local Rules = require(RS.Shared:WaitForChild("Util"):WaitForChild("WaveGambleRules"))

local DataService = require(script.Parent.DataService)
local RateLimit = require(script.Parent.RateLimit)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")

local WaveGamble = {}

local rng = Random.new()
local forced = {} -- [player] = "Win" | "Lose": the admin TOOLS decide the player's next flip

local function lazy(name) return require(script.Parent[name]) end -- RunManager, ProgressionService
local function now() return workspace:GetServerTimeNow() end

local function refuse(reason) return { Ok = false, Reason = reason } end

-- the cooldown in the save (os.time) -> the player attribute GambleReadyAt (server time, what the chip counts to)
local function mirror(player, d)
	if not player.Parent then return end
	local left = math.max(0, (tonumber(d and d.GambleReadyAt) or 0) - os.time())
	player:SetAttribute("GambleReadyAt", left > 0 and now() + left or 0)
end

-- The checkpoint moves with the run when it would otherwise undo the gamble (solo runs save one every
-- GameConfig.Run.CheckpointEvery waves):
--   * a win past a checkpoint wave (23 -> 28 skips 25, which never saves) saves it where the run lands
--   * a loss that lands below this run's checkpoint saves it there, so leaving and CONTINUE can't undo the loss.
--     This run's checkpoint is never above the wave the run is at, so one above the wave the gamble left belongs to
--     an older run (the player started a new one) and is left alone.
-- Quietly: the flip has its own sound (SaveCheckpoint's "Checkpoint saved" chime would follow a loss).
local function moveCheckpoint(player, from, to)
	local every = tonumber(GameConfig.Run.CheckpointEvery) or 0
	if every <= 0 or not player.Parent then return end
	local ProgressionService = lazy("ProgressionService")
	local cp = ProgressionService:GetCheckpoint(player, tonumber(RunState:GetAttribute("WorldOrder")) or 1)
	local cpWave = cp and tonumber(cp.Wave)
	local passed = to > from and math.floor(to / every) > math.floor(from / every)
	local undone = to < from and cpWave ~= nil and cpWave > to and cpWave <= from
	if passed or undone then
		ProgressionService:SaveCheckpoint(player, to, true)
	end
end

function WaveGamble:Flip(player)
	local G = Rules.Config()
	local d = DataService:GetData(player)
	if not d then return refuse("Loading") end
	local why = Rules.Why(Rules.Context(RunState, #Players:GetPlayers(), now()))
	if why then return refuse(why) end
	if (tonumber(d.GambleReadyAt) or 0) > os.time() then
		mirror(player, d)
		return refuse("Cooldown")
	end
	local from = math.floor(tonumber(RunState:GetAttribute("Wave")) or 0)
	local up, down = Rules.Stakes(from)
	local force = forced[player]
	forced[player] = nil
	local won
	if force == "Win" then
		won = true
	elseif force == "Lose" then
		won = false
	else
		won = rng:NextNumber() < (tonumber(G.WinChance) or 0.5)
	end
	local to = lazy("RunManager"):ShiftWave(won and up or -down)
	if not to then
		forced[player] = force -- the break ended first: a forced result waits for the next flip
		return refuse("NotBreak")
	end
	d.GambleReadyAt = os.time() + math.max(0, tonumber(G.CooldownSeconds) or 300)
	mirror(player, d)
	RunState:SetAttribute("GambleShift", to - from)
	RunState:SetAttribute("GambleAt", now())
	print(("[WaveGamble] %s %s the flip%s: wave %d -> %d (the next wave is %d), ready again in %ds"):format(
		player.Name, won and "won" or "lost", force and " (forced by the admin TOOLS)" or "", from, to, to + 1,
		tonumber(G.CooldownSeconds) or 300))
	task.spawn(moveCheckpoint, player, from, to)
	return { Ok = true, Won = won, Shift = to - from, From = from, To = to, ReadyAt = player:GetAttribute("GambleReadyAt") }
end

-- Admin TOOLS: "Win" or "Lose" decides the player's next flip (anything else clears it)
function WaveGamble:Force(player, result)
	forced[player] = (result == "Win" or result == "Lose") and result or nil
	print(("[WaveGamble] %s's next flip: %s"):format(player.Name,
		forced[player] and ("forced to " .. string.lower(forced[player])) or "a fair flip"))
end

-- Admin TOOLS: the gamble is ready again now
function WaveGamble:ClearCooldown(player)
	local d = DataService:GetData(player)
	if d then d.GambleReadyAt = 0 end
	mirror(player, d)
	print(("[WaveGamble] %s's cooldown cleared"):format(player.Name))
end

function WaveGamble:Init()
	local remote = Remotes:FindFirstChild("WaveGamble")
	if not remote then
		remote = Instance.new("RemoteFunction")
		remote.Name = "WaveGamble"
		remote.Parent = Remotes
	end
	remote.OnServerInvoke = function(player, action)
		if action ~= "Flip" then return refuse("Unknown") end
		if not RateLimit(player, "WaveGamble", tonumber(Rules.Config().RequestGap) or 0.5) then return refuse("Slow") end
		local ok, res = pcall(self.Flip, self, player)
		if not ok then
			warn("[WaveGamble] flip failed: " .. tostring(res))
			return refuse("Error")
		end
		return res
	end
	-- the countdown follows the player into every server (the save holds it)
	DataService.ProfileLoaded.Event:Connect(function(player)
		mirror(player, DataService:GetData(player))
	end)
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("DataLoaded") then mirror(p, DataService:GetData(p)) end
	end
	Players.PlayerRemoving:Connect(function(p) forced[p] = nil end)
end

return WaveGamble
