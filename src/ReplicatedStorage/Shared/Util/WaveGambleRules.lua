-- WaveGambleRules: the wave gamble's rules (user requests 2026-12-19, "allow them to gamble levels foward. they can jump
-- forward 5 levels, but if they lose they go back ten levels. and there's a 5 minute cooldown on the gamble", and
-- 2026-12-31, "wait no that was neber the gamble. it was always, u jump ahead 5 levels, and if u lose then u go back
-- 10."). Pressed in the break after wave W, the next wave is W + Forward: clear it and the run goes on from there, lose
-- it and the run goes on at wave W - Back. No chance anywhere.
-- Pure rules, used by the server (Services.WaveGamble decides) and by the client (the JUMP chip,
-- Controllers.WaveGambleController, only shows what the server will allow; HUDController's wave number). Tunables:
-- GameConfig.WaveGamble.
--
-- RunState attributes (Services.WaveGamble writes them):
--   GambleWave   the wave jumped to, from the press until it is cleared or lost; 0 = no jump on
--   GambleFrom   the last wave cleared when it was pressed
--   GambleBack   the wave the run goes on at if it is lost
--   GambleStep   what happened last: "Jumped", "Beat", "Lost", "Void" (an admin jump ended it) or "" (none this run)
--   GambleAt     server time of that; it changes with every step
--   GambleHold   true while a lost jump plays out (no wave can be started yet)
--
-- ctx = {
--   Mode, State = RunState Mode ("Run" / "Lobby") and State ("Intermission" / "Wave" / ...),
--   Wave = RunState Wave (in a break: the last wave cleared),
--   Coop = RunState IsCoop, Players = players in the server,
--   AugmentPick = RunState AugmentPick, BuffHold = RunState BuffHold (First Round Buff rolls holding the first wave),
--   GambleWave, GambleHold = as above,
--   NextWaveAt = RunState NextWaveAt (0, or the server time an AUTO WAVE countdown starts the wave), Now = server time,
-- }
-- Why(ctx) returns nil when the gamble is offered in this break, else why not:
--   "Off"       GameConfig.WaveGamble.Enabled is false
--   "NoRun"     not in a run
--   "Coop"      a co-op run (SoloOnly), or more than one player in the server
--   "NotBreak"  a wave is being fought, or the run is over
--   "On"        a jump is on already, or a lost one is still playing out
--   "Augment"   the augment pick after a boss wave
--   "Hold"      the First Round Buff holds the first wave
--   "Early"     the last wave cleared is under FromWave
--   "Last"      too close to the final wave to jump (MinJump)
--   "Late"      an AUTO WAVE countdown starts the wave in less than LateSeconds
-- The cooldown is checked apart: the server reads the save (GambleReadyAt), the client the player attribute.
local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))

local Rules = {}

function Rules.Config()
	return GameConfig.WaveGamble or {}
end

local function whole(v)
	return math.floor(tonumber(v) or 0)
end

-- What is at stake in a break after `wave` (the last wave cleared): the wave you jump to (never the final wave, which
-- is always played in its turn) and the wave the run goes on at if you lose it (never under wave 1).
function Rules.Stakes(wave): (number, number)
	local G = Rules.Config()
	wave = whole(wave)
	return math.min(wave + whole(G.Forward or 5), GameConfig.Run.WavesToClear - 1), math.max(1, wave - whole(G.Back or 10))
end

function Rules.Why(ctx)
	local G = Rules.Config()
	if G.Enabled == false then return "Off" end
	if ctx.Mode ~= "Run" then return "NoRun" end
	if G.SoloOnly ~= false and (ctx.Coop == true or (tonumber(ctx.Players) or 1) ~= 1) then return "Coop" end
	if ctx.State ~= "Intermission" then return "NotBreak" end
	if whole(ctx.GambleWave) > 0 or ctx.GambleHold == true then return "On" end
	if ctx.AugmentPick == true then return "Augment" end
	if (tonumber(ctx.BuffHold) or 0) > 0 then return "Hold" end
	local wave = whole(ctx.Wave)
	if wave < (G.FromWave or 11) then return "Early" end
	if (Rules.Stakes(wave)) - wave < (G.MinJump or 2) then return "Last" end
	local at = tonumber(ctx.NextWaveAt) or 0
	if at > 0 and at - (tonumber(ctx.Now) or 0) < (G.LateSeconds or 0) then return "Late" end
	return nil
end

-- RunState and the server's players as a ctx (both sides read the same attributes)
function Rules.Context(runState, players, now)
	return {
		Mode = runState:GetAttribute("Mode"), State = runState:GetAttribute("State"), Wave = runState:GetAttribute("Wave"),
		Coop = runState:GetAttribute("IsCoop"), Players = players, AugmentPick = runState:GetAttribute("AugmentPick"),
		BuffHold = runState:GetAttribute("BuffHold"), GambleWave = runState:GetAttribute("GambleWave"),
		GambleHold = runState:GetAttribute("GambleHold"), NextWaveAt = runState:GetAttribute("NextWaveAt"), Now = now,
	}
end

-- The wave the next START begins: the one jumped to, else the one after the last wave cleared.
function Rules.NextWave(runState): number
	local jump = whole(runState:GetAttribute("GambleWave"))
	return jump > 0 and jump or whole(runState:GetAttribute("Wave")) + 1
end

-- The wave number the wave card shows: RunState Wave (in a break the last wave cleared), but the wave to come after a
-- jump ("WAVE 25" over START WAVE 25) and after a lost one ("WAVE 10" over START WAVE 10), so the card, the button and
-- the chip's stakes all say the same number.
function Rules.ShownWave(runState): number
	local wave = whole(runState:GetAttribute("Wave"))
	if runState:GetAttribute("State") == "Intermission" then
		local jump = whole(runState:GetAttribute("GambleWave"))
		if jump > 0 then return jump end
		if runState:GetAttribute("GambleStep") == "Lost" and wave == whole(runState:GetAttribute("GambleBack")) - 1 then
			return wave + 1
		end
	end
	return wave
end

-- seconds as m:ss ("4:32")
function Rules.Clock(seconds)
	local s = math.max(0, math.ceil(tonumber(seconds) or 0))
	return ("%d:%02d"):format(s // 60, s % 60)
end

return Rules
