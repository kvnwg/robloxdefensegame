-- WaveGambleRules: the wave gamble's rules (user request 2026-12-19, "allow them to gamble levels foward. they can jump
-- forward 5 levels, but if they lose they go back ten levels. and there's a 5 minute cooldown on the gamble").
-- Pure rules, used by the server (Services.WaveGamble decides) and by the client (the GAMBLE chip,
-- Controllers.WaveGambleController, only shows what the server will allow). Tunables: GameConfig.WaveGamble.
--
-- ctx = {
--   Mode, State = RunState Mode ("Run" / "Lobby") and State ("Intermission" / "Wave" / ...),
--   Wave = RunState Wave (in a break: the last wave cleared),
--   Coop = RunState IsCoop, Players = players in the server,
--   AugmentPick = RunState AugmentPick, BuffHold = RunState BuffHold (First Round Buff rolls holding the first wave),
--   NextWaveAt = RunState NextWaveAt (0, or the server time an AUTO WAVE countdown starts the wave), Now = server time,
-- }
-- Why(ctx) returns nil when the gamble is offered in this break, else why not:
--   "Off"       GameConfig.WaveGamble.Enabled is false
--   "NoRun"     not in a run
--   "Coop"      a co-op run (SoloOnly), or more than one player in the server
--   "NotBreak"  a wave is being fought, or the run is over
--   "Augment"   the augment pick after a boss wave
--   "Hold"      the First Round Buff holds the first wave
--   "Early"     the last wave cleared is under FromWave
--   "Last"      no wave left to win (the next wave is already the last one)
--   "Late"      an AUTO WAVE countdown starts the wave in less than LateSeconds
-- The cooldown is checked apart: the server reads the save (GambleReadyAt), the client the player attribute.
local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))

local Rules = {}

function Rules.Config()
	return GameConfig.WaveGamble or {}
end

-- The waves a win moves the run forward and a loss moves it back, in a break after `wave` (the last wave cleared):
-- a win never passes the wave before the last one (the final wave is always played), a loss never goes under 0.
function Rules.Stakes(wave)
	local G = Rules.Config()
	wave = math.floor(tonumber(wave) or 0)
	local last = GameConfig.Run.WavesToClear
	local up = math.max(0, math.min(math.floor(G.Forward or 5), last - 1 - wave))
	local down = math.max(0, math.min(math.floor(G.Back or 10), wave))
	return up, down
end

function Rules.Why(ctx)
	local G = Rules.Config()
	if G.Enabled == false then return "Off" end
	if ctx.Mode ~= "Run" then return "NoRun" end
	if G.SoloOnly ~= false and (ctx.Coop == true or (tonumber(ctx.Players) or 1) ~= 1) then return "Coop" end
	if ctx.State ~= "Intermission" then return "NotBreak" end
	if ctx.AugmentPick == true then return "Augment" end
	if (tonumber(ctx.BuffHold) or 0) > 0 then return "Hold" end
	local wave = math.floor(tonumber(ctx.Wave) or 0)
	if wave < (G.FromWave or 10) then return "Early" end
	if Rules.Stakes(wave) <= 0 then return "Last" end
	local at = tonumber(ctx.NextWaveAt) or 0
	if at > 0 and at - (tonumber(ctx.Now) or 0) < (G.LateSeconds or 0) then return "Late" end
	return nil
end

-- RunState and the server's players as a ctx (both sides read the same attributes)
function Rules.Context(runState, players, now)
	return {
		Mode = runState:GetAttribute("Mode"), State = runState:GetAttribute("State"), Wave = runState:GetAttribute("Wave"),
		Coop = runState:GetAttribute("IsCoop"), Players = players, AugmentPick = runState:GetAttribute("AugmentPick"),
		BuffHold = runState:GetAttribute("BuffHold"), NextWaveAt = runState:GetAttribute("NextWaveAt"), Now = now,
	}
end

-- the odds as the chip says them: "50/50", else the win chance ("40%")
function Rules.Odds()
	local c = tonumber(Rules.Config().WinChance) or 0.5
	if math.abs(c - 0.5) < 1e-6 then return "50/50" end
	return ("%d%%"):format(math.floor(c * 100 + 0.5))
end

-- seconds as m:ss ("4:32")
function Rules.Clock(seconds)
	local s = math.max(0, math.ceil(tonumber(seconds) or 0))
	return ("%d:%02d"):format(s // 60, s % 60)
end

return Rules
