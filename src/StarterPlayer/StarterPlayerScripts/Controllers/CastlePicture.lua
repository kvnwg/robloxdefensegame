-- CastlePicture: still pictures of castle parts for the build screen's cards (helper, no Start; castle step 2, docs/design-review/castle/
-- BUILD.md part G). Made of the same boxes as the ghosts (CastleGhost.Boxes). Each is one ViewportFrame, drawn once and never moved.
--   Shape(parent, shape, style?, roof?, trim?, fill?) -> ViewportFrame       one shape, from the front (roof = "Pointed"); fill = how much of its
--       square card it fills (nil: all shapes at the same scale)
--   Castle(parent, plan, aspect, pause?) -> ViewportFrame or nil     a saved castle (Util.CastlePlan) with its doorways, from where the monsters
--       came, as big as a card that is aspect times as wide as high allows. pause is called often: in a coroutine it takes as many
--       frames as it needs (and is nil when parent is gone by then)
local RS = game:GetService("ReplicatedStorage")

local Shared = RS:WaitForChild("Shared")
local BUILD = require(Shared:WaitForChild("Data"):WaitForChild("CastleBuild"))
local Util = Shared:WaitForChild("Util")
local Graph = require(Util:WaitForChild("CastleGraph"))
local CastleWays = require(Util:WaitForChild("CastleWays"))
local Body = require(Util:WaitForChild("CastleBody"))
local Plan = require(Util:WaitForChild("CastlePlan"))
local UIKit = require(script.Parent.UIKit)
local Ghost = require(script.Parent.CastleGhost)

local CastlePicture = {}

local function frame()
	return UIKit.new("ViewportFrame", {
		Name = "Picture", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4, Ambient = Color3.fromRGB(150, 150, 165),
		LightColor = Color3.fromRGB(255, 248, 232), LightDirection = Vector3.new(0.6, -1.4, 1),
	}, nil)
end
local function box(b, at, vf)
	local p = Instance.new(b.Kind == "Wedge" and "WedgePart" or "Part")
	p.Size, p.CFrame, p.Color, p.Material, p.Anchored = b.Size, at * b.CFrame, b.Color, Enum.Material.SmoothPlastic, true
	p.Parent = vf
	return p
end
local function look(vf, cf, fov)
	local cam = Instance.new("Camera")
	cam.FieldOfView, cam.CFrame = fov, cf
	cam.Parent = vf
	vf.CurrentCamera = cam
end
local function from(yaw, pitch) return CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(-math.rad(pitch), 0, 0) end

local function corners(points, turn, at, h)
	for n = 0, 7 do
		table.insert(points, turn:PointToObjectSpace(at * Vector3.new(n % 2 == 0 and h.X or -h.X, n // 2 % 2 == 0 and h.Y or -h.Y, n < 4 and h.Z or -h.Z)))
	end
end
local DOORS = { Room = { { 1, 9 } }, TowerRound = { { 1, 9 } }, TowerSquare = { { 1, 6 } } }
local fit
function CastlePicture.Shape(parent, shape, style, roof, trim, fill)
	local vf = frame()
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	local v, more = BUILD.Shelf.View, BUILD.Shelf.Views[shape] or {}
	local turn, points = from(more.Yaw or v.Yaw, more.Pitch or v.Pitch), {}
	for _, b in ipairs(Ghost.Boxes(shape, { Doors = DOORS[shape], Pointed = roof == "Pointed" or nil }, style, nil, trim)) do
		box(b, CFrame.new(), vf)
		local h = b.Size / 2
		lo, hi = lo:Min(b.CFrame.Position - h), hi:Max(b.CFrame.Position + h)
		if fill then corners(points, turn, b.CFrame, h) end
	end
	vf.Parent = parent
	if fill then
		local tall = math.tan(math.rad(v.Fov / 2)) * fill
		look(vf, turn * fit(points, tall, tall), v.Fov)
		return vf
	end
	local far = (hi - lo).Magnitude / 2 / math.sin(math.rad(v.Fov / 2)) * (more.Fit or v.Fit)
	look(vf, CFrame.new((lo + hi) / 2) * turn * CFrame.new(0, 0, far), v.Fov)
	return vf
end

-- where the camera stands so that all these points (seen from its own directions) just fit
function fit(points, wide, tall)
	local x, y, z = 0, 0, 0
	for _ = 1, 4 do
		z = -math.huge
		for _, c in ipairs(points) do z = math.max(z, c.Z + math.max(math.abs(c.X - x) / wide, math.abs(c.Y - y) / tall)) end
		local l, r, d, u, mid = math.huge, -math.huge, math.huge, -math.huge, 0
		for _, c in ipairs(points) do
			local px, py = (c.X - x) / (z - c.Z), (c.Y - y) / (z - c.Z)
			l, r, d, u = math.min(l, px), math.max(r, px), math.min(d, py), math.max(u, py)
			mid += (z - c.Z) / #points
		end
		x += (l + r) / 2 * mid
		y += (d + u) / 2 * mid
	end
	z = -math.huge
	for _, c in ipairs(points) do z = math.max(z, c.Z + math.max(math.abs(c.X - x) / wide, math.abs(c.Y - y) / tall)) end
	return CFrame.new(x, y, z)
end

function CastlePicture.Castle(parent, plan, aspect, pause)
	pause = pause or function() end
	local ids, parts = {}, {}
	for i in ipairs(plan.Parts) do
		parts[i] = Plan.Part(plan, i)
		parts[i].Id, ids[i] = i, i
	end
	local shut, open = Plan.Keys(plan, ids)
	local ways = CastleWays.Of(Graph.Index(parts), { Shut = shut, Open = open, Pause = pause })
	local v = BUILD.Saved.View
	local turn = from(v.Yaw + (plan.Front or 0) * 90, v.Pitch)
	local vf, points = frame(), {}
	for i, part in ipairs(parts) do
		pause()
		local at, cuts = Body.Cells(part), table.clone(ways.Cuts[i])
		cuts.Room = part.Room ~= nil or nil -- (a special room has no flag on its roof)
		for _, b in ipairs(Ghost.Boxes(part.Shape, cuts, part.Style, 16, part.Trim)) do
			local p = box(b, at, vf)
			corners(points, turn, p.CFrame, b.Size / 2)
		end
	end
	pause()
	if not parent.Parent then
		vf:Destroy()
		return nil
	end
	local tall = math.tan(math.rad(v.Fov / 2)) * v.Fit
	look(vf, turn * fit(points, tall * aspect, tall), v.Fov)
	vf.Parent = parent
	return vf
end

return CastlePicture
