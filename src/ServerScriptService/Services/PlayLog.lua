-- PlayLog: one row a wave of every real run, for the balance model (tools/balance/).
-- User 2026-12-18: "the game is still way too easy, the monsters are too easy. what kind of stats can i collect for u
-- to balance change this stuff." Nothing is collected by hand: play normally and the server writes, for each player
-- and each wave, how hard that wave was and what the player had. On in Studio playtests (GameConfig.PlayLog.Studio),
-- off in live servers unless GameConfig.PlayLog.Live. Nothing is saved or sent anywhere; no player names are written.
-- Where it goes:
--   the Output   one line a wave in plain words ("[PlayLog] run 1 p1 · Grasslands wave 12: ..."), the same row as CSV
--                after "PLAYLOG,", the header once a server after "PLAYLOG_HEADER,", and how each run ended after
--                "PLAYLOG_RUN," (Studio also keeps the Output in its log files, %LOCALAPPDATA%\Roblox\logs)
--   ServerStorage.PlayLog       a StringValue: the header and every wave row of this server so far (the MCP reads it)
--   ServerStorage.PlayLogRuns   a StringValue: one row a run (RUN_HEADER)
-- Wave row columns (one row per player per wave, written just after the wave is cleared, or when the run ends during
-- it; Coins and rolls count from the previous row, so the break before a wave goes with it):
--   run, p          run number on this server, the player's number in the run (p1, p2 ...; no names)
--   t               minutes into the run when the wave started
--   world, wave, boss (1 = a boss wave), players, coop (1 = co-op)
--   admin           "+"-joined, empty when none: god (god mode on), inf (Infinite Coins on), prog (the profile's
--                   upgrades, dice, rebirths or Coins were set with the admin panel and not restored), and the names
--                   of admin actions used during the run (Give, SetWave, Tool ...)
--   luck, rebirths, die      at the wave's start (Luck without the waiting badge chain)
--   monsters, killed         spawned and killed this wave (stragglers cleared after 90 s aren't killed); the wave's
--                            own monsters, not what powers made (extra)
--   mon_hp          mean health of the regular monsters spawned (bosses and elites not counted)
--   wave_s, spawn_s seconds from the wave's start to its clear (or the run's end), and to its last spawn
--   peak            most monsters alive at once
--   life, life90    seconds from spawn to death of the monsters killed: mean and 90th percentile
--   one_hit         share of kills that died to the first hit they took
--   hits_kill       hits a killed monster took, mean
--   boss_s          a boss wave: seconds from the boss's spawn to its death (empty if it lived)
--   close           the closest any monster came to you (studs, flat; empty if you were dead all wave)
--   near            monsters that came within GameConfig.PlayLog.NearRadius of you
--   taken           damage you took as a share of your max health (2 = twice your health over the wave)
--   hp_min          your lowest health (share of max; 0 = you died), deaths
--   turrets, t_tiers, t_dps, t_best      at the wave's start: your placed turrets, their tiers ("L,E,E"), the sum of
--                                         their Damage x FireRate (mutation and trait included), the strongest one
--   structs, s_tiers                     at the wave's start: your placed structures
--   s_hits, s_dmg   monster hits on your turrets and structures, and all damage they took (monsters and hazards) as a
--                   share of their max health at the wave's start
--   lost_t, lost_s  your turrets and structures destroyed this wave
--   coins_made, coins        Coins made since the previous row (Run Stats), your Coins now (the real balance)
--   rolls, best     items rolled since the previous row, the best "1 in N" of them
--   end             how the run ended, on the row of the wave it ended in (GameOver, Cleared, Idle); else empty
--   twist           the wave's twist (a Data.WaveTwists id; empty on a normal wave)
--   elites          elites spawned this wave (Data.Elites)
--   extra           monsters made this wave by powers (split copies, summoned minions) and by the admin TOOLS; they
--                   aren't in monsters, killed, mon_hp, life, life90, one_hit or hits_kill
--   powers          how often each monster power went off this wave, "Charge 12;Leap 4" (Services.MonsterPowers)
--   m_hp, m_dmg     the admin MONSTERS sliders at the wave's start (x1 = the game's numbers)
--   m_hp_end, m_dmg_end  the same at the wave's end. A change during the wave is also in the Output ("[Admin] Monster
--                   strength") and puts MonsterStrength in admin, as does a run that starts with them not at x1
--   night           the share of the wave, from its start to its end, that was night (RunState IsNight; 0 to 1, 0 in
--                   worlds without day and night). Night makes monsters tougher (Mechanics.DayNight)
--   clock_left      seconds left on the wave clock when the wave ended (GameConfig.Run.WaveClock, 2026-12-19; empty
--                   when the wave had no clock: an admin switched it off)
--   time_up         1 when the wave clock ran out, else 0. With "end" GameOver the run was lost to it; with "end"
--                   empty only stuck monsters were left: they were removed and the wave counted as cleared
--   gamble          the wave gamble (Services.WaveGamble), on the row of the wave jumped to: "beat" or "lost"; "jumped"
--                   when neither happened (an admin jumped away, the run was stopped); empty on every other wave. After
--                   "lost" the next row is GameConfig.WaveGamble.Back waves before the wave it was pressed after
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(RS.Shared.Data.GameConfig)
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local ItemStats = require(RS.Shared.Util.ItemStats)
local NumberFormat = require(RS.Shared.Util.NumberFormat)

local Services = script.Parent
local EnemyService = require(Services.EnemyService)
local PlacementService = require(Services.PlacementService)
local RunStatsService = require(Services.RunStatsService)
local MonsterPowers = require(Services.MonsterPowers)
local RunPlayerService = require(Services.RunPlayerService)
local LuckService = require(Services.LuckService)
local DataService = require(Services.DataService)
local Wallet = require(Services.Wallet)
local WaveClock = require(Services.WaveClock)

local RunState = RS:WaitForChild("RunState")

local PlayLog = {}

local CFG = GameConfig.PlayLog or {}
local HEADER = "run,p,t,world,wave,boss,players,coop,admin,luck,rebirths,die,monsters,killed,mon_hp,wave_s,spawn_s,peak,"
	.. "life,life90,one_hit,hits_kill,boss_s,close,near,taken,hp_min,deaths,turrets,t_tiers,t_dps,t_best,structs,s_tiers,"
	.. "s_hits,s_dmg,lost_t,lost_s,coins_made,coins,rolls,best,end,twist,elites,extra,powers,m_hp,m_dmg,m_hp_end,m_dmg_end,"
	.. "night,clock_left,time_up,gamble"
local RUN_HEADER = "run,world,players,coop,first_wave,last_wave,end,minutes,admin"
local TIER = { Common = "C", Uncommon = "U", Rare = "R", Epic = "E", Legendary = "L", Mythic = "M", Divine = "D",
	Celestial = "Ce", Cosmic = "Co", Infinite = "I" }
local ENDS = { GameOver = true, Cleared = true, Idle = true }
local GAMBLE_MARKS = { Jumped = "jumped", Beat = "beat", Lost = "lost", Void = "jumped" } -- RunState GambleStep
local WRITE_DELAY = 0.25 -- the wave-clear Coins are paid just after the clear; the row waits for them

local run = nil       -- this run: { No, Clock, Server, Index, Count, Ended, Result, FirstWave, LastWave, Used }
local runNo = 0
local wave = nil      -- the wave in progress: monster numbers shared by every player
local rows = {}       -- [player] = the player's open row (from the previous row written to now)
local monsters = setmetatable({}, { __mode = "k" }) -- enemy state -> { At, Hits, Boss }
local stores = {}     -- name -> { Lines, Value }

---------------------------------------------------------------- formatting
local function num(x, digits)
	x = tonumber(x)
	if x == nil or x ~= x or x == math.huge or x == -math.huge then return "" end
	if x == math.floor(x) and math.abs(x) < 1e12 then return string.format("%d", x) end
	return string.format("%." .. (digits or 4) .. "g", x)
end

local function fixed(x, d)
	x = tonumber(x)
	if x == nil or x ~= x or x == math.huge or x == -math.huge then return "" end
	return string.format("%." .. (d or 1) .. "f", x)
end

local function short(x)
	local ok, s = pcall(NumberFormat.Short, tonumber(x) or 0)
	return ok and s or tostring(x)
end

local function tierOf(item)
	return TIER[item and item.Rarity or ""] or "?"
end

local function flat(a: Vector3, b: Vector3)
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function worldName()
	return tostring(RunState:GetAttribute("WorldName") or "")
end

-- a StringValue in ServerStorage: its header and its newest MaxRows rows
local function emit(name, header, line)
	local s = stores[name]
	if not s then
		s = { Lines = { header } }
		stores[name] = s
	end
	table.insert(s.Lines, line)
	if #s.Lines > (CFG.MaxRows or 4000) + 1 then table.remove(s.Lines, 2) end
	if not (s.Value and s.Value.Parent) then
		s.Value = ServerStorage:FindFirstChild(name) or Instance.new("StringValue")
		s.Value.Name = name
		s.Value.Parent = ServerStorage
	end
	s.Value.Value = table.concat(s.Lines, "\n")
end

---------------------------------------------------------------- the defence at a wave's start
local function defenceOf(player)
	local out = { Turrets = 0, TTiers = {}, Dps = 0, Best = nil, BestDps = -1, Structs = 0, STiers = {}, MaxHealth = 0 }
	for _, obj in pairs(PlacementService:GetAll()) do
		if obj.Owner == player and not obj.Dead and obj.Item then
			out.MaxHealth += tonumber(obj.MaxHealth) or 0
			if obj.Category == "Turret" then
				out.Turrets += 1
				table.insert(out.TTiers, tierOf(obj.Item))
				local e = obj.Entry or {}
				local ok, st = pcall(ItemStats.Compute, obj.Item, e.Mutation, e.Trait)
				local dps = (ok and type(st) == "table") and (tonumber(st.Damage) or 0) * (tonumber(st.FireRate) or 0) or 0
				out.Dps += dps
				if dps > out.BestDps then
					out.BestDps = dps
					out.Best = (e.Mutation and (e.Mutation .. " ") or "") .. tostring(obj.Item.Id)
				end
			else
				out.Structs += 1
				table.insert(out.STiers, tierOf(obj.Item))
			end
		end
	end
	return out
end

---------------------------------------------------------------- rows
local function adminFlags(player)
	local f = {}
	if player:GetAttribute("AdminGod") == true then table.insert(f, "god") end
	local okInf, inf = pcall(Wallet.IsInfinite, player)
	if okInf and inf then table.insert(f, "inf") end
	local d = DataService:GetData(player)
	if d and d.AdminBackup ~= nil then table.insert(f, "prog") end
	local used = run and run.Used[player]
	if used then
		local names = {}
		for name in pairs(used) do table.insert(names, name) end
		table.sort(names)
		for _, name in ipairs(names) do table.insert(f, name) end
	end
	return table.concat(f, "+")
end

-- Coins made and items rolled this run so far (Run Stats)
local function statsOf(player)
	local ok, s = pcall(RunStatsService.Get, RunStatsService, player)
	if ok and type(s) == "table" then
		return tonumber(s.Coins) or 0, tonumber(s.Rolls) or 0
	end
	return 0, 0
end

-- a player's row from now on (the counters since the previous one)
local function openRow(player)
	local coins, rolls = statsOf(player)
	rows[player] = {
		CoinsBase = coins, RollsBase = rolls, Best = 0,
		Close = math.huge, Near = setmetatable({}, { __mode = "k" }), NearN = 0, Taken = 0, HpMin = 1, Deaths = 0,
		SHits = 0, SDmg = 0, LostT = 0, LostS = 0,
	}
	return rows[player]
end

local function number(player)
	if not run.Index[player] then
		run.Count += 1
		run.Index[player] = run.Count
	end
	return run.Index[player]
end

-- the wave starts: its numbers, and each player's Luck and defence then
local function startWave()
	if not run then return end
	local now = os.clock()
	wave = {
		No = tonumber(RunState:GetAttribute("Wave")) or 0, At = now, Minutes = (now - run.Clock) / 60,
		Boss = false, Spawned = 0, Killed = 0, LastSpawn = nil, Peak = 0, HpSum = 0, HpN = 0,
		Lives = {}, OneHit = 0, Hits = 0, BossS = nil, EndedAt = nil, Written = false,
		Players = 0, Coop = RunState:GetAttribute("IsCoop") == true,
		Twist = tostring(RunState:GetAttribute("Twist") or ""), Elites = 0, Extra = 0,
		PowersAt0 = MonsterPowers:Counts(), Powers = "", -- the power log when the wave started, what went off in it
		MHp = (EnemyService:AdminMults()), MDmg = select(2, EnemyService:AdminMults()), -- the admin MONSTERS sliders
		Night = 0, NightFrom = RunState:GetAttribute("IsNight") == true and now or nil, -- seconds at night so far (nightChanged)
		At0 = {}, -- [player] = { Luck, Rebirths, Die, Defence }
	}
	run.FirstWave = run.FirstWave or wave.No
	run.LastWave = wave.No
	for _, p in ipairs(Players:GetPlayers()) do
		local st = RunPlayerService:Get(p)
		if st then
			wave.Players += 1
			number(p)
			local okL, luck = pcall(LuckService.GetLuck, LuckService, p, st.LuckMult or 1)
			local d = DataService:GetData(p) or {}
			wave.At0[p] = {
				Luck = okL and luck or nil, Rebirths = tonumber(d.Rebirths) or 0, Die = tostring(d.EquippedDie or ""),
				Defence = defenceOf(p),
			}
			if not rows[p] then openRow(p) end
		end
	end
end

local function percentile(list, q)
	if #list == 0 then return nil end
	local sorted = table.clone(list)
	table.sort(sorted)
	return sorted[math.clamp(math.ceil(#sorted * q), 1, #sorted)]
end

-- the monster powers that went off since `at0` (MonsterPowers:Counts()): "Charge 12;Leap 4"
local function powersSince(at0)
	local now = MonsterPowers:Counts()
	local names = {}
	for name, n in pairs(now) do
		if n > (at0[name] or 0) then table.insert(names, name) end
	end
	table.sort(names)
	local parts = {}
	for _, name in ipairs(names) do table.insert(parts, name .. " " .. (now[name] - (at0[name] or 0))) end
	return table.concat(parts, ";")
end

-- night began or ended (RunState IsNight): the wave in progress counts its seconds at night
local function nightChanged()
	if not wave or wave.EndedAt then return end
	local now = os.clock()
	if RunState:GetAttribute("IsNight") == true then
		wave.NightFrom = wave.NightFrom or now
	elseif wave.NightFrom then
		wave.Night += now - wave.NightFrom
		wave.NightFrom = nil
	end
end

-- the wave is over: stop counting (its rows are written a moment later, writeRows)
local function closeWave()
	if not (run and wave) or wave.EndedAt then return nil end
	wave.EndedAt = os.clock()
	if wave.NightFrom then
		wave.Night += wave.EndedAt - wave.NightFrom
		wave.NightFrom = nil
	end
	wave.Powers = powersSince(wave.PowersAt0 or {})
	wave.MHpEnd, wave.MDmgEnd = EnemyService:AdminMults() -- (the sliders when it ended: a change during the wave)
	local clock = WaveClock:Last() -- (RunManager stops the clock just before the wave closes)
	wave.ClockLeft, wave.TimeUp = clock.Left, clock.TimeUp == true
	return wave
end

-- every player's row of a closed wave, to the Output and ServerStorage.PlayLog
local function writeRows(w)
	if not (run and w) or w.Written then return end
	w.Written = true
	local lives = w.Lives
	local life = nil
	if #lives > 0 then
		local sum = 0
		for _, x in ipairs(lives) do sum += x end
		life = sum / #lives
	end
	local life90 = percentile(lives, 0.9)
	local span = w.EndedAt - w.At
	local night = span > 0 and math.clamp((w.Night or 0) / span, 0, 1) or 0 -- the share of the wave at night
	local nightPct = math.floor(night * 100 + 0.5)
	local ended = (run.Ended and run.LastWave == w.No) and tostring(run.Result or "") or ""
	local order = {}
	for p in pairs(w.At0) do table.insert(order, p) end
	table.sort(order, function(a, b) return (run.Index[a] or 0) < (run.Index[b] or 0) end)
	for _, p in ipairs(order) do
		local a = w.At0[p]
		local r = rows[p]
		if r then -- nil: the player left
			local def = a.Defence
			local coins, rolls = statsOf(p)
			local okReal, real = pcall(Wallet.Real, p)
			local fields = {
				num(run.No), num(run.Index[p] or 0), fixed(w.Minutes, 2),
				worldName(), num(w.No), w.Boss and "1" or "0", num(w.Players), w.Coop and "1" or "0", adminFlags(p),
				num(a.Luck), num(a.Rebirths), a.Die,
				num(w.Spawned), num(w.Killed), w.HpN > 0 and num(w.HpSum / w.HpN) or "",
				fixed(w.EndedAt - w.At, 1), w.LastSpawn and fixed(w.LastSpawn - w.At, 1) or "", num(w.Peak),
				life and fixed(life, 2) or "", life90 and fixed(life90, 2) or "",
				w.Killed > 0 and fixed(w.OneHit / w.Killed, 3) or "",
				w.Killed > 0 and fixed(w.Hits / w.Killed, 2) or "",
				w.BossS and fixed(w.BossS, 1) or "",
				r.Close < math.huge and fixed(r.Close, 1) or "", num(r.NearN), fixed(r.Taken, 3), fixed(r.HpMin, 3),
				num(r.Deaths),
				num(def.Turrets), '"' .. table.concat(def.TTiers, ",") .. '"', num(def.Dps), tostring(def.Best or ""),
				num(def.Structs), '"' .. table.concat(def.STiers, ",") .. '"',
				num(r.SHits), def.MaxHealth > 0 and fixed(r.SDmg / def.MaxHealth, 3) or "", num(r.LostT), num(r.LostS),
				num(math.max(0, coins - r.CoinsBase)), okReal and num(real) or "", num(math.max(0, rolls - r.RollsBase)),
				r.Best > 0 and num(r.Best) or "", ended,
				w.Twist, num(w.Elites), num(w.Extra), '"' .. w.Powers .. '"',
				fixed(w.MHp or 1, 2), fixed(w.MDmg or 1, 2), fixed(w.MHpEnd or w.MHp or 1, 2), fixed(w.MDmgEnd or w.MDmg or 1, 2),
				fixed(night, 2),
				w.ClockLeft and fixed(w.ClockLeft, 1) or "", w.TimeUp and "1" or "0",
				r.Gamble or "",
			}
			local csv = table.concat(fields, ",")
			local clockText = w.TimeUp and " · the wave clock ran out"
				or (w.ClockLeft and (" · %d:%02d left on the clock"):format(math.floor(w.ClockLeft) // 60, math.floor(w.ClockLeft) % 60))
				or ""
			emit("PlayLog", HEADER, csv)
			print("PLAYLOG," .. csv)
			if CFG.Readable ~= false then
				local killedText = w.Killed >= w.Spawned and "all dead" or (w.Killed .. " killed")
				print(("[PlayLog] run %d p%d · %s wave %d%s: %d monsters, %s in %.1f s%s · they lived %s s (90%%: %s s),"
					.. " %s died to the first hit · closest %s, %d came within %s studs · you took %s%% of your health%s"
					.. " · %s · Luck %s%s"):format(
					run.No, run.Index[p] or 0, worldName(), w.No, w.Boss and " (boss)" or "", w.Spawned, killedText,
					w.EndedAt - w.At, nightPct > 0 and (" · " .. nightPct .. "% at night") or "",
					life and fixed(life, 1) or "-", life90 and fixed(life90, 1) or "-",
					w.Killed > 0 and (math.floor(w.OneHit / w.Killed * 100 + 0.5) .. "%") or "-",
					r.Close < math.huge and (fixed(r.Close, 0) .. " studs") or "-", r.NearN, tostring(CFG.NearRadius or 12),
					fixed(r.Taken * 100, 0), r.Deaths > 0 and (", died " .. r.Deaths .. "x") or "",
					def.Turrets == 0 and "no turrets" or ("%d turret%s (%s) %s DPS"):format(def.Turrets,
						def.Turrets == 1 and "" or "s", table.concat(def.TTiers, ","), short(def.Dps)),
					a.Luck and short(a.Luck) or "?",
					clockText .. (ended ~= "" and (" · run ended: " .. ended) or "")))
				local hEnd, dEnd = w.MHpEnd or w.MHp or 1, w.MDmgEnd or w.MDmg or 1
				if (w.MHp or 1) ~= 1 or (w.MDmg or 1) ~= 1 or hEnd ~= 1 or dEnd ~= 1 then
					local changed = (hEnd ~= (w.MHp or 1) or dEnd ~= (w.MDmg or 1))
						and (", changed to health x%g, damage x%g during it"):format(hEnd, dEnd) or ""
					print(("[PlayLog] run %d p%d · wave %d played with the admin MONSTERS sliders: health x%g, damage x%g%s"):format(
						run.No, run.Index[p] or 0, w.No, w.MHp or 1, w.MDmg or 1, changed))
				end
				if w.Twist ~= "" or w.Elites > 0 or w.Extra > 0 or w.Powers ~= "" then
					print(("[PlayLog] run %d p%d · wave %d monsters: %s%d elite%s, %d more made by powers%s"):format(
						run.No, run.Index[p] or 0, w.No, w.Twist ~= "" and ("twist " .. w.Twist .. ", ") or "", w.Elites,
						w.Elites == 1 and "" or "s", w.Extra, w.Powers ~= "" and (" · powers " .. w.Powers) or ""))
				end
			end
			openRow(p)
		end
	end
end

local function startRun()
	if run and not run.Ended then
		run.Ended, run.Result = true, "Replaced"
		writeRows(closeWave())
	end
	runNo += 1
	run = {
		No = runNo, Clock = os.clock(), Server = workspace:GetServerTimeNow(), Index = {}, Count = 0, Ended = false,
		Result = nil, FirstWave = nil, LastWave = nil, Used = {},
	}
	wave = nil
	table.clear(rows)
	for _, p in ipairs(Players:GetPlayers()) do
		number(p)
		openRow(p)
		-- an admin action just before the start (START in the admin panel's PLAY tab) belongs to this run
		local acted = tonumber(p:GetAttribute("AdminActedAt"))
		local name = p:GetAttribute("AdminLastAction")
		if acted and type(name) == "string" and acted >= run.Server - 15 then
			run.Used[p] = { [name] = true }
		end
		-- the MONSTERS sliders set in the lobby (any time before the start) count for the whole run too
		local mh, md = EnemyService:AdminMults()
		if mh ~= 1 or md ~= 1 then
			run.Used[p] = run.Used[p] or {}
			run.Used[p].MonsterStrength = true
		end
	end
	print(("[PlayLog] run %d started in %s: one line a wave follows (the rows also go to ServerStorage.PlayLog)"):format(
		runNo, worldName()))
end

local function endRun(result)
	if not run or run.Ended then return end
	run.Ended, run.Result = true, result
	local w = closeWave() or (wave and not wave.Written and wave) or nil
	writeRows(w)
	local minutes = (os.clock() - run.Clock) / 60
	local flags = {}
	for p in pairs(run.Index) do
		if p.Parent then
			local f = adminFlags(p)
			if f ~= "" then table.insert(flags, "p" .. run.Index[p] .. ":" .. f) end
		end
	end
	local line = table.concat({ num(run.No), worldName(), num(run.Count), RunState:GetAttribute("IsCoop") and "1" or "0",
		num(run.FirstWave), num(run.LastWave), tostring(result), fixed(minutes, 2), table.concat(flags, " ") }, ",")
	emit("PlayLogRuns", RUN_HEADER, line)
	print("PLAYLOG_RUN," .. line)
	print(("[PlayLog] run %d ended (%s) in %s at wave %s after %.1f min"):format(run.No, tostring(result), worldName(),
		tostring(run.LastWave or 0), minutes))
end

---------------------------------------------------------------- hooks
local function wrap(t, name, make)
	local orig = t[name]
	if type(orig) ~= "function" then
		warn("[PlayLog] can't watch " .. name)
		return
	end
	t[name] = make(orig)
end

local function safe(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then warn("[PlayLog] " .. tostring(err)) end
end

local function hook()
	-- a run starts: Run Stats start from zero then (RunManager:StartRun calls Reset once)
	wrap(RunStatsService, "Reset", function(orig)
		return function(self, ...)
			local out = table.pack(orig(self, ...))
			safe(startRun)
			return table.unpack(out, 1, out.n)
		end
	end)
	-- the best pull since the previous row
	wrap(RunStatsService, "Pulled", function(orig)
		return function(self, player, itemId, mutation, twin, ...)
			local out = table.pack(orig(self, player, itemId, mutation, twin, ...))
			local r = rows[player]
			if r then
				pcall(function()
					for _, id in ipairs({ itemId, type(twin) == "table" and twin.ItemId or false }) do
						local item = type(id) == "string" and ItemCatalog.Get(id)
						local n = item and tonumber(item.Chance) or 0
						if n > r.Best then r.Best = n end
					end
				end)
			end
			return table.unpack(out, 1, out.n)
		end
	end)
	-- monsters: spawned (when, how strong) ...
	wrap(EnemyService, "Spawn", function(orig)
		return function(self, enemy, ...)
			local state = orig(self, enemy, ...)
			if wave and not wave.EndedAt and type(state) == "table" then
				local now = os.clock()
				local boss = state.Data and state.Data.IsBoss == true
				if state.Extra ~= nil then
					wave.Extra += 1 -- a split copy, a summoned minion or an admin spawn: not the wave's own
				else
					monsters[state] = { At = now, Hits = 0, Boss = boss }
					wave.Spawned += 1
					wave.LastSpawn = now
					if boss then
						wave.Boss = true
					elseif state.Elite then
						wave.Elites += 1
					else
						wave.HpSum += tonumber(state.MaxHealth) or 0
						wave.HpN += 1
					end
				end
			end
			return state
		end
	end)
	-- ... hit (how often) and killed (how fast)
	wrap(EnemyService, "Damage", function(orig)
		return function(self, state, amount, source, ...)
			local m = type(state) == "table" and monsters[state]
			local alive = m and EnemyService:IsAlive(state) and (tonumber(amount) or 0) > 0 -- burrowed ones too
			local killed = orig(self, state, amount, source, ...)
			if alive then
				m.Hits += 1
				if killed then
					monsters[state] = nil
					if wave and not wave.EndedAt then
						local life = os.clock() - m.At
						wave.Killed += 1
						wave.Hits += m.Hits
						if m.Hits == 1 then wave.OneHit += 1 end
						table.insert(wave.Lives, life)
						if m.Boss then wave.BossS = math.max(wave.BossS or 0, life) end
					end
				end
			end
			return killed
		end
	end)
	-- your turrets and structures: hits, damage, losses
	wrap(PlacementService, "Damage", function(orig)
		return function(self, obj, amount, src, ...)
			local r = type(obj) == "table" and obj.Owner and rows[obj.Owner]
			local mine = r and wave and not wave.EndedAt and not obj.Dead and (tonumber(amount) or 0) > 0
			local before = mine and (tonumber(obj.Health) or 0) or 0
			local out = table.pack(orig(self, obj, amount, src, ...))
			if mine then
				r.SDmg += math.min(amount, math.max(before, 0))
				if type(src) == "table" and src.StructureDamage ~= nil then r.SHits += 1 end
				if obj.Dead then
					if obj.Category == "Turret" then r.LostT += 1 else r.LostS += 1 end
				end
			end
			return table.unpack(out, 1, out.n)
		end
	end)
end

-- your health (damage taken, lowest, deaths) and admin actions
local function watchPlayer(player)
	local function onChar(char)
		local hum = char:WaitForChild("Humanoid", 10)
		if not hum then return end
		local last = hum.Health
		hum.HealthChanged:Connect(function(h)
			local r = rows[player]
			if r and wave and not wave.EndedAt and wave.At0[player] and hum.MaxHealth > 0 then
				if h < last then r.Taken += (last - math.max(h, 0)) / hum.MaxHealth end
				r.HpMin = math.min(r.HpMin, math.max(h, 0) / hum.MaxHealth)
			end
			last = h
		end)
		hum.Died:Connect(function()
			local r = rows[player]
			if r and wave and not wave.EndedAt and wave.At0[player] then
				r.Deaths += 1
				r.HpMin = 0
			end
		end)
	end
	if player.Character then task.spawn(onChar, player.Character) end
	player.CharacterAdded:Connect(onChar)
	player:GetAttributeChangedSignal("AdminActedAt"):Connect(function()
		local name = player:GetAttribute("AdminLastAction")
		if run and not run.Ended and type(name) == "string" then
			run.Used[player] = run.Used[player] or {}
			run.Used[player][name] = true
		end
	end)
end

-- where the monsters are, a few times a second while a wave runs
local function sample()
	if not wave or wave.EndedAt then return end
	local n = EnemyService:Count()
	if n > wave.Peak then wave.Peak = n end
	local list = EnemyService:GetEnemies()
	local nearR = CFG.NearRadius or 12
	for p in pairs(wave.At0) do
		local r = rows[p]
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if r and hum and hrp and hum.Health > 0 then
			local me = hrp.Position
			for _, s in pairs(list) do
				local pos = s.Ground or s.Position
				if typeof(pos) == "Vector3" then
					local d = flat(pos, me)
					if d < r.Close then r.Close = d end
					if d <= nearR and not r.Near[s] then
						r.Near[s] = true
						r.NearN += 1
					end
				end
			end
		end
	end
end

function PlayLog:Init()
	local studio = RunService:IsStudio()
	if not ((studio and CFG.Studio ~= false) or (not studio and CFG.Live == true)) then return end
	hook()
	for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(function(p)
		rows[p] = nil
	end)
	RunState:GetAttributeChangedSignal("WaveLive"):Connect(function()
		if RunState:GetAttribute("WaveLive") then
			safe(startWave)
		else
			local w = closeWave()
			if w then task.delay(WRITE_DELAY, safe, writeRows, w) end
		end
	end)
	RunState:GetAttributeChangedSignal("IsNight"):Connect(function() safe(nightChanged) end)
	-- the wave gamble (Services.WaveGamble): the press marks the open rows, the wave's end says how it went (RunManager
	-- settles the jump just before the wave closes, and the rows are written a moment later)
	RunState:GetAttributeChangedSignal("GambleAt"):Connect(function()
		local mark = GAMBLE_MARKS[tostring(RunState:GetAttribute("GambleStep"))]
		if not mark then return end
		for _, r in pairs(rows) do r.Gamble = mark end
	end)
	RunState:GetAttributeChangedSignal("State"):Connect(function()
		local st = RunState:GetAttribute("State")
		if ENDS[st] then safe(endRun, st) end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= (CFG.Sample or 0.25) then
			acc = 0
			safe(sample)
		end
	end)
	-- a run already going (a service started one before this one loaded)
	local st = RunState:GetAttribute("State")
	if st and not ENDS[st] then
		safe(startRun)
		if RunState:GetAttribute("WaveLive") then safe(startWave) end
	end
	print("PLAYLOG_HEADER," .. HEADER)
end

return PlayLog
