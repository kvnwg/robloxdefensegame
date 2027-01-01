# Piloting a turret: the plan

User, 2026-12-31: "for 2 u give them the ability to pilot a turret that buffs it. its unique per turret. each turret has a
different way the player pilots it." What each of the 54 does is in `docs/DIRECTION.md`, "How each turret is piloted". This is the
contract those ways are written against, and the first three: Snowball Roller, Giant Toaster, Wobbly Tube Man.

## The rules
- **On it:** getting on and off, who may, the MAN TURRET card, safety, death, selling, menus, START WAVE: as D27 (E, gamepad X, tap).
  A turret without a way of its own keeps D27's first person aim.
- **Input:** a pointer (mouse, thumb drag, either stick, A / D) and at most one button (click, R2, the round button on phones), tap or
  hold. Pinball Cannon and Castle Giant have two, one for each hand (`Keys.Left`, `Keys.Right`).
- **Buff:** 1.5x for being on it, up to 2.25x played well. One number per pilot, `Skill` 0 to 1, that every way feeds with its own
  meaning. `Dps x 1.5 (rate) x (1 + 0.5 Skill)`: never more, whatever a client sends. Purse, hit limits and Grit stay `TurretActs`'.
- **The gauge is what you get:** 1.5x to 2.25x of what the same turret does with nobody on it, in damage dealt. A pilot also hits more
  monsters at once than the turret does by itself, and the crowd factor (0.8 to 1.25) would pay for that a second time. So while it is
  played that factor has a ceiling, one number per way: `Act.Pilot.Crowd`. Every hit you see stays; each only pays a little less.
  `tools/turrets/bench.luau <Id> -pAll` measures it against nobody on it and says what the number should be.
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

**Client way:** `Way = { Start(k), Step(k, dt) -> camera CFrame, field of view, the point that must stay in sight; Press(k),
Release(k, held), Stop(k), On = { <Show name> = fn(k, ...) } }`. `On` gets the server's show messages for the pilot's own turret first;
returning true means "I have shown it already". What `k` has is listed at the top of `Controllers.PilotKit`: `Yaw`, `Pitch`, `Lever`,
`Point(x, z)`, `Do(show handler, ...)` (play it here and now), `Kick`, `Punch`, `Cut`, `Aim`, `Word`, `Sound`, `Buzz`, `Monsters`, `Wall`.

**Camera:** Roblox's own stays on (`Custom`) and goes on underneath; the kit writes the pilot's over it after it, so getting off is
only easing back, menus and cutscenes keep working. It goes up over what stands between it and the action (never through a wall of
somebody else's; the building under you is see-through and doesn't count), looks a little lower on phones so the action isn't under
the gauge, and long cuts fly over things, not through them. A way only says where it wants to be.

**Phones:** the walking stick is read from `Humanoid.MoveDirection` (this place has no `PlayerModule` to ask), any other thumb drags.

**Steered things** move on the server at a limited speed and turn. The pilot's client runs the same `PilotMath` ahead of it and is
pulled towards the server's track when they differ; everybody else gets the track about 8 times a second.

**What a client reads when it has to choose what to draw:** the turret you pilot must always be complete. `stage.Pilot ~= nil` (a field of
its `TurretFx.Stage`) or, from outside, `PilotKit.Is(model)`: true from getting on to getting off, on this client only. Not the
model attribute `Piloting`: that one is about the hands (gone after 3 seconds of nothing) and everybody sees it. The budget for many
shows at once (`TurretFx.Director`) goes by the server's `MannedBy`, which is there just as long: it never makes the one you are on cheaper.

## On screen
Bottom middle, over the roll bar: the multiplier (a big gold number, 1.5x to 2.25x) with a slim bar, 252 px wide in all, under it the
keys in words of one or two: gold for what you play with ("MOUSE steer", "CLICK burst"), dark for the rest ("E get off", START WAVE in a
break). They dim after a moment. Over the bar a short word when something went well or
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

## The other eight Commons and Uncommons
| | Feeling | Pointer | Button | Good | Funny | By itself |
|---|---|---|---|---|---|---|
| Rock Goat | bowling: how much of a run-up for that distance | turns him | hold: he backs up and a ring runs out over the lane; let go: he charges. The further the ring, the bigger the boulder | the ring just in front of the crowd (gold): the boulder rolls on through them | a tap: a pebble. Into the grass: he sits down and sees stars | too long: his legs give in and off he goes |
| Spring Glove | pool: which one do I hit, and on which side of it | turns it; your line stops at the first monster on it | a tap: POW | the one you hit flies off to the side you didn't hit it on, into the others (a second line and a ring show where; gold: two or more) | nobody on the line: it shoots out as far as it goes and comes home dizzy | - (big ones don't fly: the blow shakes those round them) |
| Log Roller | a tower of logs | turns him and the lane the logs will take | the next log swings over the pile on a crane; a tap drops it | in the middle of the pile: PERFECT. Four on it and all of them roll out where you point, two abreast: TIMBER! | too far to the side: it slips, the pile comes down by itself and the logs roll all over the place: WHOOPS! | - (nothing drops until you press) |
| Popcorn Pot | keeping a fire | moves where it rains | hold: hotter, let go: cooler (`k:Meter`, a slim gauge beside the crowd) | in the gold: it pours golden popcorn all over them, GOLDEN! and after 4 s in one go POPCORN PARTY! | held too long: BURNT! the whole pot goes up, black and all over the place, and it starts again cooler | gone cold: a kernel now and then |
| Banana Monkey | joining up dots against the clock | moves a ring over the ground | a tap: a banana flies to the ring. He jumps onto the first one and surfs on to every next one (a line shows the way; two may wait) | through many of them, banana after banana: they fly out of his way, x2, x3 ... SURF'S UP! | into a wall: BONK! | no banana in time (a ring round him closes): he spins to a stop, sits there dizzy and jumps home |
| Giant Yo-Yo | a flail | moves a ring over the ground, the picture stands still | hold: out it goes and hangs on the ring by its string; the ring moved round and round swings it faster (its trail turns gold); let go: it is pulled home through whoever stands in between | fast through many, WHIRL!, and home through ten: WALK THE DOG! | held for more than 5 s (the string blinks red): OUT OF SPIN, it has to be dragged home | home, then it walks the dog as before |
| Chicken Coop | drawing with a pen | moves a ring over the ground, the picture stands still | hold: a line of corn along your ring, ten heaps at most; let go: four hens tear along it and leave an egg at every heap; the next press sets the eggs off one after another and already draws the next line | many of them in the eggs: BOOM!, from 22 on SCRAMBLED! | nobody there: OMELETTE | they go off by themselves after 1.9 s |
| Giant Mousetrap | greed: one more, or now? | moves a ring over the ground | hold: the trap leaps there and lies open, a ring of cheese round it; let go: SNAP | they stop to nibble (from their Grit), a number over the trap counts them, and the more there are the sooner the cheese is gone | nobody on it: JUST CHEESE | the cheese is gone: it snaps by itself on whoever is still there |

## The Mythics and Divines
| | Feeling | Pointer | Button | Good | Funny | By itself |
|---|---|---|---|---|---|---|
| Wanted Poster | Where's Wally with a gun: the quick draw | looks over the sheriff's shoulder into the crowd | a tap: a shot | somebody in the crowd has put on a black hat and a mask: shoot that one first, the sooner the better: both guns go off, with all your other shots put aside. QUICK DRAW!, three in a row SHERIFF! | too late: it shoots his hat off, he stands there bald: TOO SLOW! | - (its hat jumps after 1.3 s, a red ring after 2.7) |
| Genie Lamp | rubbing up a giant, then: be careful what you wish for | left, right, left, right rubs the lamp; then left, middle, right are three wishes | a tap: that one | every stroke he shoots further out of the lamp; light falls from the wish you point at onto whom it would get, gold when none gets more. GRANTED!, three in a row MASTER! | the one you had last sleeps, in a nightcap: SHHH! ASLEEP; a poor choice: IF YOU SAY SO... | nobody chooses for 3 s: HE PICKED ONE! |
| Giant Bathtub | surfing: you are the rubber duck | where the water goes; on the wave: slides the duck along the crest | a tap: tips the tub over; on the wave: a hop | the hop comes down on their heads, QUACK! x9 (a ring shows where, gold when it is worth it); where the wave ends a somersault into the thick of them, CANNONBALL x20! | nobody there: PLOP!, the duck lies in the water for a moment | - (without a hop it still rolls and jumps at the end) |
| Shrink Lamp | drawing a lasso of light | puts the light down in the middle of them; pressed: pulls a ring open round that spot, with a live count over it | hold: pull the ring; let go: ZAP | as many as it can hold and no empty floor in it: PERFECT FIT! x27 (the ring is gold while it fits); round them a second time: MICROSCOPIC!, flat as coins | NOBODY IN IT, TOO WIDE, TOO SMALL: the lamp shakes its head; a wide ring is a weaker light | - |
| Ghost Train | Snake with a ghost train, seen from above | pulls the train where you want it; it lays its track as it goes, through everybody and through walls | hold: full steam (faster, wider bends) | the track closes round them: everybody inside is haunted, ALL ABOARD! x14, three good ones in a row GHOST TOWN!; every 7 it runs over a wagon more | a loop round nobody: NOBODY GOT ON | your hand rests: it brakes and is gone |
| Grave Digger | being him, on foot, a giant among them | walks him about in the lane | the shovel once all the way round; beside a grave: digs it up | five in one blow and one of them goes under: SIX FEET UNDER! x21; a second later somebody knocks under the stone (green light, the ring turns green), dig it up and it fights for you: RISE! | nobody there: ONLY WORMS | your hand rests: he jumps home and the graves close |
| Castle Giant | boxing with two stone arms as big as a house | the arms go under the ground to where you point, seen from the castle | one for each fist: SLAM | left, right, left, right: every blow lights them up a little more, after four NOW BOTH!: both at once and the open hands clap round everybody there, PANCAKES! x17 | nobody there: OW!, the fist shakes with pain; clapped too soon: a clap, but no gold; the same fist twice: only half as good | your hand rests: they go back into the ground |
| Snow Globe | shaking a snow globe as big as a house | puts a ring round whoever goes into it, seen from the castle | hold: the globe comes down over them on its head, they fall up, and you shake it, whichever way; let go: BANG, down on its foot | five shakes and it says NOW BANG IT DOWN!: SNOWSTORM! x18, three in a row AVALANCHE! | hardly shaken: they are put down softly, SHAKE IT!; held too long: it slips out of your hands; nobody under it: NOBODY HOME | your hand rests: it bangs down and is gone |
| Two Doors | the oldest trick with two portals: a hole in the floor and one in the ceiling | carries the blue door through the sky | a tap: the red one opens in the grass right under it | in at the bottom, out at the top, in again, faster and faster (1, 2, NOW AWAY WITH THEM!): then pull the blue one over the others: MONSTER RAIN! x17, three in a row DOWNPOUR! | pulled away too soon: a small SPLAT!; nobody there: NOBODY FELL FOR IT; a boss gets STUCK! and is bitten | - (after five falls they land by themselves) |
| Moon Winch | dribbling the moon like a ball | where it comes down, seen from beside the castle | a tap: SLAM | a ring closes on the place while it goes up; slammed when it hangs at the very top (gold) the next bounce is higher, and after three the whole moon goes up, FULL MOON!: MOONFALL! x34 | too soon or too late: a soft pat, it looks at you crossly and begins again small; the big one missed: OUCH!, it lands on its face, and still on all of them | it bounces by itself; your hand rests: it goes home |
| Chess Master | real chess, your move | your hand over the board, seen over his shoulder | hold: picks up the man under it; let go: puts him down | the squares he may go to light up blue, the best one gold; one of them wears a crown: CHECK! x14, CHECK AGAIN!, and the third is CHECKMATE!: the whole board is kicked up; most of them in one move BRILLIANT! x8 | against the rules: NO CHEATING!, he flies back; a poor square: BLUNDER!; each man rests a moment (a nap), so you play them in turn | he plays on by himself |
| Playtime | long past bedtime: play while nobody looks | your giant hand over the lane, seen from above with the child's face and the bedroom door behind | hold: the toy in your hand drives, hops or swoops through them; let go: you pretend to sleep | x70 counts up over the toy; footsteps, the door opens: let go before, as late as you dare: JUST IN TIME!; when they have gone the whole toy box is tipped out where you point, TOYS! x38, three in a row BEST DAY EVER! | let go early: PHEW!, a smaller box; not at all: BUSTED!, no box, what was put aside waits for the next one | it puts the toy away and plays on by itself |
| Instant Replay | you are behind the camera | the picture itself, seen from a crane that goes along with it | hold: it films; whoever stays in the picture for a moment is on film (a red dot over them); let go: CUT! | the more of them in one take the better: TAKE 1! x22; they are run over by themselves out of the past; three good takes and THE END falls out of the sky, letter by letter: IT'S A WRAP! x31 | panned too fast: BLURRY!; an empty picture: NOBODY IN IT! | it goes on with its own replays |
| Boss on a Leash | you are the boss you beat, and that is your ball: fetch! | where you run, over everybody in your way; the picture runs along | a tap: throws the ball there, high up (a ring closes on the place); WOOF! while it is in the air | be there when it comes down: you catch it in the air and land on them, CATCH! x23, bigger after every catch; a way round through the crowd gets more, if there is time; the third time as big as you ever were: WHO'S A GOOD BOSS! x40 | not there: SQUEAK!, the ball hops back into your mouth, and nothing is lost; thrown at your own feet: TOO EASY!; the end of the chain holds | you run home, and it goes on by itself |

## The Cosmics
| | Feeling | Pointer | Button | Good | Funny | By itself |
|---|---|---|---|---|---|---|
| Land Whale | diving under the lane: you see their feet from below | turns her; she never stops | a tap: she leaps out of the ground; another: she drops | her whole body along the row: the lane, then her shadow, turns gold, KA-SPLASH! | JUST A PUDDLE; too long under: AIR! | comes up when she is out of breath |
| Copycat | being any turret you own | points at one of your turrets | a tap: PAINT | then it is that one: its way, its camera, its keys; E: REPAINT | by hand (no turret near): OOPS | paints on by itself |
| Star Bear | finding the one side from which the sky makes sense | turns the night sky like a globe | a tap: BEAR! | all twelve stars sit on the drawing: BIG BEAR!; three in a row: THE GREAT BEAR! | a bear out of a heap: HIS HEAD'S ON WRONG! | shooting stars, and its own small bears |
| The Cursor | being a mouse, and tidying up | moves the giant mouse | hold: pull a box round them; let go: into the bin | most of the crowd in one box: DELETED!; three: FATAL ERROR! | NOTHING SELECTED | drags its own boxes |
| Pocket Black Hole | a slingshot into orbit | pulls the star back in its elastic; dots show its curved way | hold: pull; let go: it flies | twice round over the crowd, then GULP: DELICIOUS!; three: BIG BANG! | IT ATE IT!; BYE BYE! (it comes back as a meteor) | eats and burps on by itself |
| Flying Saucer | flying on ice, and bowling with a cow | pulls it along, it slides | hold: the beam takes up the small ones and the cow; let go: they fly on with your speed | the cow along the whole row: STRIKE! | nobody under it: she just grazes | hovers, and makes its own trips |

**A turret that becomes another one** (`PilotService` `p:Become(t, copy)`, the Copycat; later Instant Replay may want it): the way, pointer, buttons and camera of the copy take over, on the
server at once, on the screen as soon as its picture is up (`k.Turning` until then). Model attributes `PilotAs` (the copy's ShowId) and `PilotFrom` (messages with a smaller number were
meant for the one before). `Keys.Back` is what GET OFF is called meanwhile. `k.Host` is the turret itself, `k.Model` the copy. The copy's act pays from its host's DPS as ever.

## Tests and pictures
- `tools/turrets/pilot_tests.luau`: the server: getting on and off, cheating clients, the buff, one test per way.
- `tools/turrets/cockpit_tests.luau`: the pilot's side with the game's own ManningController, against the real server over a 50 ms line:
  nothing left behind after getting off, a press heard in the same frame, menus, START WAVE, the ball where the server has it.
- `tools/turrets/bench.luau <Id> -pIdle | -pAverage | -pPerfect`: a robot pilot instead of nobody (`robot.luau`): 1.50 exactly, about
  1.9 to 2.1, at most 2.25. `-pAll`: the table that counts, damage against the same turret with nobody on it, walls of 0, 8 and 24 studs.
- `tools/turrets/pictures.sh pilot <Id> [seconds]`: films from the pilot's own camera, desktop and phone, with the game's real HUD code
  drawn over them, plus what a second player sees (`NOTE.md` beside this).

## A new way, step by step
1. `Act.Pilot` in `Shared/Turrets/<Id>.lua` (copy the nearest of the three), `.Pilot` in `Services/Acts/<Id>.lua`.
2. The robot's hands in `tools/turrets/robot.luau` (`Brains.<Id>`: what it sees and does, average and perfect), then `bench -p...`:
   idle exactly 1.50, average near 2, perfect never over 2.25. Then `bench -pAll` and set `Act.Pilot.Crowd` to what it says. A test of its own
   in `pilot_tests.luau`.
3. `Controllers/TurretPilots/<Id>.lua`, its id in the lists of `cockpit_tests.luau`; `pictures.sh pilot <Id>`, look, fix, again.

**What has gone wrong before**
- A field of the way with a name that is taken: on `t` the engine's own functions (`t.Line`, `t.Shot`, `t.Hold`), on the show's `s` what
  `TurretShowController` reads (`s.Big` is a moon or whale far away: a number there stopped all shows), on `k` the kit's own (`k.Icon`,
  `k.Spot`, `k.Last`).
- In a show `g` is the groups of the turret's model and nothing else: `model_tests.luau <Id>` looks up every `g.Name` in the model (run it after every change to a show too).
- `show_tests.luau <Id>` after every change to a show, also when only its pilot's part changed: the cockpit tests look at the turret, the
  show tests also away from it.
- An act whose shot takes longer than its pause pays less at 1.5x: what it spends is reckoned with `t._rate` then (`Acts/GiantYoYo`).
  One that gets money back later (peels, eggs nobody stood on) needs a bigger `Act.Bank`, or what comes back is lost.
