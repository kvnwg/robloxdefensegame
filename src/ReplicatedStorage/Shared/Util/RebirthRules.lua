-- RebirthRules: what the next rebirth needs (user request 2026-12-14: "first rebirth at wave 50, second at 100,
-- third at 2nd world completed, 4th at 4th completed, and so on"). Steps in GameConfig.Rebirth.Steps:
--   { Wave = n }  reach wave n (profile Stats.HighestWave, any world)
--   { World = n } clear world n (profile HighestClearedWorld)
-- Rebirths past the list need a fresh clear of the last world each time (profile RebirthReady, set by a
-- clear of GameConfig.Rebirth.RequiredWorldCleared and used up by every rebirth).
-- Shared by ProgressionService (the check) and RebirthPanel (the bar). `p` is a profile or its snapshot.
local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Worlds = require(Data:WaitForChild("Worlds"))

local RebirthRules = {}

local function worldName(n)
	local w = Worlds.List[n]
	return w and w.Name or ("World " .. n)
end

-- Returns { Met, Have, Goal, Text (what to do), Progress (bar text), Again (fresh clear needed) }.
function RebirthRules.Next(p)
	local cfg = GameConfig.Rebirth
	local steps = cfg.Steps or {}
	local done = tonumber(p.Rebirths) or 0
	local step = steps[done + 1]
	local stats = p.Stats or {}
	if step and step.Wave then
		local have = tonumber(stats.HighestWave) or 0
		return {
			Met = have >= step.Wave, Have = math.min(have, step.Wave), Goal = step.Wave,
			Text = ("Reach wave %d"):format(step.Wave),
			Progress = have >= step.Wave and ("Wave %d reached"):format(step.Wave) or ("Wave %d/%d"):format(have, step.Wave),
		}
	end
	local cleared = tonumber(p.HighestClearedWorld) or 0
	if step and step.World then
		return {
			Met = cleared >= step.World, Have = math.min(cleared, step.World), Goal = step.World,
			Text = ("Clear World %d: %s"):format(step.World, worldName(step.World)),
			Progress = cleared >= step.World and ("World %d cleared"):format(step.World)
				or ("%d/%d worlds cleared"):format(cleared, step.World),
		}
	end
	local last = cfg.RequiredWorldCleared
	local ready = p.RebirthReady == true
	return {
		Met = ready, Have = ready and 1 or 0, Goal = 1, Again = true,
		Text = ("Clear World %d: %s again"):format(last, worldName(last)),
		Progress = ready and ("World %d cleared"):format(last) or ("Clear World %d again (0/1)"):format(last),
	}
end

return RebirthRules
