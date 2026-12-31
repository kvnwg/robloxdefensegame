-- Giant Toaster (Shared.Turrets.GiantToaster): the lever goes down, two slices pop out and fly side by side into the crowd, where
-- they roll on along the ground. Whoever they roll into gets a knock and burns.
-- Shows: Push(seconds until they pop); Pop(from, seconds in the air, how high, the way each rolls: from, to, from, to, seconds
--   they roll). A slice rolls over everybody, only a wall stops it.
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local V3 = Vector3.new
local GiantToaster = {}

function GiantToaster.Start(t)
	t.Toast = {}
end

local function pop(t, target, aim)
	local A = t.A
	if target and target.Health > 0 then aim = target.Position end
	local muzzle = t:Aim(aim)
	local off = V3(aim.X - muzzle.X, 0, aim.Z - muzzle.Z)
	local air = math.max(off.Magnitude / A.FlySpeed, A.FlyMin)
	if target and target.Facing and not target.Target then off += target.Facing * (target.Speed * air) end
	local dir = off.Magnitude > 0.5 and off.Unit or t.Front
	local side = V3(-dir.Z, 0, dir.X)
	-- they come down a little before the crowd's middle and roll through it
	local far = math.max(off.Magnitude - A.Roll * 0.35, 2)
	local shot = t:Shot(t:Budget(A.Every))
	local now, ways = os.clock(), {}
	for i = -1, 1, 2 do
		local at = muzzle + dir * far + side * (i * A.Apart / 2)
		local way = t:Path(t:Ground(at.X, at.Z), dir, A.Roll, A.Radius, 0)
		table.insert(ways, way[1])
		table.insert(ways, way[#way])
		table.insert(t.Toast, { Shot = shot, Way = way, Length = ActPath.Length(way), Lands = now + air })
	end
	shot.Out = 2
	t:Show("Pop", muzzle, air, 5 + off.Magnitude * 0.12, ways, A.Roll / A.RollSpeed)
end

function GiantToaster.Act(t)
	local A = t.A
	local target, aim = t:Pick("Pack", 7)
	if not aim then return nil end
	t:Aim(aim)
	t:Show("Push", A.Push)
	t:Later(A.Push, function() pop(t, target, aim) end)
	return A.Every
end

function GiantToaster.Step(t, now)
	local A = t.A
	for i = #t.Toast, 1, -1 do
		local toast = t.Toast[i]
		if now >= toast.Lands then
			local d = (now - toast.Lands) * A.RollSpeed
			local shot = toast.Shot
			local at = ActPath.At(toast.Way, d) + V3(0, A.Radius, 0)
			for _, m in ipairs(t:Near(at, A.Radius)) do
				if not shot.Hit[m] then
					local part = m.Data.IsBoss and shot.Total or shot.Total / A.Full -- (a boss gets both slices)
					t:Hurt(m, part * A.Knock, { Shot = shot, Kind = "Fire", From = at })
					if m.Health > 0 and not t:Burn(m, part * (1 - A.Knock), A.Burn, { Shot = shot }) then
						t:Hurt(m, part * (1 - A.Knock) * 0.5, { Shot = shot, From = at }) -- (soaked)
					end
				end
			end
			if d >= toast.Length then
				shot.Out -= 1
				if shot.Out == 0 then t:Done(shot) end
				table.remove(t.Toast, i)
			end
		end
	end
end

return GiantToaster
