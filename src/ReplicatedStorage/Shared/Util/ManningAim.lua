-- ManningAim: where a manned turret's shot goes (pure maths, used by Services.ManningService on the server and by
-- Controllers.ManningController for the crosshair; tested in tools with plain tables).
-- Monsters count as balls: a centre (s.Position) and a radius (radiusOf(s)).

local ManningAim = {}

-- The monster the aim ray (origin, unit dir) is on: the first one the ray goes through, else the one closest to it
-- within the aim assist (assistDeg around the ray, at least assistMin studs). Monsters farther along the ray than the
-- ground it meets (groundT studs, nil = no ground) are behind a hill: they don't count. Returns the monster or nil.
function ManningAim.Pick(list, origin: Vector3, dir: Vector3, groundT: number?, assistDeg: number, assistMin: number, radiusOf)
	local tanA = math.tan(math.rad(assistDeg or 0))
	local limit = groundT or math.huge
	local best, bestScore, direct = nil, math.huge, false
	for _, s in ipairs(list) do
		local rad = radiusOf(s)
		local rel = s.Position - origin
		local along = rel:Dot(dir)
		if along > 0 and along <= limit + rad then
			local miss = (rel - dir * along).Magnitude - rad
			if miss <= 0 then
				-- the ray goes through it: the nearest one along the ray wins
				if not direct or along < bestScore then
					best, bestScore, direct = s, along, true
				end
			elseif not direct and miss <= math.max(assistMin or 0, along * tanA) then
				-- close to the ray: the one with the smallest angle off it wins
				local score = miss / math.max(along, 1)
				if score < bestScore then
					best, bestScore = s, score
				end
			end
		end
	end
	return best
end

-- The point the aim ray meets: the ground (groundT studs along it), else maxT studs out.
function ManningAim.Point(origin: Vector3, dir: Vector3, groundT: number?, maxT: number): Vector3
	return origin + dir * math.min(groundT or maxT, maxT)
end

-- point moved toward centre (flat) until it is at most range studs away (flat). Returns the point and whether it moved.
function ManningAim.ClampFlat(point: Vector3, centre: Vector3, range: number): (Vector3, boolean)
	local d = Vector3.new(point.X - centre.X, 0, point.Z - centre.Z)
	local m = d.Magnitude
	if m <= range or m < 1e-6 then
		return point, false
	end
	local p = centre + d * (range / m)
	return Vector3.new(p.X, point.Y, p.Z), true
end

-- Flat distance from centre to point.
function ManningAim.FlatDistance(point: Vector3, centre: Vector3): number
	return Vector3.new(point.X - centre.X, 0, point.Z - centre.Z).Magnitude
end

-- A point the gun can turn to: never behind or right at its yaw axis (looking steeply down from behind the gun), so
-- the gun keeps facing the way you look. axis: a point on the yaw axis; dir: the look direction.
function ManningAim.Ahead(point: Vector3, axis: Vector3, dir: Vector3, minAhead: number): Vector3
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 1e-3 then return point end
	flat = flat.Unit
	local rel = Vector3.new(point.X - axis.X, 0, point.Z - axis.Z)
	local along = rel:Dot(flat)
	if along >= minAhead then return point end
	local side = rel - flat * along
	return Vector3.new(axis.X, point.Y, axis.Z) + side + flat * minAhead
end

-- Flat distance from pos to a box's footprint (cf, size: a placed thing's hitbox); 0 inside it.
function ManningAim.BoxDistance(cf: CFrame, size: Vector3, pos: Vector3): number
	local l = cf:PointToObjectSpace(pos)
	local dx = math.max(0, math.abs(l.X) - size.X / 2)
	local dz = math.max(0, math.abs(l.Z) - size.Z / 2)
	return math.sqrt(dx * dx + dz * dz)
end

-- Whether someone (root part at pos, feet at feet) can get on a turret (hitbox tCF, tSize) under the rule r
-- (Data.Manning: Reach, ReachBelow, ReachAbove, Roof.Reach):
--   * beside it: within r.Reach (flat) of its side, feet between its floor - r.ReachBelow and + r.ReachAbove;
--   * a turret on a structure (hCF, hSize: that structure's hitbox; nil on the ground) also from right under it:
--     within r.Reach of the structure's side (or inside it), within r.Roof.Reach of the turret, feet between the
--     structure's floor - r.ReachBelow and the turret's floor.
-- slack: extra studs (the server allows a little more than the prompt shows, for lag).
function ManningAim.CanReach(pos: Vector3, feet: number, tCF: CFrame, tSize: Vector3, hCF: CFrame?, hSize: Vector3?,
	r, slack: number): boolean
	local floor = tCF.Position.Y - tSize.Y / 2
	local d = ManningAim.BoxDistance(tCF, tSize, pos)
	if d <= r.Reach + slack and feet >= floor - r.ReachBelow - slack and feet <= floor + r.ReachAbove + slack then
		return true
	end
	if not (hCF and hSize and r.Roof) then return false end
	local hFloor = hCF.Position.Y - hSize.Y / 2
	return d <= r.Roof.Reach + slack and ManningAim.BoxDistance(hCF, hSize, pos) <= r.Reach + slack
		and feet >= hFloor - r.ReachBelow - slack and feet <= floor + slack
end

-- "1.5" for 1.5, "2" for 2 (multipliers in captions)
function ManningAim.Mult(x: number): string
	return (string.format("%.2f", x):gsub("0+$", ""):gsub("%.$", ""))
end

-- How high a standing character's root part is above their feet: R15 HipHeight + half the root part; R6 the 2-stud
-- legs + half the root part.
function ManningAim.RootAbove(hum, root): number
	if hum.RigType.Name == "R6" then
		return 2 + root.Size.Y / 2 + (hum.HipHeight or 0)
	end
	return hum.HipHeight + root.Size.Y / 2
end

-- How high the first-person eye is above the root part, worked out as Roblox's camera scripts do (without the
-- humanoid's CameraOffset): R15 with scaling 1.5 + the root part's extra height / 2, R15 without 2, R6 1.5.
function ManningAim.HeadOffset(hum, root): number
	if hum.RigType.Name == "R15" then
		if hum.AutomaticScalingEnabled then
			return 1.5 + (root.Size.Y - 2) / 2
		end
		return 2
	end
	return 1.5
end

return ManningAim
