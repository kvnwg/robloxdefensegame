--!nocheck
-- planes.luau: finds what flickers: two blocks of different colours in one group whose faces lie in one plane, in a turret's model
-- and in the things of its show (show.Props). Faces looking down, and faces another solid block of the same group covers, are left
-- out: nobody sees them. From the repo root:
--   lune run tools/turrets/planes.luau PopUpBook RewindClock
-- Put it right by making one of the two 0.02 or more thicker, or moving it as much.
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local W = require("./world")

local SAME, LEAST = 0.004, 0.03 -- studs apart that still count as one plane; square studs both cover before it matters
local AXES = { "X", "Y", "Z" }

local function block(e) return e.P.ClassName == "Part" and e.P.Shape.Name == "Block" end

local function inside(e, p, more: number): boolean
	local q = e.C:PointToObjectSpace(p)
	local x, y, z = math.abs(q.X), math.abs(q.Y), math.abs(q.Z)
	if block(e) then return x < e.S.X / 2 + more and y < e.S.Y / 2 + more and z < e.S.Z / 2 + more end
	if e.P.ClassName ~= "Part" then return false end
	if e.P.Shape.Name == "Ball" then return q.Magnitude < math.min(e.S.X, e.S.Y, e.S.Z) / 2 end
	return e.P.Shape.Name == "Cylinder" and x < e.S.X / 2 and math.sqrt(y * y + z * z) < math.min(e.S.Y, e.S.Z) / 2
end

-- how many square studs a's face (ax, side) shares with b in the open: what no solid part of the same group covers
local GRID = 40
local function open(list, a, b, ax: string, side: number): number
	local flat = {}
	for _, o in ipairs(AXES) do if o ~= ax then table.insert(flat, o) end end
	local n = 0
	for i = 1, GRID do
		for j = 1, GRID do
			local at = { [flat[1]] = ((i - 0.5) / GRID - 0.5) * a.S[flat[1]], [flat[2]] = ((j - 0.5) / GRID - 0.5) * a.S[flat[2]], [ax] = side * a.S[ax] / 2 }
			if not inside(b, a.C * roblox.Vector3.new(at.X, at.Y, at.Z), 0.006) then continue end
			at[ax] += side * 0.012
			local p, hidden = a.C * roblox.Vector3.new(at.X, at.Y, at.Z), false
			for _, e in ipairs(list) do
				if e ~= a and e ~= b and e.G == a.G and e.P.Transparency == 0 and inside(e, p, 0) then hidden = true; break end
			end
			if not hidden then n += 1 end
		end
	end
	return n * a.S[flat[1]] * a.S[flat[2]] / (GRID * GRID)
end

-- list of { P = part, C = where it is, S = its size, G = its group }
local function scan(label: string, list): number
	local n = 0
	for i, a in ipairs(list) do
		for j = i + 1, #list do
			local b = list[j]
			if a.G ~= b.G or not block(a) or not block(b) or a.P.Color:ToHex() == b.P.Color:ToHex() then continue end
			local rel = a.C:ToObjectSpace(b.C)
			local turn = { rel.XVector, rel.YVector, rel.ZVector }
			for _, ax in ipairs(AXES) do
				for bi, bx in ipairs(AXES) do
					if math.abs(math.abs(turn[bi][ax]) - 1) > 1e-4 then continue end
					for side = -1, 1, 2 do
						if math.abs(side * a.S[ax] / 2 - rel.Position[ax] - side * b.S[bx] / 2) > SAME then continue end
						local up = (a.C.Rotation * roblox.Vector3.new(ax == "X" and side or 0, ax == "Y" and side or 0, ax == "Z" and side or 0)).Y
						if up < -0.9 then continue end
						local over = 1
						for _, o in ipairs(AXES) do
							if o ~= ax then
								local half = 0
								for q, name in ipairs(AXES) do if name ~= bx then half += math.abs(turn[q][o]) * b.S[name] / 2 end end
								over *= math.max(0, math.min(a.S[o] / 2, rel.Position[o] + half) - math.max(-a.S[o] / 2, rel.Position[o] - half))
							end
						end
						if over > LEAST then over = open(list, a, b, ax, side) end
						if over > LEAST then
							n += 1
							print(string.format("  %s: %s and %s (group %s), %.2f square studs", label, a.P.Name, b.P.Name, tostring(a.G), over))
						end
					end
				end
			end
		end
	end
	return n
end

W.Start()
local Kit, Catalog = W.Shared("Util", "TurretKit"), W.Shared("Util", "ItemCatalog")
for _, id in ipairs(process.args) do
	local list = {}
	for _, p in ipairs(W.Place(id, roblox.CFrame.new()):GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 then table.insert(list, { P = p, C = p.CFrame, S = p.Size, G = p.Parent.Name }) end
	end
	local n = scan(id, list)
	for name, build in pairs(W.Require("TurretShows." .. id).Props or {}) do
		local prop = {}
		for _, e in ipairs(Kit.Prop(build, Catalog.Get(id))) do table.insert(prop, { P = e.Part, C = e.Off, S = e.Size, G = e.Group }) end
		n += scan(id .. "." .. name, prop)
	end
	print(id, n == 0 and "ok" or n .. " in one plane")
end
