-- CoreService: the Core's health. Fires Destroyed once when it reaches 0.

local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local RunState = RS:WaitForChild("RunState")

local CoreService = {}
CoreService.Destroyed = Instance.new("BindableEvent")

local health, maxHealth = 0, 0
local baseMax = nil -- max health before run upgrades
local alive = false
local core, hitbox
local lastFlash = 0

function CoreService:Init()
	core = workspace:WaitForChild("Map"):WaitForChild("Core")
	hitbox = core.PrimaryPart or core:WaitForChild("Hitbox")
end

function CoreService:GetPosition(): Vector3
	return hitbox.Position
end

-- Horizontal radius of the Core's hitbox.
function CoreService:GetRadius(): number
	return math.max(hitbox.Size.X, hitbox.Size.Z) / 2
end

-- Rebirth Stats "CoreHealth" (Data.RebirthStats): solo runs only (one player in the server).
local function soloCoreMult()
	local list = game:GetService("Players"):GetPlayers()
	if #list ~= 1 then return 1 end
	local ok, mult = pcall(function()
		local d = require(script.Parent.DataService):GetData(list[1])
		local lv = d and type(d.RebirthStats) == "table" and tonumber(d.RebirthStats.CoreHealth) or 0
		return 1 + require(RS.Shared.Data.RebirthStats).Effect("CoreHealth", lv)
	end)
	return ok and mult or 1
end

-- Upgrade tree "Health" branch (Data.UpgradeTree): best bonus among the players (co-op presets give 0).
local function upgradeCoreMult()
	local bonus = 0
	pcall(function()
		local LuckService = require(script.Parent.LuckService)
		for _, p in ipairs(game:GetService("Players"):GetPlayers()) do
			bonus = math.max(bonus, LuckService:UpgradeValue(p, "CoreHealth"))
		end
	end)
	return 1 + bonus
end

function CoreService:Reset(newMax: number)
	newMax = math.floor(newMax * soloCoreMult() * upgradeCoreMult() + 0.5)
	maxHealth = newMax
	health = newMax
	baseMax = newMax
	alive = true
	RunState:SetAttribute("CoreMaxHealth", maxHealth)
	RunState:SetAttribute("CoreHealth", health)
end

function CoreService:IsAlive(): boolean
	return alive
end

local function flash()
	if os.clock() - lastFlash < 0.25 then return end
	lastFlash = os.clock()
	for _, p in ipairs(core:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 and p.Material == Enum.Material.Neon then
			local original = p:GetAttribute("BaseColor") or p.Color
			p:SetAttribute("BaseColor", original)
			p.Color = Color3.fromRGB(255, 60, 60)
			TweenService:Create(p, TweenInfo.new(0.2), { Color = original }):Play()
		end
	end
end

function CoreService:Damage(amount: number)
	if not alive or amount <= 0 then return end
	local reduction = math.min(0.8, require(script.Parent.AugmentService):AnySum("CoreDamageReduction", "Reduction"))
	health = math.max(0, health - amount * (1 - reduction))
	RunState:SetAttribute("CoreHealth", math.ceil(health))
	flash()
	if health <= 0 then
		alive = false
		self.Destroyed:Fire()
	end
end

-- Run upgrade "Core Plating": scales max health and keeps the current fraction.
function CoreService:SetMaxMult(mult)
	if not baseMax then baseMax = maxHealth end
	local frac = health / maxHealth
	maxHealth = baseMax * mult
	health = maxHealth * frac
	RunState:SetAttribute("CoreMaxHealth", math.ceil(maxHealth))
	RunState:SetAttribute("CoreHealth", math.ceil(health))
end

return CoreService
