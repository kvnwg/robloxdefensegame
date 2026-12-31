-- SpawnSides: the sides of the map a run's monsters come from (GameConfig.Sides, Util.SideRules; user request 2026-12-31).
-- A run starts with one side and the others open one by one (waves 1, 26, 51 and 76), each in the break before its first
-- wave: its rift tears open with a burst, the gate behind it lights up, and Controllers.SideMarkerController points at it on
-- every screen. A side that opened stays open for the whole run, also when a lost wave gamble goes back to earlier waves.
-- RunManager picks every monster's spawn (bosses, flyers and ghosts too) from Open().
--   Reset()             a run is about to start, or it ended: no side, no rift
--   Keep(saved)         the run continues a checkpoint: its order and its open sides (before Start)
--   Start(world, wave)  after EnemyService:PrecomputePaths: draws the order (or takes the kept one), opens wave's sides
--   OpenFor(wave)       opens the sides `wave` needs; never closes one
--   SetFor(wave)        an admin wave jump: exactly the sides `wave` has in a normal run (closes the others)
--   Open()              the open sides' spawn parts
--   Serialize()         for a checkpoint
local RS = game:GetService("ReplicatedStorage")
local RunState = RS:WaitForChild("RunState")
local SideRules = require(RS.Shared.Util.SideRules)
local EnemyService = require(script.Parent.EnemyService)
local SpawnRifts = require(script.Parent.SpawnRifts)

local SpawnSides = {}

local rng = Random.new()
local world = nil
local order = {}  -- spawn names, in the order they open
local open = 0    -- how many are open
local kept = nil  -- a checkpoint's { Order, Open }

local function spawnPart(name)
	for _, p in ipairs(EnemyService:GetSpawns()) do
		if p.Name == name then return p end
	end
	return nil
end

-- Gates -----------------------------------------------------------------------------------------------------------------
-- The gates stand at the map's edge, one behind each side's rift. A closed side's gate is dark: its portal is a dull slab
-- and nothing on it glows. What it looked like lit is kept here (weak keys: MapService swaps the gates with the map).
local lit = setmetatable({}, { __mode = "k" })
local PORTAL = { Portal = true, PortalCore = true, PortalBack = true }
local DARK = Color3.fromRGB(24, 22, 28)

local function gateOf(part)
	local gates = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Gates")
	local best, bestD = nil, math.huge
	for _, g in ipairs(gates and gates:GetChildren() or {}) do
		local d = (g:GetPivot().Position - part.Position).Magnitude
		if d < bestD then best, bestD = g, d end
	end
	return best
end

local function paintGate(part, on)
	local gate = gateOf(part)
	if not gate then return end
	gate:SetAttribute("Closed", not on or nil) -- (clients: no gate surge at a dark gate, TierVfxController)
	for _, d in ipairs(gate:GetDescendants()) do
		local was = lit[d]
		if d:IsA("BasePart") and PORTAL[d.Name] then
			was = was or { Color = d.Color, Material = d.Material }
			lit[d] = was
			d.Color = on and was.Color or was.Color:Lerp(DARK, 0.85)
			d.Material = on and was.Material or Enum.Material.Slate
		elseif d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Beam") then
			was = was or { Enabled = d.Enabled }
			lit[d] = was
			d.Enabled = on and was.Enabled
		end
	end
end

local function lightGate(part, on)
	local ok, err = pcall(paintGate, part, on) -- (looks only: a gate built differently must not stop a run)
	if not ok then warn("[SpawnSides] gate of " .. part.Name .. ": " .. tostring(err)) end
end

-- Sides -----------------------------------------------------------------------------------------------------------------
local function setOpen(i, on)
	local part = spawnPart(order[i])
	if not part then return end
	lightGate(part, on) -- first: the rift takes the gate's lit colours (SpawnRifts)
	if on then
		local at = EnemyService:GetRoute(part, false)[1]
		SpawnRifts.Place(part, at)
		SpawnRifts.Burst(part)
		RunState:SetAttribute("Side" .. i .. "At", at) -- before SidesOpen: the clients look where it is when that changes
	else
		SpawnRifts.Remove(part)
		RunState:SetAttribute("Side" .. i .. "At", nil)
	end
end

local function setCount(n)
	if n == open then return end
	for i = open + 1, n do setOpen(i, true) end
	for i = n + 1, open do setOpen(i, false) end
	open = n
	RunState:SetAttribute("SidesOpen", open)
end

function SpawnSides:Reset()
	for i = 1, math.max(#order, 4) do RunState:SetAttribute("Side" .. i .. "At", nil) end
	for _, p in ipairs(#order > 0 and EnemyService:GetSpawns() or {}) do lightGate(p, true) end -- as the map was built
	order, open, kept, world = {}, 0, nil, nil
	RunState:SetAttribute("SidesOpen", 0)
	RunState:SetAttribute("SideOrder", "")
end

function SpawnSides:Keep(saved)
	kept = type(saved) == "table" and saved or nil
end

function SpawnSides:Start(newWorld, wave: number)
	local saved = kept
	self:Reset()
	world = newWorld
	local spawns = EnemyService:GetSpawns()
	order = saved and SideRules.Fix(saved.Order, spawns, rng) or SideRules.Order(spawns, rng)
	RunState:SetAttribute("SideOrder", SideRules.Encode(order))
	for _, p in ipairs(spawns) do lightGate(p, false) end
	-- a checkpoint can have more sides open than its wave needs (a lost jump), and one from before this has none
	setCount(math.clamp(math.max(saved and tonumber(saved.Open) or 0, SideRules.CountFor(world, wave, #order)), 0, #order))
	print(("[SpawnSides] The sides open in this order: %s; open now: %d"):format(SideRules.Encode(order), open))
end

function SpawnSides:OpenFor(wave: number)
	if #order == 0 then return end
	local n = SideRules.CountFor(world, wave, #order)
	if n <= open then return end
	setCount(n)
	print(("[SpawnSides] Wave %d: %d sides are open"):format(wave, open))
end

function SpawnSides:SetFor(wave: number)
	if #order > 0 then setCount(SideRules.CountFor(world, wave, #order)) end
end

function SpawnSides:Open()
	local list = {}
	for i = 1, open do
		local part = spawnPart(order[i])
		if part then table.insert(list, part) end
	end
	return #list > 0 and list or EnemyService:GetSpawns() -- (no run set up: every side, as before)
end

function SpawnSides:Serialize()
	return #order > 0 and { Order = SideRules.Encode(order), Open = open } or nil
end

return SpawnSides
