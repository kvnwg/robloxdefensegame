--!nocheck
-- rbx.luau: just enough Roblox, in plain Luau, to run the game's own server modules with Lune (tools/turrets/harness.luau):
-- Vector3 and CFrame, Instances with attributes and signals, a clock that only moves when the test says so, task.wait
-- and friends on that clock, Random, RaycastParams, Enum. Only what the modules under test use is here; anything else is
-- an error on purpose, so a test never passes on a made-up answer.
local M = {}

---------------------------------------------------------------- Vector3, CFrame
local V, C = {}, {}
local sqrt, sin, cos = math.sqrt, math.sin, math.cos
local function vec(x, y, z) return setmetatable({ X = x, Y = y, Z = z }, V) end
local VM = {}
function VM.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function VM.Cross(a, b) return vec(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function VM.Lerp(a, b, k) return vec(a.X + (b.X - a.X) * k, a.Y + (b.Y - a.Y) * k, a.Z + (b.Z - a.Z) * k) end
function VM.Min(a, b) return vec(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z)) end
function VM.Max(a, b) return vec(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z)) end
function VM.FuzzyEq(a, b, e) return (a - b).Magnitude <= (e or 1e-5) end
V.__index = function(v, k)
	if k == "Magnitude" then return sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) end
	if k == "Unit" then
		local m = sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
		return vec(v.X / m, v.Y / m, v.Z / m)
	end
	return VM[k]
end
V.__add = function(a, b) return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__mul = function(a, b)
	if type(a) == "number" then return vec(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return vec(a.X * b, a.Y * b, a.Z * b) end
	return vec(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V.__div = function(a, b) return type(b) == "number" and vec(a.X / b, a.Y / b, a.Z / b) or vec(a.X / b.X, a.Y / b.Y, a.Z / b.Z) end
V.__unm = function(a) return vec(-a.X, -a.Y, -a.Z) end
V.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V.__tostring = function(a) return ("(%.2f, %.2f, %.2f)"):format(a.X, a.Y, a.Z) end
M.Vector3 = { new = function(x, y, z) return vec(x or 0, y or 0, z or 0) end, zero = vec(0, 0, 0), one = vec(1, 1, 1),
	xAxis = vec(1, 0, 0), yAxis = vec(0, 1, 0), zAxis = vec(0, 0, 1) }

local V2 = {}
local function vec2(x, y) return setmetatable({ X = x, Y = y }, V2) end
V2.__index = function(v, k)
	if k == "Magnitude" then return sqrt(v.X * v.X + v.Y * v.Y) end
	if k == "Unit" then return vec2(v.X / v.Magnitude, v.Y / v.Magnitude) end
	return nil
end
V2.__add = function(a, b) return vec2(a.X + b.X, a.Y + b.Y) end
V2.__sub = function(a, b) return vec2(a.X - b.X, a.Y - b.Y) end
V2.__mul = function(a, b) return type(a) == "number" and vec2(a * b.X, a * b.Y) or type(b) == "number" and vec2(a.X * b, a.Y * b) or vec2(a.X * b.X, a.Y * b.Y) end
V2.__div = function(a, b) return type(b) == "number" and vec2(a.X / b, a.Y / b) or vec2(a.X / b.X, a.Y / b.Y) end
V2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
M.Vector2 = { new = function(x, y) return vec2(x or 0, y or 0) end, zero = vec2(0, 0), one = vec2(1, 1) }

local function cf(x, y, z, a, b, c, d, e, f, g, h, i)
	return setmetatable({ x = x, y = y, z = z, a = a, b = b, c = c, d = d, e = e, f = f, g = g, h = h, i = i }, C)
end
local CM = {}
function CM.PointToWorldSpace(m, v)
	return vec(m.x + m.a * v.X + m.b * v.Y + m.c * v.Z, m.y + m.d * v.X + m.e * v.Y + m.f * v.Z, m.z + m.g * v.X + m.h * v.Y + m.i * v.Z)
end
function CM.VectorToWorldSpace(m, v)
	return vec(m.a * v.X + m.b * v.Y + m.c * v.Z, m.d * v.X + m.e * v.Y + m.f * v.Z, m.g * v.X + m.h * v.Y + m.i * v.Z)
end
function CM.VectorToObjectSpace(m, v)
	return vec(m.a * v.X + m.d * v.Y + m.g * v.Z, m.b * v.X + m.e * v.Y + m.h * v.Z, m.c * v.X + m.f * v.Y + m.i * v.Z)
end
function CM.PointToObjectSpace(m, v) return CM.VectorToObjectSpace(m, vec(v.X - m.x, v.Y - m.y, v.Z - m.z)) end
function CM.Inverse(m)
	local t = CM.VectorToObjectSpace(m, vec(-m.x, -m.y, -m.z))
	return cf(t.X, t.Y, t.Z, m.a, m.d, m.g, m.b, m.e, m.h, m.c, m.f, m.i)
end
function CM.ToObjectSpace(m, o) return CM.Inverse(m) * o end
function CM.ToWorldSpace(m, o) return m * o end
function CM.ToEulerAnglesYXZ(m) return math.asin(math.clamp(-m.f, -1, 1)), math.atan2(m.c, m.i), math.atan2(m.d, m.e) end
function CM.GetComponents(m) return m.x, m.y, m.z, m.a, m.b, m.c, m.d, m.e, m.f, m.g, m.h, m.i end
C.__index = function(m, k)
	if k == "Position" or k == "p" then return vec(m.x, m.y, m.z) end
	if k == "X" then return m.x elseif k == "Y" then return m.y elseif k == "Z" then return m.z end
	if k == "LookVector" then return vec(-m.c, -m.f, -m.i) end
	if k == "RightVector" or k == "XVector" then return vec(m.a, m.d, m.g) end
	if k == "UpVector" or k == "YVector" then return vec(m.b, m.e, m.h) end
	if k == "ZVector" then return vec(m.c, m.f, m.i) end
	if k == "Rotation" then return cf(0, 0, 0, m.a, m.b, m.c, m.d, m.e, m.f, m.g, m.h, m.i) end
	return CM[k]
end
C.__mul = function(m, o)
	if getmetatable(o) == V then return CM.PointToWorldSpace(m, o) end
	return cf(m.x + m.a * o.x + m.b * o.y + m.c * o.z, m.y + m.d * o.x + m.e * o.y + m.f * o.z, m.z + m.g * o.x + m.h * o.y + m.i * o.z,
		m.a * o.a + m.b * o.d + m.c * o.g, m.a * o.b + m.b * o.e + m.c * o.h, m.a * o.c + m.b * o.f + m.c * o.i,
		m.d * o.a + m.e * o.d + m.f * o.g, m.d * o.b + m.e * o.e + m.f * o.h, m.d * o.c + m.e * o.f + m.f * o.i,
		m.g * o.a + m.h * o.d + m.i * o.g, m.g * o.b + m.h * o.e + m.i * o.h, m.g * o.c + m.h * o.f + m.i * o.i)
end
C.__add = function(m, v) return cf(m.x + v.X, m.y + v.Y, m.z + v.Z, m.a, m.b, m.c, m.d, m.e, m.f, m.g, m.h, m.i) end
C.__sub = function(m, v) return m + -v end
local CF = {}
M.CFrame = CF
function CF.fromMatrix(p, x, y, z)
	z = z or VM.Cross(x, y)
	return cf(p.X, p.Y, p.Z, x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z)
end
function CF.lookAt(p, at)
	local z = p - at
	if z.Magnitude < 1e-6 then return cf(p.X, p.Y, p.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1) end
	z = z.Unit
	local x = VM.Cross(vec(0, 1, 0), z)
	if x.Magnitude < 1e-6 then x = vec(1, 0, 0) end
	x = x.Unit
	return CF.fromMatrix(p, x, VM.Cross(z, x), z)
end
function CF.lookAlong(p, way) return CF.lookAt(p, p + way) end
function CF.new(x, y, z, ...)
	if x == nil then return cf(0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) end
	if getmetatable(x) == V then
		if y then return CF.lookAt(x, y) end
		return cf(x.X, x.Y, x.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	end
	if select("#", ...) == 9 then return cf(x, y, z, ...) end
	return cf(x, y, z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
end
CF.identity = CF.new()
local function rx(t) return cf(0, 0, 0, 1, 0, 0, 0, cos(t), -sin(t), 0, sin(t), cos(t)) end
local function ry(t) return cf(0, 0, 0, cos(t), 0, sin(t), 0, 1, 0, -sin(t), 0, cos(t)) end
local function rz(t) return cf(0, 0, 0, cos(t), -sin(t), 0, sin(t), cos(t), 0, 0, 0, 1) end
function CF.Angles(x, y, z) return rx(x) * ry(y) * rz(z) end
CF.fromEulerAnglesXYZ = CF.Angles

---------------------------------------------------------------- the clock and task
local clock = 1000
local queue, seq = {}, 0 -- { At, Seq, Fn / Co, Args }
M.Errors = {} -- [message] = times: errors thrown by tasks and signal handlers
local function failed(err)
	local e = tostring(err)
	M.Errors[e] = (M.Errors[e] or 0) + 1
end
function M.Clock() return clock end
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then failed(debug.traceback(co, tostring(err))) end
end
local function push(at, co, ...)
	seq += 1
	table.insert(queue, { At = at, Seq = seq, Co = co, Args = table.pack(...) })
end
local function thread(f) return type(f) == "thread" and f or coroutine.create(f) end
M.task = {
	spawn = function(f, ...) local co = thread(f) resume(co, ...) return co end,
	defer = function(f, ...) local co = thread(f) push(clock, co, ...) return co end,
	delay = function(s, f, ...) local co = thread(f) push(clock + (s or 0), co, ...) return co end,
	wait = function(s)
		push(clock + math.max(s or 0, 1e-4), coroutine.running())
		local t0 = clock
		coroutine.yield()
		return clock - t0
	end,
	cancel = function(co)
		for i = #queue, 1, -1 do if queue[i].Co == co then table.remove(queue, i) end end
	end,
}
-- moves the clock by dt and runs what is due, in order
function M.Advance(dt)
	local to = clock + dt
	clock = to
	for _ = 1, 50 do
		local due
		for i = 1, #queue do
			if queue[i].At <= to + 1e-9 then due = true break end
		end
		if not due then break end
		local now, later = {}, {}
		for _, q in ipairs(queue) do table.insert(q.At <= to + 1e-9 and now or later, q) end
		queue = later
		table.sort(now, function(a, b) return a.At < b.At or (a.At == b.At and a.Seq < b.Seq) end)
		for _, q in ipairs(now) do resume(q.Co, table.unpack(q.Args, 1, q.Args.n)) end
	end
end
-- drops every waiting task (between two runs)
function M.Reset()
	table.clear(queue)
	table.clear(M.Errors)
end

---------------------------------------------------------------- signals, Instances
local Sig = {}
Sig.__index = Sig
local function signal() return setmetatable({ List = {} }, Sig) end
function Sig:Connect(fn)
	local c = { Fn = fn, Connected = true }
	c.Disconnect = function() c.Connected = false; local i = table.find(self.List, c); if i then table.remove(self.List, i) end end
	table.insert(self.List, c)
	return c
end
function Sig:Once(fn) local c; c = self:Connect(function(...) c.Disconnect(); fn(...) end) return c end
function Sig:Fire(...)
	for _, c in ipairs(table.clone(self.List)) do
		local ok, err = xpcall(c.Fn, function(e) return debug.traceback(tostring(e), 2) end, ...)
		if not ok then failed(err) end
	end
end
M.Signal = signal

local I, IM = {}, {}
local PARENT, KIDS, ATTR, ASIG, CLASS = "_parent", "_kids", "_attr", "_asig", "ClassName"
I.__index = function(t, k)
	local m = IM[k]
	if m ~= nil then return m end
	if k == "Parent" then return rawget(t, PARENT) end
	for _, c in ipairs(rawget(t, KIDS)) do if c.Name == k then return c end end
	return nil
end
I.__newindex = function(t, k, v)
	if k == "Parent" then
		local old = rawget(t, PARENT)
		if old then
			local i = table.find(rawget(old, KIDS), t)
			if i then table.remove(rawget(old, KIDS), i) end
		end
		rawset(t, PARENT, v)
		if v then table.insert(rawget(v, KIDS), t) end
		return
	end
	rawset(t, k, v)
end
I.__tostring = function(t) return rawget(t, "Name") end
local EVENTS = { BindableEvent = "Event", RemoteEvent = "OnServerEvent", UnreliableRemoteEvent = "OnServerEvent" }
local function instance(class, name, parent)
	local t = setmetatable({ [CLASS] = class, Name = name or class, [KIDS] = {}, [ATTR] = {}, [ASIG] = {} }, I)
	if EVENTS[class] then rawset(t, EVENTS[class], signal()) end
	if parent then t.Parent = parent end
	return t
end
M.Instance = { new = function(class, parent) return instance(class, nil, parent) end }
M.Methods = IM -- (tools/castle/whole_run.luau adds what placing and building need)
M.Make = instance
M.Sent = {} -- [remote name] = { Calls, last arguments }: what the server sent to clients
function IM.SetAttribute(t, k, v)
	local a = rawget(t, ATTR)
	if a[k] == v then return end
	a[k] = v
	local s = rawget(t, ASIG)[k]
	if s then s:Fire() end
end
function IM.GetAttribute(t, k) return rawget(t, ATTR)[k] end
function IM.GetAttributes(t) return table.clone(rawget(t, ATTR)) end
function IM.GetAttributeChangedSignal(t, k)
	local l = rawget(t, ASIG)
	l[k] = l[k] or signal()
	return l[k]
end
function IM.FindFirstChild(t, n) for _, c in ipairs(rawget(t, KIDS)) do if c.Name == n then return c end end return nil end
function IM.WaitForChild(t, n)
	local c = IM.FindFirstChild(t, n)
	assert(c, "rbx.luau: " .. tostring(rawget(t, "Name")) .. " has no child " .. tostring(n))
	return c
end
function IM.GetChildren(t) return table.clone(rawget(t, KIDS)) end
function IM.GetDescendants(t)
	local out = {}
	local function go(x) for _, c in ipairs(rawget(x, KIDS)) do table.insert(out, c) go(c) end end
	go(t)
	return out
end
function IM.IsDescendantOf(t, a)
	local p = rawget(t, PARENT)
	while p do
		if p == a then return true end
		p = rawget(p, PARENT)
	end
	return false
end
function IM.GetFullName(t) return (rawget(t, PARENT) and IM.GetFullName(rawget(t, PARENT)) .. "." or "") .. t.Name end
function IM.IsA(t, c)
	local k = rawget(t, CLASS)
	return k == c or (c == "BasePart" and k == "Part") or (c == "PVInstance" and (k == "Part" or k == "Model"))
end
function IM.Destroy(t) t.Parent = nil; rawset(t, "Destroyed", true) end
function IM.PivotTo(t, c) rawset(t, "CFrame", c) end
function IM.GetPivot(t) return rawget(t, "CFrame") or CF.identity end
function IM.Fire(t, ...) rawget(t, "Event"):Fire(...) end
local function sent(t, ...)
	local s = M.Sent[t.Name]
	if not s then s = { Calls = 0 } M.Sent[t.Name] = s end
	s.Calls += 1
	s.Last = table.pack(...)
	if M.OnSend then M.OnSend(t.Name, ...) end
end
function IM.FireAllClients(t, ...) sent(t, ...) end
function IM.FireClient(t, _, ...) sent(t, ...) end

---------------------------------------------------------------- the rest
-- Random: the same numbers for the same seed (Random.new() without one takes the harness's Seed)
M.Seed = 1
local R = {}
R.__index = R
function R:NextNumber(a, b)
	self.S = (self.S * 16807) % 2147483647
	local u = (self.S - 1) / 2147483646
	if a then return a + (b - a) * u end
	return u
end
function R:NextInteger(a, b) return math.min(b, a + math.floor(self:NextNumber() * (b - a + 1))) end
function R:NextUnitVector()
	local z, t = self:NextNumber(-1, 1), self:NextNumber(0, 2 * math.pi)
	local r = sqrt(1 - z * z)
	return vec(r * cos(t), z, r * sin(t))
end
function R:Shuffle(t) for i = #t, 2, -1 do local j = self:NextInteger(1, i) t[i], t[j] = t[j], t[i] end end
M.Random = { new = function(seed)
	if not seed then M.Seed += 7919; seed = M.Seed end
	local r = setmetatable({ S = (math.floor(math.abs(seed)) * 48271 + 11) % 2147483647 }, R)
	if r.S == 0 then r.S = 1 end
	r:NextNumber() r:NextNumber()
	return r
end }
local function enum(path)
	return setmetatable({ Name = path:match("[^.]+$") }, { __index = function(t, k) local e = enum(path .. "." .. k) rawset(t, k, e) return e end,
		__tostring = function() return path end })
end
M.Enum = enum("Enum")
M.RaycastParams = { new = function() return {} end }
M.OverlapParams = { new = function() return {} end }
local Cm = {}
Cm.__index = { ToHSV = function(c)
	local hi, lo = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
	local d = hi - lo
	if d == 0 then return 0, 0, hi end
	local h = hi == c.R and (c.G - c.B) / d % 6 or hi == c.G and (c.B - c.R) / d + 2 or (c.R - c.G) / d + 4
	return h / 6, d / hi, hi
end }
local function colour(r, g, b)
	local c = setmetatable({ R = r, G = g, B = b }, Cm)
	c.Lerp = function(a, o, k) return colour(a.R + (o.R - a.R) * k, a.G + (o.G - a.G) * k, a.B + (o.B - a.B) * k) end
	return c
end
M.Color3 = { new = function(r, g, b) return colour(r or 0, g or 0, b or 0) end, fromRGB = function(r, g, b) return colour(r / 255, g / 255, b / 255) end,
	fromHSV = function(h, s, v) return colour(h, s, v) end, fromHex = function(h)
		local n = tonumber((string.gsub(h, "#", "")), 16) or 0
		return colour(n // 65536 / 255, n // 256 % 256 / 255, n % 256 / 255)
	end }
local function any(kind) return setmetatable({}, { __index = function() return function(...) return { Kind = kind, ... } end end }) end
M.Any = any
function M.typeof(v)
	local mt = type(v) == "table" and getmetatable(v)
	if mt == V then return "Vector3" elseif mt == V2 then return "Vector2" elseif mt == Cm then return "Color3" elseif mt == C then return "CFrame" elseif mt == I then return "Instance" end
	return type(v)
end
return M
