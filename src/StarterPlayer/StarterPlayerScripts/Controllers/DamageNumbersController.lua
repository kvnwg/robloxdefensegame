-- DamageNumbersController: floating damage numbers from Remotes.DamageFx (the server sums damage per
-- enemy every DamageNumbers.BatchSeconds and sends { position, amount, flags }; flags = kind
-- (1 Turret, 2 Mine, 4 Other) + 8 big hit + 16 boss + 32 part of it blocked by a front shield + 64 it went into a
-- Ward / Armored shield; monster powers 2026-12-18). Numbers pop in, float up and fade.
-- Shielded hits read as shielded: a front-shield block is a steel-blue number with a small blue spark and a clink, a hit
-- into a shield bubble a pale cyan number (Data.MonsterFx.Shield); a big hit keeps its size but takes the shield colour.
-- Only shown within ShowDistance of the camera; at most MaxOnScreen at once (oldest recycled).
-- Bigger damage = bigger text. Billboards are pooled and animated in one RenderStepped loop.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(RS.Shared.Data.GameConfig)
local MonsterFx = require(RS.Shared.Data.MonsterFx)
local NumberFormat = require(RS.Shared.Util.NumberFormat)
local FxController = require(script.Parent.FxController)
local AudioController = require(script.Parent.AudioController)

local CFG = GameConfig.DamageNumbers
local SHIELD = MonsterFx.Shield
local sparksLeft = 0 -- front-shield sparks still allowed this frame (Shield.MaxSparksPerFrame)
local KINDS = { "Turret", "Mine", "Other", "Other" } -- kind 3 (weapons) was removed
local RISE = 3.2 -- studs over the lifetime

local DamageNumbersController = {}

function DamageNumbersController:Start()
	-- A ScreenGui, not a Folder: a respawn clears every PlayerGui child but a ResetOnSpawn = false gui, and a Folder
	-- took its billboards with it (no tags or numbers after the first death).
	local holder = Instance.new("ScreenGui")
	holder.ResetOnSpawn = false
	holder.Name = "DamageNumbers"
	holder.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local pool, active = {}, {}

	local function make()
		local att = Instance.new("Attachment")
		att.Name = "DmgNum"
		local bb = Instance.new("BillboardGui")
		bb.Name = "DmgNum"
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.ResetOnSpawn = false
		bb.Adornee = att
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		label.TextScaled = true
		label.TextStrokeColor3 = Color3.fromRGB(30, 22, 40)
		label.TextStrokeTransparency = 0
		label.Parent = bb
		return { Att = att, Gui = bb, Label = label }
	end

	local function release(n)
		n.Gui.Enabled = false
		n.Gui.Parent = nil
		n.Att.Parent = nil
		table.insert(pool, n)
	end

	local function spawnNumber(pos: Vector3, amount: number, flags: number)
		if #active >= CFG.MaxOnScreen then
			release(table.remove(active, 1))
		end
		flags = math.floor(flags)
		local kind = KINDS[bit32.band(flags, 7)] or "Other"
		local big = bit32.btest(flags, 8)
		local boss = bit32.btest(flags, 16)
		local blocked = bit32.btest(flags, 32)
		local warded = bit32.btest(flags, 64)
		local n = table.remove(pool) or make()
		local digits = math.log10(math.max(amount, 1))
		local h = math.clamp(20 + digits * 2.5, 20, 40) * (big and 1.45 or 1) * (boss and 1.15 or 1)
		n.H = h
		n.W = h * 3.2
		n.Born = os.clock()
		n.Life = CFG.Lifetime * (big and 1.3 or 1)
		n.Drift = Vector3.new((math.random() - 0.5) * 3, 0, (math.random() - 0.5) * 3)
		n.Label.Text = NumberFormat.Short(math.max(1, math.floor(amount + 0.5)))
		n.Label.TextColor3 = (blocked and SHIELD.Number) or (warded and SHIELD.WardNumber)
			or (big and CFG.Colors.Big) or (CFG.Colors[kind] or CFG.Colors.Other)
		if blocked and sparksLeft > 0 then
			-- the front shield turned part of the shot away: a small blue spark and a clink where it hit
			sparksLeft -= 1
			FxController.Sparks(pos, SHIELD.Spark, SHIELD.Sparks)
			AudioController.PlayAt(SHIELD.Sound, pos)
		end
		n.Label.TextTransparency = 0
		n.Label.TextStrokeTransparency = 0
		n.Att.Parent = workspace.Terrain
		n.Att.WorldPosition = pos
		n.Gui.Size = UDim2.fromOffset(n.W * 0.4, n.H * 0.4)
		n.Gui.StudsOffsetWorldSpace = Vector3.zero
		n.Gui.Enabled = true
		n.Gui.Parent = holder
		table.insert(active, n)
	end

	RS:WaitForChild("Remotes"):WaitForChild("DamageFx").OnClientEvent:Connect(function(batch)
		if type(batch) ~= "table" then
			return
		end
		local cam = workspace.CurrentCamera
		local camPos = cam and cam.CFrame.Position or Vector3.zero
		for _, e in ipairs(batch) do
			local pos, amount, flags = e[1], e[2], e[3]
			if typeof(pos) == "Vector3" and type(amount) == "number" and amount > 0 and amount == amount
				and (pos - camPos).Magnitude <= CFG.ShowDistance then
				spawnNumber(pos, amount, tonumber(flags) or 4)
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		sparksLeft = SHIELD.MaxSparksPerFrame or 3
		if #active == 0 then
			return
		end
		local now = os.clock()
		for i = #active, 1, -1 do
			local n = active[i]
			local t = (now - n.Born) / n.Life
			if t >= 1 then
				table.remove(active, i)
				release(n)
			else
				-- pop: 0.4 -> 1.25 -> 1 in the first 15% of the life
				local s
				if t < 0.08 then
					s = 0.4 + (t / 0.08) * 0.85
				elseif t < 0.16 then
					s = 1.25 - ((t - 0.08) / 0.08) * 0.25
				else
					s = 1
				end
				n.Gui.Size = UDim2.fromOffset(n.W * s, n.H * s)
				n.Gui.StudsOffsetWorldSpace = Vector3.new(0, RISE * (1 - (1 - t) ^ 2), 0) + n.Drift * t
				local fade = t > 0.6 and (t - 0.6) / 0.4 or 0
				n.Label.TextTransparency = fade
				n.Label.TextStrokeTransparency = fade
			end
		end
	end)
end

return DamageNumbersController
