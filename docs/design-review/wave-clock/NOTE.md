# Wave clock (D36): Studio check (2026-12-31)

FIXES line (2026-12-19): "timelimit of 2 minutes to beat each round. at 1:30, highligh all mobs that are alive in red
and visible through walls". Plan: `PLAN.md`. Brief Part 19, TESTING "Wave clock".

| Step | Result |
|---|---|
| 1 | PASS. Wave 1: "1:58" and a full light-grey bar at the wave card's foot (`step1-clock-row-desktop.jpg`); hovering it: "Time left to clear this wave. If it runs out with monsters alive, the run is lost. From 30s left every monster glows red, even through walls" (`step1-tooltip-desktop.jpg`). Cleared: the row goes and the START strip opens there (`step1-cleared-start-strip-desktop.jpg`). |
| 2 | Half. Clock to 0:35, then 0:30: the clock turns red and every monster glows red (`alert-glow-close-desktop.jpg` at wave 30, `alert-boss-at-camera-desktop.jpg`). Not shot yet: the glow through a room wall from inside, and from far away behind terrain. The retake on 2026-12-31 failed twice: first the horde broke the keep before the camera was inside, then Studio's 3D view stopped drawing (also in Edit), so it waits for a Studio restart. |
| 3 | PASS (boss glow, same shot). |
| 4 | PASS. Pull 1 in 10K during a wave: the clock stopped at 1:42 for the whole cutscene (9.3 s; `WaveClockEnd` 0 = paused) and counted on from 1:42 afterwards. Your own HUD hides during your cutscene, so PAUSED is seen only by the other players in co-op. |
| 5 | PASS. No god mode, monster damage x50: dead after 7.9 s; while the revive offer was open the card read "1:53 PAUSED" (`step5-revive-offer-paused-desktop.jpg`); when the offer ran out the card read "Defeated · You reached wave 22", not TIME'S UP (`step5-defeated-not-time-up-desktop.jpg`). |
| 6 | PASS. TIME'S UP, "Wave N wasn't cleared in 2:00" (`time-up-desktop.jpg`, and `time-up-wave30-sight-test.jpg` from the turret sight test). Output: "[RunManager] Wave 40: the wave clock ran out with 274 monster(s) alive (27 stuck ones removed); the run is lost". Play log: `clock_left` 0.0, `time_up` 1. |
| 7 | Half: "[EnemyService] Removed 27 stuck monster(s) (still for 20 s or more)" at wave 40. The "counts as cleared" case (only stuck monsters left) wasn't set up. |
| 8 | PASS. "Wave clock off for this server ..."; the gold NO CLOCK tag under the ADMIN pill (`step8-no-clock-pill.jpg`); no clock on later waves. |
| 9 | PASS. Wave 100 (after a gamble win from 97): the clock starts at 2:30 (`wave100-2m30-after-gamble-win-desktop.jpg`). |
| 10 | PASS for the row: iPhone landscape, the wave card at 0.85 scale (`TouchMinScale`), the row 24 tall (20.4 px on screen) with a 20 px number (`step10-clock-row-phone.jpg`). Not checked: the row closing while a menu is open. The emulator didn't pass the MCP's clicks on, so no menu could be opened at phone size. |

**Glow cost:** with about 300 monsters, frame time went from 19.55 to 20.37 ms when the alert came on (+0.8 ms), so the
one Highlight on `workspace.Enemies` stays (no need for `Mode = "PerMonster"`).

**Errors:** none on the server or the client in any of the runs.

**Look:** unchanged after critique.
- The row uses the card's own type and colours.
- The red at 0:30 reads at a glance.
- PAUSED sits small and centred over the dimmed bar and doesn't fight the number.
- Phone: the number stays legible at 0.85 scale.
