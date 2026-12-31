-- Giant Mousetrap (Shared.Turrets.Mousetrap): the trap leaps to where the crowd will be, lies open for a moment and slams shut on
-- everything standing on it. The next leap starts from there.
-- Piloted (Act.Pilot): pressed it leaps to the pointer and lies there open as long as the pilot holds. Whoever comes onto it stops to nibble; the
-- cheese lasts the shorter the more there are. Let go, or no cheese left: SNAP.
-- Shows: Leap(where it lands, seconds in the air, its reach); Snap(where, monsters it caught, its reach).
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local Mousetrap = {}

function Mousetrap.Act(t)
	local A = t.A
	if t.Trap then return nil end
	local m, aim = t:Pick("Pack", 4)
	if not aim then return nil end
	-- the middle of those round it, where they will be once it is down
	if m then aim = ActAim.Crowd(t, m, A.Radius, A.Fly + A.Patience * 0.5) end
	t:Aim(aim)
	local to = t:Ground(aim.X, aim.Z)
	local down = os.clock() + A.Fly
	t.Trap = { At = to, Down = down, Shuts = down + A.Wait, Shot = t:Shot(t:Budget(A.Every)) }
	t:Show("Leap", to, A.Fly)
	return A.Every
end

function Mousetrap.Step(t, now)
	local A, trap = t.A, t.Trap
	if not trap or now < trap.Down then return end
	if trap.By then return Mousetrap.Bait(t, trap, now) end
	local on = t:Near(trap.At, A.Radius)
	if #on > 0 then trap.Shuts = math.min(trap.Shuts, now + A.Patience) end
	if #on < A.Full and now < trap.Shuts then return end
	t.Trap = nil
	t:Share(on, trap.Shot.Total, { Shot = trap.Shot, From = trap.At })
	t:Done(trap.Shot)
	t:Show("Snap", trap.At, #on)
end

---------------------------------------------------------------- piloted
local Pilot = {}
Mousetrap.Pilot = Pilot

local function leap(t, p, now)
	local P = t.A.Pilot
	local to = p:Spot(t)
	t.Want = nil
	t.Trap = { By = p, At = to, Down = now + P.Fly, Shuts = now + P.Fly + P.Wait, Last = now + P.Fly, Cheese = 1, Met = {} }
	t:Show("Leap", to, P.Fly, P.Radius)
end

function Mousetrap.Bait(t, trap, now)
	local P, p = t.A.Pilot, trap.By
	local on = t:Near(trap.At, P.Radius)
	for _, m in ipairs(on) do
		if not trap.Met[m] then
			trap.Met[m] = true
			t:Hold(m, "Stuck", P.Nibble)
		end
	end
	trap.Cheese -= (now - trap.Last) * (P.Eat + P.EatEach * #on)
	trap.Last = now
	if not (t.LetGo or trap.Cheese <= 0 or now >= trap.Shuts) and p.Playing then return end
	local there = #t:Seen()
	local shot = t:Shot(t:Budget(p:Due(t)))
	t:Share(on, shot.Total, { Shot = shot, From = trap.At })
	t:Done(shot)
	t:Show("Snap", trap.At, #on, P.Radius)
	t.Trap, t.Ready = nil, now + P.Next
	if p.Playing then p:Score(#on / math.clamp(there, 1, P.Full), #on > 0 and P.Score.Hit or P.Score.Miss) end
end

function Pilot.Start(t)
	t.Ready, t.Want, t.LetGo = 0, nil, false
end

function Pilot.Press(t)
	t.Want, t.LetGo = true, false
end

function Pilot.Release(t)
	t.LetGo = true
end

function Pilot.Step(t, p, now)
	t:Aim(p:Spot(t))
	if t.Want and not t.Trap and now >= t.Ready then leap(t, p, now) end
end

return Mousetrap
