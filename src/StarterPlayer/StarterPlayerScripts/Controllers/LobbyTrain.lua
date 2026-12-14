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
				if c:IsA("Model") then table.insert(cars, { Model = c, Index = c:GetAttribute("Index") or 0 }) end
			end
			table.insert(trains, {
				Center = d:GetAttribute("Center"), Radius = d:GetAttribute("Radius") or 16,
				Speed = d:GetAttribute("Speed") or 0.3, Spacing = d:GetAttribute("Spacing") or 0.36, Cars = cars,
			})
		end
	end
	if #trains == 0 then return end
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not ctx.Alive() then conn:Disconnect() return end
		local t = os.clock() - t0
		for _, tr in ipairs(trains) do
			for _, car in ipairs(tr.Cars) do
				local a = t * tr.Speed - car.Index * tr.Spacing
				car.Model:PivotTo(tr.Center * CFrame.Angles(0, a, 0) * CFrame.new(tr.Radius, 0, 0))
			end
		end
	end)
end

return LobbyTrain
