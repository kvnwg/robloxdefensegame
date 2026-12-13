local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BannerController = {}

local YELLOW = Color3.fromRGB(255, 214, 90)
local RED = Color3.fromRGB(255, 80, 80)

function BannerController:Start()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Banner")
	local label = gui:WaitForChild("Text")
	local announce = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Announce")
	local basePos = label.Position
	local token = 0

	local function show(text, color, shake)
		token += 1
		local my = token
		label.Text = text
		label.TextColor3 = color
		label.Visible = true
		label.TextTransparency = 1
		label.Position = basePos + UDim2.new(0, 0, 0, -30)
		TweenService:Create(label, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			TextTransparency = 0,
			Position = basePos,
		}):Play()
		task.spawn(function()
			if shake then
				task.wait(0.35)
				for _ = 1, 8 do
					if my ~= token then return end
					label.Position = basePos + UDim2.new(0, math.random(-8, 8), 0, math.random(-6, 6))
					task.wait(0.04)
				end
				label.Position = basePos
				task.wait(1.6)
			else
				task.wait(1.95)
			end
			if my ~= token then return end
			local t = TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1, Position = basePos + UDim2.new(0, 0, 0, -20) })
			t:Play()
			t.Completed:Wait()
			if my == token then
				label.Visible = false
				label.Position = basePos
			end
		end)
	end

	announce.OnClientEvent:Connect(function(kind, payload)
		payload = payload or {}
		if kind == "WaveStart" then
			if payload.IsBoss then
				show("BOSS WAVE " .. tostring(payload.Wave) .. " — " .. tostring(payload.BossName or ""), RED, true)
			else
				show("Wave " .. tostring(payload.Wave), YELLOW, false)
			end
		elseif kind == "Weather" then
			local WEATHER_TEXT = {
				Sandstorm = { "SANDSTORM! Turret range reduced", Color3.fromRGB(240, 200, 120) },
				Blizzard = { "BLIZZARD! Get inside a room to stay warm", Color3.fromRGB(200, 230, 255) },
				PoisonFog = { "POISON FOG! Take shelter", Color3.fromRGB(160, 230, 110) },
				Eruption = { "ERUPTION! Lava rocks incoming", Color3.fromRGB(255, 120, 60) },
				Tide = { "HIGH TIDE! Low ground floods", Color3.fromRGB(110, 190, 255) },
				Wind = { "WIND GUST!", Color3.fromRGB(220, 235, 255) },
				Meteors = { "METEOR SHOWER!", Color3.fromRGB(255, 160, 90) },
			}
			local w = WEATHER_TEXT[payload.Name]
			if w then show(payload.Text or w[1], w[2], true) end
		elseif kind == "CoreRevive" then
			show("SECOND WIND! The Core is restored", Color3.fromRGB(120, 230, 110), true)
		elseif kind == "Revived" then
			show("REVIVED by " .. tostring(payload.By or "a player") .. "!", Color3.fromRGB(120, 230, 110), true)
		elseif kind == "Night" then
			if payload.IsNight then
				show("Night falls... enemies grow stronger", Color3.fromRGB(150, 170, 255), false)
			else
				show("Day breaks", Color3.fromRGB(255, 240, 150), false)
			end
		end
	end)
end

return BannerController
