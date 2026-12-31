# Piloting a turret: the plan

User, 2026-12-31: "for 2 u give them the ability to pilot a turret that buffs it. its unique per turret. each turret has a
different way the player pilots it." What each of the 54 does is in `docs/DIRECTION.md`, "How each turret is piloted". This is the
contract those ways are written against, and the first three: Snowball Roller, Giant Toaster, Wobbly Tube Man.

## The rules
- **On it:** getting on and off, who may, the MAN TURRET card, safety, death, selling, menus, START WAVE: as D27 (E, gamepad X, tap).
  A turret without a way of its own keeps D27's first person aim.
- **Input:** a pointer (mouse, thumb drag, either stick, A / D) and at most one button (click, R2, the round button on phones), tap or
  hold. Pinball Cannon and Castle Giant get two buttons later.
- **Buff:** 1.5x for being on it, up to 2.25x played well. One number per pilot, `Skill` 0 to 1, that every way feeds with its own
  meaning. `Dps x 1.5 (rate) x (1 + 0.5 Skill)`: never more, whatever a client sends. Purse, hit limits, Grit and the crowd
  factor stay `TurretActs`'.
- **Nothing done for 3 seconds:** the turret fights by itself at 1.5x, Skill runs out. The next move takes it over again.
- **Bad timing is funny, not a penalty:** a miss still pays its share of the DPS, it only loses Skill, and it has a joke of its own.
- **The pilot's press is answered in the same frame** on their own screen, before the server knows of it.

## Who does what
| Where | What |
|---|---|
| `Data.Piloting` | the numbers all ways share: send rate, idle time, buff, Skill, camera, HUD |
| `Shared.Turrets.<Id>` `Act.Pilot` | the way's own numbers: `Pointer`, `Keys` (its words), `Seat` (where the pilot stands), `Camera`, its timing |
| `Util.PilotMath` | pure maths both sides use: limited turning, rolling and sliding along walls, the golden window, Skill |
| `Services.PilotService` | one pilot `p` per manned turret: takes the messages, checks them, keeps Skill, runs the way |
| `Services.Acts.<Id>` `.Pilot` | the way on the server: decides what is hit |
| `Controllers.PilotKit` | camera, input, sending, kick, words, the show it talks to |
| `Controllers.PilotHud` | keys, gauge, the phone's buttons |
| `Controllers.TurretPilots.<Id>` | the way on the pilot's screen: camera, local answer, what the server's word changes |
| `Controllers.TurretShows.<Id>` | what everybody else sees, as for every act |

**Server way:** `Act.Pilot = { Start(t, p), Step(t, p, now, dt), Press(t, p, now), Release(t, p, now, held), Rest(t, p) }`, all optional.
`Start` = the pilot begins to play, `Rest` = has stopped (3 s of nothing, or got off); between them the turret's own `Act` doesn't
run, its `Step` does. `p.X, p.Y` = the pointer, `p.Held`, `p.Skill`, `p:Score(how well 0-1, how much it counts)`, `p:Due(t)` = the
seconds to pay for since the last time. `t:Feed(shot, seconds)` puts more into something that is still on its way.

**Pointer kinds:** `Yaw` (X = where to in the world, radians), `Point` (X, Y = a place on the ground, studs from its foot, never
past its range), `Lever` (X = -1 to 1).

**Remotes:** `ManPilot` (unreliable, 20 a second at most, only when the pointer moved: number, x, y) and `ManButton` (reliable: down,
number, x, y, how long it was held). The server drops NaN and infinities, old numbers, more than 3x the send rate, anybody who isn't on
a turret; clamps X and Y; believes the client's "held" only within 0.25 s of its own clock. A cheat can at best play perfectly.

**Client way:** `Way = { Start(k), Step(k, dt) -> camera CFrame, field of view, Press(k), Release(k, held), Stop(k), On = { <Show name> = fn } }`.
`On` gets the server's show messages for the pilot's own turret first; returning true means "I have shown it already". `k:Look()`,
`k:Lever()`, `k:Kick()`, `k:Punch()`, `k:Word()`, `k:Sound()`, `k:Buzz()`, `k.S` = the show's stage.

**Steered things** move on the server at a limited speed and turn. The pilot's client runs the same `PilotMath` ahead of it and is
pulled towards the server's track when they differ; everybody else gets the track about 8 times a second.

## On screen
Bottom middle, over the roll bar: the multiplier (a big gold number, 1.5x to 2.25x) with a slim bar, under it the keys in words of one
or two ("MOUSE steer", "CLICK burst", "E get off"), which dim after a moment. Over the bar a short word when something went well or
wrong ("GOLDEN!", "BURNT"). Phones: a gold round button bottom left with the way's word, GET OFF where jump is. The multiplier also
stands in the buff tray. No crosshair, no toast, no banner; the middle of the screen belongs to the crowd.

## The first three
| | Snowball Roller | Giant Toaster | Wobbly Tube Man |
|---|---|---|---|
| Feeling | Katamari and Super Monkey Ball: heavy, rolling, "one more"; the guided missile you fly to the end yourself | the active reload of Gears of War: hold, wait for it, NOW; a rhythm that gets quicker | pumping a swing: go with it, turn round when it lands |
| Camera | behind the ball, low, further back as it grows | behind and over the toaster, the bread in the lower middle of the picture | high behind him, turns to the crowd by itself, leans with him |
| Pointer | turns the ball | looks round; a ring on the ground shows where the toast lands | a lever: left, right |
| Button | tap: burst | hold: the lever goes down, the bread toasts; let go: it pops | none |
| Good | burst where many are in it and around it | let go while it is golden; golden after golden toasts quicker | swing back just when he has slapped down |
| Funny | bursts with nobody there: a sad little puff | too early: white floppy bread; too late: black bricks, smoke, coughing | too hasty: he ties himself in a knot |
| By itself | rolls to the end and bursts | burns, pops black | hangs down, goes back to flopping |

## Tests and pictures
`tools/turrets/pilot_tests.luau` (getting on and off, cheating clients, the buff, one test per way), `bench.luau -pIdle | -pAverage |
-pPerfect` (a robot pilot instead of nobody), and films from the pilot's own camera, desktop and phone, with the real HUD drawn from
the real tokens, plus what a second player sees.

## Order after these three
The other Commons and Uncommons: Rock Goat, Spring Glove, Giant Mousetrap, Log Roller, Popcorn Pot, Banana Monkey, Giant Yo-Yo,
Chicken Coop. Each is `Act.Pilot` in its data, `.Pilot` in its act and one file in `TurretPilots`; the kit should not have to change.
