-- Admin (D32, user request 2026-12-17): the admin panel's settings. "for the sake of testing, give me a button to press
-- for admina ccess that lets me have finitite gold, use any turret i want/only use turrets i roll at a certain upgrade
-- level, play whatever level i desire, etc. also let me set my gold to whatever amount fo gold i wouldve earned by that
-- level."
-- Who is an admin (Services.AdminAuth): everyone in a Studio playtest; in a live server the game's owner (the user who
-- owns the game, or members of the owning group at GroupRank or above) and the user ids in UserIds. The server checks
-- every request (Services.AdminService); clients only show the ADMIN button to admins (player attribute IsAdmin).
-- Client: Controllers.AdminController. Coins a run pays by a wave: Util.CoinsByWave.
local rgb = Color3.fromRGB

return {
	UserIds = {
		-- extra admins in live servers (Roblox user ids), e.g. 12345678,
	},
	GroupRank = 255, -- a group-owned game: members of the owning group at this rank or above are admins
	Studio = true, -- everyone in a Studio playtest is an admin

	-- Infinite Coins: while it is on, the Coins attribute holds this number (every Coins label writes "∞", every price
	-- check passes) and spending never takes anything. The real balance stays saved underneath (kills still add to it)
	-- and shows again when it is switched off.
	InfiniteCoins = 1e300,
	MaxCoins = 1e30, -- the most SET COINS / ADD take
	QuickAdd = { 1e3, 1e6, 1e9, 1e12, 1e15 },
	MaxRebirths = 50,
	MaxGive = 10, -- items one GIVE puts in the bag at most
	RateSeconds = 0.12, -- per admin, between requests (a slider drag sends a few)

	-- Before the first admin change to your progress (Coins, upgrades, dice, rebirths, worlds) the panel keeps a copy of
	-- it in the save (profile AdminBackup); RESTORE MY PROGRESS puts it back. Saved, so it survives a rejoin.
	Backup = true,

	-- look (UIKit tokens elsewhere): the window header and the HUD button
	Color = rgb(226, 58, 72), Deep = rgb(110, 16, 26),
	Button = { Width = 104, Height = 34, Gap = 8, FallbackY = 0.62 }, -- the ADMIN pill under the left tile rail
	Window = { Width = 800, Height = 560, PhoneWidth = 0.98, PhoneHeight = 0.96 },
	Tabs = {
		{ Id = "Coins", Text = "Coins", Icon = "Coin" },
		{ Id = "Items", Text = "Items", Icon = "Turret" },
		{ Id = "Progress", Text = "Progress", Icon = "Upgrades" },
		{ Id = "Play", Text = "Play", Icon = "Play" },
		{ Id = "Monsters", Text = "Monsters", Icon = "Boss" },
		{ Id = "Tools", Text = "Tools", Icon = "Settings" },
	},
	-- MONSTERS (user request 2026-12-18, "i should get a slider for monster damage and health, whatever i set it to
	-- should be the new strenght for that round in admin. i'll prompt the terminal when i want it to be applied and
	-- saved."): multipliers on every monster's health and on every hit it lands, from the monsters alive now on
	-- (EnemyService:SetAdminMults). They last until changed or the server closes and are never saved; the Output and
	-- the play log (m_hp, m_dmg) record them with the world and wave, for the terminal to put into the game's numbers.
	-- Steps: the slider's stops (x1 in the middle); Chips: quick picks; Min / Max: what a typed value is held to.
	MonsterStrength = {
		Steps = { 0.1, 0.15, 0.2, 0.25, 0.33, 0.5, 0.67, 0.75, 1, 1.25, 1.5, 2, 2.5, 3, 4, 5, 6, 8, 10, 15, 20 },
		Chips = { 0.5, 1, 2, 3, 5, 10 },
		Min = 0.05, Max = 50,
		SliderWidth = 330,
	},
	WaveChips = { 1, 10, 25, 50, 75, 82, 90, 99, 100 }, -- quick picks beside the wave steppers
	LevelChips = { 0, 1, 2, 3, 5, 8, 10 }, -- quick picks for "every upgrade branch to level n"
	ItemRows = 60, -- items listed at once in ITEMS (search or filter for the rest)

	-- TOOLS "Monsters" (monster variety, docs/design-review/monster-variety/): monsters spawn in a row this far in front
	-- of you, this far apart, and hunt you at once. A monster that heals or shields comes with this many of the act.
	MonsterSpawn = { Distance = 30, Gap = 6, Company = { Heal = 4, Ward = 4 } },

	-- TOOLS: the Studio debug buttons (RunManager's DEBUG actions), now in live servers too. { label, action, arg }.
	-- Actions that touch players (coins, items, structures, hurting) touch only the admin who pressed them.
	Tools = {
		{ Title = "Run", List = {
			{ "Kill all", "KillAll" }, { "+1 wave", "SkipWaves", 1 }, { "+5 waves", "SkipWaves", 5 },
			{ "Next boss", "SkipToBoss" }, { "Toggle night", "ToggleNight" }, { "First Round Buff 3", "FirstRoundBuff", 3 },
			{ "Run stats (Output)", "RunStats" }, { "Roll log (Output)", "RollLog" },
			-- the wave clock (GameConfig.Run.WaveClock, 2026-12-19): off / on for this server (nothing saved), and the
			-- time left on a running one (0:35: the red glow 5 s later; 0:05: the time-out)
			{ "Wave clock on/off", "WaveClock" }, { "Clock to 0:35", "WaveClockLeft", 35 }, { "Clock to 0:05", "WaveClockLeft", 5 },
		} },
		{ Title = "You", List = {
			{ "Hurt me 25%", "HurtPlayers", 0.25 }, { "Kill me", "HurtPlayers", 1 }, { "Luck x1M", "LuckBoost", 1e6 },
			{ "Man nearest turret", "ManNearest" }, { "Man log", "ManLog", 30 }, { "Gold ring", "GoldRing" },
			{ "Nonstop Rolling pass", "TogglePass", "NonstopRolling" }, { "Collect All pass", "TogglePass", "CollectAll" },
			{ "Give meta", "GiveMeta" }, { "+5 rebirth points", "GiveRebirthPoints", 5 }, { "Daily day 7", "DailyDay", 7 },
		} },
		{ Title = "Rare pulls", List = {
			{ "Pull 1 in 1K", "ForcePull", 1e3 }, { "Pull 1 in 10K", "ForcePull", 1e4 }, { "Pull 1 in 1M", "ForcePull", 1e6 },
			{ "Pull 1 in 1B", "ForcePull", 1e9 },
		} },
		-- the wave gamble (Services.WaveGamble, GameConfig.WaveGamble): end its 5-minute wait, or decide the wave you
		-- jumped to while it is being fought
		{ Title = "Wave gamble", List = {
			{ "Gamble: ready now", "GambleReady" }, { "Gamble: lose this wave", "GambleLose" },
			{ "Gamble: beat this wave", "GambleBeat" },
		} },
		{ Title = "Potions", List = {
			{ "Potion drops 100%", "PotionChance" }, { "Drop Luck potion", "DropPotion", "Luck" },
			{ "Drop Speed potion", "DropPotion", "RollSpeed" },
		} },
		{ Title = "Structures", List = {
			{ "Break structure", "BreakStructure" }, { "Hit structure 30%", "HitStructure", 0.3 }, { "Stack kit", "StackKit" },
			{ "Stack report", "StackReport" }, { "Barracks kit", "BarracksKit" }, { "Soldier report", "SoldierReport" },
			{ "Soldier stress", "SoldierStress", 3 }, { "Clear soldiers", "ClearSoldiers" },
			-- turrets in the air (PlacementService:FloatingTurrets; the Output lists each one and what was done)
			{ "Floating turrets", "FloatingTurrets", "report" }, { "Drop floating turrets", "FloatingTurrets" },
			-- the new turrets that grow (Services.TurretActs): as if yours had stood through ten more waves
			{ "Turrets +10 waves old", "AgeTurrets", 10 },
		} },
		-- the castle rework's cube test (Services.CastleTest, Data.CastleParts.Test): parts made of cubes that crumble
		-- and build back up, with the frame time in the Output once a second while it runs
		{ Title = "Cube test", List = {
			{ "Cube test: 60 parts", "CubeTest", "Ring" }, { "Cube test: one wall", "CubeTest", "One" },
			{ "Cube test: rooms to walk in", "CubeTest", "Rooms" }, { "Cube test: baked / merged / boxes", "CubeTest", "Merged" },
			{ "Cube test: clear", "CubeTest", "Clear" },
		} },
		-- the castle's rules (Services.CastleService, only with GameConfig.Castle.On): a whole castle in the middle of the
		-- map, part by part, in a break; what stands and how the monsters' ways are doing goes to the Output
		{ Title = "Castle", List = {
			{ "Castle: ring", "Castle", "Ring" }, { "Castle: eight sides", "Castle", "Star" }, { "Castle: summit", "Castle", "Summit" },
			{ "Castle: take down", "Castle", "Clear" }, { "Castle report (Output)", "Castle", "Report" },
		} },
		{ Title = "Hit stop", List = {
			{ "Hit stop log", "WatchHitReact", "3" }, { "Hit stop poke", "WatchHitReact", "3 poke" },
			{ "Hit stop boss", "WatchHitReact", "4 poke boss" },
		} },
		-- monster variety: the next / previous monster (this world's first; its id and powers go to the Output), one of
		-- each power, and the power log ("[MonsterPowers] Charge 12, Leap 4, ...")
		{ Title = "Monsters", List = {
			{ "Next monster", "SpawnMonster", 1 }, { "Previous monster", "SpawnMonster", -1 },
			{ "Same monster again", "SpawnMonster", 0 }, { "Power log (Output)", "PowerLog" },
			{ "Charge monster", "PowerMonster", "Charge" }, { "Leap monster", "PowerMonster", "Leap" },
			{ "Burrow monster", "PowerMonster", "Burrow" }, { "Explode monster", "PowerMonster", "Explode" },
			{ "Ranged monster", "PowerMonster", "Ranged" }, { "Heal monster", "PowerMonster", "Heal" },
			{ "Ward monster", "PowerMonster", "Ward" }, { "Shielded monster", "PowerMonster", "Shielded" },
			{ "Tank monster", "PowerMonster", "Tank" }, { "Split monster", "PowerMonster", "Split" },
			{ "Swarm pack", "PowerMonster", "Swarm" }, { "Summon boss", "PowerMonster", "Summon" },
			{ "Slam boss", "PowerMonster", "Slam" }, { "Enrage boss", "PowerMonster", "Enrage" },
		} },
		-- the next wave that isn't a boss wave gets a twist (Data.WaveTwists), and elites (Data.Elites) of this act
		{ Title = "Twists and elites", List = {
			{ "Twist: Stampede", "ForceTwist", "Stampede" }, { "Twist: Swarm", "ForceTwist", "Swarm" },
			{ "Twist: Siege", "ForceTwist", "Siege" }, { "Twist: Brutes", "ForceTwist", "Brutes" },
			{ "Twist: Elites", "ForceTwist", "Elites" }, { "No twist", "ForceTwist", "None" },
			{ "Elite: Swift", "SpawnElite", "Swift" }, { "Elite: Armored", "SpawnElite", "Armored" },
			{ "Elite: Regenerating", "SpawnElite", "Regenerating" }, { "Elite: Explosive", "SpawnElite", "Explosive" },
		} },
	},
}
