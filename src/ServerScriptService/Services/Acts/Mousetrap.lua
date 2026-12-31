-- Giant Mousetrap (Shared.Turrets.Mousetrap): the trap leaps to where the crowd will be, lies open for a moment and slams shut on
-- everything standing on it. The next leap starts from there.
-- Shows: Leap(where it lands, seconds in the air); Snap(where, monsters it caught).
local Mousetrap = {}

function Mousetrap.Act(t)
	local A = t.A
	if t.Trap then return nil end
	local m, aim = t:Pick("Pack", 4)
	if not aim then return nil end
	-- the middle of those round it, where they will be once it is down (who is hitting something already stays where it is)
	if m then
		local sum, n = Vector3.zero, 0
		for _, o in ipairs(t:Near(m.Position, A.Radius)) do
			sum += o.Position + (o.Facing and not o.Target and o.Facing * (o.Speed * (A.Fly + A.Patience * 0.5)) or Vector3.zero)
			n += 1
		end
		if n > 0 then aim = sum / n end
	end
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
	local on = t:Near(trap.At, A.Radius)
	if #on > 0 then trap.Shuts = math.min(trap.Shuts, now + A.Patience) end
	if #on < A.Full and now < trap.Shuts then return end
	t.Trap = nil
	t:Share(on, trap.Shot.Total, { Shot = trap.Shot, From = trap.At })
	t:Done(trap.Shot)
	t:Show("Snap", trap.At, #on)
end

return Mousetrap
