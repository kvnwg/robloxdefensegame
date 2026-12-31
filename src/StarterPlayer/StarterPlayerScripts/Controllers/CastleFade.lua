-- CastleFade: models of the castle (and what is mounted on them) see-through on this screen, for the build screen (helper, no Start; docs/
-- design-review/castle/BUILD.md part G): the storeys over the floor one builds on, what is being carried away.
--   Set(list?)   { [Model] = 0..1 how see-through }: these and no others; nil: none
--   Step(dt)     every frame; they come and go in Data.CastleBuild.Fade.Seconds; true: there is something to do still
-- A model gets the attribute Fade (nil when it is whole again) for whoever draws it in cubes, and its parts LocalTransparencyModifier.
local RS = game:GetService("ReplicatedStorage")
local FADE = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("CastleBuild")).Fade
local LEVELS = 5 -- (in so many steps: a storey is a lot of blocks)

local CastleFade = {}
local list = {} -- [Model] = { To, Now, Shown, Conn }

local function show(m, amount)
	for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier = amount end end
end

function CastleFade.Set(want)
	for m, e in pairs(list) do e.To = want and want[m] or 0 end
	for m, amount in pairs(want or {}) do
		if not list[m] then
			local e = { To = amount, Now = 0, Shown = 0 }
			e.Conn = m.DescendantAdded:Connect(function(p) if p:IsA("BasePart") then p.LocalTransparencyModifier = e.Shown end end)
			list[m] = e
		end
	end
end

function CastleFade.Step(dt)
	for m, e in pairs(list) do
		if e.Now ~= e.To then
			local by = dt / FADE.Seconds
			e.Now = e.Now < e.To and math.min(e.Now + by, e.To) or math.max(e.Now - by, e.To)
			local see = e.Now == e.To and e.To or math.floor(e.Now * LEVELS + 0.5) / LEVELS
			if see ~= e.Shown then
				e.Shown = see
				m:SetAttribute("Fade", see > 0 and see or nil)
				show(m, see)
			end
		end
		if e.To == 0 and e.Now == 0 or not m.Parent then
			e.Conn:Disconnect()
			list[m] = nil
		end
	end
	return next(list) ~= nil
end

return CastleFade
