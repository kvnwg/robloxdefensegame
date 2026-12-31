-- EnemyRagdollController: when an enemy is killed, a local copy of it falls apart at its joints and tumbles,
-- then fades out. Client only (no server physics, nothing replicates).
--
-- When an enemy is killed the server (EnemyService.remove) sets model attribute Dead = true (and DeathFrom = where
-- the killing shot came from), moves the model out of workspace.Enemies into workspace.DyingEnemies and destroys it
-- Fx.Ragdoll.ServerLinger seconds later. So the copy is made from the enemy exactly as it looks right then (mid-walk
-- pose included), and the original is hidden on this client at once. Works for every enemy model:
--   * each animated bone (a Motor6D's Part1) becomes one rigid chunk holding the visible parts welded to it
--     (the chunk's biggest part is its solid one, so it rests on the ground the way it looks),
--   * chunks are joined with BallSocketConstraints at the joint positions,
--   * the whole thing gets a push away from the turret that killed it (or back from its facing), a pop up and a
--     random tumble.
-- Limits and timings: Data.Fx.Ragdoll. With Settings > Performance (player attribute LowFx) it is skipped
-- unless Fx.Ragdoll.LowFx is true.
-- Kill pause (Data.HitReact.Kill, 2026-12-18): first the killed monster stands where it was hit, white, for a moment
-- (EnemyHitReactController.KillFlash); then the copy is made and eases back from white as it falls (FromWhite), or,
-- with no ragdoll, the monster fades out where it stood (FadeOut). Kills over the flash budget fall at once.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Fx = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Fx"))
local CFG = Fx.Ragdoll or {}

local EnemyRagdollController = {}

local active = {}   -- list of { Model, Parts, Born }
local partsInUse = 0
local folder

local function cfg(k, d)
	local v = CFG[k]
	if v == nil then return d end
	return v
end

local function lowFx()
	local p = Players.LocalPlayer
	return p and p:GetAttribute("LowFx") == true and not cfg("LowFx", false)
end

-- takes a ragdoll out of the budget at once and removes it, fading it out over `fade` seconds (0 = at once)
local function clear(entry, fade)
	if entry.Gone then return end
	entry.Gone = true
	partsInUse -= entry.Parts
	local m = entry.Model
	if not m then return end
	if not fade or fade <= 0 then
		m:Destroy()
		return
	end
	local info = TweenInfo.new(fade, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			TweenService:Create(p, info, { Transparency = 1 }):Play()
		end
	end
	task.delay(fade, function()
		m:Destroy()
	end)
end

local function visible(p)
	return p:IsA("BasePart") and p.Transparency < 1 and p.Name ~= "Root" and p.Name ~= "HumanoidRootPart"
end

-- the bone (or other part) a visible part is attached to
local function ownerOf(p, isBone)
	for _, c in ipairs(p:GetChildren()) do
		if c:IsA("WeldConstraint") then
			local o = c.Part0 == p and c.Part1 or c.Part0
			if o and isBone[o] then return o end
		elseif c:IsA("JointInstance") then
			local o = c.Part0 == p and c.Part1 or c.Part0
			if o and isBone[o] then return o end
		end
	end
	return nil
end

-- the original stays a moment on the server: hide it here (parts, health bar, effects), whether or not it ragdolls;
-- `partsToo` false keeps its body showing (it stands white through a kill pause, Data.HitReact.Kill)
local function hideOriginal(model, partsToo)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			if partsToo ~= false then
				d.LocalTransparencyModifier = 1
			end
		elseif d:IsA("LayerCollector") then
			d.Enabled = false
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail") then
			d.Enabled = false
		end
	end
end

local function volume(p)
	return p.Size.X * p.Size.Y * p.Size.Z
end

local function strip(clone)
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Constraint") or d:IsA("LuaSourceContainer")
			or d:IsA("BillboardGui") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Light") then
			d:Destroy()
		end
	end
end

-- would this monster ragdoll right now (on, close enough to the camera)? The part budget is checked in ragdoll.
local function canRagdoll(model)
	if not folder or lowFx() then return false end
	local root = model:FindFirstChild("Root") or model.PrimaryPart
	local cam = workspace.CurrentCamera
	if not root or not cam then return false end
	return (root.Position - cam.CFrame.Position).Magnitude <= cfg("Radius", 120)
end

-- returns the ragdoll Model it made, or nil
local function ragdoll(model)
	if not canRagdoll(model) then return end
	local root = model:FindFirstChild("Root") or model.PrimaryPart

	-- bones: parts moved by Motor6Ds (plus the root they hang from)
	local isBone, motors = {}, {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part0 and d.Part1 then
			isBone[d.Part0] = true
			isBone[d.Part1] = true
			table.insert(motors, d)
		end
	end
	local pieces = {}  -- bone -> list of visible parts
	local fallback = root
	local count = 0
	for _, d in ipairs(model:GetDescendants()) do
		if visible(d) then
			-- baked kits (MonsterKitBake) make a bone's biggest piece the bone itself
			local o = isBone[d] and d or ownerOf(d, isBone) or fallback
			pieces[o] = pieces[o] or {}
			table.insert(pieces[o], d)
			count += 1
		end
	end
	if count == 0 then return end

	-- at most MaxChunks pieces: the bones carrying the most get one each, the others ride on the nearest of those above
	-- them (a goblin breaks into body, head and limbs instead of 18 bits; every piece costs physics on phones)
	local parentOf = {}
	for _, m in ipairs(motors) do parentOf[m.Part1] = m.Part0 end
	local maxChunks = cfg("MaxChunks", 6)
	local bones = {}
	for bone, parts in pairs(pieces) do
		local v = 0
		for _, p in ipairs(parts) do v += volume(p) end
		table.insert(bones, { Bone = bone, V = v })
	end
	if #bones > maxChunks then
		table.sort(bones, function(a, b) return a.V > b.V end)
		local keep = {}
		for i = 1, maxChunks do keep[bones[i].Bone] = true end
		for i = maxChunks + 1, #bones do
			local b = bones[i].Bone
			local up, guard = parentOf[b], 0
			while up and not keep[up] and guard < 32 do
				up = parentOf[up]
				guard += 1
			end
			local into = (up and keep[up]) and up or bones[1].Bone
			for _, p in ipairs(pieces[b]) do table.insert(pieces[into], p) end
			pieces[b] = nil
		end
	end

	-- budget: the oldest ragdolls fade out fast until this one fits (in a horde they would otherwise pop away)
	local maxActive, maxParts = cfg("MaxActive", 10), cfg("MaxParts", 400)
	if count > maxParts then return end
	while #active > 0 and (#active >= maxActive or partsInUse + count > maxParts) do
		clear(table.remove(active, 1), cfg("EvictFade", 0.15))
	end

	local rag = Instance.new("Model")
	rag.Name = "Ragdoll"
	local chunkOf = {}
	-- pieces don't collide with each other (EnemyService registers the group on the server)
	local group = PhysicsService:IsCollisionGroupRegistered("Ragdoll") and "Ragdoll" or nil
	for bone, parts in pairs(pieces) do
		table.sort(parts, function(a, b) return volume(a) > volume(b) end)
		local main
		for _, p in ipairs(parts) do
			local c = p:Clone()
			strip(c)
			c.LocalTransparencyModifier = 0
			c.Anchored = false
			c.CanCollide = false
			c.CanTouch = false
			c.CanQuery = false
			c.Massless = false
			c.CFrame = p.CFrame
			if group then c.CollisionGroup = group end
			c.Parent = rag
			if not main then
				main = c
				main.CanCollide = true -- one solid part per chunk keeps it on the ground
			else
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = main, c
				w.Parent = c
			end
		end
		chunkOf[bone] = main
	end
	-- joints: walk up from a motor's Part0 to the nearest bone that has a chunk
	local function chunkAbove(b)
		local guard = 0
		while b and guard < 32 do
			if chunkOf[b] then return chunkOf[b] end
			b = parentOf[b]
			guard += 1
		end
		return nil
	end
	for _, m in ipairs(motors) do
		local a = chunkOf[m.Part1]
		local b = chunkAbove(m.Part0)
		if a and b and a ~= b then
			local pos = (m.Part0.CFrame * m.C0).Position -- the joint itself (a folded bone's centre isn't on it)
			local a0 = Instance.new("Attachment")
			a0.WorldPosition = pos
			a0.Parent = a
			local a1 = Instance.new("Attachment")
			a1.WorldPosition = pos
			a1.Parent = b
			local bs = Instance.new("BallSocketConstraint")
			bs.Attachment0, bs.Attachment1 = a0, a1
			bs.LimitsEnabled = true
			bs.UpperAngle = 70
			bs.TwistLimitsEnabled = true
			bs.TwistLowerAngle, bs.TwistUpperAngle = -40, 40
			bs.Parent = a
		end
	end
	rag.Parent = folder

	-- push: back from its facing, up, and a tumble; big enemies move less
	local size = math.max(1, root.Size.X / 2) -- same size measure PolishFxController uses
	local boss = model:GetAttribute("IsBoss") == true
	local look = root.CFrame.LookVector
	local back = Vector3.new(-look.X, 0, -look.Z)
	local from = model:GetAttribute("DeathFrom")
	if typeof(from) == "Vector3" then
		local away = root.Position - from
		away = Vector3.new(away.X, 0, away.Z)
		if away.Magnitude > 0.5 then back = away end
	end
	if back.Magnitude < 0.1 then back = Vector3.new(0, 0, 1) end
	back = back.Unit
	local damp = 1 / math.sqrt(size)
	local vel = back * cfg("Knockback", 14) * damp + Vector3.new(0, cfg("Pop", 16) * damp, 0)
	local spin = cfg("Spin", 6) * damp
	for _, c in pairs(chunkOf) do
		c.AssemblyLinearVelocity = vel + Vector3.new(math.random() - 0.5, math.random() * 0.5, math.random() - 0.5) * 6 * damp
		c.AssemblyAngularVelocity = Vector3.new(math.random() * 2 - 1, math.random() * 2 - 1, math.random() * 2 - 1) * spin
	end

	local entry = { Model = rag, Parts = count, Born = os.clock() }
	partsInUse += count
	table.insert(active, entry)

	local life = boss and cfg("BossLife", 3.5) or cfg("Life", 2.2)
	task.delay(life, function()
		if entry.Gone then return end
		local fade = cfg("FadeTime", 0.45)
		local info = TweenInfo.new(fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, p in ipairs(rag:GetDescendants()) do
			if p:IsA("BasePart") then
				TweenService:Create(p, info, { Transparency = 1 }):Play()
			end
		end
		task.delay(fade, function()
			for i, e in ipairs(active) do
				if e == entry then table.remove(active, i) break end
			end
			clear(entry)
		end)
	end)
	return rag
end

local hitReact -- EnemyHitReactController (loaded on first use; false if missing)
local function hitReactMod()
	if hitReact == nil then
		local mod = script.Parent:FindFirstChild("EnemyHitReactController")
		local ok, m = pcall(function()
			return mod and require(mod)
		end)
		hitReact = (ok and type(m) == "table" and m.Restore) and m or false
	end
	return hitReact
end

-- a monster killed mid-flash with no kill flash gets its own colours back before the copy
local function unflash(model)
	local hr = hitReactMod()
	if hr then
		pcall(hr.Restore, model)
	end
end

-- the kill flash (Data.HitReact.Kill): seconds the killed monster stands white, or nil
local function killFlash(model)
	local hr = hitReactMod()
	if not (hr and hr.KillFlash) then return nil end
	local ok, pause = pcall(hr.KillFlash, model)
	if ok and type(pause) == "number" and pause > 0 then return pause end
	return nil
end

local function fallNow(model)
	unflash(model)
	local ok, err = pcall(ragdoll, model)
	if not ok then warn("[EnemyRagdollController] " .. tostring(err)) end
	hideOriginal(model)
end

local function die(model)
	if model:GetAttribute("HoldKind") == "Gone" then hideOriginal(model) return end -- (eaten: it died in there, TurretFx.Held)
	local pause = killFlash(model)
	if not pause then
		fallNow(model)
		return
	end
	-- (2026-12-18, user: "they don't flash white and pause for 0.2 seconds when hit right now") a killing hit never
	-- showed the flash or the stop; now the monster stands white where it was hit for `pause`, its health bar and
	-- effects gone at once, then falls apart easing back to its colours, or fades out where it stood
	hideOriginal(model, false)
	task.delay(pause, function()
		local hr = hitReactMod()
		if model.Parent and canRagdoll(model) then
			pcall(hr.EndKill, model) -- its own colours back: the ragdoll is copied from them
			local ok, rag = pcall(ragdoll, model)
			if not ok then
				warn("[EnemyRagdollController] " .. tostring(rag))
				rag = nil
			end
			if rag then
				pcall(hr.FromWhite, rag)
			end
			hideOriginal(model)
			return
		end
		local ok = pcall(hr.FadeOut, model, nil, function()
			hideOriginal(model)
		end)
		if not ok then
			hideOriginal(model)
		end
	end)
end

local function watch(model)
	if not model:IsA("Model") then return end
	if model:GetAttribute("Dead") then
		die(model)
		return
	end
	local conn
	conn = model:GetAttributeChangedSignal("Dead"):Connect(function()
		if model:GetAttribute("Dead") then
			conn:Disconnect()
			die(model)
		end
	end)
	model.AncestryChanged:Connect(function(_, parent)
		if not parent and conn.Connected then conn:Disconnect() end
	end)
end

function EnemyRagdollController:Start()
	folder = Instance.new("Folder")
	folder.Name = "Ragdolls"
	folder.Parent = workspace
	task.spawn(function()
		local enemies = workspace:WaitForChild("Enemies", 60)
		if not enemies then return end
		for _, m in ipairs(enemies:GetChildren()) do watch(m) end
		enemies.ChildAdded:Connect(watch)
	end)
end

return EnemyRagdollController
