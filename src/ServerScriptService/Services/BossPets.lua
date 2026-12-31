-- BossPets: which boss each player beat last, and a light copy of its real model for the clients, in ReplicatedStorage.BossPets.<EnemyId>
-- (Boss on a Leash: Services.Acts.BossOnALeash, drawn by Controllers.TurretFx.Pets).
--   BossPets.Of(player) -> EnemyId: the last one that fell while the player was in the run (also from an earlier run: profile
--     Stats.LastBoss); nobody beaten yet: the first boss of this world
--   BossPets.Show(id)     makes the copy, once; it stays
-- Clients can't make one themselves: the monsters' kits are in ServerStorage.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local Enemies = require(Data:WaitForChild("Enemies"))
local Worlds = require(Data:WaitForChild("Worlds"))
local EnemyModels = require(script.Parent.EnemyModels)
local EnemyService = require(script.Parent.EnemyService)
local DataService = require(script.Parent.DataService)

local BossPets = {}
local ATTR = "LastBoss"

local function known(id): boolean
	local e = type(id) == "string" and Enemies.ById[id]
	return e and e.IsBoss == true or false
end

local function firstOf(world: number?): string
	local w = Worlds.List[world or 1] or Worlds.List[1]
	local b = w.Bosses[1]
	return b.EnemyId or b.EnemyIds[1]
end

function BossPets.Of(player): string
	local id = player and player:GetAttribute(ATTR)
	if known(id) then return id end
	local d = player and DataService:GetData(player)
	id = d and d.Stats and d.Stats.LastBoss
	if known(id) then return id end
	local run = RS:FindFirstChild("RunState")
	return firstOf(run and tonumber(run:GetAttribute("WorldOrder")))
end

-- what a pet has no use for: health bar, aura, light, sounds, the invisible box shots are aimed at
local DROP = { "BillboardGui", "ParticleEmitter", "Light", "Sound", "AnimationController", "Highlight", "BaseScript" }
function BossPets.Show(id: string)
	if not known(id) then return nil end
	local folder = RS:FindFirstChild("BossPets")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name, folder.Parent = "BossPets", RS
	end
	local had = folder:FindFirstChild(id)
	if had then return had end
	local m = EnemyModels.Create(Enemies.ById[id])
	for _, d in ipairs(m:GetDescendants()) do
		for _, class in ipairs(DROP) do
			if d:IsA(class) then d:Destroy() break end
		end
	end
	local jointed = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Motor6D") then jointed[d.Part0 or d], jointed[d.Part1 or d] = true, true end
	end
	local n = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			if d ~= m.PrimaryPart and d.Name == "Body" and d.Transparency >= 1 and not jointed[d] then
				d:Destroy()
			else
				d.CanQuery, d.CanTouch, d.CanCollide = false, false, false
				n += 1
			end
		end
	end
	m.Name = id
	m:SetAttribute("BossName", Enemies.ById[id].Name)
	m:SetAttribute("Parts", n) -- (clients wait until they have all of them)
	m.Parent = folder
	return m
end

function BossPets:Init()
	EnemyService.Died.Event:Connect(function(state, killed)
		if not killed or state.Data.IsBoss ~= true or state.Extra or not known(state.Data.Id) then return end
		for _, p in ipairs(Players:GetPlayers()) do
			p:SetAttribute(ATTR, state.Data.Id)
			local d = DataService:GetData(p)
			if d and d.Stats then d.Stats.LastBoss = state.Data.Id end
		end
	end)
end

return BossPets
