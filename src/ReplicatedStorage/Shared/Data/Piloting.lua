-- Piloting: what every turret's own way of being piloted shares (user request 2026-12-31: "give them the ability to pilot a turret
-- that buffs it. its unique per turret. each turret has a different way the player pilots it"; plan: docs/design-review/piloting/PLAN.md).
-- A turret whose Act has Pilot (Shared.Turrets.<Id>) is played its own way once its owner is on it (D27: E); one without keeps
-- D27's first person aim (Data.Manning). Server: Services.PilotService; client: Controllers.PilotKit and PilotHud. A way's own numbers
-- are in Act.Pilot:
--   Pointer  "Yaw" (where to, radians in the world), "Point" (a place on the ground, studs from its foot) or "Lever" (-1 to 1)
--   Keys     { Move = "STEER", Button = "BURST", Hold = true? }   the words next to the keys (no Button: it has none)
--   Seat     { X, Y, Z } where its pilot stands, studs from the turret's foot at scale 1 (X right, Z behind); turns with the gun
local Piloting = {}

-- the pilot's client tells the server where the pointer is (only while it moves)
Piloting.Send = {
	Hz = 20,            -- at most so often a second; the server drops what comes more than 3 times as often
	Buttons = 14,       -- presses and releases a second the server takes
	HeldSlack = 0.25,   -- how long a button was held: the client's word counts when it is this close to the server's own clock (lag)
	Moved = { Yaw = 0.01, Point = 0.25, Lever = 0.04 }, -- less than this is not a move
}

Piloting.Idle = 3 -- seconds of doing nothing: the turret fights by itself until the next move

-- its DPS while somebody is on it: Rate as often, and as hard as the pilot is good (Skill 0 to 1). So 1.5x to 2.25x.
Piloting.Buff = { Rate = 1.5, Damage = 1, DamageBest = 1.5 }

-- Skill: every way feeds it (p:Score). It stands for Keep seconds after the last score, then runs out by Fall a second (while the
-- turret fights by itself: IdleFall).
Piloting.Skill = { Keep = 3, Fall = 0.12, IdleFall = 0.5 }

-- the pilot's camera and hands (Controllers.PilotKit)
Piloting.Camera = {
	In = 0.4, Out = 0.35,       -- seconds from your own camera to the pilot's and back
	Fov = 70,
	Mouse = 0.0042,             -- radians a pixel, times your own mouse sensitivity
	Touch = 0.0062,             -- radians a pixel of a thumb's drag
	Stick = 2.6,                -- radians a second, stick pushed all the way
	Keys = 2.4,                 -- radians a second with A / D or the arrow keys
	Wall = 1.2,                 -- studs it stays off a wall
	KickBack = 11, KickDamp = 7, -- how fast a kick and a punch of the lens die down (a second)
}

-- what the pilot reads (Controllers.PilotHud; sizes at HUD scale 1)
Piloting.Hud = {
	DisplayOrder = 8,           -- as the manning caption
	Width = 230, Bar = 12,      -- the gauge
	Number = 30, NumberWidth = 78,
	Word = 30, WordSeconds = 0.75,
	Key = 24, Text = 13, KeyGap = 14,
	Gap = 14,                   -- over the roll bar
	Settle = 4, Settled = 0.55, -- seconds until the keys dim, and how much
	Button = 112, Margin = 28, GetOff = 70,
	From = 1.5, To = 2.25,      -- the ends of the gauge
}

return Piloting
