-- CastleCubes.Fx: the dust and the sounds of castle parts, few at a time (Data.CastleParts.Fx; sounds are names in
-- Data.Audio.Sfx, played by AudioController in the world).
--   Fx.Broke(at, cubes, lump, dust)   cubes broke off round `at`
--   Fx.Built(at)                      cubes are flying in
--   Fx.Done(at)                       a part is whole again
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FX = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts")).Fx

local Fx = {}
local puffs, nextPuff = {}, 1
local dustAt, soundAt, buildAt, doneAt = 0, 0, 0, 0
local audio = nil :: any

local function play(name, at, volume, speed)
	if audio == nil then
		local module = script.Parent.Parent:FindFirstChild("AudioController")
		local ok, m = pcall(require, module)
		audio = ok and m or false
	end
	if audio and audio.PlayAt then audio.PlayAt(name, at, { Volume = volume, Speed = speed }) end
end

local function puff()
	local a = Instance.new("Attachment")
	a.Name = "CastleDust"
	a.Parent = workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(206, 197, 182), Color3.fromRGB(166, 157, 145))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.7, 1.2)
	e.Speed = NumberRange.new(3, 8)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, -3, 0)
	e.Drag = 3
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.LightEmission = 0
	e.Enabled = false
	e.Parent = a
	return { A = a, E = e }
end

function Fx.Broke(at: Vector3, cubes: number, lump: boolean?, dust: boolean?)
	local now = os.clock()
	if dust and now - dustAt >= FX.DustEvery then
		dustAt = now
		local p = puffs[nextPuff]
		if not p or not p.A.Parent then
			p = puff()
			puffs[nextPuff] = p
		end
		nextPuff = nextPuff % FX.DustPuffs + 1
		p.A.WorldPosition = at
		p.E:Emit(lump and FX.Dust * 3 or FX.Dust)
	end
	if now - soundAt >= FX.SoundEvery then
		soundAt = now
		play(FX.BreakSound, at, FX.BreakVolume * (lump and 1.8 or 1), (lump and 0.8 or 1.05) + math.random() * 0.2)
	end
end

function Fx.Built(at: Vector3)
	local now = os.clock()
	if now - buildAt < FX.SoundEvery then return end
	buildAt = now
	play(FX.BuildSound, at, FX.BuildVolume, 0.95 + math.random() * 0.2)
end

function Fx.Done(at: Vector3)
	local now = os.clock()
	if now - doneAt < FX.SoundEvery then return end
	doneAt = now
	play(FX.DoneSound, at, FX.DoneVolume, 1)
end

return Fx
