-- EnemyModels: builds chunky low-poly enemy models from Enemies data (no assets needed).
-- Each model: invisible anchored "Root" (moved by EnemyService) with welded body parts,
-- and an overhead health bar. Templates are built once per enemy Id, then cloned.

local EnemyModels = {}
local templates = {}

local function part(props)
	local p = Instance.new("Part")
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.Massless = true
	for k, v in pairs(props) do p[k] = v end
	return p
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

-- Height of Root above the ground for a walking enemy of scale s.
function EnemyModels.RootHeight(enemy)
	if enemy.Flying then return 8 + enemy.Size * 2 end
	return 2.3 * enemy.Size
end

-- Horizontal radius of the body, used to stop at the Core's edge.
function EnemyModels.Radius(enemy)
	return 1.6 * enemy.Size
end

local function build(enemy)
	local s = enemy.Size
	local model = Instance.new("Model")
	model.Name = enemy.Id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	local root = part({ Name = "Root", Size = Vector3.new(2, 2, 2) * s, Transparency = 1, Anchored = true, CanQuery = false })
	root.Parent = model
	model.PrimaryPart = root

	local function add(p, offset)
		p.CFrame = root.CFrame * offset
		p.Parent = model
		weld(root, p)
		return p
	end

	-- Body (front is -Z)
	local bodySize = Vector3.new(3, 3, 3) * s
	add(part({ Name = "Body", Size = bodySize, Color = enemy.Color }), CFrame.new())
	add(part({ Name = "Top", Size = Vector3.new(2.2, 0.8, 2.2) * s, Color = enemy.Color:Lerp(Color3.new(1, 1, 1), 0.2) }), CFrame.new(0, 1.9 * s, 0))
	-- Eyes
	for _, x in ipairs({ -0.7, 0.7 }) do
		add(part({ Name = "Eye", Size = Vector3.new(0.8, 0.9, 0.2) * s, Color = Color3.new(1, 1, 1) }), CFrame.new(x * s, 0.5 * s, -1.55 * s))
		add(part({ Name = "Pupil", Size = Vector3.new(0.4, 0.5, 0.2) * s, Color = Color3.fromRGB(25, 25, 25) }), CFrame.new(x * s, 0.45 * s, -1.65 * s))
	end
	if enemy.Flying then
		for _, x in ipairs({ -1, 1 }) do
			add(part({ Name = "Wing", Size = Vector3.new(2.4, 0.2, 1.4) * s, Color = Color3.fromRGB(230, 240, 255), Transparency = 0.3 }), CFrame.new(x * 2.4 * s, 0.6 * s, 0.3 * s) * CFrame.Angles(0, 0, math.rad(15 * x)))
		end
	else
		for _, x in ipairs({ -0.8, 0.8 }) do
			add(part({ Name = "Foot", Size = Vector3.new(1, 0.8, 1.4) * s, Color = enemy.Color:Lerp(Color3.new(0, 0, 0), 0.45) }), CFrame.new(x * s, -1.9 * s, -0.2 * s))
		end
	end
	if enemy.IsBoss then
		for i = -1, 1 do
			add(part({ Name = "Spike", Size = Vector3.new(0.6, 1.4, 0.6) * s, Color = Color3.fromRGB(255, 214, 90), Material = Enum.Material.Neon }), CFrame.new(i * 0.8 * s, 2.9 * s, 0) * CFrame.Angles(0, math.rad(45), 0))
		end
	end

	-- Health bar
	local gui = Instance.new("BillboardGui")
	gui.Name = "HealthBar"
	gui.Size = UDim2.fromScale(4 * math.max(1, s * 0.7), 0.5 * math.max(1, s * 0.5))
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.2 * s + 1, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = enemy.IsBoss and 400 or 150
	gui.Adornee = root
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = enemy.IsBoss and Color3.fromRGB(255, 70, 70) or Color3.fromRGB(110, 230, 90)
	fill.BorderSizePixel = 0
	fill.Parent = back
	gui.Parent = root

	model:SetAttribute("EnemyId", enemy.Id)
	model:SetAttribute("IsBoss", enemy.IsBoss)
	return model
end

function EnemyModels.Create(enemy)
	local t = templates[enemy.Id]
	if not t then
		t = build(enemy)
		templates[enemy.Id] = t
	end
	return t:Clone()
end

return EnemyModels
