-- Frost (Snow): each player has a Frost meter 0..1 (player attribute Frost). It builds while outside
-- (BuildPerSecond in a blizzard, BuildPerSecondCalm otherwise) and thaws in shelter (fortress room or
-- shade roof). At SlowAt the player is slowed (attribute SpeedMult), at DamageAt they take damage.
local Players = game:GetService("Players")
local RunState = game:GetService("ReplicatedStorage"):WaitForChild("RunState")
local Frost = {}
local cfg, weather

function Frost.Start(c, ctx) cfg, weather = c, ctx.Weather end
function Frost.Stop()
	cfg = nil
	for _, p in ipairs(Players:GetPlayers()) do
		p:SetAttribute("Frost", nil)
		p:SetAttribute("SpeedMult", nil)
	end
end

function Frost.Tick(dt)
	if not cfg then return end
	local st = RunState:GetAttribute("State")
	local active = st == "Wave" or st == "Intermission"
	local storm = weather:IsStorm("Blizzard")
	for _, p in ipairs(Players:GetPlayers()) do
		local f = p:GetAttribute("Frost") or 0
		if not active or p:GetAttribute("Sheltered") then
			f = math.max(0, f - cfg.ThawPerSecond * dt)
		else
			f = math.min(1, f + (storm and cfg.BuildPerSecond or cfg.BuildPerSecondCalm) * dt)
		end
		p:SetAttribute("Frost", f > 0 and f or nil)
		p:SetAttribute("SpeedMult", f >= cfg.SlowAt and cfg.SlowMult or nil)
		if f >= cfg.DamageAt then weather:HurtPlayer(p, cfg.DamagePerSecond * dt) end
	end
end

return Frost
