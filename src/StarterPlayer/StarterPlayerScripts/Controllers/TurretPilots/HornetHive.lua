-- Piloting the Hornet Hive (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): the swarm is your cursor. The picture stands still and
-- your hand sweeps the hornets over the lane: they come in a string behind the first one, and whoever they brush is stung. Nobody twice within
-- a moment, so it is always on to those that aren't stung yet. No button.
-- The string and the stings are here at once, with the same maths as on the server (Util.PilotMoves); the damage is the server's.
local RS = game:GetService("ReplicatedStorage")
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local PilotAim = require(script.Parent.Parent.PilotAim)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color

local Way = { On = {} }

function Way.Start(k)
	k.Glide = nil
	k.My = {
		F = { X = 0, Z = 0 },          -- the first of them, studs from the foot
		Stung = {},                    -- [monster] = until
		Row = 0, RowAt = 0,            -- stings in one go
		Word = 0, Many = k.Model:GetAttribute("Act_Swarm") or k.S.A.Hornets,
	}
	k.S.Mine = true
end

---------------------------------------------------------------- what the server says
function Way.On.Track() return true end
function Way.On.Jab() return true end

local function stung(k, m, now)
	local my = k.My
	k.Show.Jab(k.S, m.Model)
	my.Row = now - my.RowAt < 0.45 and my.Row + 1 or 1
	my.RowAt = now
	k:Kick(0.12, (math.random() - 0.5) * 0.5)
	k:Buzz("PlaceTick")
	if my.Row >= 9 and now > my.Word then
		my.Word = now + 2.5
		k:Word("BZZZZZT!", C.Gold, true)
		k:Punch(4)
	end
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM, my, s, now = k.P, k.P.Camera, k.My, k.S, k.Now
	local cf = PilotAim.Glide(k, dt)
	if not k.Playing then -- (they fly by themselves)
		s.Lead = nil
		local at = s.Groups.Nest and s:Point("Nest", 0, 3.4, -2) or k.Foot
		my.F.X, my.F.Z = at.X - k.Foot.X, at.Z - k.Foot.Z
		s:Spot("Aim", k.Spot, 2.2, C.White or Color3.new(1, 1, 1), 0.5, 1.8)
		return cf, CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
	end
	local F = my.F
	local ax, az = F.X, F.Z
	PilotMoves.Follow(F, k.Glide.X, k.Glide.Z, dt, P.Fly, P.Soft)
	local at = s:Ground(k.Foot.X + F.X, k.Foot.Z + F.Z)
	s.At = now
	k.Show.Lead(s, at, now)
	k:Aim(at + Vector3.new(0, 2, 0))
	-- whom they brush
	local many = k.Model:GetAttribute("Act_Swarm") or s.A.Hornets
	local r = P.Touch + P.Wider * many
	for _, m in ipairs(k:Monsters()) do
		if (my.Stung[m.Model] or 0) <= now and not m.Model:GetAttribute("GoneKind") then
			if PilotMoves.Off(m.Position.X - k.Foot.X, m.Position.Z - k.Foot.Z, ax, az, F.X, F.Z) <= r + m.R then
				my.Stung[m.Model] = now + (m.Model:GetAttribute("IsBoss") and P.AgainBoss or P.Again)
				stung(k, m, now)
			end
		end
	end
	if now > (my.Tidy or 0) then
		my.Tidy = now + 2
		for m, till in pairs(my.Stung) do if till <= now then my.Stung[m] = nil end end
	end
	if many > my.Many and now > my.Word then
		my.Word = now + 1.2
		k:Word("+1 HORNET", C.Gold)
	end
	my.Many = many
	s:Spot("Aim", at, r, C.Gold, 0.45, r - 0.28 * PilotAim.Thick(k, cf, at), true)
	return cf, CAM.Fov, k.Foot + Vector3.new(0, 5 * k.Scale, 0)
end

function Way.Stop(k)
	k.S:Spot("Aim")
	k.S.Mine, k.S.Lead, k.S.Told = nil, nil, nil
end

return Way
