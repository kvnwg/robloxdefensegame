-- TurretFx Heads: where the top of a monster's head is, for things a turret show puts on it (a coat of paint, a bump). Its PrimaryPart is only
-- its box; the head is the part that is high up and wide.
local Heads = {}
local UP = Vector3.yAxis
local known = setmetatable({}, { __mode = "k" }) -- [model] = { part, offset, wide }

-- Returns the part, the middle of its top (a CFrame from the part, upright as the monster is) and how wide it is (studs).
function Heads.Of(m)
	local was = known[m]
	if was and was[1].Parent then return was[1], was[2], was[3] end
	local root = m.PrimaryPart
	local best, bestV, top, wide = root, -math.huge, 0, 1
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.9 then
			local rel, size = root.CFrame:ToObjectSpace(p.CFrame), p.Size
			local half = (math.abs(rel.RightVector.Y) * size.X + math.abs(rel.UpVector.Y) * size.Y + math.abs(rel.LookVector.Y) * size.Z) / 2
			local across = (math.abs(rel.RightVector.X) * size.X + math.abs(rel.UpVector.X) * size.Y + math.abs(rel.LookVector.X) * size.Z)
			local v = rel.Position.Y + half + across * 0.6
			if v > bestV then best, bestV, top, wide = p, v, half, across end
		end
	end
	local off = best.CFrame:ToObjectSpace(CFrame.new(best.Position + UP * top) * root.CFrame.Rotation)
	known[m] = { best, off, wide }
	return best, off, wide
end

return Heads
