-- EnemyHitReactController: how a monster reacts to a hit on this client (user 2026-12-16: "enemies when hit should
-- flash white and stop for 0.2 seconds"; tuning in Data.HitReact).
-- A client learns of a hit from the monster's Health attribute: EnemyService:Damage writes it on every hit (the
-- health bars read it too), so a drop in Health is a hit. Nothing new is sent over the network.
--  * Flash: the monster's own parts turn white (Flash.Color; Flash.Material "Neon" makes them glow) for HoldSeconds,
--    ease back over FadeSeconds in FadeSteps steps, then get their own look back. Baked monsters are unions with a
--    colour per face: they turn white with UsePartColor and fade toward the union's own colour before their face
--    colours come back. No Highlight instances (Roblox draws at most 31 at once).
--    Budget: at most Flash.MaxStartsPerFrame new flashes a frame (LowFxMaxStartsPerFrame and no glow with
--    Settings > Performance), only monsters on screen within MaxDistance of the camera, at most MaxParts parts each.
--    A monster that is flashing, or stopped flashing less than Gap seconds ago (bosses BossGap), waits: at most
--    about 3 flashes a second, the usual safe limit for flashing lights.
--    The flash doesn't follow the Hit-stop setting: that one is the camera freeze on boss hits and big kills; this is
--    the basic feedback for every hit.
--  * Stop: the server stops a hit monster (EnemyService). This client runs the same rule (Util.HitReactRules) on the
--    same hits, so EnemyAnimController can hold its walk still and rock it back while it stands (Pose). Every hit on a
--    monster today comes from a turret, so every Health drop counts as one that stops it. (Damage added later with no
--    Player and no StopKinds kind in its source wouldn't stop the monster on the server, but this client would still
--    hold its walk for a moment: give new damage a source.)
-- Restore(model) puts a monster's own look back at once: EnemyRagdollController calls it before it copies a killed
-- monster, so a ragdoll is never white.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HitReact = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("HitReact"))
local HitReactRules = require(RS:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("HitReactRules"))

local FLASH = HitReact.Flash or {}

local EnemyHitReactController = {}
EnemyHitReactController.Flinch = HitReact.Flinch or {} -- read by EnemyAnimController

local player = Players.LocalPlayer
local react = {} -- [model] = { Model, Hp, Boss?, StopUntil, ImmuneUntil, StopAt, NextFlash, FlashAt?, Step, Parts?, Glow? }
local active = {} -- [state] = true while it flashes
local startsLeft = 0
local lowFx = false

local WHITE = typeof(FLASH.Color) == "Color3" and FLASH.Color or Color3.new(1, 1, 1)
local GLOW = nil -- the material while white (Flash.Material), or nil to keep the parts' own
do
	local name = FLASH.Material
	if type(name) == "string" then
		local ok, mat = pcall(function()
			return Enum.Material[name]
		end)
		GLOW = ok and mat or nil
	end
end

local function volume(p: BasePart): number
	local s = p.Size
	return s.X * s.Y * s.Z
end

-- The parts a flash recolours, each with its own look to put back: every visible part but the invisible rig parts
-- and force-field shells. Unions (PartOperation) also keep UsePartColor.
local function collect(model: Model)
	local list = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.95 and d.Name ~= "Root" and d.Name ~= "HumanoidRootPart"
			and d.Material ~= Enum.Material.ForceField then
			list[#list + 1] = d
		end
	end
	local max = math.max(1, FLASH.MaxParts or 40)
	if #list > max then
		table.sort(list, function(a, b)
			return volume(a) > volume(b)
		end)
		for i = #list, max + 1, -1 do
			list[i] = nil
		end
	end
	local parts = table.create(#list)
	for i, p in ipairs(list) do
		local union = p:IsA("PartOperation")
		parts[i] = { P = p, C = p.Color, M = p.Material, U = if union then p.UsePartColor else nil }
	end
	return parts
end

local function paintWhite(r, glow)
	for _, e in ipairs(r.Parts) do
		local p = e.P
		if e.U ~= nil then
			p.UsePartColor = true
		end
		p.Color = WHITE
		if glow then
			p.Material = glow
		end
	end
	r.Glow = glow
end

-- k = how far back to the monster's own colours (0..1); the glow ends with the first fade step
local function fadeTo(r, k: number)
	local glow = r.Glow
	for _, e in ipairs(r.Parts) do
		local p = e.P
		p.Color = WHITE:Lerp(e.C, k)
		if glow then
			p.Material = e.M
		end
	end
	r.Glow = nil
end

local function restore(r)
	local glow = r.Glow
	for _, e in ipairs(r.Parts) do
		local p = e.P
		p.Color = e.C
		if glow then
			p.Material = e.M
		end
		if e.U ~= nil then
			p.UsePartColor = e.U
		end
	end
	r.Glow = nil
end

local function endFlash(r, now: number)
	restore(r)
	active[r] = nil
	r.FlashAt = nil
	r.NextFlash = now + ((r.Boss and FLASH.BossGap or FLASH.Gap) or 0)
end

local function startFlash(r, now: number)
	local model = r.Model
	local root = model.PrimaryPart
	local cam = workspace.CurrentCamera
	if not root or not cam then
		return
	end
	local pos = root.Position
	if (pos - cam.CFrame.Position).Magnitude > (FLASH.MaxDistance or 140) then
		return
	end
	if FLASH.OnScreenOnly ~= false then
		local _, onScreen = cam:WorldToViewportPoint(pos)
		if not onScreen then
			return
		end
	end
	if not r.Parts then
		r.Parts = collect(model) -- once per monster, while it still has its own look
	end
	if #r.Parts == 0 then
		return
	end
	startsLeft -= 1
	r.FlashAt, r.Step = now, 0
	paintWhite(r, not lowFx and GLOW or nil)
	active[r] = true
end

local function onHit(r, now: number)
	if r.Boss == nil then
		r.Boss = r.Model:GetAttribute("IsBoss") == true -- read at the first hit, when the model has surely arrived
	end
	-- the stop, as the server decides it (same rule, same hits)
	local stopUntil, immuneUntil = HitReactRules.TryStop(HitReact, now, r.ImmuneUntil, r.Boss)
	if stopUntil then
		r.StopUntil, r.ImmuneUntil, r.StopAt = stopUntil, immuneUntil, now
	end
	if FLASH.Enabled ~= false and not r.FlashAt and now >= r.NextFlash and startsLeft > 0 then
		startFlash(r, now)
	end
end

-- Each frame: new flash budget, flashes move on to their fade steps and end.
local function step(now: number)
	startsLeft = lowFx and (FLASH.LowFxMaxStartsPerFrame or 2) or (FLASH.MaxStartsPerFrame or 6)
	if next(active) == nil then
		return
	end
	local hold = FLASH.HoldSeconds or 0.05
	local fade = math.max(FLASH.FadeSeconds or 0, 0)
	local steps = fade > 0 and math.max(0, math.floor(FLASH.FadeSteps or 0)) or 0
	local length = hold + (steps > 0 and fade or 0)
	for r in pairs(active) do
		local e = now - r.FlashAt
		if e >= length or not r.Model.Parent then
			endFlash(r, now)
		elseif e >= hold and steps > 0 then
			local k = math.min(steps, math.floor((e - hold) / fade * steps) + 1)
			if k ~= r.Step then
				r.Step = k
				fadeTo(r, k / (steps + 1))
			end
		end
	end
end

local function track(model: Instance)
	if react[model] or not model:IsA("Model") then
		return
	end
	local r = {
		Model = model,
		Hp = tonumber(model:GetAttribute("Health")) or 0,
		Boss = nil, -- read at the first hit (onHit)
		StopUntil = 0,
		ImmuneUntil = 0,
		StopAt = 0,
		NextFlash = 0,
		Step = 0,
	}
	react[model] = r
	r.Conn = model:GetAttributeChangedSignal("Health"):Connect(function()
		local hp = tonumber(model:GetAttribute("Health")) or 0
		local was = r.Hp
		r.Hp = hp
		if hp < was and hp > 0 then -- a hit (0 = killed: the ragdoll takes over)
			onHit(r, os.clock())
		end
	end)
end

local function untrack(model: Instance)
	local r = react[model]
	if not r then
		return
	end
	react[model] = nil
	if r.Conn then
		r.Conn:Disconnect()
	end
	if r.FlashAt then
		endFlash(r, os.clock())
	end
end

-- Puts a monster's own look back at once and flashes it no more (EnemyRagdollController: a killed monster is
-- copied into its ragdoll right after).
function EnemyHitReactController.Restore(model: Instance)
	local r = react[model]
	if not r then
		return
	end
	if r.FlashAt then
		endFlash(r, os.clock())
	end
	r.NextFlash = math.huge
end

-- For EnemyAnimController: is this monster standing from a hit at `now` (os.clock), and how far it is rocked back
-- (0..1: up over the first Flinch.Rise of the stop, then easing back to 0 by its end).
function EnemyHitReactController.Pose(model: Instance, now: number): (boolean, number)
	local r = react[model]
	if not r or now >= r.StopUntil then
		return false, 0
	end
	local flinch = EnemyHitReactController.Flinch
	if flinch.Enabled == false then
		return true, 0
	end
	local u = math.clamp((now - r.StopAt) / math.max(r.StopUntil - r.StopAt, 1e-3), 0, 1)
	local rise = math.clamp(flinch.Rise or 0.3, 0.05, 0.95)
	if u < rise then
		return true, math.sin(u / rise * math.pi / 2)
	end
	local v = (u - rise) / (1 - rise)
	return true, 1 - v * v * (3 - 2 * v)
end

function EnemyHitReactController:Start()
	lowFx = player:GetAttribute("LowFx") == true
	player:GetAttributeChangedSignal("LowFx"):Connect(function()
		lowFx = player:GetAttribute("LowFx") == true
	end)
	task.spawn(function()
		local folder = workspace:WaitForChild("Enemies", math.huge)
		for _, m in ipairs(folder:GetChildren()) do
			track(m)
		end
		folder.ChildAdded:Connect(track)
		folder.ChildRemoved:Connect(untrack)
	end)
	RunService.Heartbeat:Connect(function()
		step(os.clock())
	end)
end

return EnemyHitReactController
