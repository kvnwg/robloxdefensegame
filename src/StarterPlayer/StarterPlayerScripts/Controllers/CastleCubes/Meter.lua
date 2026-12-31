-- CastleCubes.Meter: while the cube test runs, one line a second in the Output with what it costs on this machine:
--   [Cubes] <phase> | <quality> | frame avg / worst ms | script avg / worst ms a frame | parts moved a frame |
--   parts that draw broken sections (in how many castle parts), cubes in the air, plain boxes (where there is no mesh),
--   copies of meshes (of those what is left of broken parts; looks ready / waiting / failed; merges done here so far and ms each,
--   waiting for the engine included), pieces of furniture, pooled parts made |
--   Stats: physics, render CPU and heartbeat ms
-- Meter.Start(stats) -> function(dt, spent, moved), called once a frame.
local Meter = {}

local function engine(name)
	local ok, v = pcall(function() return (game:GetService("Stats") :: any)[name] end)
	return ok and type(v) == "number" and ("%.1f"):format(v) or "?"
end

function Meter.Start(stats)
	local time, frames, worst, spent, spentWorst, moves = 0, 0, 0, 0, 0, 0
	return function(dt: number, own: number, moved: number)
		time += dt
		frames += 1
		worst = math.max(worst, dt)
		spent += own
		spentWorst = math.max(spentWorst, own)
		moves += moved
		if time < 1 then return end
		local s = stats()
		print(("[Cubes] %s | %s | frame %.1f / %.1f ms | script %.2f / %.2f ms | moved %d | single %d in %d, air %d, blocks %d, merged %d (sets %d; looks %d ready, %d waiting, %d failed; %d merges of %.1f ms), furniture %d, made %d | physics %s, render %s, heartbeat %s ms"):format(
			tostring(workspace:GetAttribute("CubeTest")), s.Quality, time / frames * 1000, worst * 1000, spent / frames * 1000, spentWorst * 1000,
			math.floor(moves / frames + 0.5), s.Singles, s.Split, s.Moving, s.Blocks, s.Merged, s.Sets, s.LooksReady, s.LooksWaiting, s.LooksFailed, s.Merges, s.MergeMs, s.Decor, s.Made,
			engine("PhysicsStepTimeMs"), engine("RenderCPUFrameTime"), engine("HeartbeatTimeMs")))
		time, frames, worst, spent, spentWorst, moves = 0, 0, 0, 0, 0, 0
	end
end

return Meter
