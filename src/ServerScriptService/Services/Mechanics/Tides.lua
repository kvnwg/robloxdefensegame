-- Tides (Ocean Islands): the sea sits at LowY. Every RiseEveryWaves waves, at the wave start, a warning
-- is shown, then the water rises to HighY for HighSeconds. Placed things whose base is below the
-- high-tide water are destroyed (build high: on raised ground, or on/inside platforms, which stand above the water).
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local RunState = RS:WaitForChild("RunState")
local Tides = {}
local cfg, conn, water

local function setLevel(y, seconds)
	RunState:SetAttribute("TideLevel", y)
	TweenService:Create(water, TweenInfo.new(seconds or 0), { CFrame = CFrame.new(0, y - 2, 0) }):Play()
end

local function flood()
	local PlacementService = require(script.Parent.Parent.PlacementService)
	for _, obj in pairs(PlacementService:GetAll()) do
		local base = obj.Host and obj.Host.CFrame.Position.Y - obj.Host.Size.Y / 2 or obj.CFrame.Position.Y - obj.Size.Y / 2
		local raised = obj.Kind == "Platform" or (obj.Host and obj.Host.Kind == "Platform")
		if base < cfg.HighY and not raised and not obj.Dead then PlacementService:Damage(obj, math.huge) end
	end
end

function Tides.Start(c)
	cfg = c
	water = Instance.new("Part")
	water.Name = "TideWater"
	water.Anchored, water.CanCollide, water.CanQuery, water.CanTouch = true, false, false, false
	water.Material = Enum.Material.Glass
	water.Color = Color3.fromRGB(60, 150, 210)
	water.Transparency = 0.35
	water.Size = Vector3.new(1300, 4, 1300)
	water.Parent = require(script.Parent.Impacts).Folder()
	setLevel(cfg.LowY)
	conn = RunState:GetAttributeChangedSignal("Wave"):Connect(function()
		local wave = RunState:GetAttribute("Wave") or 0
		if not cfg or wave == 0 or wave % cfg.RiseEveryWaves ~= 0 then return end
		RS.Remotes.Announce:FireAllClients("Weather", { Name = "Tide", Text = ("HIGH TIDE in %d s! Low ground will flood"):format(cfg.WarnSeconds) })
		task.delay(cfg.WarnSeconds, function()
			if not cfg then return end
			setLevel(cfg.HighY, 4)
			task.wait(4)
			if not cfg then return end
			flood()
			task.wait(cfg.HighSeconds)
			if cfg then setLevel(cfg.LowY, 6) end
		end)
	end)
end

function Tides.Stop()
	cfg = nil
	if conn then conn:Disconnect() conn = nil end
	if water then water:Destroy() water = nil end
	RunState:SetAttribute("TideLevel", nil)
end

return Tides
