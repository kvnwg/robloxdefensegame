-- AdminService (D32, user request 2026-12-17): the admin panel's server side. "for the sake of testing, give me a
-- button to press for admina ccess that lets me have finitite gold, use any turret i want/only use turrets i roll at a
-- certain upgrade level, play whatever level i desire, etc. also let me set my gold to whatever amount fo gold i
-- wouldve earned by that level."
-- Who: Services.AdminAuth (everyone in Studio; live: the game's owner and Data.Admin.UserIds); the player attribute
-- IsAdmin shows the ADMIN button (Controllers.AdminController). Every request is checked here, so nobody else can use
-- it, even with an exploit. Remotes.AdminRequest (RemoteFunction): (action, arg) -> { Ok, Msg, State }.
--   COINS     Infinite (on/off), SetCoins n, AddCoins n, CoinsToWave { World, Wave, Earlier } (Util.CoinsByWave)
--   ITEMS     Give { ItemId, Mutation, Trait, Count } (during a run), ClearBag
--   PROGRESS  SetUpgrades { Branch = id | "All", Level }, SetDie id, ResetDice (the start dice, Data.Dice.Start),
--             SetRebirths n, UnlockWorlds, NewPlayer (fresh-profile progress), Restore (the copy kept before the first
--             admin change, AdminBackup)
--   PLAY      StartRun { World, Wave } (PartyService:AdminStart), SetWave n, ToLobby, God (on/off), Heal
--   MONSTERS  MonsterStrength { Health, Damage } (EnemyService:SetAdminMults; for the whole server, not saved)
--   TOOLS     Tool label (a Data.Admin.Tools entry -> RunManager:Debug, touching only this admin)
-- Infinite Coins and god mode are kept in the save (AdminInfinite, AdminGod), so they follow an admin into run servers.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local Admin = require(Data:WaitForChild("Admin"))
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Worlds = require(Data:WaitForChild("Worlds"))
local Dice = require(Data:WaitForChild("Dice"))
local UpgradeTree = require(Data:WaitForChild("UpgradeTree"))
local Mutations = require(Data:WaitForChild("Mutations"))
local Traits = require(Data:WaitForChild("Traits"))
local Util = RS.Shared:WaitForChild("Util")
local ItemCatalog = require(Util:WaitForChild("ItemCatalog"))
local RollMath = require(Util:WaitForChild("RollMath"))
local CoinsByWave = require(Util:WaitForChild("CoinsByWave"))
local NumberFormat = require(Util:WaitForChild("NumberFormat"))

local AdminAuth = require(script.Parent.AdminAuth)
local DataService = require(script.Parent.DataService)
local Wallet = require(script.Parent.Wallet)
local LuckService = require(script.Parent.LuckService)
local RunPlayerService = require(script.Parent.RunPlayerService)
local ProgressionService = require(script.Parent.ProgressionService)
local PlacementService = require(script.Parent.PlacementService)
local CombatService = require(script.Parent.CombatService)
local RateLimit = require(script.Parent.RateLimit)

local RunState = RS:WaitForChild("RunState")
local Remotes = RS:WaitForChild("Remotes")

local AdminService = {}
local rng = Random.new()

local function lazy(name) return require(script.Parent[name]) end -- RunManager / PartyService (they load after us)

-- the die a new profile and a rebirth start with (Iron since 2026-12-18), by its name in the data
local function startName()
	local s = Dice.ById[Dice.Start]
	return s and s.Name or tostring(Dice.Start)
end

---------------------------------------------------------------- helpers
local function worldOf(id)
	return type(id) == "string" and Worlds.ById[id] or nil
end

local function runWorld()
	return Worlds.List[tonumber(RunState:GetAttribute("WorldOrder")) or 1] or Worlds.List[1]
end

local function inRun()
	local st = RunState:GetAttribute("State")
	return RunState:GetAttribute("Mode") == "Run" and (st == "Intermission" or st == "Wave")
end

local function mapIds()
	local out = {}
	local maps = ServerStorage:FindFirstChild("WorldMaps")
	if maps then
		for _, m in ipairs(maps:GetChildren()) do out[m.Name] = true end
	end
	return out
end

-- a copy of the progress the panel can change, kept before the first change (Data.Admin.Backup)
local function backup(player, d)
	if not Admin.Backup or d.AdminBackup then return end
	d.AdminBackup = {
		At = os.time(), Coins = Wallet.Real(player), EquippedDie = d.EquippedDie, Rebirths = d.Rebirths or 0,
		OwnedDice = table.clone(d.OwnedDice or {}), Upgrades = table.clone(d.Upgrades or {}),
		HighestUnlockedWorld = d.HighestUnlockedWorld or 1,
	}
end

-- everything that reads upgrades, dice or rebirths sees the change at once
local function refresh(player)
	PlacementService:SyncLimits(player) -- caps grow with rebirths (D4)
	CombatService:RefreshMaxHealth() -- the Health branch
	ProgressionService:Send(player) -- profile snapshot, Luck, bag size, walk bonus
end

local function setGod(player, on)
	player:SetAttribute("AdminGod", on == true or nil)
	local ch = player.Character
	if not ch then return end
	local ff = ch:FindFirstChild("AdminGod")
	if on and not ff then
		ff = Instance.new("ForceField") -- Humanoid:TakeDamage skips a character with one (every hit on players uses it)
		ff.Name = "AdminGod"
		ff.Visible = false
		ff.Parent = ch
	elseif not on and ff then
		ff:Destroy()
	end
end

local function heal(player)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then hum.Health = hum.MaxHealth end
end

local function sellValue(item, mutation)
	local s = GameConfig.Selling
	return math.max(1, math.floor(s.SellBase * item.Chance ^ s.SellExponent * (mutation and mutation.Multiplier or 1)))
end

local function snapshot(player)
	local d = DataService:GetData(player)
	local st = RunPlayerService:Get(player)
	return {
		Infinite = Wallet.IsInfinite(player), God = player:GetAttribute("AdminGod") == true,
		RealCoins = Wallet.Real(player), CoinMult = LuckService:CoinMultiplier(player), WaveBonus = LuckService:WaveBonusMult(player),
		Upgrades = d and d.Upgrades or {}, EquippedDie = d and d.EquippedDie or Dice.Start, Rebirths = d and d.Rebirths or 0,
		HighestUnlockedWorld = d and d.HighestUnlockedWorld or 1, HasBackup = d ~= nil and d.AdminBackup ~= nil,
		BackupAt = d and d.AdminBackup and d.AdminBackup.At or 0,
		InRun = st ~= nil and inRun(), Bag = st and #st.Inventory or 0, BagMax = LuckService:InventorySlots(player),
		Maps = mapIds(),
	}
end

local function toolFor(label)
	for _, group in ipairs(Admin.Tools or {}) do
		for _, t in ipairs(group.List) do
			if t[1] == label then return t end
		end
	end
end

local function clampCoins(n)
	n = tonumber(n)
	if not n or n ~= n then return nil end
	return math.clamp(math.floor(n), 0, Admin.MaxCoins or 1e30)
end

---------------------------------------------------------------- actions
-- Each returns ok, message (and the panel gets a fresh State with every answer).
local A = {}

function A.State() return true, "" end

function A.Infinite(player, on, d)
	Wallet.SetInfinite(player, on == true)
	d.AdminInfinite = on == true or nil
	return true, on and "Infinite Coins on" or "Infinite Coins off"
end

function A.SetCoins(player, n, d)
	n = clampCoins(n)
	if not n then return false, "Type a number" end
	backup(player, d)
	Wallet.Set(player, n)
	return true, "Coins set to " .. NumberFormat.Short(n)
end

function A.AddCoins(player, n, d)
	n = clampCoins(n)
	if not n or n < 1 then return false, "Type a number" end
	backup(player, d)
	Wallet.Set(player, math.min(Wallet.Real(player) + n, Admin.MaxCoins or 1e30)) -- not "earned": quests and stats stay as they are
	return true, "+" .. NumberFormat.Short(n) .. " Coins"
end

-- arg = { World, Wave, Earlier }: what a run of that world pays by the start of wave `Wave` (Util.CoinsByWave), with
-- your own Coin multiplier and Wave Bonus; Earlier adds a clear of every world before it
function A.CoinsToWave(player, arg, d)
	arg = type(arg) == "table" and arg or {}
	local w = worldOf(arg.World) or runWorld()
	local wave = math.clamp(math.floor(tonumber(arg.Wave) or 1), 1, GameConfig.Run.WavesToClear + 1)
	local mult, wb = LuckService:CoinMultiplier(player), LuckService:WaveBonusMult(player)
	local total = (CoinsByWave.Upto(w, wave, mult, wb))
	if wave > GameConfig.Run.WavesToClear then total = (CoinsByWave.Clear(w, mult, wb)) end
	if arg.Earlier == true then total += CoinsByWave.Earlier(Worlds.List, w, mult, wb) end
	backup(player, d)
	Wallet.Set(player, math.min(total, Admin.MaxCoins or 1e30))
	return true, ("Coins set to %s (%s by wave %d)"):format(NumberFormat.Short(total), w.Name, math.min(wave, GameConfig.Run.WavesToClear))
end

-- arg = { ItemId, Mutation = id | "None", Trait = id | "Random", Count }
function A.Give(player, arg)
	arg = type(arg) == "table" and arg or {}
	local st = RunPlayerService:Get(player)
	if not st or not inRun() then return false, "Start a run first (PLAY tab)" end
	local item = type(arg.ItemId) == "string" and ItemCatalog.Get(arg.ItemId)
	if not item then return false, "Unknown item" end
	local mutation = arg.Mutation ~= "None" and Mutations.ById[arg.Mutation or ""] or nil
	local group = item.TraitGroup or item.Category
	local fixed = Traits.ById[arg.Trait or ""]
	if fixed and not table.find(fixed.AppliesTo, group) then return false, fixed.Name .. " doesn't go on " .. string.lower(group) .. "s" end
	local room = LuckService:InventorySlots(player) - #st.Inventory
	local n = math.min(math.clamp(math.floor(tonumber(arg.Count) or 1), 1, Admin.MaxGive or 10), room)
	if n <= 0 then return false, "Bag full: CLEAR BAG or sell first" end
	for _ = 1, n do
		local trait = fixed or RollMath.RollTrait(group, rng)
		local entry = RunPlayerService:AddItem(player, { ItemId = item.Id, Mutation = mutation and mutation.Id or nil, Trait = trait.Id,
			SellValue = sellValue(item, mutation) })
		-- (as if it was rolled: a better structure makes the castle tougher)
		if GameConfig.Castle.On and item.Category == "Structure" then require(script.Parent.CastleService):Rolled(item, entry) end
	end
	return true, ("%s%s x%d in your bag"):format(mutation and (mutation.Name .. " ") or "", item.Name, n)
end

function A.ClearBag(player)
	if not RunPlayerService:Get(player) then return false, "No run: the bag is empty" end
	return true, ("Bag cleared (%d items)"):format(RunPlayerService:ClearBag(player))
end

-- arg = { Branch = id | "All", Level }
function A.SetUpgrades(player, arg, d)
	arg = type(arg) == "table" and arg or {}
	local id = arg.Branch
	if id ~= "All" and not UpgradeTree.ById[id or ""] then return false, "Unknown branch" end
	local level = math.max(0, math.floor(tonumber(arg.Level) or 0))
	backup(player, d)
	d.Upgrades = type(d.Upgrades) == "table" and d.Upgrades or {}
	for _, b in ipairs(UpgradeTree.List) do
		if id == "All" or b.Id == id then d.Upgrades[b.Id] = math.clamp(level, 0, #b.Hexes) end
	end
	refresh(player)
	local b = UpgradeTree.ById[id or ""]
	return true, (id == "All" and "Every branch" or b.Name) .. " at level " .. level
end

function A.SetDie(player, id, d)
	local die = type(id) == "string" and Dice.ById[id]
	if not die then return false, "Unknown die" end
	backup(player, d)
	d.OwnedDice = type(d.OwnedDice) == "table" and d.OwnedDice or Dice.StartOwned()
	d.OwnedDice[die.Id] = true
	d.EquippedDie = die.Id
	refresh(player)
	return true, die.Name .. " die equipped"
end

-- the dice a new profile has: the start dice (Dice.StartOwned), the start die equipped
function A.ResetDice(player, _, d)
	backup(player, d)
	d.OwnedDice = Dice.StartOwned()
	d.EquippedDie = Dice.Start
	refresh(player)
	return true, "Dice back to " .. startName()
end

function A.SetRebirths(player, n, d)
	n = math.clamp(math.floor(tonumber(n) or 0), 0, Admin.MaxRebirths or 50)
	backup(player, d)
	d.Rebirths = n
	refresh(player)
	return true, ("Rebirths: %d"):format(n)
end

function A.UnlockWorlds(player, _, d)
	backup(player, d)
	d.HighestUnlockedWorld = #Worlds.List
	refresh(player)
	return true, "Every world unlocked"
end

-- a new player's progress: starting Coins, no upgrades, the start dice (Data.Dice.Start equipped), no rebirths (Index,
-- worlds and stats stay)
function A.NewPlayer(player, _, d)
	backup(player, d)
	Wallet.Set(player, require(script.Parent.ProfileTemplate).Coins or 300)
	for _, b in ipairs(UpgradeTree.List) do d.Upgrades[b.Id] = 0 end
	d.OwnedDice = Dice.StartOwned()
	d.EquippedDie = Dice.Start
	d.Rebirths = 0
	refresh(player)
	return true, "Progress set to a new player's"
end

function A.Restore(player, _, d)
	local b = d.AdminBackup
	if type(b) ~= "table" then return false, "Nothing to restore" end
	Wallet.Set(player, tonumber(b.Coins) or 0)
	d.OwnedDice = type(b.OwnedDice) == "table" and b.OwnedDice or Dice.StartOwned()
	d.EquippedDie = b.EquippedDie or Dice.Start
	d.Upgrades = type(b.Upgrades) == "table" and b.Upgrades or d.Upgrades
	d.Rebirths = tonumber(b.Rebirths) or 0
	d.HighestUnlockedWorld = math.max(1, tonumber(b.HighestUnlockedWorld) or 1)
	d.AdminBackup = nil
	ProgressionService:EnsureStartDice(player) -- a backup kept before 2026-12-18 has only Wooden: the start dice too, as on a load
	refresh(player)
	return true, "Your real progress is back"
end

-- arg = { World, Wave }
function A.StartRun(player, arg)
	arg = type(arg) == "table" and arg or {}
	return lazy("PartyService"):AdminStart(player, arg.World, arg.Wave)
end

function A.SetWave(player, n)
	if not inRun() then return false, "Start a run first" end
	n = math.clamp(math.floor(tonumber(n) or 1), 1, GameConfig.Run.WavesToClear)
	lazy("RunManager"):Debug("SetWave", n, player)
	return true, ("Wave %d starts now"):format(n)
end

function A.ToLobby(player)
	return lazy("PartyService"):AdminToLobby(player)
end

function A.God(player, on, d)
	setGod(player, on == true)
	d.AdminGod = on == true or nil
	if on then heal(player) end
	return true, on and "God mode on: nothing hurts you" or "God mode off"
end

function A.Heal(player)
	heal(player)
	return true, "Healed"
end

-- arg = { Health = x, Damage = x }: the MONSTERS sliders. A field left out keeps its value. Every change goes to the
-- Output with where the run is, so the terminal can put the numbers that felt right into the game.
function A.MonsterStrength(_player, arg)
	arg = type(arg) == "table" and arg or {}
	local M = Admin.MonsterStrength or {}
	local EnemyService = lazy("EnemyService")
	local h0, d0 = EnemyService:AdminMults()
	local function pick(v, cur)
		v = tonumber(v)
		if not v or v ~= v or v == math.huge then return cur end
		return math.clamp(math.floor(v * 100 + 0.5) / 100, M.Min or 0.05, M.Max or 50)
	end
	local h, d = pick(arg.Health, h0), pick(arg.Damage, d0)
	if h == h0 and d == d0 then return true, ("Monsters: health x%g, damage x%g"):format(h, d) end
	EnemyService:SetAdminMults(h, d)
	local where = "the lobby"
	if inRun() then
		local w = tonumber(RunState:GetAttribute("Wave")) or 0
		where = RunState:GetAttribute("WaveLive") == true and ("%s wave %d"):format(runWorld().Name, w)
			or ("%s, the break after wave %d"):format(runWorld().Name, w)
	end
	print(("[Admin] Monster strength: health x%g, damage x%g (was x%g, x%g) in %s, %d monsters alive"):format(
		h, d, h0, d0, where, EnemyService:Count()))
	return true, ("Monsters: health x%g, damage x%g"):format(h, d)
end

function A.Tool(player, label)
	local t = type(label) == "string" and toolFor(label)
	if not t then return false, "Unknown tool" end
	local ok, msg = lazy("RunManager"):Debug(t[2], t[3], player) -- (msg: a line the tool gives back, e.g. the wave clock)
	if not ok then return false, msg or (label .. " failed (see the Output)") end
	return true, msg or label
end

---------------------------------------------------------------- setup
local function onLoaded(player)
	if not AdminAuth.IsAdmin(player) then return end
	player:SetAttribute("IsAdmin", true)
	local d = DataService:GetData(player)
	if not d then return end
	if d.AdminInfinite then Wallet.SetInfinite(player, true) end
	if d.AdminGod then setGod(player, true) end
end

function AdminService:Init()
	local remote = Remotes:FindFirstChild("AdminRequest")
	if not remote then
		remote = Instance.new("RemoteFunction")
		remote.Name = "AdminRequest"
		remote.Parent = Remotes
	end
	remote.OnServerInvoke = function(player, action, arg)
		if not AdminAuth.IsAdmin(player) then
			-- one Output line per player every 10 s (an exploit spamming the remote can't flood it)
			if RateLimit(player, "AdminRefused", 10) then
				warn(("[AdminService] refused %s (%d): not an admin (%s)"):format(player.Name, player.UserId, string.sub(tostring(action), 1, 40)))
			end
			return { Ok = false, Msg = "Admins only" }
		end
		local fn = type(action) == "string" and A[action]
		if not fn then return { Ok = false, Msg = "Unknown action" } end
		if action ~= "State" and not RateLimit(player, "Admin", Admin.RateSeconds or 0.12) then
			return { Ok = false, Msg = "Slow down", State = snapshot(player) }
		end
		local d = DataService:GetData(player)
		if not d then return { Ok = false, Msg = "Your save is still loading" } end
		local okCall, ok, msg = pcall(fn, player, arg, d)
		if not okCall then
			warn("[AdminService] " .. action .. " failed: " .. tostring(ok))
			return { Ok = false, Msg = action .. " failed (see the Output)", State = snapshot(player) }
		end
		if ok == true and action ~= "State" then
			-- the play log (PlayLog) marks the run's rows with the admin actions used in it
			player:SetAttribute("AdminLastAction", action)
			player:SetAttribute("AdminActedAt", workspace:GetServerTimeNow())
		end
		return { Ok = ok == true, Msg = msg or "", State = snapshot(player) }
	end

	local function watch(player)
		player.CharacterAdded:Connect(function()
			task.defer(function()
				if player:GetAttribute("AdminGod") then setGod(player, true) end
			end)
		end)
		if player:GetAttribute("DataLoaded") then
			onLoaded(player)
		else
			player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
				if player:GetAttribute("DataLoaded") then onLoaded(player) end
			end)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in ipairs(Players:GetPlayers()) do task.spawn(watch, p) end

	-- god mode: the shield comes back if something took it (the TOOLS "Hurt me" removes shields), health stays full
	task.spawn(function()
		while true do
			task.wait(1)
			for _, p in ipairs(Players:GetPlayers()) do
				if p:GetAttribute("AdminGod") then
					setGod(p, true)
					heal(p)
				end
			end
		end
	end)
end

return AdminService
