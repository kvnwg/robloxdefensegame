-- RollGate: when may a player roll? (user requests 2026-12-16)
--   "it should only roll when a wave is ongoing. except for the first round"
--   "for the first round you can roll up to 20 times without starting the round - called the first round buff"
--   "add a purchasable ... the upgrade is taht it continues rolling even between rounds" (Nonstop Rolling pass)
-- Pure rules, used by the server (RollService decides) and by the client (the roll bar's status line and the First
-- Round Buff counter only show what the server will do).
--
-- ctx = {
--   State = RunState State ("Intermission" / "Wave" / ...),
--   WaveLive = RunState WaveLive (true from the moment a wave starts until its last monster dies),
--   Nonstop = true if the player owns a pass with KeepRolling (Data.Monetization),
--   BuffLeft = First Round Buff rolls left (a number while the buff is open, before the first wave of a run;
--              nil once the first wave has started),
-- }
-- Check(ctx) returns ok, why:
--   true,  "Wave"     a wave is being fought
--   true,  "Nonstop"  between waves, with the Nonstop Rolling pass
--   true,  "Buff"     before the first wave, a First Round Buff roll is left (it uses one)
--   false, "BuffUsed" before the first wave, all First Round Buff rolls are used: wait for the wave
--   false, "Break"    between waves: wait for the next wave
--   false, "NoRun"    not in a run
local RollGate = {}

function RollGate.Check(ctx)
	ctx = ctx or {}
	local state = ctx.State
	if state ~= "Wave" and state ~= "Intermission" then
		return false, "NoRun"
	end
	if state == "Wave" and ctx.WaveLive == true then
		return true, "Wave"
	end
	if ctx.Nonstop == true then
		return true, "Nonstop"
	end
	local left = tonumber(ctx.BuffLeft)
	if left then
		if left >= 1 then
			return true, "Buff"
		end
		return false, "BuffUsed"
	end
	return false, "Break"
end

-- Buff rolls left after a roll that was let through for `why` (only a "Buff" roll uses one).
function RollGate.Spend(left, why)
	if why == "Buff" and type(left) == "number" then
		return math.max(0, left - 1)
	end
	return left
end

return RollGate
