-- LobbyTrain: runs the little train of the Grasslands portal (MapTools.LobbyPortalScapes) on the client.
-- The Train model carries Center (CFrame), Radius, Speed (rad/s) and Spacing (rad between cars); each car model
-- has Index (0 = engine). Cars face -Z, which is the direction of travel for a growing angle.
local RunService = game:GetService("RunService")

local LobbyTrain = {}

function LobbyTrain.Setup(ctx)
	local scapes = ctx.Lobby:WaitForChild("PortalScapes", 30)
	if not scapes then return end
	local trains = {}
	for _, d in ipairs(scapes:GetDescendants()) do
		if d:IsA("Model") and d.Name == "Train" and typeof(d:GetAttribute("Center")) == "CFrame" then
			local cars = {}
			for _, c in ipairs(d:GetChildren()) do
				local root = c:IsA("Model") and (c.PrimaryPart or c:FindFirstChildWhichIsA("BasePart", true))
				if root then
					-- weld the car to one anchored root here on the client: moving it moves one part, not each
					for _, p in ipairs(c:GetDescendants()) do
						if p:IsA("BasePart") and p ~= root then
							p.Anchored = false
							local w = Instance.new("WeldConstraint")
							w.Part0, w.Part1 = root, p
							w.Parent = p
						end
					end
					root.Anchored = true
					table.insert(cars, { Root = root, RootOff = c:GetPivot():ToObjectSpace(root.CFrame),
						Index = c:GetAttribute("Index") or 0 })
				end
			end
			table.insert(trains, {
				Center = d:GetAttribute("Center"), Radius = d:GetAttribute("Radius") or 16,
				Speed = d:GetAttribute("Speed") or 0.3, Spacing = d:GetAttribute("Spacing") or 0.36, Cars = cars,
			})
		end
	end
	if #trains == 0 then return end
	local t0 = os.clock()
	local RANGE = 260 -- studs from the camera; past it the train stands still (it picks up where the clock says)
	local roots, cframes = {}, {}
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not ctx.Alive() then conn:Disconnect() return end
		local t = os.clock() - t0
		local cam = workspace.CurrentCamera
		local camPos = cam and cam.CFrame.Position
		table.clear(roots)
		table.clear(cframes)
		for _, tr in ipairs(trains) do
			if camPos and (tr.Center.Position - camPos).Magnitude > RANGE + tr.Radius then continue end
			for _, car in ipairs(tr.Cars) do
				local a = t * tr.Speed - car.Index * tr.Spacing
				roots[#roots + 1] = car.Root
				cframes[#cframes + 1] = tr.Center * CFrame.Angles(0, a, 0) * CFrame.new(tr.Radius, 0, 0) * car.RootOff
			end
		end
		if #roots > 0 then
			workspace:BulkMoveTo(roots, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return LobbyTrain
