-- CastleCubes.Pool: the parts CastleCubesController draws castle parts with. Parts are kept and used again, a property is
-- written only when it changes, and everything that moves in a frame goes in one BulkMoveTo.
--   Pool.Take(sx, sy, sz, color, neon, shadow) -> o   o.P is the Part (parked until Pool.Place)
--   Pool.Paint(o, color) / Pool.Resize(o, sx, sy, sz) / Pool.Shade(o, castsShadow) / Pool.Place(o, cframe)
--     (placed twice in a frame, the last one counts; Resize -> true when it wasn't that size)
--   Pool.Later(o, sx, sy, sz, color) -> true when it wasn't that size   Resize and Paint, but the part only changes with
--   Pool.Settle(o)          (o.Shown = it is on the screen: CastleCubes.Draw's mark)
--   Pool.Dress(o, holder?, faded?)   the part goes into that Model and is that see-through; without them as it was made
--   Pool.Give(o)          back to the pool; it can be taken again at once
--   Pool.Flush()          once a frame, after everything else
--   Pool.Trim(keep, most)   destroys the free ones above `keep`, at most `most`; right after a Flush
--   Pool.Wrap(part) -> o  a part of someone else's (a merged look): Place it, and Park it instead of giving it back, or Scrap
--                         it: it is destroyed at the end of the frame
local Pool = {}

local Data = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("CastleParts"))
local PLAIN, GLOW = (Enum.Material :: any)[Data.Material.Default], (Enum.Material :: any)[Data.Material.Window]

local AWAY = CFrame.new(0, 12000, 0) -- parked parts: far above anything drawn
local free = {}
local moveParts, moveTo, moves = {}, {}, 0
local scrap = {}
local frame = 0
local folder
Pool.Made, Pool.Used, Pool.Plain, Pool.Glow, Pool.Away = 0, 0, PLAIN, GLOW, AWAY

function Pool.Folder()
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "CastleCubes"
		folder.Parent = workspace
	end
	return folder
end

function Pool.Take(sx: number, sy: number, sz: number, color: Color3, neon: boolean?, shadow: boolean?)
	local o = table.remove(free)
	neon, shadow = neon == true, shadow ~= false
	Pool.Used += 1
	if not o then
		local p = Instance.new("Part")
		p.Name = "Cube"
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Material = neon and GLOW or PLAIN
		p.Size, p.Color, p.CastShadow, p.CFrame = Vector3.new(sx, sy, sz), color, shadow, AWAY
		p.Parent = Pool.Folder()
		Pool.Made += 1
		return { P = p, X = sx, Y = sy, Z = sz, C = color, Neon = neon, Shadow = shadow }
	end
	Pool.Resize(o, sx, sy, sz)
	Pool.Paint(o, color)
	if o.Neon ~= neon then
		o.Neon = neon
		o.P.Material = neon and GLOW or PLAIN
	end
	Pool.Shade(o, shadow)
	return o
end

function Pool.Shade(o, shadow: boolean)
	if o.Shadow ~= shadow then
		o.Shadow = shadow
		o.P.CastShadow = shadow
	end
end

function Pool.Paint(o, color: Color3)
	if o.C ~= color then
		o.C = color
		o.P.Color = color
	end
end

function Pool.Resize(o, sx: number, sy: number, sz: number): boolean
	if o.X == sx and o.Y == sy and o.Z == sz then return false end
	o.X, o.Y, o.Z = sx, sy, sz
	o.P.Size = Vector3.new(sx, sy, sz)
	return true
end

function Pool.Later(o, sx: number, sy: number, sz: number, color: Color3): boolean
	local new = o.X ~= sx or o.Y ~= sy or o.Z ~= sz
	if new then o.X, o.Y, o.Z, o.NewSize = sx, sy, sz, true end
	if o.C ~= color then o.C, o.NewColor = color, true end
	return new
end
function Pool.Settle(o)
	if o.NewSize then
		o.NewSize = nil
		o.P.Size = Vector3.new(o.X, o.Y, o.Z)
	end
	if o.NewColor then
		o.NewColor = nil
		o.P.Color = o.C
	end
end

function Pool.Place(o, cf: CFrame)
	if o.Frame == frame then -- (a part may be in one BulkMoveTo only once)
		moveTo[o.Slot] = cf
		return
	end
	moves += 1
	o.Frame, o.Slot = frame, moves
	moveParts[moves], moveTo[moves] = o.P, cf
end

function Pool.Dress(o, holder: Instance?, faded: number?)
	local to = holder or Pool.Folder()
	if o.P.Parent ~= to then o.P.Parent = to end
	o.P.LocalTransparencyModifier = faded or 0
	o.Dressed = (holder or faded) and true or nil
end

function Pool.Wrap(part: BasePart)
	return { P = part }
end
function Pool.Park(o)
	Pool.Place(o, AWAY)
end
function Pool.Scrap(o)
	Pool.Place(o, AWAY)
	scrap[#scrap + 1] = o.P
end

function Pool.Give(o)
	Pool.Settle(o)
	Pool.Place(o, AWAY)
	Pool.Used -= 1
	o.Flash, o.Shown = nil, nil
	free[#free + 1] = o
end

function Pool.Flush(): number
	local n = moves
	if n > 0 then
		workspace:BulkMoveTo(moveParts, moveTo, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moveParts)
		table.clear(moveTo)
		moves = 0
	end
	for i = #scrap, 1, -1 do
		scrap[i]:Destroy()
		scrap[i] = nil
	end
	frame += 1
	return n
end

function Pool.Free(): number
	return #free
end

function Pool.Trim(keep: number, most: number?)
	for i = #free, math.max(keep + 1, most and #free - most + 1 or 0), -1 do
		free[i].P:Destroy()
		free[i] = nil
		Pool.Made -= 1
	end
end

return Pool
