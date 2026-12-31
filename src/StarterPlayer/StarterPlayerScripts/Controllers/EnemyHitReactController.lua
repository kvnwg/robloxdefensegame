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
--    A monster with model attribute NoStop (Data.MonsterPowers: a Tank always, a Charge while it dashes, a Leap in the
--    air, a Burrow under the ground; 2026-12-18) is never stopped: no walk hold, no rock-back. It still flashes white.
--    A stop the server didn't make (the monster keeps moving) ends early: EnemyAnimController calls Release (2026-12-19).
-- Restore(model) puts a monster's own look back at once: EnemyRagdollController calls it before it copies a killed
-- monster that gets no kill flash.
--  * Kill (Data.HitReact.Kill, 2026-12-18): a hit that kills goes straight to the ragdoll, and strong turrets kill with
--    nearly every hit, so the flash and the stop above almost never showed. EnemyRagdollController asks
--    KillFlash(model) when a monster dies: it turns the monster white where it stands and returns how long it stands
--    (nil = no flash: off screen, too far, over budget). Then the ragdoll controller calls EndKill (own look back),
--    copies it and hands the copy to FromWhite (white, easing back to its colours as it falls), or, with no ragdoll,
--    FadeOut (it fades out where it stood, still white).
-- Coat(model, paint) (2026-12-31, TurretFx.Coats): frost, tar, soot, water on a monster for a while. Its parts wear those colours, and
--    everything above goes back to them instead of its own look, until Coat(model, nil).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HitReact = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("HitReact"))
local HitReactRules = require(RS:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("HitReactRules"))

local FLASH = HitReact.Flash or {}
local KILL = HitReact.Kill or {}

local EnemyHitReactController = {}
EnemyHitReactController.Flinch = HitReact.Flinch or {} -- read by EnemyAnimController

local player = Players.LocalPlayer
local react = {} -- [model] = { Model, Hp, Boss?, StopUntil, ImmuneUntil, StopAt, NextFlash, FlashAt?, Step, Parts?, Glow? }
local active = {} -- [state] = true while it flashes
local startsLeft = 0
local lowFx = false
local kills = {} -- [model] = { Model, Parts, Glow? } while a killed monster stands white (KillFlash)
local fades = {} -- [record] = true: ragdolls easing back from white (FromWhite), originals fading out (FadeOut)
local killStartsLeft = 0
-- Studio-only count of what flashed (player attribute HitReactCount = seconds starts one; the result goes to the
-- Output and the attribute HitReactCountResult): hits that landed on a monster on screen within MaxDistance, how many
-- of those flashed, waited (already flashing or within Gap) or lost to the frame budget; the same for kills.
local IS_STUDIO = RunService:IsStudio()
local tally = nil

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

local function inView(model: Instance, maxDistance: number): boolean
	local root = model:IsA("Model") and (model.PrimaryPart or model:FindFirstChild("Root"))
	local cam = workspace.CurrentCamera
	if not (root and root:IsA("BasePart") and cam) then
		return false
	end
	if (root.Position - cam.CFrame.Position).Magnitude > maxDistance then
		return false
	end
	local _, onScreen = cam:WorldToViewportPoint(root.Position)
	return onScreen
end

local function onHit(r, now: number)
	local counted = tally and inView(r.Model, FLASH.MaxDistance or 140)
	local waiting = r.FlashAt ~= nil or now < r.NextFlash
	local overBudget = startsLeft <= 0
	if r.Boss == nil then
		r.Boss = r.Model:GetAttribute("IsBoss") == true -- read at the first hit, when the model has surely arrived
	end
	-- the stop, as the server decides it (same rule, same hits; never while NoStop)
	local stopUntil, immuneUntil = HitReactRules.TryStop(HitReact, now, r.ImmuneUntil, r.Boss, r.NoStop)
	if stopUntil then
		r.StopUntil, r.ImmuneUntil, r.StopAt = stopUntil, immuneUntil, now
	end
	if FLASH.Enabled ~= false and not r.FlashAt and now >= r.NextFlash and startsLeft > 0 then
		startFlash(r, now)
	end
	if counted and tally then
		tally.Hits += 1
		if r.FlashAt == now then
			tally.Flashed += 1
		elseif waiting then
			tally.Waiting += 1
		elseif overBudget then
			tally.Budget += 1
		end
	end
end

-- Kill records (Data.HitReact.Kill) moving on: a ragdoll eases from white to its own colours in Steps steps after a
-- short full-white start; an original with no ragdoll fades out where it stood, then its Done runs.
local function stepFades(now: number)
	for f in pairs(fades) do
		local e = now - f.T0
		local gone = not f.Model.Parent
		local segments = f.Steps + 1
		if gone or e >= f.Seconds then
			fades[f] = nil
			if f.Out then
				for _, p in ipairs(f.Out) do
					p.LocalTransparencyModifier = 1
				end
				if f.Done then
					task.defer(f.Done) -- after this loop (it must not add to `fades` while it runs)
				end
			elseif not gone then
				restore(f)
			end
		else
			local k = math.min(f.Steps, math.floor(e / f.Seconds * segments))
			if k >= 1 and k ~= f.Step then
				f.Step = k
				if f.Out then
					local a = k / segments
					for _, p in ipairs(f.Out) do
						p.LocalTransparencyModifier = a
					end
				else
					fadeTo(f, k / segments)
				end
			end
		end
	end
end

-- Each frame: new flash budgets, flashes move on to their fade steps and end.
local function step(now: number)
	startsLeft = lowFx and (FLASH.LowFxMaxStartsPerFrame or 2) or (FLASH.MaxStartsPerFrame or 6)
	killStartsLeft = lowFx and (KILL.LowFxMaxStartsPerFrame or 3) or (KILL.MaxStartsPerFrame or 8)
	if next(fades) ~= nil then
		stepFades(now)
	end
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
		Max = tonumber(model:GetAttribute("MaxHealth")) or 0, -- (a change: the admin MONSTERS slider, not a hit)
		Boss = nil, -- read at the first hit (onHit)
		StopUntil = 0,
		ImmuneUntil = 0,
		StopAt = 0,
		NextFlash = 0,
		Step = 0,
		NoStop = model:GetAttribute("NoStop") == true, -- can't be stopped right now (Data.MonsterPowers)
	}
	react[model] = r
	r.Conn = model:GetAttributeChangedSignal("Health"):Connect(function()
		local hp = tonumber(model:GetAttribute("Health")) or 0
		local was = r.Hp
		r.Hp = hp
		local max = tonumber(model:GetAttribute("MaxHealth")) or 0
		if max ~= r.Max then -- the admin MONSTERS slider rescaled it (EnemyService:SetAdminMults): not a hit
			r.Max = max
			return
		end
		if hp < was and hp > 0 then -- a hit (0 = killed: the ragdoll takes over)
			onHit(r, os.clock())
		end
	end)
	r.NoStopConn = model:GetAttributeChangedSignal("NoStop"):Connect(function()
		r.NoStop = model:GetAttribute("NoStop") == true
		if r.NoStop then
			r.StopUntil = 0 -- a dash or a jump starting now walks on at once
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
	if r.NoStopConn then
		r.NoStopConn:Disconnect()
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

-- paint(part, its own Color) -> its colour under this coat, or nil: this part keeps its own. paint = nil: the coat is off.
-- (Unions wear it with UsePartColor, like the flash.)
function EnemyHitReactController.Coat(model: Instance, paint: ((BasePart, Color3) -> Color3?)?)
	local r = react[model]
	if not r then
		return
	end
	r.Parts = r.Parts or collect(model) -- (while it flashes they are there already, with its own look)
	for _, e in ipairs(r.Parts) do
		if e.Own == nil then
			e.Own, e.OwnU = e.C, e.U
		end
		local c = paint and paint(e.P, e.Own)
		e.C = c or e.Own
		if e.OwnU ~= nil then
			e.U = c ~= nil or e.OwnU
		end
		if not r.FlashAt then -- (white right now: it goes back to this colour by itself)
			e.P.Color = e.C
			if e.OwnU ~= nil then
				e.P.UsePartColor = e.U
			end
		end
	end
end

-- A monster was killed (EnemyRagdollController, as it dies): it turns white where it stands and holds its pose.
-- Returns how many seconds it stands (Kill.PauseSeconds, bosses BossPauseSeconds), or nil when it gets no kill flash
-- (off, off screen, farther than Kill.MaxDistance, or over this frame's budget): then it falls at once as before.
local killFlash
function EnemyHitReactController.KillFlash(model: Instance): number?
	local counted = tally and inView(model, KILL.MaxDistance or 220)
	local overBudget = killStartsLeft <= 0
	local pause = killFlash(model)
	if counted and tally then
		tally.Kills += 1
		if pause then
			tally.KillsWhite += 1
		elseif overBudget then
			tally.KillsBudget += 1
		end
	end
	return pause
end

function killFlash(model: Instance): number?
	if KILL.Enabled == false or killStartsLeft <= 0 or kills[model] or not model:IsA("Model") then
		return nil
	end
	local root = model.PrimaryPart or model:FindFirstChild("Root")
	local cam = workspace.CurrentCamera
	if not root or not root:IsA("BasePart") or not cam then
		return nil
	end
	local pos = root.Position
	if (pos - cam.CFrame.Position).Magnitude > (KILL.MaxDistance or 220) then
		return nil
	end
	if KILL.OnScreenOnly ~= false then
		local _, onScreen = cam:WorldToViewportPoint(pos)
		if not onScreen then
			return nil
		end
	end
	-- a hit flash still on it ends first, so the parts list holds its own colours
	local r = react[model]
	local parts
	if r then
		if r.FlashAt then
			endFlash(r, os.clock())
		end
		r.NextFlash = math.huge
		parts = r.Parts
	end
	parts = parts or collect(model)
	if #parts == 0 then
		return nil
	end
	killStartsLeft -= 1
	local pause = KILL.PauseSeconds or 0.2
	if model:GetAttribute("IsBoss") == true then
		pause = KILL.BossPauseSeconds or pause
	end
	local rec = { Model = model, Parts = parts, Until = os.clock() + pause }
	paintWhite(rec, not lowFx and GLOW or nil)
	kills[model] = rec
	-- monsters played by animation clips hold their pose too (the procedural rigs already stand: EnemyAnimController
	-- stopped moving them when they left workspace.Enemies)
	local ctrl = model:FindFirstChildWhichIsA("AnimationController", true) or model:FindFirstChildWhichIsA("Humanoid", true)
	local animator = ctrl and ctrl:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			track:AdjustSpeed(0)
		end
	end
	return pause
end

-- Seconds left of a killed monster's white pause (0 when it has none): PolishFxController holds its death poof and
-- sound until the pause ends, so they come as it falls.
function EnemyHitReactController.KillPauseLeft(model: Instance): number
	local rec = kills[model]
	if not rec or not rec.Until then
		return 0
	end
	return math.max(0, rec.Until - os.clock())
end

-- The kill pause is over and a ragdoll will be copied from it: its own look comes back first.
function EnemyHitReactController.EndKill(model: Instance)
	local rec = kills[model]
	if not rec then
		return
	end
	kills[model] = nil
	restore(rec)
end

-- A ragdoll copied from a monster after its kill pause: it starts white and eases back to its own colours over
-- `seconds` as it falls (plain white: no Neon on parts the physics is moving).
function EnemyHitReactController.FromWhite(model: Instance, seconds: number?)
	local parts = collect(model)
	if #parts == 0 then
		return
	end
	local f = {
		Model = model,
		Parts = parts,
		T0 = os.clock(),
		Seconds = math.max(seconds or KILL.FadeSeconds or 0.18, 0.02),
		Steps = math.max(1, math.floor(KILL.FadeSteps or 3)),
		Step = 0,
	}
	paintWhite(f, nil)
	fades[f] = true
end

-- No ragdoll took over after the kill pause (farther than the ragdoll radius, Settings > Performance): the monster
-- fades out where it stood, still white, then `done` runs (EnemyRagdollController hides it for good).
function EnemyHitReactController.FadeOut(model: Instance, seconds: number?, done: (() -> ())?)
	kills[model] = nil -- it stays white: the server removes it moments later
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 and d.LocalTransparencyModifier < 1 then
			parts[#parts + 1] = d
		end
	end
	if #parts == 0 then
		if done then
			task.spawn(done)
		end
		return
	end
	fades[{
		Model = model,
		Out = parts,
		T0 = os.clock(),
		Seconds = math.max(seconds or KILL.FadeOutSeconds or 0.15, 0.02),
		Steps = 3,
		Step = 0,
		Done = done,
	}] = true
end

-- For EnemyAnimController: is this monster standing from a hit at `now` (os.clock), how far it is rocked back (0..1:
-- up over the first Flinch.Rise of the stop, then easing back to 0 by its end), and when this stop began and ends
-- (os.clock; the start tells one stop from the next, the end is when its walk goes on). Never while NoStop.
function EnemyHitReactController.Pose(model: Instance, now: number): (boolean, number, number?, number?)
	local r = react[model]
	if not r or r.NoStop or now >= r.StopUntil then
		return false, 0, nil, nil
	end
	local flinch = EnemyHitReactController.Flinch
	if flinch.Enabled == false then
		return true, 0, r.StopAt, r.StopUntil
	end
	local u = math.clamp((now - r.StopAt) / math.max(r.StopUntil - r.StopAt, 1e-3), 0, 1)
	local rise = math.clamp(flinch.Rise or 0.3, 0.05, 0.95)
	if u < rise then
		return true, math.sin(u / rise * math.pi / 2), r.StopAt, r.StopUntil
	end
	local v = (u - rise) / (1 - rise)
	return true, 1 - v * v * (3 - 2 * v), r.StopAt, r.StopUntil
end

-- For EnemyAnimController (2026-12-19, "half the time i see the monsters gliding instead of walking"): this client holds
-- `model` in a stop, but the server keeps it moving (this client's clock and the server's disagree at the edge of its
-- immunity, or something pushes it), so it would slide along in its stopped pose. The stop ends now and it walks on;
-- its immunity stays, so the next hits don't stop it again before the server would.
function EnemyHitReactController.Release(model: Instance, now: number)
	local r = react[model]
	if r and now < r.StopUntil then
		r.StopUntil = now
	end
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
	if IS_STUDIO then
		player:GetAttributeChangedSignal("HitReactCount"):Connect(function()
			local seconds = tonumber(player:GetAttribute("HitReactCount")) or 0
			if seconds <= 0 or tally then
				return
			end
			tally = { Hits = 0, Flashed = 0, Waiting = 0, Budget = 0, Kills = 0, KillsWhite = 0, KillsBudget = 0 }
			task.delay(seconds, function()
				local t = tally
				tally = nil
				player:SetAttribute("HitReactCount", nil)
				local line = ("[HitReact] %gs: hits on screen %d, flashed %d, waited %d, over budget %d; kills on screen %d, stood white %d, over budget %d")
					:format(seconds, t.Hits, t.Flashed, t.Waiting, t.Budget, t.Kills, t.KillsWhite, t.KillsBudget)
				print(line)
				player:SetAttribute("HitReactCountResult", line)
			end)
		end)
	end
end

return EnemyHitReactController
