-- LobbyPremium.Kit: shared part helpers for the lobby builders (Edit time).
local Kit = {}
Kit.CENTER = Vector3.new(0, 0, 1700)
Kit.TOP = 60.45
Kit.SM = Enum.Material.SmoothPlastic

function Kit.rgb(r, g, b) return Color3.fromRGB(r, g, b) end

function Kit.part(parent, name, cf, size, color, mat, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end
-- vertical cylinder (Roblox cylinders run along X)
function Kit.cyl(parent, name, pos, height, diameter, color, mat)
	return Kit.part(parent, name, CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(height, diameter, diameter), color, mat, Enum.PartType.Cylinder)
end
function Kit.ball(parent, name, pos, d, color, mat)
	return Kit.part(parent, name, CFrame.new(pos), Vector3.new(d, d, d), color, mat, Enum.PartType.Ball)
end
-- ellipsoid (sphere SpecialMesh on a block)
function Kit.blob(parent, name, cf, size, color, mat)
	local p = Kit.part(parent, name, cf, size, color, mat)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end
-- square pyramid from 4 corner wedges (base w x w, height h), base centre at cf
function Kit.pyramid(parent, name, cf, w, h, color, mat)
	local m = Instance.new("Model")
	m.Name = name
	for i = 0, 3 do
		local rot = cf * CFrame.Angles(0, math.rad(90 * i), 0)
		local cw = Instance.new("CornerWedgePart")
		cw.Name = "Face"
		cw.Anchored = true
		cw.Size = Vector3.new(w / 2, h, w / 2)
		cw.CFrame = rot * CFrame.new(w / 4, h / 2, -w / 4) * CFrame.Angles(0, math.pi, 0)
		cw.Color = color
		cw.Material = mat or Enum.Material.SmoothPlastic
		cw.Parent = m
	end
	m.Parent = parent
	return m
end
function Kit.light(parent, color, range, brightness, shadows)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = shadows == true
	l.Parent = parent
	return l
end
function Kit.model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
-- polar position around the plaza centre (deg: 0 = +X, 90 = +Z), at height y
function Kit.polar(deg, r, y)
	local a = math.rad(deg)
	return Kit.CENTER + Vector3.new(math.cos(a) * r, y or Kit.TOP, math.sin(a) * r)
end
return Kit
