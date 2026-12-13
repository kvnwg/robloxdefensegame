-- WindGusts (Sky Realm): random gusts push every player in one direction for Duration seconds
-- (the push is applied by each client's WeatherController from the Announce payload).
local RS = game:GetService("ReplicatedStorage")
local WindGusts = {}
local running = false
function WindGusts.Start(cfg)
	running = true
	local rng = Random.new()
	task.spawn(function()
		while running do
			task.wait(rng:NextNumber(cfg.MinGap, cfg.MaxGap))
			if not running then return end
			local st = RS.RunState:GetAttribute("State")
			if st == "Wave" or st == "Intermission" then
				local a = rng:NextNumber(0, math.pi * 2)
				RS.Remotes.Announce:FireAllClients("Weather", { Name = "Wind", Dir = Vector3.new(math.cos(a), 0, math.sin(a)), Force = cfg.Force, Duration = cfg.Duration })
			end
		end
	end)
end
function WindGusts.Stop() running = false end
return WindGusts
