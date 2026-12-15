# Rare-pull cutscenes: SURGE (1 in 1K) and CATACLYSM (1 in 10K)

Brief for the Studio session. User request, 2026-12-15: "the most dramatic animation u can think of for 1 in 1000, and then an even crazier one for 1 in 10 000".

"Odds" here always means **odds for the player**: the item's N divided by their Luck on that roll, Luck chain included (`RollResult.EffectiveOdds`).

The Design quality bar in CLAUDE.md applies in full. This is the most-watched moment in the game, so take the time it needs.

## 0. Already changed in `src/` (apply these in Studio first)

`git pull origin claude/practical-archimedes-kd7my4`, then make the same edits in Studio:

| Script | Edit |
|---|---|
| `ReplicatedStorage.Shared.Data.GameConfig` | In `Reveal`: `SkipOptions = { 0, 1e2, 1e3, 1e4, 1e6 }`, `CutsceneAt = 1e3` (was 1e6), new `MegaAt = 1e4`, new `ServerAnnounceAt = 1e6` |
| `ReplicatedStorage.Shared.Data.RollPresentation` | `Buildup.From = 1e3` (was 1e6) |
| `ServerScriptService.Services.RollService` | In `announce`: `if effective < (r.ServerAnnounceAt or r.CutsceneAt) then return end` |

Until the new cutscenes are built, the old one plays from 1 in 1K. The server-wide message still starts at 1 in 1M. `GlowAt` equals `CutsceneAt`, so the glow step is gone.

## 1. How often they will play

These are estimates from the real item pool and Luck chains, at about 1.45 s per Auto Roll.

| Cutscene | Odds for the player | How often |
|---|---|---|
| SURGE | 1 in 1K to 1 in 9,999 | about once every 7–35 minutes of Auto Roll |
| CATACLYSM | 1 in 10K or rarer | about once every 1–5 hours |
| (old cutscene) | 1 in 1M or rarer | about once every 9–20 days of nonstop rolling; nobody ever saw it |

So:
- **SURGE** must stay short (about 4.6 s) and must not get tiring by the tenth time.
- **CATACLYSM** is an event. Take your time (about 9.3 s), and make it the thing players record and show their friends.

## 2. What makes it feel huge

- **Anticipation, held breath, hit.** The beat of silence right before the break matters most. Never cut it.
- **Contrast.** Drain colour, light and sound before the break and flood them back after. The darker and quieter it gets, the harder the hit lands.
- **One thing to look at at a time:** the jammed slot, then the orb, then the break, then the item.
- **Escalation the player can read.** The odds counter climbs, the orb steps up through the tier colours, and the heartbeats speed up.
- **Every hit lands three ways:** picture, sound and vibration together.
- **The CATACLYSM lies.** It starts exactly like a SURGE. Players who know the SURGE expect it to break, and it cracks instead.
- **Our own look:** chunky, thick dark outlines, glossy, the tier colours from `Data.Rarities`, `RarityText` for tier text. Copy nothing from any other game's roll cutscene: no names, art, sounds or exact sequences.

## 3. SURGE (1 in 1K to 1 in 9,999), about 4.6 s

Times are from the moment the result arrives. All of them go in `RollPresentation.Surge`.

**0.00 – The Jam (0.35 s)**
- Picture:
  - The ticker flicks items through the slot as usual. Let the ticker run before cutscene pulls too; `wantSpin` refuses them today.
  - After 3–4 ticks it jams: the card stops dead mid-flick and judders, and the gem's rim flares white.
  - For 0.1 s a red and a cyan copy of the slot shiver 2 px apart.
  - The world's colour drains: use your own `ColorCorrectionEffect` with Saturation −0.6 and Brightness −0.1, over 0.3 s.
- Sound: a hard mechanical clunk. The music muffles (duck plus low-pass), but doesn't stop yet.
- Feel: one heavy thump.

**0.35 – Lift-off (0.35 s)**
- Picture:
  - The slot leaves its place, glides to the screen centre and grows to 2.2x.
  - The HUD slides away: the roll bar down, the rail left, the wave card up.
  - Black letterbox bars slide in, each 8% of the screen height, and a radial vignette closes in.
  - The camera FOV eases from 70 to 62.
- Sound: a soft rising whoosh.

**0.70 – The Climb (1.9 s)**
- Picture:
  - The gem becomes the orb with a "?".
  - Four heartbeats, each gap shorter than the last (0.55, 0.5, 0.45, 0.4 s). On each beat:
    - the orb punches up 12%;
    - a ring in the current colour expands from it;
    - the screen dips darker and recovers;
    - the camera kicks lightly.
  - Under the orb, an odds counter rolls up on every beat: "1 in 2", "1 in 40", "1 in 300", then "1 in 1,000+" with its last digits scrambling.
  - The orb steps up one tier colour per beat towards the real tier. A SURGE never teases a tier above the real one.
- Sound: the heartbeat gets louder each beat, with a riser underneath.
- Feel: a heartbeat on each beat.

**2.60 – The Held Breath (0.3 s)**
- Picture:
  - Everything stops. The rings implode back into the orb, and the orb shrinks to a white pinpoint.
  - The screen goes 90% black.
- Sound: **all sound cuts**, the music too. Silence.
- Feel: nothing.

**2.90 – The Break (0.25 s)**
- Picture:
  - One frame of full white, then a flash in the tier colour.
  - A shockwave ring in the tier colour races out past the screen edges.
  - About 60 shards and sparks burst outwards; a few are big and blurred, as if they fly past the camera.
  - God rays in the tier colour start turning behind the centre.
  - A strong shake (0.45 s), and the FOV kicks out to 76 and settles back to 70.
  - The colour floods back past normal for a moment (Saturation +0.25, then 0).
- Sound: a deep boom, the tier's reveal sound and a choir swell.
- Feel: `Burst`.

**3.15 – The Showcase (1.0 s)**
- Picture:
  - The item's live 3D model rises out of the light on its tier gem, about 38% of the screen height. It spins once fast, then settles into a slow turn. The rays keep turning behind it and sparkles drift up.
  - A **"HUGE PULL!"** ribbon slams in above it: gold, a thick dark stroke and a shine sweep.
  - The name stamps in letter by letter, 25 ms apart: each letter drops from above with a small thud and a puff of dust.
  - Below the name, the tier name in `RarityText` Full.
  - The "1 in N" (the real number now) slams in, tilted −10°, with a heavy stamp sound and its own small ring.
  - The mutation and trait chips pop in last.

**4.15 – The Return (0.45 s)**
- Picture:
  - The card shrinks into a bright star and streaks into the TURRETS or STRUCTURES button (by category), with a comet trail in the tier colour.
  - The button bursts and its count ticks up.
  - The letterbox slides out, and the HUD springs back, staggered 0.05 s.
  - The colour and the FOV return to normal.
  - Leftover sparkles drift down for a second.
- Sound: the music comes back with a swell.

**Tap to skip** from 1.0 s on: jump straight to the Break, then a short Showcase (about 1.2 s in all). A skip should still feel good, not like a cut.

## 4. CATACLYSM (1 in 10K or rarer), about 9.3 s at 1 in 10K

All times go in `RollPresentation.Cataclysm`.

**0.00 – The Lie (2.6 s)**
- Exactly the SURGE's first 2.6 s: the Jam, Lift-off and the Climb, with the same sounds and the counter reaching "1 in 1,000+".
- Give no hint that this one is different.

**2.60 – The Fracture (0.5 s)**
- Picture:
  - Where the SURGE would hold its breath, the orb flares and **cracks** instead.
  - A jagged crack shoots across the whole screen from the orb to the edges, and everything judders and freezes for 0.15 s.
  - The counter doesn't stop: it rolls on past 1,000 to "1 in 10,000+". Its digits turn from white to the tier colour and glitch.
- Sound:
  - Glass cracking.
  - The music doesn't fade, it **tape-stops**: its speed and pitch slide down to nothing over 0.6 s (`AudioController.SetMusicPitch`), then it goes silent.
- Feel: two sharp knocks.

**3.10 – The Blackout (0.5 s)**
- Picture: the screen drops almost to black; only the cracked orb glows.
- Sound: a deep sub-bass drone starts.
- Server: **time stops.**
  - Enemies within 80 studs of the player freeze mid-step.
  - Every client puts a pale grey `Highlight` on the frozen ones.
  - The player takes no damage until the cutscene ends.

**3.60 – The Ritual (2.4 s at 1 in 10K, growing to 5 s at 1 in 1B)**
- Picture:
  - The camera tears away from the player: it whips up and back to a high three-quarter view above them, then slowly orbits.
    - Keep the camera out of terrain.
    - If a roof is between the camera and the player, fade it for this client only (`LocalTransparencyModifier`).
  - In the world:
    - Three segmented rings of light draw themselves on the ground around the player, one after another, turning in alternate directions, in the current colour.
    - A column of light rises from the player into the sky. Everyone in the run sees this pillar.
  - The cracked orb hangs high in the middle of the screen.
  - Five heartbeats, speeding up. On each beat:
    - a ground ring pulses;
    - the pillar flares and widens;
    - lightning crawls along the screen cracks;
    - the camera kicks closer;
    - the colour steps up a tier.
  - Teases are allowed here: the colour may flicker into a tier **above** the real one, then fall back (visual only, `RollPresentation.Tease`).
- Sound: the drone, a riser, the heartbeat, and a choir building.
- Feel: a heartbeat on each beat, stronger each time.

**6.00 – The Implosion (0.5 s)**
- Picture:
  - The pillar sucks inward to a thread, and the rings collapse into the player.
  - The orb shrinks to a pinpoint; everything is black except that point.
- Sound: dead silence except a faint high ringing.
- Feel: nothing. This is the held breath, and it is longer than the SURGE's.

**6.50 – THE SHATTER (0.3 s)**
- Picture:
  - The cracked screen breaks: about 30 glass shards (triangles with a white edge) fly outward and fall, revealing the scene behind in full colour.
  - A double flash: white, then the tier colour.
  - In the world, the pillar explodes into a dome shockwave that races out across the map.
  - The server blasts enemies near the player back 25 studs and stuns them for 1.5 s. This does no damage.
  - The strongest shake and FOV kick in the game.
- Sound: a layered boom, a glass shatter, a choir hit and the tier sound.
- Feel: `BigPull`.

**6.80 – The Coronation (1.9 s)**
- Picture:
  - The item appears **in the world**: a giant copy of the real model, 3x size, builds itself in mid-air above the player inside the fading pillar.
    - Its pieces fly in from the shockwave ring and lock into place, like the placement assembly but in 0.8 s.
    - Then it turns slowly with a halo ring and orbiting sparkles.
  - The camera arcs around it from low down, looking up (heroic).
  - On screen:
    - The ribbon: **"INSANE PULL!"**.
    - The name crashes in letter by letter, bigger than in the SURGE, each letter with a dust puff.
    - The tier name in `RarityText` Full.
    - The "1 in N" stamp slams in with a ring of fireworks in the tier colour.
    - A small line under it: "with x12 Luck" (the player's Luck on that roll).
    - Confetti in the tier colours rains across the screen.

**8.70 – The Return (0.6 s)**
- Picture:
  - The giant model collapses into a star that streaks into the TURRETS or STRUCTURES button, while the camera glides back to the normal player camera.
  - The button bursts and the HUD springs back.
  - The letterbox slides out and the colours return.
  - The enemies unfreeze (server).
  - The pillar stays standing in the world for 4 more seconds for everyone, then fades.
- Sound: the music tape-starts back up (its speed slides from 0.2 to 1) with a swell.

**Tap to skip:** only from the Shatter on, which jumps to the Return. The build-up is the show.

**Rarer than 1 in 10K:** the CATACLYSM grows with the odds, log-scaled up to 1 in 1B (`Cataclysm.MaxAt`):
- The Ritual gets longer (up to 5 s), with up to 8 beats and more teases.
- The shockwave and the confetti get bigger.
- The ribbon text climbs (`RollPresentation.Banners`):

  | Odds | Ribbon | Also |
  |---|---|---|
  | 1 in 1K | "HUGE PULL!" | |
  | 1 in 10K | "INSANE PULL!" | |
  | 1 in 1M | "UNREAL PULL!" | plus the existing message to everyone in the server |
  | 1 in 1B | "GODLY PULL!" | plus every server |

- The tier looks still stack on top: Infinite keeps its reality tear, with the rainbow void showing through the shatter and RGB-split text.

## 5. Other players in the run

- They see the CATACLYSM's pillar, ground rings and shockwave dome at the player's spot, in the world. The server sends `Announce("PullPillar", { UserId, Rarity, Odds })` and each client draws it.
- Their screens never dim.
- The text message only comes from 1 in 1M, as now.

## 6. Server work

- **Shield:** when RollService sends a SURGE or CATACLYSM result, the player takes no damage until it ends. Use an attribute such as `PullShieldUntil` (server time), checked in `CombatService`. Nobody should die blind.
- **Time stop (CATACLYSM):**
  - `EnemyService` freezes enemies within `FreezeRadius` (80) of the player until the Shatter.
  - At the Shatter it pushes them `KnockbackStuds` (25) away from the player and stuns them for `StunSeconds` (1.5), with no damage.
  - Bosses freeze but get half the push.
- **Pillar:** the `Announce("PullPillar", ...)` above, sent to every client in the run.
- **Auto Roll pause:**
  - `GameConfig.AutoRoll.RarePauseSeconds` gets `Surge` = the SURGE length + 0.6 and `Cataclysm` = the CATACLYSM length at those odds + 0.6.
  - RollService picks the pause by `CutsceneAt` / `MegaAt`, so the next roll never lands mid-cutscene.
- **Fixed lengths:** the cutscene lengths come from data and are **not** shortened by Roll Speed or Quick Roll. The server reads the same `RollPresentation` numbers.
- **Tuning:** put the numbers in `GameConfig.Reveal.Moment` (`ShieldPad`, `FreezeRadius`, `KnockbackStuds`, `StunSeconds`, `PillarLinger`).

## 7. Client rules

- **Where the code goes:** RevealController is about 2,800 lines, so put the two cutscenes in their own module, for example `Controllers.PullCutscene` with `Surge(result, ctx)` and `Cataclysm(result, ctx)`.
  - RevealController picks which one by `CutsceneAt` / `MegaAt` and hands over. Give the module a no-op `Start` if ClientMain needs one.
  - Reuse what exists: `PlanBuildup` / `BuildupScene` (orb, ladder, teases), `Flash`, `Particles`, `PlayTierFx`, `InfiniteTear`, `RarityText`, the `PlaceAssemblyController` fly-in, `CameraShakeController`, `HapticController`, `AudioController` (`Duck`, `SetMusicPitch`, `PlayTier`), `UIKit` tokens.
- **Controls:** during the CATACLYSM, turn the player's movement off (PlayerModule controls) and back on at the end. During the SURGE the player can still move.
- **Cleanup:** one cleanup function per cutscene runs on every exit: finishing, skipping, dying, the run ending, going back to the lobby, the character being removed. A watchdog also forces it at the length + 2 s. It restores:
  - the camera type, subject, CFrame and FOV;
  - your own ColorCorrection / Blur / Bloom instances (put them under the Camera and never touch LightingService's);
  - the music speed, volume and EQ;
  - the HUD, the letterbox and the controls;
  - the Highlights and any world parts.
- **Queueing:** a result that arrives during a cutscene waits, as the existing `protected()` path already does. Luck badges pop away before a cutscene starts, as now.
- **Settings:**
  - Camera shake off: no shakes and no FOV kicks.
  - Vibration off: no haptics.
  - Performance on (`LowFx`): half the shards, sparks and confetti, no lightning crawl, a simpler pillar.
  - Skip Reveals set to "1 in 10K": the SURGE becomes a normal pop, and the CATACLYSM still plays.
- **Phones** (landscape): everything stays inside the safe area, the name and the odds stay readable, and a tap anywhere skips (where skipping is allowed).
- **Performance:**
  - Pool the UI particles, with caps in data. Use one ViewportFrame.
  - Destroy everything at the end.
  - No frame drops on a mid-range phone during a wave with a full horde.

## 8. Data and sounds

- **Timings and looks:** `RollPresentation.Surge`, `RollPresentation.Cataclysm` and `RollPresentation.Banners` hold every time, gap, size, count, shake, FOV, colour rule, sound name, volume, pitch and haptic name. Nothing hard-coded in the controllers.
- **New sounds** in `Data.Audio.Sfx`, from the free Creator Store only; check each one plays in Studio:
  - Jam (a mechanical stop)
  - GlassCrack, GlassShatter
  - SubDrone, Ringing
  - ChoirSwell, BigBoom
  - Stamp, LetterThud
  - StarWhoosh (the card flying into its button)
- **Haptics:** pair the new sounds in `Data.Haptics.BySound`, adding effects to `Data.Haptics.Effects` where none fits.

## 9. Debug

- **Studio-only DEBUG buttons:** "Pull 1K", "Pull 10K", "Pull 1M" and "Pull 1B".
  - Each sends `DebugRequest("ForcePull", odds)`. The server rolls a real item for the player and sends it with `EffectiveOdds` set to that value.
  - It goes through the full path: bag, shield, freeze, pillar.
- **For screenshots:** add a Studio-only time scale (for example a `CutsceneTimeScale` attribute, 0.1 = ten times slower) and a "hold at beat" option, so you can catch every beat.

## 10. Process

1. **Plan.** Read the current cutscene: RevealController `cutscene`, `PlanBuildup`, `BuildupScene`, `InfiniteTear`, and `RollPresentation` Buildup / Burst / Tease / Tiers. Write `docs/design-review/roll-cutscene/PLAN.md` with the two beat sheets as you will build them and what you reuse.
2. **Build the SURGE.**
   - Screenshot every beat (Jam, Climb, Held Breath, Break, Showcase, Return) at desktop size and on a phone in the Device emulator.
   - Write an honest critique of each: what looks cheap, cluttered, generic, unreadable or late? Does the break hit? Is the held breath long enough to feel?
   - Fix it and screenshot again, at least 2 rounds.
3. **Build the CATACLYSM the same way.** Screenshot every beat (Lie, Fracture, Blackout, Ritual, Implosion, Shatter, Coronation, Return) from the player's real camera in a live wave. Check the pillar from a second client (Test > Clients and Servers) if you can.
4. **Check the edges:**
   - a SURGE with 100+ enemies on you: you take no damage, and enemies resume after;
   - a skip in each cutscene;
   - Camera shake off, Vibration off, Performance on;
   - Skip Reveals set to 1 in 10K;
   - two rare pulls in a row;
   - a Luck chain before a CATACLYSM;
   - an Infinite item on a CATACLYSM;
   - dying or the run ending mid-cutscene: everything is restored, and the Output is clean.
5. **Finish.**
   - Save the final screenshots and a `NOTE.md` (what changed each round) in `docs/design-review/roll-cutscene/`.
   - Update D18 in CLAUDE.md with what was built, add the test steps to `docs/TESTING.md`, and move the cutscene line in `docs/FIXES.md` to Done with the proof.
   - Back up to `src/`, run `python tools/verify_export.py`, commit and push.

## Done when

- [ ] A 1 in 1K pull jams the ticker and plays the SURGE's six beats in about 4.6 s.
- [ ] A 1 in 10K pull starts like a SURGE, cracks instead of breaking, and plays the whole CATACLYSM (about 9.3 s): tape-stop, frozen enemies, the ground rings and pillar, the shatter, the shockwave, the giant item in the world.
- [ ] You can't be hurt during either, and enemies resume after.
- [ ] Everything is restored after every way a cutscene can end, and the Output has no errors.
- [ ] Both read well on desktop and on a phone, and the screenshots and note are committed.
