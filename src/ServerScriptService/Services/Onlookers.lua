-- Onlookers: is anybody looking there? (Garden Gnomes only move when nobody does; TURRET-BUILD.md "Is anybody looking".)
-- A player looks where his camera does. Clients send that a few times a second (LookController, Remotes.LookAt: where the camera is,
-- which way it looks, how wide its view is), only while somebody asks here (workspace attribute LooksWanted). It is checked: a camera
-- can't be far from its character or see more than a camera does. Without word from a client his character's face counts.
-- Only for looks and for fun: nothing that pays or hurts more may hang on it. Numbers: Data.TurretActRules Eyes.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local E = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("TurretActRules")).Eyes
local V3 = Vector3.new

local Onlookers = {}
local looks = {} -- [player] = { At, Pos, Dir, Half (radians), Window, Packets }
local asked = -math.huge

local function finite(v) return v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5 end

local function onLook(player, pos, dir, half)
	if typeof(pos) ~= "Vector3" or typeof(dir) ~= "Vector3" or type(half) ~= "number" or half ~= half then return end
	if not finite(pos) or not finite(dir) or dir.Magnitude < 0.5 or dir.Magnitude > 1.5 then return end
	local now = os.clock()
	local l = looks[player]
	if not l then
		l = { Window = now, Packets = 0 }
		looks[player] = l
	end
	if now - l.Window >= 1 then l.Window, l.Packets = now, 0 end
	l.Packets += 1
	if l.Packets > E.Hz * 3 then return end
	l.At, l.Pos, l.Dir, l.Half = now, pos, dir.Unit, math.rad(math.clamp(half, E.HalfMin, E.HalfMax))
end

-- Does anybody (any player of the run) have the point, or something r studs round it, in view?
function Onlookers.Sees(point: Vector3, r: number?): boolean
	local now = os.clock()
	if now - asked > 1 then workspace:SetAttribute("LooksWanted", true) end
	asked = now
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then continue end
		local head = root.Position + V3(0, 1.5, 0)
		local l = looks[player]
		local pos, dir, half
		if l and l.At and now - l.At <= E.Fresh and (l.Pos - head).Magnitude <= E.FromHead then
			pos, dir, half = l.Pos, l.Dir, l.Half
		else
			pos, dir, half = head, root.CFrame.LookVector, math.rad(E.Facing)
		end
		local to = point - pos
		local d = to.Magnitude
		if d <= (r or 0) + 0.1 then return true end
		if d <= E.Far then
			local wide = half + math.asin(math.min((r or 0) / d, 1))
			if to:Dot(dir) >= d * math.cos(math.min(wide, math.pi)) then return true end
		end
	end
	return false
end

function Onlookers:Init()
	local Remotes = RS:WaitForChild("Remotes")
	local remote = Remotes:FindFirstChild("LookAt")
	if not remote then
		remote = Instance.new("UnreliableRemoteEvent")
		remote.Name = "LookAt"
		remote.Parent = Remotes
	end
	remote.OnServerEvent:Connect(onLook)
	Players.PlayerRemoving:Connect(function(player) looks[player] = nil end)
	task.spawn(function()
		while true do
			task.wait(2)
			if workspace:GetAttribute("LooksWanted") and os.clock() - asked > E.Forget then workspace:SetAttribute("LooksWanted", nil) end
		end
	end)
end

return Onlookers
