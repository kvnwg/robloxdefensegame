-- TurretFx Coats: what a monster wears (Services.Combos; only while GameConfig.Combos is true): snow on its head and icicles, thick
-- ice, dripping tar, water, soot and embers. The server says it with attributes on the monster (Data.TurretShow Attr: Coat, Burn, Soak).
--   Colour   every coated monster near the camera is tinted. That goes through EnemyHitReactController, so the white flash of a hit, the
--            stop of a kill and the ragdoll all go back to the coat's colour, and off it comes with its own look.
--   Cubes    the nearest ones (Data.Combos Draw.Near) wear a few cubes too, welded to their head and body: they walk along by
--            themselves, no script moves them. They aren't in the monster's model, so nothing that paints, scales, films or drops
--            a monster touches them; an elite's glow (D35) and the red glow of the wave clock (D36) stay as they are.
-- A few coats a frame at most (Draw.PerFrame): a wave that soaks a hundred of them does it in a third of a second.
-- Coats.Count() = the cubes on monsters in view: TurretShowController takes them off the shows' budget (TurretFx.Director).
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Data = RS.Shared.Data
local GameConfig = require(Data.GameConfig)
local Cfg = require(Data.Combos)
local ATTR = require(Data.TurretShow).Attr
local Kit = require(script.Parent.Parent.MonsterFx.Kit)

local DRAW, LOOKS = Cfg.Draw, Cfg.Looks
local FAR = Kit.FAR
local V3 = Vector3.new

local Coats = {}
Coats.On = GameConfig.Combos == true
local React -- EnemyHitReactController (only asked for when there are coats)

local worn = {}   -- monster -> { Kind, Until (server time), Tint = the kind it is painted as, Cubes = { parts } or nil, Fit = the size they were cut for }
local todo = {}   -- monsters whose colour isn't right yet, in order
local count, acc = 0, 0
local pool = {}

---------------------------------------------------------------- what it wears
local function wearing(model, now: number): (string?, number)
	local coat = model:GetAttribute(ATTR.Coat)
	if type(coat) == "string" then
		local kind, til = string.match(coat, "^(%a+) ([%d%.]+)$")
		local ends = tonumber(til) or 0
		if ends > now and LOOKS[kind] then return kind, ends end
	end
	local soak, burn = model:GetAttribute(ATTR.Soak), model:GetAttribute(ATTR.Burn)
	if type(soak) == "number" and soak > now then return "Wet", soak end
	if type(burn) == "number" and burn > now then return "Burning", burn end
	return nil, 0
end

---------------------------------------------------------------- colour
-- heads baked into one piece keep their faces (Whole = this coat covers them too)
local function isFace(p: BasePart): boolean
	local n = p.Name
	return string.find(n, "Head") ~= nil or string.find(n, "Jaw") ~= nil or string.find(n, "Face") ~= nil
end
local function isEye(p: BasePart): boolean
	local n = p.Name
	return string.find(n, "Eye") ~= nil or string.find(n, "Pupil") ~= nil or string.find(n, "Mouth") ~= nil or string.find(n, "Teeth") ~= nil
end

local paints = {} -- [kind] = fn(part, its own colour) -> its colour in this coat, or nil: it keeps it
for kind, L in pairs(LOOKS) do
	paints[kind] = function(p, own: Color3): Color3?
		if isEye(p) or not L.Whole and p:IsA("PartOperation") and isFace(p) then return nil end
		return own:Lerp(L.Tint, L.Mix)
	end
end

local function paint(model, kind: string?)
	React.Coat(model, kind and paints[kind] or nil)
end

---------------------------------------------------------------- the cubes
local function takeCube()
	local e = table.remove(pool)
	if e then return e end
	local p = Kit.Part(Vector3.one)
	p.Name, p.Massless = "CoatCube", true
	local w = Instance.new("Weld")
	w.Part1 = p
	w.Parent = p
	return { P = p, W = w }
end

local function freeCubes(r)
	for _, e in ipairs(r.Cubes or {}) do
		e.P.Anchored = true
		e.W.Part0 = nil
		e.P.CFrame = FAR
		e.P.LocalTransparencyModifier = 0
		table.insert(pool, e)
	end
	r.Cubes, r.Fit, r.Dark = nil, nil, nil
end

-- where a part of the monster is seen from its Root when it stands still, whatever it is doing right now
local function restOf(model)
	local root = model.PrimaryPart or model:FindFirstChild("Root")
	local to = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part1 then to[d.Part1] = d end
	end
	local rest = { [root] = CFrame.identity }
	local function of(p, deep: number): CFrame
		if rest[p] then return rest[p] end
		local j = to[p]
		if j and j.Part0 and deep < 8 then
			rest[p] = of(j.Part0, deep + 1) * j.C0 * j.C1:Inverse()
		else
			rest[p] = root.CFrame:ToObjectSpace(p.CFrame) -- (welded to something: as it is)
		end
		return rest[p]
	end
	return root, of
end

-- half its size along the axes of the Root
local function halfOf(cf: CFrame, size: Vector3): Vector3
	local x, y, z = cf.XVector * (size.X / 2), cf.YVector * (size.Y / 2), cf.ZVector * (size.Z / 2)
	return V3(math.abs(x.X) + math.abs(y.X) + math.abs(z.X), math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y), math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z))
end

local function sizeOf(model): number
	return (tonumber(model:GetAttribute("Scale")) or 1) * (tonumber(model:GetAttribute("TinyNow")) or 1)
end

local function dress(model, r)
	local L = LOOKS[r.Kind]
	local body = model:FindFirstChild("Body")
	local head = model:FindFirstChild("Head", true)
	if head and not head:IsA("BasePart") then head = nil end
	if not body or not body:IsA("BasePart") then body = head end
	if not body then return end
	local root, of = restOf(model)
	local s = sizeOf(model)
	r.Cubes, r.Fit = {}, s
	for i, c in ipairs(L.Cubes) do
		if Kit.Low() and c.Fine then continue end
		local on = c.On == "Head" and head or body
		local rest = of(on, 0)
		local half = halfOf(rest, on.Size)
		-- (horns, ears and hats make a head wider and taller than it is: no slab is wider than Widest monsters' sizes)
		local w = math.min(half.X, DRAW.Widest * s, half.Z * 1.5)
		local d = math.min(half.Z, DRAW.Widest * s, half.X * 1.5)
		local at = rest.Position + V3(c.At[1] * w, c.At[2] * half.Y, c.At[3] * d) + V3(c.Off[1], c.Off[2], c.Off[3]) * s
		local e = takeCube()
		local p = e.P
		p.Size = V3((c.Wide or 0) * 2 * w + c.Size[1] * s, c.Size[2] * s, (c.Long or 0) * 2 * d + c.Size[3] * s)
		p.Color = c.Colour
		p.Material = c.Glow and Enum.Material.Neon or c.Clear and Enum.Material.Glass or Enum.Material.SmoothPlastic
		p.Transparency = c.Clear or 0
		p.Reflectance = c.Shine or 0
		local turn = c.Turn and CFrame.Angles(math.rad(c.Turn[1]), math.rad(c.Turn[2]), math.rad(c.Turn[3])) or CFrame.identity
		local want = CFrame.new(at) * turn
		e.W.C0 = rest:Inverse() * want
		p.CFrame = on.CFrame * e.W.C0
		e.W.Part0 = on
		p.Anchored = false
		r.Cubes[i] = e
	end
	-- (without the skipped ones there must be no holes)
	local list = {}
	for i = 1, #L.Cubes do if r.Cubes[i] then table.insert(list, r.Cubes[i]) end end
	r.Cubes = list
end

---------------------------------------------------------------- what the server says
local function wanted(model, r)
	if not r.Waits then
		r.Waits = true
		table.insert(todo, model)
	end
end

function Coats.Read(model)
	if not Coats.On then return end
	local kind, til = wearing(model, workspace:GetServerTimeNow())
	local r = worn[model]
	if not r then
		if not kind then return end
		r = {}
		worn[model] = r
	end
	r.Until = til
	if r.Kind ~= kind then
		r.Kind = kind
		wanted(model, r)
	end
end

function Coats.Drop(model)
	local r = worn[model]
	if not r then return end
	freeCubes(r)
	worn[model] = nil
end

---------------------------------------------------------------- the loop
local list = {}
local function nearest(a, b) return a.D < b.D end

local function most(): number
	if Kit.Low() then return DRAW.Near.Low end
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled and DRAW.Near.Phone or DRAW.Near.Desktop
end

-- who wears cubes: the nearest in view (the ones that do keep them a little longer)
local function choose(now: number)
	table.clear(list)
	for model, r in pairs(worn) do
		local root = model.Parent and model.PrimaryPart
		if not root then
			Coats.Drop(model)
			continue
		end
		if r.Kind and now >= r.Until then Coats.Read(model) end
		r.Want = false
		if r.Kind then
			local at = root.Position
			if Kit.Near(at, DRAW.Radius) and Kit.Seen(at, 4) then
				r.D = (at - Kit.CamPos()).Magnitude * (r.Cubes and 0.85 or 1)
				table.insert(list, r)
			end
		elseif not r.Waits and not r.Tint then
			worn[model] = nil
		end
	end
	table.sort(list, nearest)
	count = 0
	for i = 1, math.min(#list, most()) do
		list[i].Want = true
		if list[i].Cubes then count += #list[i].Cubes end
	end
end

function Coats.Step(dt: number, held)
	if not Coats.On then return end
	acc += dt
	if acc >= DRAW.Every then
		acc = 0
		choose(workspace:GetServerTimeNow())
	end
	if next(worn) == nil then return end
	-- colours first, in the order they came
	local left = Kit.Low() and math.ceil(DRAW.PerFrame / 2) or DRAW.PerFrame
	while left > 0 and #todo > 0 do
		local model = table.remove(todo, 1)
		local r = worn[model]
		if r then
			r.Waits = nil
			if r.Tint ~= r.Kind then
				left -= 1
				freeCubes(r)
				paint(model, r.Kind)
				local L = LOOKS[r.Kind]
				local root = model.PrimaryPart
				if L and L.Puff and root and Kit.Visible(root.Position, 3) and Kit.Near(root.Position, DRAW.Radius) and Kit.Burst() then
					Kit.Emit(L.Puff, root.Position, 4, L.PuffColour, math.clamp(sizeOf(model) * 0.6, 0.4, 1.5))
				end
				r.Tint = r.Kind
			end
		end
	end
	for model, r in pairs(worn) do
		if r.Cubes then
			if not r.Want or not r.Kind or math.abs(sizeOf(model) - r.Fit) > 0.02 then
				freeCubes(r)
			else
				-- (eaten, lifted or under the ground: hidden with it)
				local h = held and held(model)
				local dark = h ~= nil and h.Hidden == true
				if dark ~= (r.Dark == true) then
					r.Dark = dark
					for _, e in ipairs(r.Cubes) do e.P.LocalTransparencyModifier = dark and 1 or 0 end
				end
			end
		elseif r.Want and r.Tint == r.Kind and r.Kind and left > 0 then
			left -= 1
			dress(model, r)
		end
	end
end

-- cubes that go with monsters in view
function Coats.Count(): number
	return count
end

function Coats.Start()
	if not Coats.On then return end
	React = require(script.Parent.Parent:WaitForChild("EnemyHitReactController"))
end

return Coats
