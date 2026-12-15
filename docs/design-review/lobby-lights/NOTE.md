# Lobby lights popping on late (2026-12-15)

User: "lobby light up is so delayed", then, asked what they meant: "Lights pop on late".

## What was wrong
After joining, the lobby showed with flat light: no warm pools around the fountain lamps, a navy Dice Shop, a cold
white Hall of Rarities (`unlit-8s.jpg`). About 17–21 s after joining, everything lit up at once (`lit-21s.jpg`).
The settle step added the same day (commit 7daa553) held the loading screen at most 5 s, so the pop still showed.

## What it was not (measured in Studio, polling every 0.5 s through the pop)
- No Light changed: 143 lights, 122 enabled, the same Brightness, Range, Shadows and colours from the first second.
- No Lighting value changed: ClockTime, Brightness, Ambient, exposure, Atmosphere, ColorCorrection, Bloom, SunRays, Blur, DepthOfField.
- `LightingStyle` is Soft and `PrioritizeLightingQuality` is already on.
- Not the camera: swinging it 1,700 studs away and back after the pop didn't make the lights pop again.
- Not frame-bound: at ~16 fps instead of ~21 fps the lights still came on at about 20 s.

## What it is
A light added after joining lights the world at once: a red test light added at 9 s shows at once while the
lobby's own lamps are still dark (`probe-new-light-12s.jpg`). Switching every lobby light off for one frame and on
again at 6 s lights the whole lobby within a second (`kicked-7s.jpg`). So the lights that are in the world when you
join are drawn late by the engine, and switching them off and on again makes it draw them now.

## Fix
`ReplicatedFirst.LoadingScreen` kickLights(): every enabled Light in the workspace is switched off for one frame and
on again, once your character stands in the world and again just before the reveal, both behind the boot screen.

## Proof
- `fixed-6s.jpg`: the real flow, untouched, the moment the loading screen lands (5.7 s): fountain pools, purple Dice Shop, gold dome, Snow portal glow.
- `fixed-23s.jpg`: the same view at 23 s. Nothing more has switched on.
