-- ActTurns: the biggest shows take turns. The moon coming down, a whale, a bear as high as a house, a tower of blocks: each of them
-- fills the lane in front of the castle for a second or more. With several of them on the wall they came on top of each other, and you
-- saw nothing of the monsters. So an act asks for the lane before its big thing (Services.Acts.MoonWinch, StarBear, LandWhale, Playtime):
--   ActTurns.Ask(t, now, at, r, seconds) -> may it? It fills r studs round `at` for so long. When another big one is there, it does its
--       smaller things once more and asks again; after Data.TurretShow Turns.Wait seconds it may in any case. One you pilot always may.
--   ActTurns.Wanted(t, now) -> is somebody waiting for this one to be over? (The bear stays for one round then, not for three.)
-- Nobody loses damage by it: what a turret doesn't spend stays in its purse, and the big thing that comes later is that much stronger.
-- Everybody's turrets count, because everybody sees them. Two on different sides of the castle never wait for each other.
local Cfg = require(game:GetService("ReplicatedStorage").Shared.Data.TurretShow).Turns

local ActTurns = {}
local there = {} -- [t] = { At, R, Till }   who has the lane
local asks = {}  -- [t] = { Since, Last }   who would like to

local function apart(a, b): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function ActTurns.Ask(t, now: number, at: Vector3, r: number, seconds: number): boolean
	local a = asks[t]
	if not a or now - a.Last > Cfg.Forget then
		a = { Since = now }
		asks[t] = a
	end
	a.Last = now
	local free = now - a.Since >= Cfg.Wait or t:Manned() ~= nil
	if not free then
		free = true
		for o, e in pairs(there) do
			if now > e.Till then
				there[o] = nil
			elseif o ~= t and apart(e.At, at) < e.R + r then
				e.Wanted = now
				free = false
			end
		end
	end
	if free then
		asks[t] = nil
		there[t] = { At = at, R = r, Till = now + seconds + Cfg.Gap }
	end
	return free
end

function ActTurns.Wanted(t, now: number): boolean
	local e = there[t]
	return e ~= nil and e.Wanted ~= nil and now - e.Wanted < Cfg.Forget
end

-- it is still there, over here now, for so many seconds
function ActTurns.Stay(t, now: number, at: Vector3, seconds: number)
	local e = there[t]
	if e then e.At, e.Till = at, now + seconds + Cfg.Gap end
end

function ActTurns.Leave(t)
	there[t], asks[t] = nil, nil
end

return ActTurns
