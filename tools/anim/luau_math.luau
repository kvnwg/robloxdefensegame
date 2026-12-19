--!nocheck
-- luau_math.luau: Vector3 and CFrame written in plain Luau, for tools/anim/controller_sim.luau (its default; --lune-math
-- uses Lune's own).
-- Lune's Vector3 and CFrame are userdata from Rust: reading pos.X there costs ~0.07 us and a subtraction ~0.19 us,
-- where Roblox's Vector3 is a native Luau value (a few ns). Plain tables come much closer to Roblox's costs, so the
-- controller's own time measured with these says more about what the script profiler will show. Only what the
-- monster animation code and the sim use is here. Conventions follow Roblox: CFrame.Angles(x, y, z) = Rx * Ry * Rz,
-- LookVector = -Z column, UpVector = Y column.
local M = {}

local V = {}
local function dot(a, b)
	return a.X * b.X + a.Y * b.Y + a.Z * b.Z
end
local function cross(a, b)
	return setmetatable({ X = a.Y * b.Z - a.Z * b.Y, Y = a.Z * b.X - a.X * b.Z, Z = a.X * b.Y - a.Y * b.X }, V)
end
V.__index = function(v, k)
	if k == "Magnitude" then
		return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	elseif k == "Unit" then
		local m = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
		return setmetatable({ X = v.X / m, Y = v.Y / m, Z = v.Z / m }, V)
	elseif k == "Dot" then
		return dot -- one function, as Roblox's method (a new closure per call would cost what Roblox doesn't)
	elseif k == "Cross" then
		return cross
	end
	return nil
end
local function vec(x, y, z)
	return setmetatable({ X = x, Y = y, Z = z }, V)
end
V.__add = function(a, b)
	return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
V.__sub = function(a, b)
	return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
V.__mul = function(a, b)
	if type(a) == "number" then
		return vec(a * b.X, a * b.Y, a * b.Z)
	elseif type(b) == "number" then
		return vec(a.X * b, a.Y * b, a.Z * b)
	end
	return vec(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V.__div = function(a, b)
	return vec(a.X / b, a.Y / b, a.Z / b)
end
V.__unm = function(a)
	return vec(-a.X, -a.Y, -a.Z)
end
V.__eq = function(a, b)
	return a.X == b.X and a.Y == b.Y and a.Z == b.Z
end
M.Vector3 = {
	new = function(x, y, z)
		return vec(x or 0, y or 0, z or 0)
	end,
	zero = vec(0, 0, 0),
	one = vec(1, 1, 1),
	xAxis = vec(1, 0, 0),
	yAxis = vec(0, 1, 0),
	zAxis = vec(0, 0, 1),
}

-- a CFrame: position x, y, z and rotation rows r00..r22
local C = {}
local function cf(x, y, z, a, b, c, d, e, f, g, h, i)
	return setmetatable({ x = x, y = y, z = z, r00 = a, r01 = b, r02 = c, r10 = d, r11 = e, r12 = f, r20 = g, r21 = h, r22 = i }, C)
end
C.__index = function(m, k)
	if k == "Position" or k == "p" then
		return vec(m.x, m.y, m.z)
	elseif k == "LookVector" then
		return vec(-m.r02, -m.r12, -m.r22)
	elseif k == "UpVector" then
		return vec(m.r01, m.r11, m.r21)
	elseif k == "RightVector" then
		return vec(m.r00, m.r10, m.r20)
	elseif k == "X" then
		return m.x
	elseif k == "Y" then
		return m.y
	elseif k == "Z" then
		return m.z
	end
	return nil
end
C.__mul = function(a, b)
	if getmetatable(b) == V then
		return vec(
			a.r00 * b.X + a.r01 * b.Y + a.r02 * b.Z + a.x,
			a.r10 * b.X + a.r11 * b.Y + a.r12 * b.Z + a.y,
			a.r20 * b.X + a.r21 * b.Y + a.r22 * b.Z + a.z
		)
	end
	return cf(
		a.r00 * b.x + a.r01 * b.y + a.r02 * b.z + a.x,
		a.r10 * b.x + a.r11 * b.y + a.r12 * b.z + a.y,
		a.r20 * b.x + a.r21 * b.y + a.r22 * b.z + a.z,
		a.r00 * b.r00 + a.r01 * b.r10 + a.r02 * b.r20, a.r00 * b.r01 + a.r01 * b.r11 + a.r02 * b.r21,
		a.r00 * b.r02 + a.r01 * b.r12 + a.r02 * b.r22,
		a.r10 * b.r00 + a.r11 * b.r10 + a.r12 * b.r20, a.r10 * b.r01 + a.r11 * b.r11 + a.r12 * b.r21,
		a.r10 * b.r02 + a.r11 * b.r12 + a.r12 * b.r22,
		a.r20 * b.r00 + a.r21 * b.r10 + a.r22 * b.r20, a.r20 * b.r01 + a.r21 * b.r11 + a.r22 * b.r21,
		a.r20 * b.r02 + a.r21 * b.r12 + a.r22 * b.r22
	)
end
C.__add = function(a, v)
	return cf(a.x + v.X, a.y + v.Y, a.z + v.Z, a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22)
end

local function angles(rx, ry, rz)
	local cx, sx = math.cos(rx), math.sin(rx)
	local cy, sy = math.cos(ry), math.sin(ry)
	local cz, sz = math.cos(rz), math.sin(rz)
	-- Rx * Ry * Rz
	return cf(0, 0, 0,
		cy * cz, -cy * sz, sy,
		sx * sy * cz + cx * sz, -sx * sy * sz + cx * cz, -sx * cy,
		-cx * sy * cz + sx * sz, cx * sy * sz + sx * cz, cx * cy)
end

M.CFrame = {
	identity = cf(0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1),
	new = function(x, y, z)
		if type(x) == "table" then
			return cf(x.X, x.Y, x.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
		end
		return cf(x or 0, y or 0, z or 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	end,
	Angles = angles,
	fromEulerAnglesXYZ = angles,
	lookAt = function(eye, target)
		local look = (target - eye).Unit
		local right = look:Cross(vec(0, 1, 0)).Unit
		local up = right:Cross(look)
		return cf(eye.X, eye.Y, eye.Z, right.X, up.X, -look.X, right.Y, up.Y, -look.Y, right.Z, up.Z, -look.Z)
	end,
}

return M
