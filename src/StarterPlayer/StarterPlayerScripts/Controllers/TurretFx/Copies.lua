-- Copies: what a turret that has become another one looks like on this client (item.Act.Copies: the Copycat; server: t:Copy in
-- Services.TurretActs). The attributes Copy (which turret) and CopyShow (the ShowId of its messages) say so. That turret's model is
-- built here, as big as its host and in the host's own paint, and stands on the host's foot; its own show (TurretShows.<Id>)
-- plays on it, with its own messages and with the states the server writes on the host as Copy_<name>. Its head follows the host's aim.
-- The host's show goes on beside it (the painter who dabs at it). How it looks: item.Act.Copies.
local RS = game:GetService("ReplicatedStorage")
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local ItemModels = require(RS.Shared.Util.ItemModels)
local TurretRules = require(RS.Shared.Util.TurretRules)
local TurretAim = require(script.Parent.Parent.TurretAimController)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)

local Copies = {}
local by = {} -- [host's stage] = { Model, Id (its CopyShow), Full (its size), T0, Foot }

local FROM, OVER = 0.12, 1.7 -- it pops up from this share of its size, with this much of an overshoot

local function folder()
	local f = workspace:FindFirstChild("ClientFx")
	if not f then
		f = Instance.new("Folder")
		f.Name, f.Parent = "ClientFx", workspace
	end
	return f
end

-- the host's colours, by how bright a part was (one painter for each list of colours: the things of its shows are kept by it)
local painters = {}
local function painter(paint)
	painters[paint] = painters[paint] or function(c: Color3): Color3
		local light = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
		for _, e in ipairs(paint) do if light <= e[1] then return e[2] end end
		return paint[#paint][2]
	end
	return painters[paint]
end

local function place(e, k)
	e.Model:ScaleTo(e.Full * k)
	e.Model:PivotTo(e.Foot * CFrame.new(0, e.High * k / 2, 0))
end

local function drop(s)
	local e = by[s]
	if not e then return end
	by[s] = nil
	if e.Up then s.Copies.Remove(e.Model) end
	TurretAim.Untrack(e.Model)
	e.Model:Destroy()
end

-- up it is: from now on its own show plays
local function up(s, e)
	place(e, 1)
	e.Up = true
	TurretAim.Track(e.Model)
	s.Copies.Add(e.Model, e.Item, e.Paint)
end

-- a state of it as the server writes it on the host: what it is called on a turret of its own (somebody pilots it: Services.PilotService)
local function own(name: string): string
	return name == "Copy_Piloting" and "Piloting" or "Act_" .. string.sub(name, 6)
end

local function begin(s, id: string, showId: number)
	local item = ItemCatalog.ById[id]
	if not item or not item.Act then return end
	local C, host = s.A.Copies, s.Model
	local it = TurretRules.CopyOf(item, s.Item)
	it.ModelScale, it.Bare = s.Scale * C.Fit, true
	local mutation = host:GetAttribute("Mutation")
	local ok, model = pcall(ItemModels.Build, it, mutation)
	if not ok or not model or not model.PrimaryPart then
		warn("[TurretShow] a copy of " .. id .. ": " .. tostring(model))
		return
	end
	local paint = painter(C.Paint)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			if p ~= model.PrimaryPart then
				p.Color = paint(p.Color)
				ItemModels.TintPart(p, mutation)
			end
		end
	end
	for name, v in pairs({ ItemId = id, Category = "Turret", Owner = host:GetAttribute("Owner"), MannedBy = host:GetAttribute("MannedBy"), Mutation = mutation, ShowId = showId,
		AimAt = host:GetAttribute("AimAt"), AimTime = host:GetAttribute("AimTime") }) do
		model:SetAttribute(name, v)
	end
	for name, v in pairs(host:GetAttributes()) do
		if string.sub(name, 1, 5) == "Copy_" then model:SetAttribute(own(name), v) end
	end
	local hb = s.Hitbox
	local e = { Model = model, Id = showId, Item = it, Paint = paint, Full = model:GetScale(), High = model.PrimaryPart.Size.Y, T0 = s.At + C.After, Alpha = 0,
		Foot = hb.CFrame * CFrame.new(0, C.Stand * s.Scale - hb.Size.Y / 2, 0) }
	by[s] = e
	place(e, FROM)
end

-- The show controller tells it about a turret that can copy (add, remove: how a model of another turret joins and leaves the shows).
function Copies.Watch(s, add, remove)
	s.Copies = { Add = add, Remove = remove }
end
Copies.Drop = drop

-- An attribute of the host changed.
function Copies.Changed(s, name: string)
	local e = by[s]
	if not e then return end
	if name == "AimAt" or name == "AimTime" or name == "MannedBy" then
		e.Model:SetAttribute(name, s.Model:GetAttribute(name))
	elseif string.sub(name, 1, 5) == "Copy_" then
		e.Model:SetAttribute(own(name), s.Model:GetAttribute(name))
	end
end

-- Every frame, before the shows: who has become what.
function Copies.Step(s, now: number)
	local id = s.Model:GetAttribute("CopyShow")
	local e = by[s]
	if e and e.Id ~= id then
		drop(s)
		e = nil
	end
	if id and not e and s.Failed ~= id then
		begin(s, s.Model:GetAttribute("Copy"), id)
		e = by[s]
		if not e then s.Failed = id end
	end
	if not e then return end
	-- (the player who mans it sees neither the gun nor what it has become: ManningController hides the host's parts)
	local gun = s.List[1] and s.List[1].Parts[1]
	local alpha = gun and gun.LocalTransparencyModifier or 0
	if alpha ~= e.Alpha then
		e.Alpha = alpha
		for _, p in ipairs(e.Model:GetDescendants()) do
			if p:IsA("BasePart") then p.LocalTransparencyModifier = alpha end
		end
	end
	if e.Up then return end
	local k = (now - e.T0) / s.A.Copies.Pop
	if k >= 1 or (k > 0 and Kit.Low()) then return up(s, e) end
	e.Model.Parent = k > 0 and folder() or nil
	if k <= 0 then return end
	local x = k - 1
	place(e, FROM + (1 - FROM) * (1 + (OVER + 1) * x * x * x + OVER * x * x))
end

-- The model of the turret it is now, once it is up (the host's show looks at it); nil: it is itself.
function Copies.Of(s) return by[s] and by[s].Up and by[s].Model or nil end

return Copies
