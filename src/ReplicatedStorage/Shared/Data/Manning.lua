-- Manning: tuning for manning a turret (user request 2026-12-16: "u should be able to press e on a turret to man that
-- turret. and press e to dismount. when manning -ur automatically and only in first person, u shoot 1.5x faster and do
-- 1.5x more damage").
-- Walk up to one of your own placed turrets and press E (gamepad X, or tap the MAN TURRET button on a phone): you stand
-- behind its gun in first person. While you man it, the turret only fires while you hold the trigger (left mouse,
-- gamepad R2, the FIRE button on a phone), at what you aim at, FireRateMult as often and DamageMult as hard. Press E
-- again (gamepad X, GET OFF on a phone) to get off. In a break between waves Space (gamepad Y) starts the next wave
-- (the mouse is locked in first person, so the HUD's START WAVE can't be clicked).
-- Server: Services.ManningService; client: Controllers.ManningController (the crosshair, caption and phone buttons:
-- Controllers.ManningHud).

local Manning = {}

-- the bonus while you man a turret (everything else about the turret stays the same)
Manning.FireRateMult = 1.5 -- shots per second x this
Manning.DamageMult = 1.5 -- damage per shot x this

-- how close you must be to get on (user request 2026-12-17, "requeires u to literally be right next to the turret";
-- until then 7 studs from the turret or from anywhere on the structure it is mounted on):
--   * beside it: within Reach studs (flat) of the turret's side, your feet between its floor - ReachBelow and
--     its floor + ReachAbove;
--   * a turret on a structure (a roof, a wall top, a fortress room) also from right under it: beside or inside that
--     structure (Reach studs of its side), within Roof.Reach studs (flat) of the turret, your feet between the
--     structure's floor - ReachBelow and the turret's floor.
-- The server allows 2 studs more, for lag (ManningService). Shared rule: Util.ManningAim.CanReach.
Manning.Reach = 3
Manning.ReachBelow = 4
Manning.ReachAbove = 4
Manning.Roof = { Reach = 4.5 } -- inside the room right under it counts too (BoxDistance 0)
-- where a roof turret's MAN TURRET prompt and card sit: under the gun, PromptHead studs above your root (Roblox only
-- shows a prompt whose spot is on screen, and from inside the room the roof hides the gun; ManningController)
Manning.Roof.PromptHead = 1.5

-- aiming
Manning.Aim = {
	SendHz = 15, -- aim updates a gunner's client sends each second
	AssistDegrees = 3.5, -- a monster this far off the crosshair still counts as aimed at...
	AssistMinStuds = 1.5, -- ...or this many studs off the aim line, whichever is more
	HitboxScale = 1, -- monsters count as balls of their body size x this
	MaxStuds = 1000, -- how far the aim reaches
	StaleSeconds = 1, -- no aim update for this long: the trigger counts as let go
	OriginSlack = 10, -- the aim must start this close to the gunner's eye (studs), else the eye is used
}

-- where the gunner stands: behind the gun, the eye a little above the barrel, then lifted
Manning.Seat = {
	Back = 1.3, -- studs behind the turret's back side
	EyeAbove = 1.1, -- eye above the barrel's pivot (studs x the turret's size scale)
	MinBack = 0.45, -- a wall right behind: the eye comes in, but never closer than this share of the turret's half depth
	StepFrom = 0.4, -- feet this many studs above the turret's floor: a gunner's step (plate and post) is drawn under them
	-- the lift (user request 2026-12-17: "when manning a turret, the turret goes double in height so ur able to see past
	-- the structure ur on ... i cant see my enemies because of the floor of the building on on"): the gunner goes up by
	-- Lift x the turret's height (1: the gun's height doubled), at most MaxLift studs, on the step (every player sees
	-- it). Something solid over the seat stops the head Headroom studs under it. 0: no lift (until 2026-12-17).
	Lift = 1,
	MaxLift = 16,
	Headroom = 1.5,
}

-- the building under the turret turns see-through on the gunner's own screen while they man it (same request): the
-- structure it is mounted on, what that stands on and every structure joined to them (touching within Join studs) whose
-- top is under the eye, within Radius studs (flat) of the turret. Alpha: their LocalTransparencyModifier (0 = off);
-- they fade with the gun (Camera EnterSeconds / LeaveSeconds). Monsters attacking a room stand right at its walls,
-- where its roof hides them even from twice as high. Your shots already pass through placed things (aim rays only meet
-- the ground and the map), so what you see through it, you can hit.
Manning.SeeThrough = { Alpha = 0.72, Join = 1, Radius = 120 }

-- big guns put the eye high: the gunner then stands on a step (a round plate on a post) that every player sees
Manning.Step = {
	Plate = 3.2, -- plate width (studs)
	Thick = 0.45,
	Rim = 0.18, -- the ring in the turret's colour around the plate
	Post = 0.8,
	MaxPost = 40,
	Color = Color3.fromRGB(70, 72, 80),
}

-- the server checks every Seconds that the gunner is still alive and at the gun (Drift studs of slack)
Manning.Check = { Seconds = 0.25, Drift = 4 }

-- getting off: you are put down this far from the turret's side, on the floor it stands on
Manning.Dismount = { Gap = 1.6, Settle = 0.35 } -- Settle: seconds after getting on before E gets you off again

-- the camera: a short zoom into the gunner's eye and back out
Manning.Camera = {
	EnterSeconds = 0.22,
	LeaveSeconds = 0.32,
	StartPitch = -8, -- degrees: you start looking a little down the barrel
	-- the gun you man is hidden on your own screen (user request 2026-12-17: "manning the turret makes the turret block
	-- ur vision. it should just be a marker thing in the middle when ur manning it"): it fades out over EnterSeconds
	-- as the camera moves in and back in over LeaveSeconds as you get off (ManningController). Until then only the
	-- parts right in front of the eye turned see-through (FadeDepth / FadeDegrees / FadeTo, gone).
	CollideMargin = 0.5, -- the eye stays this far in front of a wall behind the turret
}

-- the human cannonball (an act with Rider in its data: Services.HumanShot): its gunner sits in the barrel and is the shot
Manning.Ride = {
	Load = 0.35,      -- seconds after climbing in before it can fire
	Shield = 1.5,     -- nobody can be hurt in the air, nor for this long after the landing
	-- a safe landing: the nearest open ground to the aim, tried every Step studs up to Search studs from it
	Search = 18, Step = 3,
	Sky = 120,        -- nothing solid may be over it: looked for from this many studs up
	Climb = 6,        -- the ground there may be this much higher or lower than where you aimed (not up on a rock or a tree)
	Steep = 0.75,     -- and no steeper than this (the up part of the ground's normal)
	MaxRadius = 420,  -- studs from the map centre
	HoldOn = 1.5,     -- seconds clients keep the body at the landing should the server's word come late
}

-- phones: dragging on the FIRE button also aims (degrees per pixel)
Manning.Touch = { DragYaw = 0.28, DragPitch = 0.22 }

-- the buff in the buff tray (Controllers.BuffTray) while you man a turret; its words come from the two numbers above
-- ("Manning: 1.5x fire rate, 1.5x damage", short text "1.5x")
Manning.Buff = {
	Icon = "Turret", -- a key in Data.Icons
	Color = "Gold", -- a colour token of UIKit.T.Color
}

-- on-screen sizes (pixels at full HUD scale; phones scale down with UIKit.hudScale)
Manning.UI = {
	DisplayOrder = 8, -- above the HUD, below the menus (24)
	-- the crosshair: 4 ticks around a dot; Kick: the ticks spread this far on each shot, back in KickSeconds;
	-- gold while a monster is on your aim, dim with OUT OF RANGE when your aim is past the turret's range
	Crosshair = { Size = 44, Tick = 10, Thick = 3, Gap = 6, Dot = 4, Kick = 5, KickSeconds = 0.14, LockGap = -2 },
	Hitmarker = { Size = 22, Bar = 7, Thick = 3, Seconds = 0.22 },
	-- the caption under the crosshair: a dark pill "MANNING / 1.5x FIRE RATE · 1.5x DAMAGE", the keys under it.
	-- After SettleAfter seconds it shrinks to SettleScale and the keys dim to HintSettled (they stay readable).
	Caption = {
		Gap = 34, Width = 240, Height = 52, Title = 21, Sub = 14, HintKey = 24, Hint = 13, HintGap = 7,
		SettleAfter = 2.5, SettleScale = 0.88, HintSettled = 0.15, BackTransparency = 0.25, -- HintSettled was 0.35 until 2026-12-17 (unreadable over a gold gun)
	},
	Fire = { Size = 104, Margin = 28 }, -- the FIRE button on phones (bottom left; the left thumb fires, the right aims)
	GetOff = { Size = 70 }, -- the GET OFF button on phones covers the jump button's spot
	-- the MAN TURRET card over a turret you can get on (user request 2026-12-17, "should be much smaller and opaque";
	-- until then 232 x 56 with a second line): a small gold key cap and one line on see-through dark glass
	-- (Glass: the label's background transparency, GlassStroke its outline's). Width / Height at full HUD scale. On
	-- phones the card is the button (no key), so it uses TouchWidth / TouchHeight and is not scaled down: a tap target
	-- stays at least 44 px (UIKit.T.Touch).
	Prompt = {
		Width = 128, Height = 28, TouchWidth = 164, TouchHeight = 44, Text = 13, TouchText = 16, Key = 16, TouchKey = 22,
		Overlap = 0.5, Glass = 0.4, GlassStroke = 0.55,
	},
}

return Manning
