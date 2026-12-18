-- CoinDropService: Coins from kills drop on the ground as gold and are only paid when you walk over it (user
-- 2026-12-16: "money shouldn't go directly into ur pocket. u should have to go collect the gold on the ground.").
-- Every player in the run gets their own pile where the monster fell (each client only sees its own). A drop
-- within MergeRadius of one of your piles joins it; past MaxPiles a drop joins your nearest pile. Every pile within
-- PickupRadius of your character is paid to you (the client flies it into you); the upgrade tree's Magnet branch adds
-- studs to that radius (user 2026-12-16; solo only: co-op presets have no Magnet, D5). A pile lasts LifeSeconds after
-- its last drop. When the run ends the gold left on the ground is lost, except a world clear pays it all.
-- Collect All pass (D31, user 2026-12-17): CollectFor(player) pays every pile of that player's at once, between waves
-- only (MonetizationService "CollectAll" checks the pass; the HUD's COLLECT ALL icon asks for it).
-- Player attribute GoldPickupRadius = your radius in studs (for tests; Output logs it when it changes).
-- Remote CoinDrops (server -> client): ("Add", { {id, x, y, z, amount}, ... }), ("Grow", { {id, amount}, ... }),
-- ("Take", { ids }, total, how) (how = "All" for a Collect All: the gold streams in from all over the map),
-- ("Expire", { ids }), ("Clear"). Tuning: Data.CoinDrops.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CFG = require(RS.Shared.Data.CoinDrops)
local LuckService = require(script.Parent.LuckService)
local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")

local CoinDropService = {}

local remote
local piles = {} -- player -> array of { Id, Pos, Amount, Born, Kill }
local outbox = {} -- player -> { Add = {...}, Grow = { [id] = amount } }
local nextId = 0

local function payout()
	return require(script.Parent.RunPlayerService) -- lazy: RunPlayerService requires this module
end

local function out(player)
	local o = outbox[player]
	if not o then
		o = { Add = {}, Grow = {} }
		outbox[player] = o
	end
	return o
end

local function flat(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- Gold pickup radius of a player: Data.CoinDrops.PickupRadius + the Magnet branch of the upgrade tree. Read again
-- at most once a second (buying a Magnet hex counts within a second).
local radii = {} -- player -> { R = studs, At = os.clock() }
function CoinDropService:PickupRadius(player): number
	local now = os.clock()
	local c = radii[player]
	if c and now - c.At < 1 then return c.R end
	local bonus = LuckService:UpgradeValue(player, "Magnet")
	local r = CFG.PickupRadius + bonus
	if not c or c.R ~= r then
		player:SetAttribute("GoldPickupRadius", r)
		print(("[CoinDrops] %s gold pickup radius %g studs (Magnet +%g)"):format(player.Name, r, bonus))
	end
	radii[player] = { R = r, At = now }
	return r
end

-- Drop `amount` Coins for `player` at `pos` (on the ground). fromKill: counts as kill Coins when collected.
function CoinDropService:Drop(player, pos: Vector3?, amount: number, fromKill: boolean?)
	amount = math.floor(amount or 0)
	if amount < 1 then return end
	if not CFG.Enabled or not pos then
		payout():AddCoins(player, amount, fromKill)
		return
	end
	local list = piles[player]
	if not list then
		list = {}
		piles[player] = list
	end
	local best, bestD
	for _, pl in ipairs(list) do
		local d = flat(pl.Pos, pos)
		if not bestD or d < bestD then best, bestD = pl, d end
	end
	if best and (bestD <= CFG.MergeRadius or #list >= CFG.MaxPiles) then
		best.Amount += amount
		best.Kill = best.Kill or fromKill == true
		best.Born = os.clock()
		out(player).Grow[best.Id] = best.Amount
		return
	end
	nextId += 1
	local pl = { Id = nextId, Pos = pos, Amount = amount, Born = os.clock(), Kill = fromKill == true }
	table.insert(list, pl)
	table.insert(out(player).Add, { pl.Id, pos.X, pos.Y, pos.Z, amount })
	return pl
end

-- DEBUG (Studio, RunManager "GoldRing"): 8 single Coins on the ground around the player, 10 to 73 studs out (9 studs
-- apart, a different direction each, so none merge). Standing still shows which ones the pickup radius reaches:
-- each pickup logs its distance. The last ring's piles are taken away first, so every test starts clean.
function CoinDropService:DebugRing(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local list, gone = piles[player], {}
	for i = list and #list or 0, 1, -1 do
		if list[i].DebugDist then
			table.insert(gone, list[i].Id)
			table.remove(list, i)
		end
	end
	if #gone > 0 and remote then remote:FireClient(player, "Expire", gone) end
	local EnemyService = require(script.Parent.EnemyService)
	local at = hrp.Position
	local radius = self:PickupRadius(player)
	print(("[CoinDrops] gold ring around %s: piles at 10-73 studs, pickup radius %g studs"):format(player.Name, radius))
	for i = 0, 7 do
		local dist = 10 + 9 * i -- 10, 19, 28 ... 73 (the Magnet reaches 72 since 2026-12-17; was 10 to 31, 3 apart)
		local a = i * math.pi / 4
		local x, z = at.X + math.cos(a) * dist, at.Z + math.sin(a) * dist
		local pl = self:Drop(player, Vector3.new(x, EnemyService:GroundY(x, z), z), 1, false)
		if pl then pl.DebugDist = dist end
	end
end

-- Pay a player's piles (all of them, or those `pick` accepts) and tell the client (how: "All" for a Collect All).
local function take(player, pick, how)
	local list = piles[player]
	if not list or #list == 0 then return end
	local ids, kill, other = {}, 0, 0
	for i = #list, 1, -1 do
		local pl = list[i]
		if not pick or pick(pl) then
			table.remove(list, i)
			table.insert(ids, pl.Id)
			if pl.Kill then kill += pl.Amount else other += pl.Amount end
			if pl.DebugDist and pick then
				print(("[CoinDrops] picked up the ring pile at %d studs (radius %g)"):format(pl.DebugDist, radii[player] and radii[player].R or CFG.PickupRadius))
			end
		end
	end
	if #ids == 0 then return end
	-- tell the client before paying: it holds the Coins chime and plays the coins clink as the gold reaches you
	if remote then remote:FireClient(player, "Take", ids, kill + other, how) end
	local rps = payout()
	if kill > 0 then rps:AddCoins(player, kill, true) end
	if other > 0 then rps:AddCoins(player, other, false) end
	return #ids, kill + other
end

-- Forget a player's piles (their gold is lost).
function CoinDropService:ClearPlayer(player)
	if piles[player] and #piles[player] > 0 and remote and player.Parent then
		remote:FireClient(player, "Clear")
	end
	piles[player] = nil
	outbox[player] = nil
end

function CoinDropService:ClearAll()
	for _, p in ipairs(Players:GetPlayers()) do self:ClearPlayer(p) end
end

-- Pay every pile on the ground (a world clear).
function CoinDropService:CollectAll()
	for _, p in ipairs(Players:GetPlayers()) do take(p) end
end

-- Collect All pass (D31, user 2026-12-17: "add a collect all button that the palyer should be able to purchase. show
-- it after every round"): pay every pile of this player's at once. Only in a run, between waves (no wave live: the
-- button shows after every round); the caller checks the pass. Returns ok, message or Coins collected.
function CoinDropService:CollectFor(player)
	local st = RunState:GetAttribute("State")
	if (st ~= "Intermission" and st ~= "Wave") or RunState:GetAttribute("Mode") == "Lobby" then
		return false, "Only during a run"
	end
	if RunState:GetAttribute("WaveLive") == true then return false, "Collect All works after the wave" end
	local n, total = take(player, nil, "All")
	if not n then return false, "No gold on the ground" end
	print(("[CoinDrops] Collect All: %s collected %d piles, %d Coins"):format(player.Name, n, total))
	return true, total
end

-- Coins a player has lying on the ground right now (the Run Stats panel shows them).
function CoinDropService:GroundTotal(player): number
	local n = 0
	for _, pl in ipairs(piles[player] or {}) do n += pl.Amount end
	return n
end

local function flush()
	for p, o in pairs(outbox) do
		if #o.Add > 0 then
			remote:FireClient(p, "Add", o.Add)
			o.Add = {}
		end
		if next(o.Grow) then
			local grows = {}
			for id, amount in pairs(o.Grow) do table.insert(grows, { id, amount }) end
			remote:FireClient(p, "Grow", grows)
			o.Grow = {}
		end
	end
end

function CoinDropService:Init()
	remote = Remotes:FindFirstChild("CoinDrops")
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "CoinDrops"
		remote.Parent = Remotes
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		flush()
		acc += dt
		if acc < 1 / CFG.CheckRate then return end
		acc = 0
		local now = os.clock()
		for p, list in pairs(piles) do
			if #list > 0 then
				local char = p.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hrp and hum and hum.Health > 0 then
					local at = hrp.Position
					local radius = self:PickupRadius(p)
					take(p, function(pl)
						return flat(pl.Pos, at) <= radius and math.abs(pl.Pos.Y - at.Y) <= CFG.PickupHeight
					end)
				end
				local gone = {}
				for i = #list, 1, -1 do
					if now - list[i].Born > CFG.LifeSeconds then
						table.insert(gone, list[i].Id)
						table.remove(list, i)
					end
				end
				if #gone > 0 then remote:FireClient(p, "Expire", gone) end
			end
		end
	end)
	-- a world clear pays the gold left on the ground; any other end of a run loses it
	RunState:GetAttributeChangedSignal("State"):Connect(function()
		local st = RunState:GetAttribute("State")
		if st == "Cleared" and CFG.ClearCollects then
			self:CollectAll()
		elseif st == "GameOver" or st == "Idle" or st == "Cleared" then
			self:ClearAll()
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		piles[p] = nil
		outbox[p] = nil
		radii[p] = nil
	end)
end

return CoinDropService
