-- CastleCubes.Bars: what of a castle opens and shuts by itself (tuning: Data.CastleParts.Slide):
--   the grate of a gate (part of its looks: those with a Lift slide up behind the wall, strip by strip),
--   bars in a doorway whose other side is down (model attribute Bars = "side:from:pass;..", Services.CastleService), in three
--   strips that go up into the wall over the doorway,
--   lids on hatches whose ladder is down (model attribute Lids = "x,z;..", the first cells of each).
-- It only draws them, on this player's machine: who may pass is the server's. A gate stands open while no wave is live. In a
-- wave it is down, and so are bars this player can pass; they go up for this player when they come near and no monster is.
--   Bars.Set(rec)       the part was drawn anew, or its Bars or Lids changed
--   Bars.Drop(rec)      the part is gone, or drawn anew in a moment
--   Bars.Pose(rec)      it was moved, or is falling
--   Bars.Step(dt)       once a frame before Pool.Flush while Bars.Busy(); Bars.Wake = function() that makes that happen
--   Bars.Boxes() -> strip, lowest strip, lid: the pieces, for tools/castle and the bake
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local Bake = require(script.Parent:WaitForChild("Bake"))
local Draw = require(script.Parent:WaitForChild("Draw"))
local Pool = require(script.Parent:WaitForChild("Pool"))
local Fx = require(script.Parent:WaitForChild("Fx"))

local Bars = { Wake = nil :: any }
local S, B, CUBE = Data.Slide, Data.Build, Data.Cube
local TALL = B.Door.Top - 1 -- rows of a doorway, over a floor of one
local STRIPS = 3

---------------------------------------------------------------- the pieces
local pieces = nil :: any
function Bars.Boxes()
	if pieces then return pieces[1], pieces[2], pieces[3] end
	local iron, point, wood = Data.Styles.Stone.Grate[1], Data.Styles.Stone.GratePoint[1], Data.Styles.Stone.InnerBand[1]
	local high, wide = TALL * CUBE / STRIPS, B.Door.Width * CUBE
	local function strip(name, low)
		local boxes = {}
		for i = -2, 2 do
			local foot = low and 0.45 or 0
			table.insert(boxes, { i * wide / 5, foot / 2, 0, 0.36, high - foot, 0.36, iron })
			if low then table.insert(boxes, { i * wide / 5, -high / 2 + 0.25, 0, 0.24, 0.48, 0.24, point }) end
		end
		for _, y in ipairs({ -0.22, 0.28 }) do table.insert(boxes, { 0, y * high, 0, wide, 0.3, 0.26, iron }) end
		return { Look = name, Boxes = boxes, Size = Vector3.new(wide, high, 0.36) }
	end
	local lid, size = {}, B.Hatch * CUBE - 0.04
	for i = 0, 2 do table.insert(lid, { (i - 1) * size / 3, 0, 0, size / 3 - 0.05, 0.42, size, i == 1 and wood:Lerp(Color3.new(1, 1, 1), 0.1) or wood }) end
	table.insert(lid, { 0, -0.03, 0, size - 0.1, 0.3, size - 0.1, wood:Lerp(Color3.new(), 0.35) })
	for _, z in ipairs({ -0.3, 0.3 }) do table.insert(lid, { 0, 0.02, z * size, size + 0.02, 0.5, 0.5, iron }) end
	table.insert(lid, { 0, 0.3, 0, 0.9, 0.14, 0.24, iron })
	pieces = { strip("CastleBars", false), strip("CastleBarsLow", true), { Look = "CastleLid", Boxes = lid, Size = Vector3.new(size, 0.5, size) } }
	return pieces[1], pieces[2], pieces[3]
end

---------------------------------------------------------------- one of them
-- b = { Rec, Key, CF = its place in the part, Parts = { { Piece, Y = where its middle is, Lift = how far it goes up, Copy, From } },
--   Pass, Lid, Up = 0 (shut) .. 1 (open), To, Over = it goes once it is open }
local list = {} -- [rec] = { [key] = b }
local gates = {} -- [rec] = rows its grate goes up
local moving = {} -- [b or rec] = true
local watching = false

local function lay(b)
	local rec = b.Rec
	for _, p in ipairs(b.Parts) do
		local cf
		if b.Lid then -- (it swings on its back edge)
			local half = B.Hatch * CUBE / 2
			cf = b.CF * CFrame.new(0, 0, half) * CFrame.Angles(b.Up * math.pi * 0.52, 0, 0) * CFrame.new(0, 0, -half)
		else
			cf = b.CF * CFrame.new(0, p.Y + math.min(b.Up * TALL * CUBE, p.Lift), 0)
		end
		cf = (rec.Held or rec.Faded) and Pool.Away or rec.CF * cf + Vector3.new(0, rec.Drop, 0)
		for n, o in ipairs(p.Copy) do Pool.Place(o, cf * p.From[n].Off) end
	end
end

local function strip(b)
	for _, p in ipairs(b.Parts) do
		for _, o in ipairs(p.Copy or {}) do
			if o.From then Bake.Give(o) else Pool.Give(o) end
		end
		p.Copy, p.From = nil, nil
	end
end

local function fill(b)
	for _, p in ipairs(b.Parts) do
		local from = Bake.Piece(p.Piece)
		p.Copy = {}
		if from then
			for n, t in ipairs(from) do p.Copy[n] = Bake.Take(t) end
		else
			from = {}
			for n, x in ipairs(p.Piece.Boxes) do
				from[n] = { Off = CFrame.new(x[1], x[2], x[3]) }
				p.Copy[n] = Pool.Take(x[4], x[5], x[6], x[7], false, true)
			end
		end
		p.From = from
	end
	lay(b)
end

Bake.BarsReady = function(look) -- the meshes of a piece have just been merged
	for _, own in pairs(list) do
		for _, b in pairs(own) do
			local mine = false
			for _, p in ipairs(b.Parts) do mine = mine or p.Piece.Look == look end
			if mine then
				strip(b)
				fill(b)
				if Bars.Wake then Bars.Wake() end
			end
		end
	end
end

local function go(what, to: number)
	if what.To == to then return end
	what.To = to
	if not moving[what] then moving[what] = true end
	if Bars.Wake then Bars.Wake() end
end

---------------------------------------------------------------- who is near
local function wave(): boolean
	local state = ReplicatedStorage:FindFirstChild("RunState")
	return state ~= nil and state:GetAttribute("WaveLive") == true
end

local function monsterNear(at: Vector3): boolean
	local folder = workspace:FindFirstChild("Enemies")
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		local root = m:IsA("Model") and m.PrimaryPart
		if root and (root.Position - at).Magnitude < S.Clear then return true end
	end
	return false
end

local function look()
	local live = wave()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local clear = {} -- (asked once per spot)
	local function open(at: Vector3): boolean
		if not live then return true end
		if not root then return false end
		local d = root.Position - at
		if math.abs(d.Y) > S.Near or d.X * d.X + d.Z * d.Z > S.Near * S.Near then return false end
		if clear[at] == nil then clear[at] = not monsterNear(at) end
		return clear[at]
	end
	for rec, rows in pairs(gates) do
		if rec.Sec then go(rec.Grate, open(rec.CF.Position) and 1 or 0) end
	end
	for rec, own in pairs(list) do
		for _, b in pairs(own) do
			if b.Pass and not b.Over then go(b, open((rec.CF * b.CF).Position) and live and 1 or 0) end
		end
	end
end

local function watch()
	if watching then return end
	watching = true
	task.spawn(function()
		while next(gates) or next(list) do
			look()
			task.wait(S.Every)
		end
		watching = false
	end)
end

---------------------------------------------------------------- for the controller
local function read(rec)
	local shape = B.Shapes[rec.Plan.Shape]
	local found, half = {}, Vector3.new(shape.Cells[1], shape.Cells[2], shape.Cells[3]) / 2
	local one, low, lid = Bars.Boxes()
	local floor = shape.Floor or 1
	for side, from, pass in tostring(rec.Model:GetAttribute("Bars") or ""):gmatch("(%d):(%-?[%d%.]+):(%d)") do
		side, from = tonumber(side), tonumber(from) + B.Door.Width / 2
		-- one cube in from the outside of the wall
		local x, z = from, from
		if side == 1 then z = 1 elseif side == 3 then z = shape.Cells[3] - 1 elseif side == 2 then x = shape.Cells[1] - 1 else x = 1 end
		local parts, high = {}, TALL * CUBE / STRIPS
		for k = 1, STRIPS do
			table.insert(parts, { Piece = k == 1 and low or one, Y = (k - 0.5) * high, Lift = (STRIPS - k + 1) * high })
		end
		found["b" .. side .. "/" .. from] = {
			Rec = rec, Pass = pass == "1", Parts = parts, Up = 1,
			CF = CFrame.new((Vector3.new(x, floor, z) - half) * CUBE) * CFrame.Angles(0, (side == 2 or side == 4) and math.pi / 2 or 0, 0),
		}
	end
	for x, z in tostring(rec.Model:GetAttribute("Lids") or ""):gmatch("(%-?[%d%.]+),(%-?[%d%.]+)") do
		local at = Vector3.new(tonumber(x) + B.Hatch / 2, floor, tonumber(z) + B.Hatch / 2)
		found["l" .. x .. "/" .. z] = {
			Rec = rec, Lid = true, Parts = { { Piece = lid, Y = 0, Lift = 0 } }, Up = 1, CF = CFrame.new((at - half) * CUBE - Vector3.new(0, 0.3, 0)),
		}
	end
	return found
end

function Bars.Set(rec)
	if not rec.Plan then return end
	local rows = 0
	for _, l in ipairs(rec.Plan.Looks) do rows = math.max(rows, l.Lift or 0) end
	if rows > 0 then
		if not gates[rec] then
			rec.Grate = { Rec = rec, Grate = true, Up = wave() and 0 or 1 }
			rec.Grate.To = rec.Grate.Up
		end
		gates[rec] = rows
		rec.Raised = rec.Grate.Up * rows
	elseif gates[rec] then
		moving[rec.Grate], gates[rec], rec.Grate, rec.Raised = nil, nil, nil, 0
	end
	local own, new = list[rec] or {}, read(rec)
	for key, b in pairs(own) do
		if new[key] and not b.Over then
			b.Pass = new[key].Pass
		elseif not new[key] and not b.Over then
			b.Over = true
			go(b, 1)
			if not moving[b] then moving[b] = true end
		end
	end
	for key, b in pairs(new) do
		local old = own[key]
		if not old or old.Over then
			if old then
				strip(old)
				moving[old] = nil
			end
			own[key] = b
			fill(b)
			go(b, 0)
		end
	end
	list[rec] = next(own) and own or nil
	if gates[rec] or list[rec] then watch() end
end

function Bars.Drop(rec)
	for _, b in pairs(list[rec] or {}) do
		strip(b)
		moving[b] = nil
	end
	list[rec] = nil
	if rec.Grate then moving[rec.Grate] = nil end
	gates[rec], rec.Grate = nil, nil
end

function Bars.Pose(rec)
	for _, b in pairs(list[rec] or {}) do lay(b) end
end

function Bars.Busy(): boolean
	return next(moving) ~= nil
end

function Bars.Step(dt: number)
	for b in pairs(moving) do
		local rec, was = b.Rec, b.Up
		b.Up = b.To > was and math.min(was + dt / S.Seconds, b.To) or math.max(was - dt / S.Seconds * 1.6, b.To) -- (down it falls faster)
		if b.Grate then
			rec.Raised = b.Up * gates[rec]
			Draw.Pose(rec, true)
		else
			lay(b)
		end
		if b.Up == b.To then
			moving[b] = nil
			local at = (rec.CF * (b.CF or CFrame.new())).Position
			if b.To == 0 and was ~= 0 then Fx.Clang(at) end
			if b.Over then
				strip(b)
				local own = list[rec]
				if own then
					local key
					for k, x in pairs(own) do if x == b then key = k end end
					if key then own[key] = nil end
					if not next(own) then list[rec] = nil end
				end
			end
		elseif (was == 0 or was == 1) then
			Fx.Slide((rec.CF * (b.CF or CFrame.new())).Position)
		end
	end
end

return Bars
