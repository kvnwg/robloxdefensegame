-- MonsterFx: what monster powers look and sound like on the client (user request 2026-12-18, "also i need more monster
-- variance, playing against the same monsters for 100 rounds is so boring"; plan and contract in
-- docs/design-review/monster-variety/). Drawn by Controllers.MonsterFxController and its parts in Controllers.MonsterFx
-- (Kit: pools and budgets, Shots: monster projectiles, Bursts: one-off events), from the model attributes and the
-- Remotes.MonsterFx events that Services.MonsterPowers sends. What each power does is in Data.MonsterPowers; this file
-- is only colours, sizes, timings and budgets.
-- Units: seconds, studs. "x scale" = times the monster's Scale attribute. Transparency 0 = solid, 1 = invisible.
-- Sounds are Data.Audio.Sfx names. With Settings > Performance (player attribute LowFx) the Low numbers are used.
local MonsterFx = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

---------------------------------------------------------------- budgets
MonsterFx.BossScale = 2.8 -- an event's Z (the monster's Scale) at least this is a boss: the bigger landing, eruption
-- and dive (regular monsters top out near 2.6: a Size 1.6 brute, elite and in a BRUTES wave)
MonsterFx.EventRadius = 200 -- one-off bursts (slams, blasts, eruptions) draw this close to the camera; marks that stay
-- on a monster (bubbles, rings, trails) use Data.MonsterPowers.ShowRadius
MonsterFx.ViewMargin = 25 -- degrees past the edge of the view a small burst still draws
MonsterFx.Budget = {
	Bursts = 12, LowBursts = 5, -- new one-off bursts a frame (dust puffs, splats, pops); telegraphs never wait
	Chunks = 70, LowChunks = 24, -- flying chunks of dirt / rock alive at once
	Rings = 64, -- ground rings and discs (pool)
	Pops = 32, -- "+" signs, glints (pool)
	Lights = 6, LowLights = 0, -- PointLights on monsters (elites, fuses, charging eyes, an enraged boss)
	EmitterColors = 28, -- particle emitters kept per look and colour
	Mounds = 90, LowMounds = 36, -- burrow trail mounds alive at once
}

---------------------------------------------------------------- per world (RunState WorldOrder -> Data.Worlds)
-- Dirt / DirtMaterial: chunks and burrow mounds. Dust: puffs. Ward: shield bubbles and pulses (always a cool blue, a
-- tint per world, so a shield reads as a shield everywhere). Summon: the circle a boss calls minions from. Goo: a split's
-- splash when the splitting monster can't be found.
MonsterFx.World = {
	Default = { Dirt = rgb(124, 96, 66), DirtMaterial = "Ground", Dust = rgb(214, 198, 160), Ward = rgb(110, 215, 255), Summon = rgb(255, 206, 92), Goo = rgb(150, 230, 90) },
	Grasslands = { Dirt = rgb(124, 96, 66), DirtMaterial = "Ground", Dust = rgb(214, 198, 160), Ward = rgb(110, 215, 255), Summon = rgb(255, 206, 92), Goo = rgb(150, 230, 90) },
	Desert = { Dirt = rgb(214, 170, 114), DirtMaterial = "Sand", Dust = rgb(238, 214, 166), Ward = rgb(90, 230, 210), Summon = rgb(255, 186, 70), Goo = rgb(226, 182, 112) },
	Snow = { Dirt = rgb(228, 236, 252), DirtMaterial = "Snow", Dust = rgb(244, 248, 255), Ward = rgb(170, 232, 255), Summon = rgb(140, 205, 255), Goo = rgb(150, 210, 255) },
	Swamp = { Dirt = rgb(98, 86, 62), DirtMaterial = "Mud", Dust = rgb(156, 150, 114), Ward = rgb(150, 170, 255), Summon = rgb(185, 125, 255), Goo = rgb(130, 200, 70) },
	Volcano = { Dirt = rgb(72, 62, 62), DirtMaterial = "Basalt", Dust = rgb(136, 122, 116), Ward = rgb(110, 190, 255), Summon = rgb(255, 110, 50), Goo = rgb(255, 120, 40) },
}

---------------------------------------------------------------- Slam (boss ground slam; attributes SlamAt, SlamPos, SlamRadius, SlamSeconds)
-- While it winds up: a dark disc under the circle (so red reads on snow and sand), a solid red edge at the full
-- radius, and a red fill that grows from the middle to the edge as the time runs out, with a bright rim on the fill.
-- The last Blink seconds the edge flashes white. Then the Slam event: shockwave rings, dust, flying rock, cracks,
-- a boom and a shake.
MonsterFx.Slam = {
	Under = rgb(24, 8, 8), UnderTransparency = 0.7,
	Edge = rgb(255, 64, 48), EdgeWidth = 0.7, EdgeTransparency = 0.05,
	Fill = rgb(255, 40, 30), FillFrom = 0.82, FillTo = 0.5, -- fill transparency at the start and at the end
	Rim = rgb(255, 196, 130), RimWidth = 0.5, RimTransparency = 0.15,
	Blink = 0.3, BlinkColor = rgb(255, 255, 255), BlinkHz = 12,
	Rise = "SlamRise", -- sound when the telegraph starts: a riser sped up so its hard stop meets the landing
	RiseLength = 4, -- seconds of the Rise sound at normal speed (Data.Audio SlamRise)
	Land = {
		Seconds = 0.42, Fade = 0.3, From = 0.2, To = 1.15, -- the shockwave grows from From to To x the radius
		Rings = {
			{ Delay = 0, Width = 2.8, Color = rgb(255, 120, 80), T = 0.05 },
			{ Delay = 0.07, Width = 1.1, Color = rgb(255, 236, 204), T = 0.25 },
			{ Delay = 0, Width = nil, Color = rgb(255, 150, 110), T = 0.8 }, -- the push of air (a disc)
		},
		Dust = 22, Chunks = 9, ChunkSpeed = 26,
		Cracks = 7, CrackSeconds = 1.8, CrackColor = rgb(30, 22, 20), CrackWidth = 0.55,
		Shake = { Intensity = 0.9, Seconds = 0.45, Range = 3 }, -- Range x the slam radius (at least 60)
		Sound = "SlamBoom", Crack = "Break", -- the boom, and rock cracking under it
	},
	-- the boss's body (EnemyAnimController Body joint): rears up and back over the first Up share of the telegraph
	-- (Back radians, Lift / Shift studs x scale up / back), then strikes forward faster and faster, landing as the slam
	-- lands (Forward radians, Drop studs x scale down), and recovers over Recover seconds
	Pose = { Up = 0.72, Lift = 0.2, Shift = 0.12, Back = 0.32, Drop = 0.08, Forward = 0.34, Recover = 0.4 },
}

---------------------------------------------------------------- Charge (attributes ChargeAt, ChargeWindup, ChargeDash, ChargeDir)
-- Wind-up: it rears back and paws (dust kicked back), a red glint flashes at its head with a growl, a red light
-- glows on its face. A boss, or a charge whose line passes near you, also lays a red lane on the ground showing where
-- it will run. Dash: it leans in, dust streams off its feet and a pale streak trails it. Impact event: dust, flying
-- chunks, a thud and a small shake.
MonsterFx.Charge = {
	Glint = { Color = rgb(255, 64, 44), Core = rgb(255, 240, 225), Size = 2.4, Seconds = 0.5 }, -- Size x scale^0.5
	EyeLight = { Color = rgb(255, 50, 30), Range = 9, Brightness = 3 },
	Paw = { Every = 0.16, Dust = 3 },
	Lane = {
		Color = rgb(255, 56, 40), From = 0.9, To = 0.55, -- transparency over the wind-up
		Width = 2.2, -- x the monster's Radius attribute
		MaxLength = 60, NearPlayer = 14, Max = 4,
	},
	Dash = { Dust = 28, StreakColor = rgb(255, 255, 255), StreakTransparency = 0.5, StreakLife = 0.22 },
	Impact = { Dust = 12, Chunks = 4, ChunkSpeed = 18, Shake = { Intensity = 0.35, Seconds = 0.25, Range = 50 }, Sound = "ChargeImpact" },
	Sound = "ChargeSnort",
	-- the body: rears back (Rear radians, Back studs x scale) and revs (Paw studs x scale), snaps forward in the last
	-- Snap share of the wind-up, then dashes low (Low studs x scale) and leaning in (Lean radians)
	Pose = { Rear = 0.36, Back = 0.2, Paw = 0.05, Snap = 0.15, Lean = 0.3, Low = 0.08, Recover = 0.3 },
}

---------------------------------------------------------------- Leap (attributes LeapAt, LeapSeconds; Land event)
MonsterFx.Leap = {
	TakeoffDust = 8, LandDust = 12,
	Boss = { Chunks = 6, ChunkSpeed = 20, Ring = rgb(255, 130, 80), Shake = { Intensity = 0.55, Seconds = 0.3, Range = 70 } },
	-- in the air nose up (Up radians) turning nose down (Down) for the landing; then a squash (Squash studs x scale)
	Pose = { Up = 0.42, Down = 0.34, Squash = 0.16, SquashSeconds = 0.24 },
	Sound = "LeapWhoosh", LandSound = "LeapLand",
}

---------------------------------------------------------------- Explode (bombers: FuseAt, FuseSeconds; Explode and Pop events)
-- The fuse: a spark spits at the top of the bomber and blinks red / white, faster and faster, with a beep on each red;
-- a red circle on the ground shows the blast; the bomber shivers and crouches. The blast: the "Mine" explosion
-- (FxController.Splash) plus a fire ring, flying chunks and a scorch mark. Pop (killed before it blew): a fizzle.
MonsterFx.Fuse = {
	Spark = rgb(255, 232, 150), SparkSize = 0.6, SparkRate = 30,
	Blink = { A = rgb(255, 40, 30), B = rgb(255, 255, 255), From = 0.3, To = 0.06 }, -- seconds a blink lasts, start / end
	Light = { Range = 12, Brightness = 4 },
	Ring = { Color = rgb(255, 50, 40), Width = 0.55, Transparency = 0.2, Fill = 0.84 },
	Beep = "FuseBeep", BeepSpeedFrom = 1, BeepSpeedTo = 1.55,
	Hiss = "FuseHiss",
	Max = 12,
	Pose = { Shake = 0.07, Crouch = 0.1 }, -- it shivers (studs x scale) and crouches (studs x scale) as the fuse burns
}
MonsterFx.Blast = {
	Color = rgb(255, 140, 50), -- every blast: a bomber's and an Explosive elite's death blast (the event doesn't say which)
	Rings = {
		{ Delay = 0, Width = 2.2, Color = rgb(255, 170, 80), T = 0.05 },
		{ Delay = 0.06, Width = 0.9, Color = rgb(255, 240, 200), T = 0.3 },
	},
	Seconds = 0.35, Fade = 0.25,
	Chunks = 6, ChunkSpeed = 30, ChunkColor = rgb(48, 40, 36),
	Scorch = rgb(28, 20, 16), ScorchTransparency = 0.35, ScorchSeconds = 3,
	Sound = "Explosion",
	Pop = { Smoke = 8, Sparks = 6, Sound = "BombFizzle" },
}

---------------------------------------------------------------- Heal (Heal event: P, R, T)
-- A green ring runs out from the healer to its radius; sparkles rise off the healer; a green "+" rises over each monster
-- it healed (and over a Regenerating elite while it heals itself).
MonsterFx.Heal = {
	Color = rgb(110, 255, 140), Light = rgb(214, 255, 214),
	Seconds = 0.5, Fade = 0.3,
	Sparkles = 10,
	Plus = { Size = 1.4, Rise = 2.6, Seconds = 0.9, Stroke = rgb(14, 60, 24) },
	Sound = "HealPulse",
}

---------------------------------------------------------------- Ward (Ward event: P, R; attribute Ward 0..1 on each shielded monster)
-- A pulse in the world's Ward colour runs out from the warder. Every shielded monster wears a see-through bubble (one
-- part each, only the nearest MaxShown within the show radius): fuller shield = more solid. A hit on it flashes it
-- white (a crack); at 0 it swells and shatters into shards. An Armored elite's bubble is the elite's colour.
MonsterFx.Ward = {
	Pulse = { Seconds = 0.55, Fade = 0.3, Sparkles = 8 },
	Bubble = {
		Material = "ForceField", -- (Glass also works: see-through and shiny)
		Full = 0.05, Empty = 0.55, -- transparency with a full / almost empty shield
		Pad = 1.2, -- studs added round the monster
		-- A faint tinted ball inside the shimmer: ForceField only draws a thin rim, which got lost at phone distance on
		-- light ground (Studio check 2026-12-18). Transparency with a full shield; Fade x how much is used up is added,
		-- so it clears as the shield empties. Scale: its size x the bubble's. Fill = false: the shimmer alone.
		Fill = { Material = "Glass", Transparency = 0.76, Fade = 0.4, Scale = 0.94 },
		MaxShown = 32, LowMaxShown = 12,
		Crack = rgb(255, 255, 255), CrackSeconds = 0.14, CrackGap = 0.1, CrackShards = 3,
		ShatterSeconds = 0.2, ShatterGrow = 1.3, Shards = 14,
	},
	Sound = "WardPulse", CrackSound = "WardCrack", ShatterSound = "WardShatter",
}

---------------------------------------------------------------- Shielded (DamageFx flags 32 / 64, DamageNumbersController)
MonsterFx.Shield = {
	Number = rgb(130, 178, 240), -- flag 32: part of the hit was blocked by a front shield (steel blue)
	WardNumber = rgb(178, 242, 255), -- flag 64: the hit went into a Ward / Armored shield (pale cyan)
	Spark = rgb(150, 200, 255), Sparks = 6, MaxSparksPerFrame = 3,
	Sound = "ShieldBlock",
}

---------------------------------------------------------------- Ranged (Shot event: F, T, J kind, D seconds, S splash)
-- One look per projectile kind (Data.MonsterPowers Ranged.Projectile). Shape / Size / Material / Color: the part.
-- WorldColor: a colour per world instead of Color. Arc: height of the flight x its length (BossArc for lobbed boss
-- volleys, the shots with a splash). Trail: a ribbon (Width, Life, White = a white ribbon). Drip / Fire / Smoke /
-- Spores / Frost: particles while it flies. Hit: the burst where it lands (Splat = a disc left on the ground).
-- Launch / HitSound: Data.Audio.Sfx names.
MonsterFx.Shots = {
	Max = 60, LowMax = 30,
	BossArc = 0.32,
	Glob = {
		Shape = "Ball", Size = Vector3.new(1.1, 1.1, 1.1), Material = "SmoothPlastic", Color = rgb(150, 230, 90),
		WorldColor = { Grasslands = rgb(240, 120, 176), OceanIslands = rgb(122, 72, 176) },
		Arc = 0.22, Trail = { Width = 0.7, Life = 0.16 }, Drip = 14,
		Hit = { Goo = 12, Splat = 2.6, SplatSeconds = 1.6 },
		Launch = "MonsterSpit", HitSound = "MonsterSplat",
	},
	Arrow = {
		Shape = "Block", Size = Vector3.new(0.18, 0.18, 2.4), Material = "Wood", Color = rgb(150, 105, 60),
		Arc = 0.06, Trail = { Width = 0.25, Life = 0.15, White = true },
		Hit = { Dust = 3 },
		Launch = "Shot_Arrow", HitSound = "MonsterThunk",
	},
	Spear = {
		Shape = "Block", Size = Vector3.new(0.32, 0.32, 4.4), Material = "Wood", Color = rgb(118, 82, 50),
		Arc = 0.1, Trail = { Width = 0.4, Life = 0.2, White = true },
		Hit = { Dust = 6, Chunks = 2 },
		Launch = "MonsterThrow", HitSound = "MonsterThunk",
	},
	Shard = {
		Shape = "Block", Size = Vector3.new(0.55, 0.55, 2), Material = "Ice", Color = rgb(196, 238, 255),
		Arc = 0.05, Trail = { Width = 0.6, Life = 0.18 }, Frost = 30,
		Hit = { Shards = 9, Color = rgb(206, 242, 255) },
		Launch = "Shot_Frost", HitSound = "MonsterIceHit",
	},
	Spore = {
		Shape = "Ball", Size = Vector3.new(1.3, 1.3, 1.3), Material = "SmoothPlastic", Color = rgb(222, 84, 70),
		Arc = 0.3, Spores = 18, SporeColor = rgb(214, 236, 120),
		Hit = { Cloud = 12, CloudColor = rgb(196, 226, 110), Splat = 2.2, SplatSeconds = 1.4 },
		Launch = "MonsterSpit", HitSound = "MonsterPuff",
	},
	Fireball = {
		Shape = "Ball", Size = Vector3.new(1.4, 1.4, 1.4), Material = "Neon", Color = rgb(255, 150, 50),
		Arc = 0.16, Fire = 55, Smoke = 18, Light = true,
		Hit = { Fire = 12, Scorch = 2.4, ScorchSeconds = 2.2 },
		Launch = "MonsterFireball", HitSound = "MonsterFireHit",
	},
	Bolt = {
		Shape = "Block", Size = Vector3.new(0.42, 0.42, 2.4), Material = "Neon", Color = rgb(190, 140, 255),
		WorldColor = { Snow = rgb(150, 222, 255), Volcano = rgb(255, 226, 120) },
		Arc = 0, Trail = { Width = 0.8, Life = 0.12 },
		Hit = { Sparks = 12 },
		Launch = "Shot_Lightning", HitSound = "MonsterBoltHit",
	},
}

---------------------------------------------------------------- Tank (no hit stop; heavy footfalls)
-- A dust puff under each step (Stride x scale walked) of a Tank monster near the camera; big ones (Scale >= BigScale)
-- also shake the ground a little when the camera is close. Bosses are left to PolishFxController's boss stomps.
MonsterFx.Tank = {
	Radius = 90, Dust = 5, BigScale = 1.5,
	Shake = { Intensity = 0.12, Seconds = 0.14, Range = 26 },
	Sound = "TankStep",
}

---------------------------------------------------------------- Burrow (attribute Burrowed; Dive and Surface events)
-- Under the ground: a mound of dirt pushes along the surface above it, leaving a trail of small mounds that sink back,
-- with clods kicked up and a low rumble. Diving and surfacing: an eruption of dirt, flying chunks and a ring (bosses:
-- a big ring and a shake).
MonsterFx.Burrow = {
	MoundEvery = 0.1, LowMoundEvery = 0.2, MoundLife = 1.3, MoundSize = 1.5, -- trail mounds, MoundSize x scale^0.6
	Lead = 2.3, -- the moving mound, x the monster's Radius
	Kick = 2, KickEvery = 0.1,
	Max = 8, -- burrowers drawn at once (nearest)
	RumbleEvery = 0.9, Rumble = "BurrowRumble",
	Erupt = {
		Dust = 16, Chunks = 8, ChunkSpeed = 24, Ring = rgb(255, 214, 150),
		BossChunks = 14, BossRadius = 14, BossShake = { Intensity = 0.7, Seconds = 0.4, Range = 80 },
		Sound = "BurrowErupt",
	},
}

---------------------------------------------------------------- Summon (Summon event: P, R; attribute Born on each minion)
-- A circle in the world's Summon colour draws in round the boss and pulses twice, sparkles rise off it; each minion
-- rises out of the ground (attribute Born) in a burst of dirt.
MonsterFx.Summon = {
	Seconds = 0.9, Pulses = 2, Width = 1.6, Glow = 0.66,
	-- A dark band just outside the ring (the summon colour x Darken towards black): without it the pale ring was lost
	-- on light ground, the Grasslands plaza stone most of all (Studio check 2026-12-18).
	Rim = { Width = 0.55, Darken = 0.6, Transparency = 0.25 },
	Sparkles = 18,
	Sound = "SummonCall", RiseSound = "SummonRise",
}

---------------------------------------------------------------- Split (Split event: P, Z; attribute Born on each copy)
-- A wet pop in the splitting monster's colour: a bubble that bursts, droplets, splats left on the ground. The copies hop
-- out, spinning once.
MonsterFx.Split = {
	Bubble = { Seconds = 0.2, Grow = 1.9, Transparency = 0.35 },
	Drops = 14, Splats = 3, SplatSize = 1.6, SplatSeconds = 2.2,
	Sound = "SplitPop",
}

---------------------------------------------------------------- Born (split copies and summoned minions coming in)
-- Rise: a summoned minion starts its height under the ground and pops up out of it (back-out ease). Hop: a split copy
-- jumps out, spinning once, and lands with a squash. The contract's "scales in from 0.3" is drawn this way instead:
-- scaling a monster on the client would fight the server's own sizes and EnemyAnimController's squash.
MonsterFx.Born = {
	Window = 1, -- a model whose Born is older than this when it arrives gets no entrance
	Rise = { Seconds = 0.55, Depth = 0.9, Dust = 6 }, -- Depth x the monster's height
	Hop = { Seconds = 0.5, Height = 1.6, Squash = 0.12 }, -- Height and Squash x scale
	SplitNear = 6, -- a Split event this close (+ 4 x its Z) in the last second makes the copy hop
	SummonNear = 6, -- a Summon event within its radius + this in the last second makes the minion rise
	Wait = 0.2, -- a model can arrive before the event that made it: it waits under the ground this long, then rises
}

---------------------------------------------------------------- Enrage (attribute Enraged; bosses)
-- The moment: a red ring bursts out, steam bursts, a roar and a shake. While enraged: a red glow on the boss (one
-- Highlight, pulsing), steam rising off it and a red light.
MonsterFx.Enrage = {
	Roar = { Seconds = 0.9, Back = 0.22 }, -- the body rears back as it roars (radians)
	Color = rgb(255, 40, 30), Outline = rgb(255, 120, 60),
	Fill = { 0.82, 0.62 }, PulseHz = 1.6, OutlineTransparency = 0.2,
	Steam = 8, SteamColor = rgb(255, 150, 130),
	Light = { Range = 20, Brightness = 2.5 },
	Burst = { Ring = rgb(255, 80, 50), Steam = 18, Shake = { Intensity = 0.6, Seconds = 0.4, Range = 90 } },
	Sound = "EnrageRoar",
}

---------------------------------------------------------------- Elites (attribute Elite = Data.Elites id)
-- A ring of light on the ground under it and a soft glow disc, both in the elite's colour; a round badge with the
-- kind's icon over its health bar; the health bar's edge turns gold. Swift: a streak at its feet. Regenerating: "+"
-- signs rise while it heals. Armored: its shield bubble (Ward) is the elite colour.
MonsterFx.Elite = {
	Ring = { Width = 0.5, Transparency = 0.08, Pad = 0.7, Glow = { 0.84, 0.7 }, PulseHz = 0.9 },
	Badge = { Size = 1.3, Gap = 0.5, Back = rgb(18, 16, 24), Stroke = 2 },
	Icons = { Swift = "Speed", Armored = "Turret", Regenerating = "Heart", Explosive = "Chain" },
	Light = { Range = 9, Brightness = 1.4 },
	BarEdge = rgb(255, 196, 40),
	MaxMarks = 30, LowMaxMarks = 14,
	Swift = { Life = 0.3, Width = 0.9, Transparency = 0.35 },
	Regen = { Every = 0.8 },
	Refresh = 0.25, -- seconds between re-picking the nearest elites / bubbles / lights
}

---------------------------------------------------------------- HUD and banners (HUDController, BannerController)
-- Twist: a small tab in the twist's colour (Data.WaveTwists Color) under the wave card while a twist wave is on, with
-- only its name (user 2026-12-18, "no more notifications taht pop up": no explaining text). It unfolds from its
-- top-left corner (In seconds) and swings into place from Swing degrees.
-- BossBar: names only on the top line (a pair joined with a gold "&", on two lines when long), the health numbers inside
-- the bar.
-- Rage: while any boss of the wave is enraged (RunState BossEnraged) the bar glows hot: its red pulses brighter, the
-- outline flushes orange, a hot band runs along the fill, the skull trembles; it pops (Punch) when a boss turns.
-- Banner: the WAVE N banner of a twist wave gets the twist's name as a second line, stamped in TwistDelay seconds after
-- WAVE N lands (from TwistFrom x its size down to its size in TwistSlam seconds, tilted TwistTilt degrees), with a
-- sting. The boss card of a two-boss wave: both names (two lines, the second after a gold "&"), the pair's title
-- (Data.Fx.BossCard.PairTitles, else the first boss's), the tag PairTag, and both bosses side by side in a wider
-- portrait (PairWide / PairTall px more), each turned PairTurn degrees towards the other, PairGap (share of the
-- taller one's height) apart; a much smaller one is drawn at least PairMinHeight of the taller one's height.
MonsterFx.Hud = {
	Twist = { Height = 24, TextSize = 14, Pad = 10, Radius = 8, Stroke = 2.5, Lip = 0.16, In = 0.3, Out = 0.14, Swing = 7 },
	BossBar = { And = rgb(255, 214, 72), NumberSize = 11, TwoLinesFrom = 22, LineHeight = 14 }, -- a pair's names longer than
	-- TwoLinesFrom characters go on two lines and the bar grows LineHeight px
	Rage = {
		PulseHz = 2.2,
		Back = { rgb(96, 16, 26), rgb(168, 22, 28) }, -- the bar's red, calm .. hot
		Outline = rgb(255, 104, 48),
		Name = rgb(255, 200, 150),
		Band = rgb(255, 214, 130), BandSeconds = 0.9, -- the hot band running along the fill
		Tremble = 5, TrembleHz = 9, -- degrees the skull shakes, shakes a second
		Punch = 1.12,
	},
	Banner = {
		TwistHeight = 46, TwistText = 40, TwistStroke = 5, TwistDelay = 0.14, TwistFrom = 1.7, TwistSlam = 0.14,
		TwistTilt = -4,
		Sound = "TwistSting",
		PairTag = "2 BOSSES", -- the card's tag for a pair ("2 BOSSES · WAVE 50")
		PairTagWidth = 220, -- px (a single boss's tag is 170)
		PairWide = 80, PairTall = 22, PairTurn = 22, PairGap = 0.15, PairMinHeight = 0.6,
	},
}

return MonsterFx
