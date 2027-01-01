-- Piloting: what every turret's own way of being piloted shares (user request 2026-12-31: "give them the ability to pilot a turret
-- that buffs it. its unique per turret. each turret has a different way the player pilots it"; plan: docs/design-review/piloting/PLAN.md).
-- A turret whose Act has Pilot (Shared.Turrets.<Id>) is played its own way once its owner is on it (D27: E); one without keeps
-- D27's first person aim (Data.Manning). Server: Services.PilotService; client: Controllers.PilotKit and PilotHud. A way's own numbers
-- are in Act.Pilot:
--   Pointer  "Yaw" (where to, radians in the world), "Point" (a place on the ground, studs from its foot) or "Lever" (-1 to 1)
--   Keys     { Move = "STEER", Button = "BURST", Hold = true? }   the words next to the keys (no Button: it has none)
--            or { Left = "LEFT", Right = "RIGHT", Two = "FLIPPERS" }: two buttons, one for each hand (left and right click, A and D, L2 and
--            R2, the left and the right half of a phone). Press and Release get the side as well: 1 = left, 2 = right
--   Crowd    the most it is paid for hitting many at once while it is played (TurretActRules Purse High, 1.25, for the others). A pilot hits more
--            monsters than the turret does by itself; set so that it does what its gauge says: 1.5x to 2.25x of what it does with nobody
--            on it (tools/turrets/bench.luau <Id> -pAll measures it and says what it should be)
--   Seat     { X, Y, Z } where its pilot stands, studs from the turret's foot at scale 1 (X right, Z behind); turns with the gun
--   Ghost    0 to 1? the turret is so much see-through for its pilot (it stands in front of what it plays with)
--   Word     { X, Y }? where its words come up, shares of the screen (left out: Hud.WordAt)
local Piloting = {}

-- the pilot's client tells the server where the pointer is (only while it moves)
Piloting.Send = {
	Hz = 20,            -- at most so often a second; the server drops what comes more than 3 times as often
	Buttons = 24,       -- presses and releases a second the server takes (somebody quick clicks 10 times a second); of more, the last state always gets through
	HeldSlack = 0.25,   -- how long a button was held: the client's word counts when it is this close to the server's own clock (lag)
	Skip = 1000,        -- a turret became somebody else (the Copycat): numbers of messages it leaves out, more than can be on their way
	Moved = { Yaw = 0.01, Point = 0.25, Lever = 0.04 }, -- less than this is not a move
}

Piloting.Idle = 3 -- seconds of doing nothing: the turret fights by itself until the next move

-- its DPS while somebody is on it: Rate as often, and as hard as the pilot is good (Skill 0 to 1). So 1.5x to 2.25x.
Piloting.Buff = { Rate = 1.5, Damage = 1, DamageBest = 1.5 }

-- Skill: every way feeds it (p:Score). It stands for Keep seconds after the last score, then runs out by Fall a second (while the
-- turret fights by itself: IdleFall). Turn = seconds it stands while the turret becomes somebody else.
Piloting.Skill = { Keep = 3, Fall = 0.12, IdleFall = 0.5, Turn = 2 }

-- the pilot's camera and hands (Controllers.PilotKit)
Piloting.Camera = {
	In = 0.4, Out = 0.35,       -- seconds from your own camera to the pilot's and back
	Fov = 70,
	Tilt = 2.5, TiltSmall = 5, SmallScreen = 500, -- degrees it looks lower, so what you play with is above the gauge (phones: fewer pixels high)
	-- The usual views (Kit:Over, Kit:Lane, PilotAim.Look, PilotAim.Glide) fill the picture instead: tilted and zoomed until the turret stands just over the
	-- gauge and the crowd reaches up to Top (share of the screen from above; TopSmall on phones, under the wave card). Gap = pixels between the gauge
	-- and its foot (GapSmall on phones), Front = how far its foot sticks out towards you, Beyond = studs past where you aim (both at scale 1), Head = how high things are
	-- there, FovMin = never closer than this, Wider = and at most so many degrees wider than the way says (WiderSmall on phones), Follow = how quickly (a second),
	-- Over = and how quickly from these views to a camera of its own
	Fill = { Top = 0.17, TopSmall = 0.24, Gap = 6, GapSmall = 15, Front = 2.4, Beyond = 11, Head = 5, FovMin = 47, Wider = 4, WiderSmall = 14, Follow = 7, Over = 10 },
	Hop = 0.16, HopMax = 4,     -- a cut to somewhere else goes over things: so high, by how far it is
	Mouse = 0.0072,             -- radians a pixel (Roblox's own camera: 0.0087; your sensitivity setting is in the pixels already)
	Touch = 0.011,              -- radians a pixel of a thumb's drag
	Pitch = 0.75,               -- up and down: so much of that
	Stick = 2.6,                -- radians a second, stick pushed all the way
	Keys = 2.4,                 -- radians a second with A / D or the arrow keys
	DeadZone = 0.14,            -- of a stick
	LeverMouse = 60, LeverTouch = 42, -- pixels from the middle of a lever to its end
	Wall = 1.2,                 -- studs it stays off a wall
	RaiseDeg = 14, RaiseSteps = 4, RaiseSpeed = 6, -- something in the way: it goes up over it, in steps of so many degrees
	KickBack = 11, KickDamp = 7, -- how fast a kick and a punch of the lens die down (a second)
}

-- what the pilot reads (Controllers.PilotHud; sizes at HUD scale 1)
Piloting.Hud = {
	DisplayOrder = 8,           -- as the manning caption
	Width = 252, Height = 38, Glass = 0.4, -- the gauge's pill
	Bar = 14, Number = 28, NumberWidth = 92,
	From = 1.5, To = 2.25,      -- the ends of the gauge
	Bump = 1.18,                -- the number jumps as it goes up a good step
	WordAt = { X = 0.31, Y = 0.58 }, -- where the words come up when a way doesn't say (shares of the screen): left of the turret, which stands over the gauge
	Word = 34, WordWide = 420, WordBig = 1.35, WordSeconds = 0.75,
	Meter = { Wide = 18, High = 104, Needle = 5, Over = 5, Off = 30 }, -- a gauge that stands beside what you aim at: its needle sticks out Over, Off pixels beside
	Key = 24, Text = 13, KeyGap = 14, KeysGap = 6,
	Gap = 14, GapPhone = 8,     -- over the roll bar
	Settle = 4, Settled = 0.55, -- seconds until the keys dim, and how much
	Button = 112, Margin = 28, GetOff = 70, ButtonText = 24,
	OffGap = 14,                -- (two buttons: the right one is where jump is, GET OFF so much over it)
	Halves = { Wide = 0.36, Top = 0.47 }, -- and a thumb counts anywhere so far in from the side and below so much of the screen
}

return Piloting
