-- LookController: tells the server where this player's camera looks, for turrets that mind being looked at (Garden Gnomes;
-- Services.Onlookers). Only while one of them asks (workspace attribute LooksWanted), a few times a second, and less often while the
-- camera rests.
local RS = game:GetService("ReplicatedStorage")
local E = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("TurretActRules")).Eyes

local LookController = {}

function LookController:Start()
	local remote = RS:WaitForChild("Remotes"):WaitForChild("LookAt")
	local pos, dir, sentAt = Vector3.zero, Vector3.zero, -math.huge
	while true do
		task.wait(1 / E.Hz)
		local cam = workspace.CurrentCamera
		if cam and workspace:GetAttribute("LooksWanted") then
			local p, d, now = cam.CFrame.Position, cam.CFrame.LookVector, os.clock()
			if now - sentAt > E.Fresh * 0.4 or (p - pos).Magnitude > 1 or d:Dot(dir) < 0.9995 then
				pos, dir, sentAt = p, d, now
				-- (half of how wide it sees: the wider way of the screen)
				local view = cam.ViewportSize
				local up = math.tan(math.rad(cam.FieldOfView / 2))
				local half = math.deg(math.atan(up * math.max(view.X / math.max(view.Y, 1), 1)))
				remote:FireServer(p, d, half)
			end
		end
	end
end

return LookController
