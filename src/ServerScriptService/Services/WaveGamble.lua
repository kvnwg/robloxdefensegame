-- WaveGamble (user requests 2026-12-19, "allow them to gamble levels foward. they can jump forward 5 levels, but if
-- they lose they go back ten levels. and there's a 5 minute cooldown on the gamble", and 2026-12-31, "wait no that was
-- neber the gamble. it was always, u jump ahead 5 levels, and if u lose then u go back 10."; docs/design-review/
-- wave-gamble/PLAN.md): in a solo run's break the player can jump ahead. The next wave is then GameConfig.WaveGamble.
-- Forward after the last one cleared, and that wave decides it: cleared, the run goes on from there; lost (every player
-- down, or the wave clock ran out), the run doesn't end but goes on Back waves before where it was pressed.
-- This service keeps the jump (RunState Gamble*, see Util.WaveGambleRules, the rules shared with the JUMP chip of
-- Controllers.WaveGambleController); RunManager fights the wave and says how it went:
--   Wave()                the wave jumped to, or nil (RunManager's next wave; a defeat in it is a lost jump)
--   Back()                the wave the run goes on at if it is lost
--   Beat() / Lost()       how it went         Void() an admin jumped to another wave     Reset() a run starts or stops
-- Remotes.WaveGamble (RemoteFunction): ("Jump") -> { Ok = true, From, Wave, Back, ReadyAt }
--                                              or { Ok = false, Reason } (a WaveGambleRules.Why reason, "Cooldown",
--                                                 "Down", "Loading", "Slow", "Error")
-- The cooldown is kept in the save (GambleReadyAt, os.time), from the press and again from how the wave went, so
-- leaving in between doesn't skip it. The player attribute GambleReadyAt mirrors it in server time
-- (workspace:GetServerTimeNow) for the chip's countdown; 0 = ready.
-- What a jump does to the rest of the run:
--   * the waves jumped over are never played: no rolls, no Coins, no records, no augment pick of a boss among them
--   * the jump alone counts for nothing: records, rebirth steps, slots (D4) and the checkpoint follow the wave once it
--     is beaten (ProgressionService:WavePassed, LuckService:WaveSlots)
--   * after a loss the replayed waves pay again, but a boss wave offers its augment pick once a run (RunState
--     AugmentsUpTo, RunManager), and the run keeps the slots of the highest wave it cleared (RunState WavePeak)
--   * leaving is no way out: hold() below
-- Admin TOOLS (Data.Admin.Tools "Wave gamble", RunManager DEBUG GambleReady / GambleLose / GambleBeat).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local GameConfig = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("GameConfig"))
local Rules = require(RS.Shared:WaitForChild("Util"):WaitForChild("WaveGambleRules"))

local DataService = require(script.Parent.DataService)
local RateLimit = require(script.Parent.RateLimit)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")

local WaveGamble = {}

-- the jump that is on: { Player, From, Wave, Back, Held = the checkpoint it moved out of the way (hold) }
local jump = nil

local function lazy(name) return require(script.Parent[name]) end -- ProgressionService, CombatService
local function now() return workspace:GetServerTimeNow() end
local function set(key, value) RunState:SetAttribute(key, value) end

local function refuse(reason) return { Ok = false, Reason = reason } end

-- the cooldown in the save (os.time) -> the player attribute GambleReadyAt (server time, what the chip counts to)
local function mirror(player, d)
	if not player.Parent then return end
	local left = math.max(0, (tonumber(d and d.GambleReadyAt) or 0) - os.time())
	player:SetAttribute("GambleReadyAt", left > 0 and now() + left or 0)
end

local function startCooldown(player)
	local d = DataService:GetData(player)
	if not d then return end
	d.GambleReadyAt = os.time() + math.max(0, tonumber(Rules.Config().CooldownSeconds) or 300)
	mirror(player, d)
end

-- GambleAt last: whoever listens to it (the chip, the play log) finds the rest written
local function step(name)
	set("GambleStep", name)
	set("GambleAt", now())
end

-- Leaving in the middle of a jump must not undo the loss: when this run's own checkpoint would let a CONTINUE start
-- later than a loss does, the checkpoint is saved again at the press where a loss lands, with the run as it stands. So
-- leaving is losing: CONTINUE then starts at the wave a loss goes back to. The checkpoint it replaces waits in
-- jump.Held and comes back when the wave is beaten. A checkpoint below that wave stays (leaving costs more than
-- losing), and one of an older run isn't touched. Quietly: no "Checkpoint saved".
local function lossWave() return math.max(1, jump.Back - 1) end -- (the last wave cleared after a loss)
-- (Spawned: saving yields, and the run must not wait for it.)
local function save(player, wave)
	task.spawn(function() lazy("ProgressionService"):SaveCheckpoint(player, wave, true) end)
end
local function putBack(j)
	task.spawn(function() lazy("ProgressionService"):PutCheckpoint(j.Player, j.Held) end)
end
local function hold()
	if (tonumber(GameConfig.Run.CheckpointEvery) or 0) <= 0 then return end
	local cp = lazy("ProgressionService"):OwnCheckpoint(jump.Player)
	if cp and (tonumber(cp.Wave) or 0) > lossWave() then
		jump.Held = cp
		save(jump.Player, lossWave())
	end
end

-- The jump is over; its numbers (GambleFrom, GambleBack) stay for the card's moment and the play log.
local function finish(name)
	local j = jump
	jump = nil
	set("GambleWave", 0)
	step(name)
	return j
end

function WaveGamble:Wave(): number?
	return jump and jump.Wave or nil
end

function WaveGamble:Back(): number?
	return jump and jump.Back or nil
end

function WaveGamble:Jump(player)
	local d = DataService:GetData(player)
	if not d then return refuse("Loading") end
	local why = Rules.Why(Rules.Context(RunState, #Players:GetPlayers(), now()))
	if why or jump then return refuse(why or "On") end
	-- down in the break, with a revive being decided: a jump must not turn that defeat into a lost jump
	if not lazy("CombatService"):IsAlive(player) then return refuse("Down") end
	if (tonumber(d.GambleReadyAt) or 0) > os.time() then
		mirror(player, d)
		return refuse("Cooldown")
	end
	local from = math.floor(tonumber(RunState:GetAttribute("Wave")) or 0)
	local to, back = Rules.Stakes(from)
	jump = { Player = player, From = from, Wave = to, Back = back }
	-- the highest wave this run cleared keeps its slots through a loss (LuckService:WaveSlots)
	set("WavePeak", math.max(tonumber(RunState:GetAttribute("WavePeak")) or 0, from))
	set("GambleFrom", from)
	set("GambleBack", back)
	set("GambleWave", to)
	startCooldown(player)
	step("Jumped")
	print(("[WaveGamble] %s jumps from wave %d to wave %d; lost, the run goes on at wave %d"):format(player.Name, from, to, back))
	lazy("SpawnSides"):OpenFor(to) -- a side that wave brings opens now (before hold: the checkpoint has it too)
	hold()
	return { Ok = true, From = from, Wave = to, Back = back, ReadyAt = player:GetAttribute("GambleReadyAt") }
end

-- The wave jumped to is cleared: the run goes on from it. Its checkpoint: every CheckpointEvery waves as always
-- (ProgressionService:WavePassed); a jump over such a wave (23 -> 28) saves it where the run is now; else the one
-- hold() moved comes back.
function WaveGamble:Beat()
	if not jump then return end
	local j = finish("Beat")
	startCooldown(j.Player)
	print(("[WaveGamble] %s beat wave %d: the run goes on from there"):format(j.Player.Name, j.Wave))
	local every = tonumber(GameConfig.Run.CheckpointEvery) or 0
	if every <= 0 or not j.Player.Parent then return end
	if math.floor(j.Wave / every) > math.floor(j.From / every) then
		if j.Wave % every ~= 0 then save(j.Player, j.Wave) end
	elseif j.Held then
		putBack(j)
	end
end

-- The wave jumped to is lost: RunManager has set the run back (RunState Wave) and goes on at Back(). The checkpoint
-- hold() moved is saved again with the run as it stands now (what the lost wave destroyed stays destroyed).
function WaveGamble:Lost()
	if not jump then return end
	local held, at = jump.Held, lossWave()
	local j = finish("Lost")
	startCooldown(j.Player)
	print(("[WaveGamble] %s lost wave %d: the run goes on at wave %d"):format(j.Player.Name, j.Wave, j.Back))
	if held and j.Player.Parent then save(j.Player, at) end
end

-- An admin jumped to another wave (TOOLS): the jump is off, neither won nor lost.
function WaveGamble:Void()
	if not jump then return end
	local j = finish("Void")
	if j.Held and j.Player.Parent then putBack(j) end
	print("[WaveGamble] the jump is off (an admin jump)")
end

-- A run starts or stops. A run stopped in the middle of a jump is one the player left: the checkpoint stays moved.
function WaveGamble:Reset()
	jump = nil
	set("GambleWave", 0)
	set("GambleFrom", 0)
	set("GambleBack", 0)
	set("GambleHold", false)
	set("GambleStep", "")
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
		if action ~= "Jump" then return refuse("Unknown") end
		if not RateLimit(player, "WaveGamble", tonumber(Rules.Config().RequestGap) or 0.5) then return refuse("Slow") end
		local ok, res = pcall(self.Jump, self, player)
		if not ok then
			warn("[WaveGamble] jump failed: " .. tostring(res))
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
end

return WaveGamble
