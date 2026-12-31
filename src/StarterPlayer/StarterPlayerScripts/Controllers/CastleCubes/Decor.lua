-- CastleCubes.Decor: what stands and hangs in castle rooms, towers and gates (docs/design-review/castle/BUILD.md part D; user, 2026-12-31: "and
-- also add furniture and decorations and stuff inside, voxel"). Which pieces a room has and what they are made of comes from
-- Shared.Util.CastleFurniture; this only draws them, on this player's machine:
--   Only in rooms near the camera (Data.CastleParts.Decor.Near), the nearest ones first, so far-off rooms cost nothing.
--   A piece is one or two meshes: baked in Studio (ReplicatedStorage.CastleFurniture.<Look>: every part in it lies at the
--   piece's place * its attribute Off), else merged here (CastleCubes.Bake), else its boxes.
--   When most of the cubes it stands on or hangs from are gone, it tumbles, breaks into a few cubes and is gone. When they are
--   all back and nothing flies in any more, it drops in again.
--   Its Solid box stops this player only (a part of this machine; monsters are the server's). In a gate nothing stops anybody.
--   One soft light in the room the player stands in.
-- Without the furniture module (or if it fails) rooms are empty; nothing else changes.
--   Decor.Set(rec)            a part was drawn anew, or its Theme or Tier changed
--   Decor.Update(rec, rest)   its cubes went or came back; rest = nothing about it is changing any more
--   Decor.Pose(rec)           it falls (rec.Drop), or is hidden or shown again (rec.Held, rec.Faded)
--   Decor.Moved(rec, by)      it lies somewhere else now
--   Decor.Drop(rec)           the part is gone
--   Decor.Step(dt) once a frame before Pool.Flush while Decor.Busy(); Decor.Wake = function() that makes that happen
--   Decor.Count() -> pieces drawn. Decor.Rooms, Decor.Moving = Data.CastleParts.Quality of this machine
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local CastleParts = require(Shared:WaitForChild("Util"):WaitForChild("CastleParts"))
local Pool = require(script.Parent:WaitForChild("Pool"))
local Bake = require(script.Parent:WaitForChild("Bake"))
local Movers = require(script.Parent:WaitForChild("Movers"))
local Fx = require(script.Parent:WaitForChild("Fx"))

local Decor = { Wake = nil :: any, Rooms = 0, Moving = 0 }
local D = Data.Decor
local rand = Random.new()

local rooms = {} -- [rec] = { Rec, Pieces = nil | { pc }, Shown, Inside = Util.CastleParts.Inside of it, Key }
local moving = {} -- { pc = , Kind = "fall" | "drop" | "sway", T }
local toPlace = {} -- pieces to draw, a few a frame
local drawn, watching = 0, false
local light = nil :: any

---------------------------------------------------------------- the furniture module, if there is one
local furniture = nil :: any -- false = none
local function library()
	if furniture == nil then
		local module = Shared:WaitForChild("Util"):FindFirstChild("CastleFurniture")
		local ok, got = false, nil
		if module then
			ok, got = pcall(require, module)
			if not ok then warn("[CastleCubes] Util.CastleFurniture doesn't load, rooms stay empty: " .. tostring(got)) end
		end
		furniture = ok and got or false
	end
	return furniture
end

local complained = false
local function ask(name: string, ...)
	local lib = library()
	if not lib then return nil end
	local ok, got = pcall(lib[name], ...)
	if ok then return got end
	if not complained then
		complained = true
		warn(("[CastleCubes] CastleFurniture.%s failed, that room stays empty: %s"):format(name, tostring(got)))
	end
	return nil
end

---------------------------------------------------------------- one piece
-- pc = { Rec, Piece, CF = its place in the world, Cells = { { x, y, z } } and Back = { CFrame, size }? = what holds it, Found = { cube }
--   of that once the part has its cubes, State = "there" | "gone", Copy = { o }?, From, Solid, Soft = never solid }
local function place(pc, cf: CFrame)
	local rec = pc.Rec
	if rec.Held or rec.Faded then cf = Pool.Away elseif rec.Drop ~= 0 then cf += Vector3.new(0, rec.Drop, 0) end
	for n, o in ipairs(pc.Copy) do Pool.Place(o, cf * pc.From[n].Off) end
end

local function strip(pc)
	if not pc.Copy then return end
	for n, o in ipairs(pc.Copy) do
		if o.From then Bake.Give(o) else Pool.Give(o) end
	end
	pc.Copy, pc.From = nil, nil
	drawn -= 1
end

local function hide(pc)
	strip(pc)
	if pc.Solid then
		pc.Solid:Destroy()
		pc.Solid = nil
	end
	pc.Moves = nil
end

local function show(pc): number
	if pc.Copy then return 0 end
	local from = Bake.Piece(pc.Piece)
	pc.Copy = {}
	if from then
		for n, t in ipairs(from) do pc.Copy[n] = Bake.Take(t) end
	else -- box by box
		from = {}
		for n, b in ipairs(pc.Piece.Boxes) do
			from[n] = { Off = CFrame.new(b[1], b[2], b[3]) }
			pc.Copy[n] = Pool.Take(b[4], b[5], b[6], b[7], b[8] == true, true)
		end
	end
	pc.From = from
	drawn += 1
	place(pc, pc.CF)
	return #from
end

-- the meshes of a piece have just been merged: from now on it isn't drawn box by box
Bake.PieceReady = function(look)
	for _, room in pairs(rooms) do
		for _, pc in ipairs(room.Pieces or {}) do
			if pc.Copy and (pc.Piece.Look or pc.Piece) == look then table.insert(toPlace, pc) end
		end
	end
	if #toPlace > 0 and Decor.Wake then Decor.Wake() end
end

local function move(pc, kind: string, delay: number?)
	if not pc.Moves then table.insert(moving, pc) end
	pc.Moves, pc.T = kind, -(delay or 0)
	if Decor.Wake then Decor.Wake() end
end

local function solid(pc) -- players bump into it, once nobody stands there
	local b = pc.Piece.Solid
	if not b or pc.Soft or pc.Solid or pc.State ~= "there" or pc.Moves == "drop" then return end
	local cf, size = pc.CF * CFrame.new(b[1], b[2], b[3]), Vector3.new(b[4], b[5], b[6])
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		local at = cf:PointToObjectSpace(root.Position)
		if math.abs(at.X) < size.X / 2 + 1.5 and math.abs(at.Y) < size.Y / 2 + 3 and math.abs(at.Z) < size.Z / 2 + 1.5 then return end
	end
	local p = Instance.new("Part")
	p.Name = "FurnitureSolid"
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow, p.Transparency = true, true, false, false, 1
	p.Size, p.CFrame = size, cf
	p.Parent = Pool.Folder()
	pc.Solid = p
end

local function bits(pc, cf: CFrame) -- it breaks into a few cubes of its own colours
	local boxes, rec = pc.Piece.Boxes, pc.Rec
	local size = pc.Piece.Size
	local up = pc.Piece.Mount == "Ceiling" and -1 or pc.Piece.Mount == "Wall" and -0.5 or 0 -- (its place is where it is fixed)
	for _ = 1, D.Bits do
		if Movers.Count() >= Decor.Moving then break end
		local b = boxes[rand:NextInteger(1, #boxes)]
		local o = Pool.Take(D.Bit, D.Bit, D.Bit, b[7], b[8] == true, false)
		local at = cf * Vector3.new((rand:NextNumber() - 0.5) * size.X, (up + rand:NextNumber()) * size.Y * 0.6, (rand:NextNumber() - 0.5) * size.Z)
		local turn = rand:NextNumber() * 2 * math.pi
		local out = rand:NextNumber(2, 6)
		Movers.Fall(o, at.X, at.Y, at.Z, cf.Rotation, rec.Floor, math.cos(turn) * out, rand:NextNumber(3, 9), math.sin(turn) * out, 0)
	end
end

---------------------------------------------------------------- a room
-- What stands in a room is worked out over a few frames (Data.Bake.Slice seconds in each). false: the room went meanwhile
local function furnish(room): boolean
	local rec = room.Rec
	local plan, m = rec.Plan, rec.Model
	local pieces, began = {}, os.clock()
	local function pause() -- (Room calls it now and then)
		if os.clock() - began > Data.Bake.Slice then
			task.wait()
			began = os.clock()
		end
	end
	local wanted = table.clone(room.Inside)
	wanted.Style, wanted.Tier, wanted.Pause = plan.Style, m:GetAttribute("Tier") or 1, pause
	local list = ask("Room", wanted, m:GetAttribute("Theme"), m:GetAttribute("Seed") or 0)
	for _, r in ipairs(list or {}) do
		pause()
		if rooms[rec] ~= room then return false end
		local piece = ask("Piece", r.Id, r.Style, r.Tier)
		if piece then
			table.insert(pieces, { Rec = rec, Piece = piece, CF = rec.CF * r.CF, Cells = r.Cells or {}, Back = r.Back, Soft = r.Soft, State = "there" })
		end
	end
	if rooms[rec] ~= room then return false end
	room.Pieces = pieces
	return true
end

local function held(pc): number -- the share of what it stands on or hangs from that is there
	local rec = pc.Rec
	local present, cubes = rec.Present, rec.Cubes
	if rec.Count == 0 then return 0 end
	if not cubes then return 1 end -- (it is whole)
	if pc.For ~= cubes then
		pc.For, pc.Found = cubes, {}
		for _, c in ipairs(pc.Cells) do table.insert(pc.Found, (cubes.At(c[1], c[2], c[3]))) end
		if pc.Back then CastleParts.Within(cubes, pc.Back[1], pc.Back[2], pc.Found) end
	end
	local n = #pc.Found
	if n == 0 then return pc.Rec.Count == pc.Rec.N and 1 or pc.Rec.Count / pc.Rec.N end
	local here = 0
	for _, i in ipairs(pc.Found) do if present[i] then here += 1 end end
	return here / n
end

local function check(room, rest: boolean, quiet: boolean?)
	local late = 0
	for _, pc in ipairs(room.Pieces) do
		local share = held(pc)
		if pc.State == "there" and share < D.Holds then
			pc.State = "gone"
			if pc.Solid then
				pc.Solid:Destroy()
				pc.Solid = nil
			end
			if pc.Copy and not quiet then move(pc, "fall", rand:NextNumber() * 0.12) else hide(pc) end
		elseif pc.State == "gone" and rest and share == 1 then
			pc.State = "there"
			if room.Shown and not quiet then
				hide(pc)
				show(pc)
				place(pc, pc.CF * D.DropFrom[pc.Piece.Mount or "Floor"])
				move(pc, "drop", late)
				late += D.DropEvery
			end
		elseif pc.State == "there" and pc.Piece.Sway and pc.Copy and not pc.Moves and not rest then
			move(pc, "sway")
		end
	end
end

local function conceal(room)
	room.Shown = false
	for _, pc in ipairs(room.Pieces or {}) do hide(pc) end
end

---------------------------------------------------------------- which rooms are drawn
local function lamp(at: CFrame?)
	if not at then
		if light then light.Light.Enabled = false end
		return
	end
	if not light or not light.Part.Parent then
		local p = Instance.new("Part")
		p.Name = "RoomLight"
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Transparency = true, false, false, false, false, 1
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = D.Light.Color, D.Light.Brightness, D.Light.Range, false
		l.Parent = p
		p.Parent = Pool.Folder()
		light = { Part = p, Light = l }
	end
	if light.At ~= at then
		light.At = at
		light.Part.CFrame = at
	end
	light.Light.Enabled = true
end

local function within(rec, at: Vector3): number -- how far outside its box a place is (0 = inside)
	local p = rec.CF:PointToObjectSpace(at)
	local h = rec.Box.Size / 2
	return Vector3.new(math.max(math.abs(p.X) - h.X, 0), math.max(math.abs(p.Y) - h.Y, 0), math.max(math.abs(p.Z) - h.Z, 0)).Magnitude
end

local function look(): boolean -- true: there is more to do, soon (one room is furnished at a time)
	local cam = workspace.CurrentCamera
	if not cam then return false end
	local eye = cam.CFrame.Position
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local near, lit = {}, nil
	for rec, room in pairs(rooms) do
		if rec.Sec then
			local away = within(rec, eye)
			if away <= (room.Shown and D.Near + D.Slack or D.Near) then
				room.Away = away
				table.insert(near, room)
			elseif room.Shown then
				conceal(room)
			end
			if root and rec.Count > rec.N * D.Light.From and within(rec, root.Position) == 0 then
				lit = rec.CF * CFrame.new(0, D.Light.Up, 0)
			end
		end
	end
	lamp(lit)
	if not library() then return false end
	local furnished = false
	table.sort(near, function(a, b) return a.Away < b.Away end)
	for n, room in ipairs(near) do
		if n > Decor.Rooms then
			if room.Shown then conceal(room) end
		elseif not room.Pieces and furnished then
			return true
		else
			if not room.Pieces then
				furnished = true
				if not furnish(room) then return true end
				check(room, false, true) -- (what is broken when this client first looks is just not there)
			end
			if not room.Shown then
				room.Shown = true
				for _, pc in ipairs(room.Pieces) do
					if pc.State == "there" then table.insert(toPlace, pc) end
				end
				if #toPlace > 0 and Decor.Wake then Decor.Wake() end
			end
			for _, pc in ipairs(room.Pieces) do if pc.Copy then solid(pc) end end
		end
	end
	return false
end

local function watch()
	if watching then return end
	watching = true
	task.spawn(function()
		while next(rooms) do
			task.wait(look() and D.Soon or D.Every)
		end
		lamp(nil)
		watching = false
	end)
end

---------------------------------------------------------------- for the controller
function Decor.Drop(rec)
	local room = rooms[rec]
	if not room then return end
	conceal(room)
	for _, pc in ipairs(room.Pieces or {}) do pc.Over = true end
	rooms[rec] = nil
end

-- All that says what stands in a part, as one text: a part drawn anew with the same key keeps its furniture
local function keyOf(rec, inside): string
	local m = rec.Model
	local list = { rec.Plan.Shape, rec.Plan.Style, tostring(m:GetAttribute("Tier")), tostring(m:GetAttribute("Theme")), tostring(m:GetAttribute("Seed")) }
	for s, side in ipairs(inside.Openings) do
		table.insert(list, inside.Flat and inside.Flat[s] and "flat" or "-")
		for _, d in ipairs(side.Doors) do table.insert(list, ("%s%.2f,%.2f"):format(d.Walled and "x" or "d", d[1], d[2])) end
		for _, w in ipairs(side.Windows) do table.insert(list, ("w%.2f,%.2f,%.2f,%.2f"):format(w[1], w[2], w[3], w[4])) end
	end
	for _, h in ipairs(inside.Hatches) do table.insert(list, ("h%.2f,%.2f"):format(h[1], h[2])) end
	return table.concat(list, "|")
end

function Decor.Set(rec)
	local inside = CastleParts.Inside(rec.Plan.Shape, rec.Plan.Style, rec.Model:GetAttribute("Seed") or 0, rec.Ways or {})
	local key = inside and keyOf(rec, inside)
	if key and rooms[rec] and rooms[rec].Key == key then return end -- (only what lies round it has changed)
	Decor.Drop(rec)
	if not key then return end
	rooms[rec] = { Rec = rec, Shown = false, Key = key, Inside = inside }
	watch()
end

function Decor.Pose(rec) -- it falls, or is hidden or shown again
	local room = rooms[rec]
	for _, pc in ipairs(room and room.Pieces or {}) do
		if pc.Copy and not pc.Moves then place(pc, pc.CF) end
	end
end

function Decor.Moved(rec, by: CFrame) -- it lies somewhere else
	local room = rooms[rec]
	for _, pc in ipairs(room and room.Pieces or {}) do
		pc.CF = by * pc.CF
		if pc.Solid then pc.Solid.CFrame = by * pc.Solid.CFrame end
	end
	Decor.Pose(rec)
end

function Decor.Update(rec, rest: boolean)
	local room = rooms[rec]
	if room and room.Pieces then check(room, rest) end
end

function Decor.Busy(): boolean
	return #moving > 0 or #toPlace > 0
end

function Decor.Count(): number
	return drawn
end

function Decor.Step(dt: number)
	local n = 0
	while #toPlace > 0 and n < D.PerFrame do
		local pc = table.remove(toPlace)
		if not pc.Over and rooms[pc.Rec] and rooms[pc.Rec].Shown then
			if pc.Copy and not pc.From[1].Part then
				strip(pc)
				n += show(pc)
			elseif pc.State == "there" then
				n += show(pc)
			end
		end
	end
	for k = #moving, 1, -1 do
		local pc = moving[k]
		local over = not pc.Moves or not pc.Copy
		if not over then
			pc.T += dt
			local t = pc.T
			if t < 0 then
				-- its turn comes in a moment
			elseif pc.Moves == "fall" then -- tips over and falls
				local u = math.min(t / D.FallSeconds, 1)
				pc.Tip = pc.Tip or (rand:NextNumber() < 0.5 and -1 or 1)
				local fall = 0.5 * Data.Fall.Gravity * t * t
				local low = pc.CF.Y - fall
				if pc.Piece.Mount == "Floor" then low = math.max(low, pc.CF.Y - 0.8) end
				local cf = CFrame.new(pc.CF.X, math.max(low, pc.Rec.Floor), pc.CF.Z) * pc.CF.Rotation * CFrame.Angles(0, 0, pc.Tip * u * u * D.Tip)
				if u >= 1 then
					bits(pc, cf)
					Fx.Broke(cf.Position, D.Bits, false, false)
					hide(pc)
					pc.Tip = nil
					over = true
				else
					place(pc, cf)
				end
			elseif pc.Moves == "drop" then
				local u = math.min(t / D.DropSeconds, 1)
				local e = u < 0.7 and 1 - (u / 0.7) ^ 2 or math.sin((u - 0.7) / 0.3 * math.pi) * 0.08 -- down, and a small hop
				place(pc, pc.CF * CFrame.new(D.DropFrom[pc.Piece.Mount or "Floor"].Position * e))
				if u >= 1 then
					place(pc, pc.CF)
					Fx.Built(pc.CF.Position)
					over = true
				end
			else -- it swings from where it hangs
				local u = t / D.SwaySeconds
				if u >= 1 then
					place(pc, pc.CF)
					over = true
				else
					place(pc, pc.CF * CFrame.Angles(math.sin(t * D.SwaySpeed) * D.SwayTurn * (1 - u), 0, math.cos(t * D.SwaySpeed * 0.8) * D.SwayTurn * (1 - u)))
				end
			end
		end
		if over then
			pc.Moves = nil
			moving[k] = moving[#moving]
			moving[#moving] = nil
		end
	end
end

return Decor
