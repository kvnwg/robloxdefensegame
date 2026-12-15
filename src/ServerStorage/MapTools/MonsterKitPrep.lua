-- MonsterKitPrep (edit-time tool): turns a Creator Store monster into a kit model in ServerStorage.MonsterKit
-- for EnemyModels (enemy.Kit). Run from the command bar / MCP on a fresh clone:
--   require(game.ServerStorage.MapTools.MonsterKitPrep:Clone())(source, opts)
-- source: an asset id (number) or an instance. It is cloned / loaded, never changed.
--   * ProceduralModel (the cube3D "Stylized ..." family): only its generated parts are copied (the generator
--     scripts are left out). Its body-part groups (UpperTorso > Head / arms / LowerTorso > legs, wings, tail)
--     have their pivots on the joints, so each group gets an invisible bone at its pivot and the bones are joined
--     with R15-named Motor6Ds (HumanoidRootPart -Root-> LowerTorso -Waist-> UpperTorso -Neck-> Head, shoulders,
--     elbows, hips, knees, ...). Roblox R15 animation clips play on it, and every joint also carries the
--     procedural Anim attributes EnemyAnimController uses when the monster is too far away for a clip.
--   * Model with a single mesh (or a few loose parts): the biggest part becomes "Body" and the whole thing moves
--     with the procedural body pose (Walk / Hop / Fly / Float / Slither).
-- opts:
--   Name      kit name (required)
--   Height    height in studs at enemy Size 1 (the kit is scaled to it)
--   Yaw       degrees to turn it so it faces -Z (default 0)
--   Clips     true: play R15 animation clips (Anims) near the camera
--   Anims     { Walk = id, Run = id, Idle = id, Attack = id, Attack2 = id }
--   WalkRef   studs/s at which the walk clip plays at speed 1 (at Size 1; default 1.25 x Height)
--   RunRef    studs/s at which the run clip plays at speed 1 (at Size 1; default 3 x Height: Roblox's R15 run
--             is made for 16 studs/s on a ~5.3-stud character)
--   Stride    studs per procedural step cycle at Size 1 (default 0.9 x Height)
--   RigKind   procedural body pose: Walk (default) / Hop / Fly / Float / Slither
--   Bob       body bob amount for the procedural pose (default 0.12; a Hop rig's hop height)
--   Swing     leg swing in radians (default 0.5); ArmSwing (default 0.4)
--   Chop      how far the upper arms swing forward on a hit, radians (default: EnemyAnimController's 1.9)
--   Joints    per-joint overrides of the procedural attributes, keyed by group name ("Head", "Tail",
--             "LeftUpperArm", ...) or "Root" for the body pose: { Anim, Amp, Ph, Freq, Dir, Axis, Chop, Roll, Lean }
--             (Anim = "None" keeps a joint still). See EnemyAnimController for what each one does.
--   Puff      Color3 of the death poof (default: the most common part colour)
--   Glow      Color3 for a boss's light / aura
--   Drop      list of name patterns: parts / groups whose name contains one are removed (e.g. a held weapon)
--   MinPart   remove parts whose biggest side is below this fraction of the height (detail trim for hordes)
-- Returns the kit model.
local ServerStorage = game:GetService("ServerStorage")

local R15 = {
	UpperTorso = true, LowerTorso = true, Head = true,
	LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
	RightUpperArm = true, RightLowerArm = true, RightHand = true,
	LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
	RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
}
local JOINT_NAME = {
	UpperTorso = "Waist", Head = "Neck",
	LeftUpperArm = "LeftShoulder", LeftLowerArm = "LeftElbow", LeftHand = "LeftWrist",
	RightUpperArm = "RightShoulder", RightLowerArm = "RightElbow", RightHand = "RightWrist",
	LeftUpperLeg = "LeftHip", LeftLowerLeg = "LeftKnee", LeftFoot = "LeftAnkle",
	RightUpperLeg = "RightHip", RightLowerLeg = "RightKnee", RightFoot = "RightAnkle",
}
-- extra moving groups found by name (procedural only; clips leave them still)
local EXTRA = { { "Wing", "Flap", 0.55 }, { "Tail", "Sway", 0.35 }, { "Ear", "Sway", 0.12 }, { "Antenna", "Sway", 0.2 } }

local function asId(v)
	if typeof(v) == "number" then return "rbxassetid://" .. v end
	if typeof(v) == "string" and not v:find("://") then return "rbxassetid://" .. v end
	return v
end

local function mainColor(model)
	local counts, best, bestN = {}, nil, 0
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local k = p.Color:ToHex()
			counts[k] = (counts[k] or 0) + p.Size.X * p.Size.Y * p.Size.Z
			if counts[k] > bestN then best, bestN = p.Color, counts[k] end
		end
	end
	return best or Color3.fromRGB(200, 200, 200)
end

local function extraOf(name)
	for _, e in ipairs(EXTRA) do
		if name:find(e[1]) then return e end
	end
	return nil
end

local function isJoint(inst)
	return inst:IsA("Model") and (R15[inst.Name] or extraOf(inst.Name) ~= nil)
end

local function quiet(p)
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	pcall(function() p.CollisionFidelity = Enum.CollisionFidelity.Box end)
end

local function bone(name, pos, parent)
	local b = Instance.new("Part")
	b.Name = name
	b.Size = Vector3.new(0.2, 0.2, 0.2)
	b.CFrame = CFrame.new(pos)
	b.Transparency = 1
	b.CastShadow = false
	quiet(b)
	b.Parent = parent
	return b
end

local function motor(name, p0, p1, anim)
	local j = Instance.new("Motor6D")
	j.Name = name
	j.Part0, j.Part1 = p0, p1
	j.C0 = p0.CFrame:ToObjectSpace(p1.CFrame)
	j.C1 = CFrame.new()
	if anim then
		for k, v in pairs(anim) do j:SetAttribute(k, v) end
	end
	j.Parent = p1
	return j
end

-- copy the generated geometry of a ProceduralModel (or the children of a plain model) into a new plain Model
local function bake(source)
	local m = Instance.new("Model")
	local from = source:FindFirstChildWhichIsA("GeneratedFolder") or source
	for _, c in ipairs(from:GetChildren()) do
		if not (c:IsA("LuaSourceContainer") or (c:IsA("Folder") and c.Name == "PrimitiveGen")) then
			c:Clone().Parent = m
		end
	end
	-- a new Model takes its pivot (and so its bounding-box axes) from the first part put into it, which can be
	-- turned: keep the pivot upright so heights are measured along Y
	m.WorldPivot = CFrame.new(m.WorldPivot.Position)
	return m
end

return function(source, opts)
	assert(opts and opts.Name, "opts.Name required")
	if typeof(source) == "number" then
		source = game:GetObjects("rbxassetid://" .. source)[1]
	end
	local folder = ServerStorage:FindFirstChild("MonsterKit")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "MonsterKit"
		folder.Parent = ServerStorage
	end
	local old = folder:FindFirstChild(opts.Name)
	if old then old:Destroy() end

	local m = bake(source)
	-- nothing that runs, makes noise or takes clicks; old joints are rebuilt below
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("Humanoid") or d:IsA("Sound") or d:IsA("ClickDetector")
			or d:IsA("ProximityPrompt") or d:IsA("BillboardGui") or d:IsA("SurfaceGui") or d:IsA("JointInstance")
			or d:IsA("WeldConstraint") or d:IsA("AnimationController") then
			d:Destroy()
		end
	end
	if opts.Drop then
		for _, d in ipairs(m:GetDescendants()) do
			if d.Parent then
				for _, pat in ipairs(opts.Drop) do
					if d.Name:find(pat) then d:Destroy() break end
				end
			end
		end
	end

	-- face -Z, scale to Height, feet on y = 0, centred
	if opts.Yaw and opts.Yaw ~= 0 then
		m:PivotTo(CFrame.Angles(0, math.rad(opts.Yaw), 0) * m:GetPivot())
	end
	local _, size = m:GetBoundingBox()
	local height = opts.Height or size.Y
	m:ScaleTo(m:GetScale() * height / size.Y)
	local cf, size2 = m:GetBoundingBox()
	m:PivotTo(CFrame.new(-cf.X, size2.Y / 2 - cf.Y, -cf.Z) * m:GetPivot())
	-- move everything into a fresh model, so the kit's own scale factor is 1 at enemy Size 1
	local fresh = Instance.new("Model")
	fresh.Name = opts.Name
	for _, c in ipairs(m:GetChildren()) do c.Parent = fresh end
	m:Destroy()
	m = fresh

	if opts.MinPart then
		local min = opts.MinPart * height
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") and math.max(d.Size.X, d.Size.Y, d.Size.Z) < min then d:Destroy() end
		end
	end

	local groups = {}
	local hasR15 = false
	for _, d in ipairs(m:GetDescendants()) do
		if isJoint(d) then
			groups[d] = true
			if R15[d.Name] then hasR15 = true end
		end
	end

	local rig
	if hasR15 then
		rig = "R15"
		local rigFolder = Instance.new("Folder")
		rigFolder.Name = "Bones"
		rigFolder.Parent = m
		-- one bone per body-part group, at its pivot, axis-aligned with the model
		local boneOf = {}
		for g in pairs(groups) do
			boneOf[g] = bone(g.Name, g.WorldPivot.Position, rigFolder)
		end
		local function groupOf(inst)
			local a = inst.Parent
			while a and a ~= m do
				if boneOf[a] then return a end
				a = a.Parent
			end
			return nil
		end
		local lower, upper
		for g in pairs(groups) do
			if g.Name == "LowerTorso" and not lower then lower = g
			elseif g.Name == "UpperTorso" and not upper then upper = g end
		end
		local rootGroup = lower or upper
		local hrp = bone("HumanoidRootPart", rootGroup and rootGroup.WorldPivot.Position or Vector3.new(0, size2.Y / 2, 0), m)
		hrp.Size = Vector3.new(1, 1, 1)
		m.PrimaryPart = hrp

		local swing = opts.Swing or 0.5
		local armSwing = opts.ArmSwing or 0.4
		-- opts.Joints[name] overrides (never changes the shared PROC entries)
		local function withOverride(anim, name)
			local over = opts.Joints and opts.Joints[name]
			if not over then return anim end
			local a = table.clone(anim or {})
			for k, v in pairs(over) do a[k] = v end
			return a
		end
		local PROC = {
			Head = { Anim = "Nod", Amp = 0.08 },
			LeftUpperArm = { Anim = "Swing", Amp = armSwing, Ph = 0 },
			RightUpperArm = { Anim = "Swing", Amp = armSwing, Ph = math.pi },
			LeftUpperLeg = { Anim = "Swing", Amp = swing, Ph = math.pi },
			RightUpperLeg = { Anim = "Swing", Amp = swing, Ph = 0 },
		}
		-- joints in R15 order (HRP -> LowerTorso -> UpperTorso); the rest hang off their group's parent group
		for g, b in pairs(boneOf) do
			if g == rootGroup then
				motor("Root", hrp, b, withOverride({ Anim = "Body", Amp = opts.Bob or 0.12 }, "Root"))
			else
				local parentGroup
				if g == upper and lower then
					parentGroup = lower
				else
					parentGroup = groupOf(g)
					-- cube3D puts LowerTorso under UpperTorso; arms / head stay on the chest
					if parentGroup == lower and upper and not (g.Name:find("Leg") or g.Name:find("Foot") or g.Name:find("Tail")) then
						parentGroup = upper
					end
				end
				local p0 = parentGroup and boneOf[parentGroup] or hrp
				local anim = PROC[g.Name]
				local ex = extraOf(g.Name)
				if not anim and ex and not R15[g.Name] then
					anim = { Anim = ex[2], Amp = ex[3], Ph = math.random() * 0.6 }
					if ex[2] == "Flap" then
						anim.Freq = 9
						anim.Dir = (g.WorldPivot.Position.X < 0) and -1 or 1
					end
				end
				if opts.Chop and (g.Name == "LeftUpperArm" or g.Name == "RightUpperArm") then
					anim = table.clone(anim or {})
					anim.Chop = opts.Chop
				end
				motor(JOINT_NAME[g.Name] or (g.Name .. "Joint"), p0, b, withOverride(anim, g.Name))
			end
		end
		-- every visible part follows the bone of its group
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") and d.Parent ~= rigFolder and d ~= hrp then
				quiet(d)
				d.CastShadow = true
				local g = groupOf(d)
				local b = (g and boneOf[g]) or (rootGroup and boneOf[rootGroup]) or hrp
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = b, d
				w.Parent = d
			end
		end
		if opts.Clips then
			local ac = Instance.new("AnimationController")
			ac.Parent = m
			Instance.new("Animator").Parent = ac
		end
	else
		rig = "Parts"
		local parts = {}
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then table.insert(parts, d) end
		end
		table.sort(parts, function(a, b)
			return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
		end)
		local body = parts[1]
		body.Name = "Body"
		body.Parent = m
		m.PrimaryPart = body
		for _, p in ipairs(parts) do
			quiet(p)
			if p ~= body then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = body, p
				w.Parent = p
			end
		end
		m:SetAttribute("Bob", opts.Bob or 0.18)
	end

	m:SetAttribute("Rig", rig)
	m:SetAttribute("RigKind", opts.RigKind or "Walk")
	m:SetAttribute("Clips", opts.Clips == true and rig == "R15")
	m:SetAttribute("Height", height)
	m:SetAttribute("Stride", opts.Stride or 0.9 * height)
	m:SetAttribute("WalkRef", opts.WalkRef or 1.25 * height)
	m:SetAttribute("RunRef", opts.RunRef or 3 * height)
	m:SetAttribute("Puff", opts.Puff or mainColor(m))
	if opts.Glow then m:SetAttribute("Glow", opts.Glow) end
	if opts.Anims then
		for k, v in pairs(opts.Anims) do
			m:SetAttribute("Anim_" .. k, asId(v))
		end
	end
	local n = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then n += 1 end
	end
	m:SetAttribute("PartCount", n)
	m.Parent = folder
	return m
end
