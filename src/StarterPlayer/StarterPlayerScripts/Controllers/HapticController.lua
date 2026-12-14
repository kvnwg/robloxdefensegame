-- HapticController: vibration feedback on phones and gamepads with HapticEffect (Data.Haptics).
--   HapticController.Play(name)   -- a named effect from Data.Haptics.Effects
-- Off when the LocalPlayer attribute "VibrationOn" is false (Settings > Vibration). Devices without haptic
-- motors simply do nothing. Effects are created once and reused.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Haptics = require(RS.Shared.Data.Haptics)

local HapticController = {}

local player = Players.LocalPlayer
local folder
local effects = {} -- [name] = HapticEffect
local lastAt = {}

local function enabled()
	return Haptics.Enabled ~= false and player ~= nil and player:GetAttribute("VibrationOn") ~= false
end

local function getFolder()
	if folder and folder.Parent then
		return folder
	end
	folder = Instance.new("Folder")
	folder.Name = "LocalHaptics"
	folder.Parent = workspace
	return folder
end

local function getEffect(name)
	local e = effects[name]
	if e and e.Parent then
		return e
	end
	local spec = Haptics.Effects[name]
	if not spec then
		return nil
	end
	local ok, made = pcall(function()
		local h = Instance.new("HapticEffect")
		h.Name = name
		h.Type = Enum.HapticEffectType[spec.Type or "UIClick"]
		if spec.Type == "Custom" and spec.Keys then
			local keys = {}
			for _, k in ipairs(spec.Keys) do
				table.insert(keys, FloatCurveKey.new(k[1], k[2], Enum.KeyInterpolationMode.Linear))
			end
			h:SetWaveformKeys(keys)
		end
		h.Parent = getFolder()
		return h
	end)
	if not ok then
		return nil
	end
	effects[name] = made
	return made
end

function HapticController.Play(name)
	if not enabled() then
		return
	end
	local spec = Haptics.Effects[name]
	if not spec then
		return
	end
	local now = os.clock()
	if now - (lastAt[name] or 0) < (spec.Gap or 0.03) then
		return
	end
	lastAt[name] = now
	local e = getEffect(name)
	if e then
		pcall(e.Play, e)
	end
end

return HapticController
