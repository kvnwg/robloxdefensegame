-- Impacts: shared helper for falling rocks (Eruption) and meteors. Shows a warning ring, drops a rock,
-- then damages placed things (fraction of max health) and players (fraction of max health) in Radius.
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Impacts = {}

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function groundAt(x, z)
	rayParams.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -1200, 0), rayParams)
	return hit and hit.Position or Vector3.new(x, 0, z)
end

local function folder()
	local f = workspace:FindFirstChild("Hazards")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Hazards"
		f.Parent = workspace
	end
	return f
end
Impacts.Folder = folder
Impacts.GroundAt = groundAt

-- Picks n targets: about half aimed at placed things, the rest random within the build area.
function Impacts.PickTargets(n, buildRadius)
	local PlacementService = require(script.Parent.Parent.PlacementService)
	local list = {}
	for _, obj in pairs(PlacementService:GetAll()) do table.insert(list, obj) end
	local rng = Random.new()
	local out = {}
	for i = 1, n do
		if #list > 0 and i % 2 == 1 then
			local o = list[rng:NextInteger(1, #list)]
			local p = o.CFrame.Position + Vector3.new(rng:NextNumber(-6, 6), 0, rng:NextNumber(-6, 6))
			table.insert(out, groundAt(p.X, p.Z))
		else
			local a, r = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * (buildRadius or 300)
			table.insert(out, groundAt(math.cos(a) * r, math.sin(a) * r))
		end
	end
	return out
end

function Impacts.Strike(pos, radius, structFrac, playerFrac, color, delaySeconds)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch = true, false, false, false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 60, 40)
	ring.Transparency = 0.5
	ring.Size = Vector3.new(0.4, radius * 2, radius * 2)
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = folder()
	local rock = Instance.new("Part")
	rock.Shape = Enum.PartType.Ball
	rock.Anchored, rock.CanCollide, rock.CanQuery, rock.CanTouch = true, false, false, false
	rock.Material = Enum.Material.Neon
	rock.Color = color
	rock.Size = Vector3.new(5, 5, 5)
	rock.CFrame = CFrame.new(pos + Vector3.new(30, 160, 30))
	rock.Parent = folder()
	local t = delaySeconds or 1.6
	TweenService:Create(rock, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(pos) }):Play()
	task.delay(t, function()
		ring:Destroy()
		rock:Destroy()
		RS.Remotes.TurretFx:FireAllClients(pos, { pos }, "Mine", color, radius)
		local PlacementService = require(script.Parent.Parent.PlacementService)
		for _, obj in pairs(PlacementService:GetAll()) do
			local p = obj.CFrame.Position
			if Vector3.new(p.X - pos.X, 0, p.Z - pos.Z).Magnitude <= radius + math.max(obj.Size.X, obj.Size.Z) / 2 then
				PlacementService:Damage(obj, obj.MaxHealth * structFrac)
			end
		end
		for _, pl in ipairs(Players:GetPlayers()) do
			local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
			if root and hum and (root.Position - pos).Magnitude <= radius + 2 then
				hum:TakeDamage(hum.MaxHealth * playerFrac)
				pl:SetAttribute("EnvHurtAt", os.clock())
			end
		end
	end)
end

return Impacts
