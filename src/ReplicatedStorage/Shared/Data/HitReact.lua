-- HitReact: what a monster does when a hit lands (user 2026-12-16: "enemies when hit should flash white and stop for
-- 0.2 seconds"). The stop is decided on the server (EnemyService); the white flash and the flinch are drawn on each
-- client (EnemyHitReactController, EnemyAnimController). Both sides use the same rule (Util.HitReactRules).
return {
	-- The stop (server). A hit from a turret or a player stops the monster for StopSeconds: it doesn't walk, and no
	-- new swing starts (its attack timer waits out the stop, so a swing that was due comes StopSeconds later; it is
	-- never lost). After a stop it can't be stopped again for ImmuneSeconds (bosses BossImmuneSeconds), so a monster
	-- under steady fire walks in bursts. It stands at most StopSeconds / (StopSeconds + ImmuneSeconds) of the time:
	-- 1/3 with these numbers (bosses 1/7), so it walks and swings at least 2/3 as fast as an unhurt one (bosses 6/7).
	Enabled = true,
	StopSeconds = 0.2,
	ImmuneSeconds = 0.4,
	BossImmuneSeconds = 1.2,
	MinImmuneSeconds = 0.1, -- immunity is never shorter than this, so a horde under fire can always move
	-- A hit stops a monster when its source names a Player (every turret shot carries its owner) or is one of these
	-- kinds. Weather, lava and other hazards give no such source and never stop monsters.
	StopKinds = { Turret = true, Weapon = true },

	-- The flinch (client, EnemyAnimController): while a monster stands from a hit, its walk holds still and its body
	-- rocks back, then settles by the end of the stop.
	Flinch = {
		Enabled = true,
		Pitch = 0.16, -- radians the body tips back at the peak (long bodies tip less, like their lunge: LungePitch)
		Back = 0.15, -- studs (x the monster's Size) the body shifts back at the peak
		Rise = 0.3, -- share of the stop spent tipping back; the rest eases back to the walk pose
	},

	-- The white flash (client, EnemyHitReactController). Every hit turns the monster white for HoldSeconds
	-- (Material "Neon" makes it glow; false keeps its own material), then it eases back to its colours over
	-- FadeSeconds in FadeSteps steps. A monster that is flashing, or stopped flashing less than Gap seconds ago
	-- (bosses BossGap), waits. So one under steady fire flickers about 3 times a second at most (bosses about 2.4)
	-- instead of staying white or strobing: the usual safe limit for flashing lights is 3 flashes a second.
	-- (2026-12-18, user: "they don't flash white and pause for 0.2 seconds when hit right now") the flash lasts the
	-- whole stop: white for HoldSeconds, then back over FadeSeconds (0.2 s in all; it was 0.05 + 0.06 s, one or two
	-- frames at Studio's frame rate). With Gap that is at most 1 / (0.2 + 0.23) = 2.3 flashes a second.
	Flash = {
		Enabled = true,
		Color = Color3.fromRGB(255, 255, 255),
		Material = "Neon",
		HoldSeconds = 0.1,
		FadeSeconds = 0.1,
		FadeSteps = 2,
		Gap = 0.23,
		BossGap = 0.3,
		-- budget: a flash recolours every part of the monster (10-20 on a baked monster) twice or more, so at most
		-- MaxStartsPerFrame new flashes a frame; with Settings > Performance (player attribute LowFx)
		-- LowFxMaxStartsPerFrame, and no glow
		MaxStartsPerFrame = 6,
		LowFxMaxStartsPerFrame = 2,
		MaxDistance = 220, -- studs from the camera (was 140: hits farther out never flashed)
		OnScreenOnly = true,
		MaxParts = 40, -- parts recoloured per monster at most (the biggest first)
	},

	-- The kill (client, EnemyHitReactController + EnemyRagdollController). A hit that kills used to go straight to the
	-- ragdoll, and Epic and rarer turrets kill with nearly every hit (tools/balance/hit_share.luau: Legendary and up
	-- with every hit of every Grasslands wave), so with strong turrets nothing ever flashed or paused. Now a killed
	-- monster stands where it was hit, white (glowing), for PauseSeconds (bosses BossPauseSeconds), then falls apart
	-- and eases back from white to its own colours over FadeSeconds as it tumbles. A kill that makes no ragdoll (farther
	-- than Fx.Ragdoll.Radius, or Settings > Performance) stands white and fades out where it stood over FadeOutSeconds.
	-- Every kill counts, whatever killed it. Budget: at most MaxStartsPerFrame kill flashes start a frame (with
	-- Settings > Performance LowFxMaxStartsPerFrame, and no glow); the rest fall at once as before. Only on screen
	-- within MaxDistance of the camera. The pause is the client's own: the server has already removed the monster.
	Kill = {
		Enabled = true,
		PauseSeconds = 0.2,
		BossPauseSeconds = 0.3,
		FadeSeconds = 0.18,
		FadeSteps = 3,
		FadeOutSeconds = 0.15,
		MaxStartsPerFrame = 8,
		LowFxMaxStartsPerFrame = 3,
		MaxDistance = 220,
		OnScreenOnly = true,
	},
}
