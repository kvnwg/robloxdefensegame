-- RebirthRules: what the next rebirth needs (user request 2026-12-14: "first rebirth at wave 50, second at 100,
-- third at 2nd world completed, 4th at 4th completed, and so on"). Steps in GameConfig.Rebirth.Steps:
--   { Wave = n }  reach wave n in a solo run (profile Stats.HighestSoloWave, any world)
--   { World = n } clear world n in a solo run (profile HighestSoloClearedWorld)
-- Rebirths past the list need a fresh solo clear of the last world each time (profile RebirthReady, set by a solo
-- clear of GameConfig.Rebirth.RequiredWorldCleared and used up by every rebirth).
-- Only solo runs count (user decision 2026-12-16, "count only solo rebirths"): a co-op clear still unlocks the next
-- world for the whole party, but a party can't carry a player to a rebirth (ProgressionService keeps the records).
-- Shared by ProgressionService (the check) and RebirthPanel (the bar). `p` is a profile or its snapshot.
local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Worlds = require(Data:WaitForChild("Worlds"))

local RebirthRules = {}

local function worldName(n)
	local w = Worlds.List[n]
	return w and w.Name or ("World " .. n)
end

-- Returns { Met, Have, Goal, Kind ("Wave" / "World" / "Again"), Text (what to do), Progress (bar text),
-- Again (fresh clear needed) }.
function RebirthRules.Next(p)
	local cfg = GameConfig.Rebirth
	local steps = cfg.Steps or {}
	local done = tonumber(p.Rebirths) or 0
	local step = steps[done + 1]
	local stats = p.Stats or {}
	if step and step.Wave then
		local have = tonumber(stats.HighestSoloWave) or 0
		return {
			Met = have >= step.Wave, Have = math.min(have, step.Wave), Goal = step.Wave, Kind = "Wave",
			Text = ("Reach wave %d solo"):format(step.Wave),
			Progress = have >= step.Wave and ("Wave %d reached solo"):format(step.Wave)
				or ("Solo: wave %d/%d"):format(have, step.Wave),
		}
	end
	local cleared = tonumber(p.HighestSoloClearedWorld) or 0
	if step and step.World then
		return {
			Met = cleared >= step.World, Have = math.min(cleared, step.World), Goal = step.World, Kind = "World",
			Text = ("Clear World %d: %s solo"):format(step.World, worldName(step.World)),
			Progress = cleared >= step.World and ("World %d cleared solo"):format(step.World)
				or ("Solo: %d/%d worlds cleared"):format(cleared, step.World),
		}
	end
	local last = cfg.RequiredWorldCleared
	local ready = p.RebirthReady == true
	return {
		Met = ready, Have = ready and 1 or 0, Goal = 1, Again = true, Kind = "Again",
		Text = ("Clear World %d: %s solo again"):format(last, worldName(last)),
		Progress = ready and ("World %d cleared solo"):format(last) or ("Clear World %d solo again (0/1)"):format(last),
	}
end

return RebirthRules
