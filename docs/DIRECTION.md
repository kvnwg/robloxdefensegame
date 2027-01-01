# Direction: what was decided about where the game goes

Newest first. Each entry: the date, the user's words, what it means for the game, and what it changes in CLAUDE.md or
`docs/design-review/castle/PROPOSAL.md`. Decisions the user made come first. Ideas that wait for the user's word are in the
last part, "Proposed, not decided".

## 2026-12-31: Every turret has its own way to be piloted
"for 2 u give them the ability to pilot a turret that buffs it. its unique per turret. each turret has a different way the player
pilots it." (2: "You don't do much in a fight", from the list of design problems.)
- **Means:** getting on a turret is no longer the same gun every time. Each of the 54 new turrets plays its own way, and being on
  it makes it stronger. That is what you do during a fight, and it is what the doors, ladders and rooms of the castle are for: you
  run through it to the turret that needs you.
- **Changes:** CLAUDE.md D27 (the same first person aim and a flat 1.5x / 1.5x for every turret) and rule 5 in
  `castle/TURRET-BUILD.md` ("Manned every turret does something sensible with the aim"). Getting on with E, right beside your own
  turret, stays. The ways themselves are proposed: "How each turret is piloted", in the last part.

## 2026-12-31: Nobody has to see your castle
"for 3, its fine. no one needs to see ur castle"
- **Means:** no showing off castles in the lobby and no visiting other players' castles.
- **Changes:** PROPOSAL.md, "Freedom", the last line ("your best castle stands in the lobby in small") is off.

## 2026-12-31: Monsters start from one side
"right now the monsters just rush in from 4 different poihnts on the map, but i feel like it's just kind of brain dead with no
strategy excpet just place down turrets", then "sure we cna do that" (the answer to "Should early waves come from only one
side of the map?").
- **Means:** early waves come from one side, a second side opens around wave 25, and all four are open near the end. Where
  you build matters from the first wave, and it gets harder without new rules to learn.
- **Changes:** CLAUDE.md D7 and "Map rules" (monsters use all four spawns from wave 1).

## 2026-12-31: The wave gamble is a fight, not a coin flip
"wait no that was neber the gamble. it was always, u jump ahead 5 levels, and if u lose then u go back 10."
- **Means:** you jump 5 waves ahead and fight that wave. Beat it and you carry on from there; lose and you go back 10 waves
  instead of the run ending. Your castle decides it, never chance. The 5 minute wait (2026-12-19) stays.
- **Changes:** CLAUDE.md D37 (the 50/50 flip, `WinChance`, the coin toss on the chip). It also takes away the simulated
  gambling worry, because nothing is decided by chance any more.

## 2026-12-31: Rolling stays the way it is
"i dont think u should pick. i think the way it is right now is good" (the answer to "Do you want to pick 1 of 3 after
every wave you beat?", with copies that level up and saving a Luck badge as the other two ideas).
- **Means:** no picking between rolls. Rolls stay free and automatic, you get what you land on, and the Luck badges work as
  they do now. The strategy has to come from building and from the waves, not from choosing rolls.
- **Changes:** nothing in CLAUDE.md (D1, D2, D3 and D3a stand). What a structure roll gives (PROPOSAL.md, rule 3) wasn't
  part of the question and is still open.

# Proposed, not decided

## How each turret is piloted (2026-12-31, for "each turret has a different way the player pilots it")
The same for all of them:
- **Two things to do at most:** move (mouse, drag, stick) and one button (tap or hold), so it works on a phone. Only the Pinball Cannon
  and the Castle Giant have a left and a right button. One or two gold keys on screen say what they do ("DRAG steer").
- **Nobody on it:** it fights by itself, as now. If you sit there and do nothing for 3 seconds it goes on by itself too.
- **The buff:** 1.5x as strong just for being on it, up to 2.25x when you play it well. 2.25x is what manning gives today
  (1.5x as fast, 1.5x as hard), so it never gets stronger than it can be now.
- **The camera is part of it:** behind the snowball, on the train, over the chess board. Not always first person any more.
- The limits of the new turrets stay: no instant kills, one shared limit for holding and moving monsters (Grit).
- **Order:** the 10 Commons and Uncommons first, because everyone has those in their first hours, and the Snowball Roller. Until a turret
  has its own way, E works as it does now.

| Turret | How you pilot it |
|---|---|
| Wobbly Tube Man | Swing him left and right. He slaps whoever is on that side, harder the longer you keep the swing going (built) |
| Rock Goat | Hold to back up, let go to butt. The longer the run-up, the bigger the boulder (built) |
| Spring Glove | Line it up like pool: a line shows where the monster you punch will fly (built) |
| Giant Toaster | Watch the bread and let go when it's golden. Too early is only bread, too late is only smoke (built) |
| Giant Mousetrap | You hold the bar open. A number counts who stands on it. Let go when it's full, before the cheese is gone (built) |
| Log Roller | Drop logs on a tower; the fourth sends them all rolling (built) |
| Popcorn Pot | Hold to heat it. Keep the needle in the yellow: too cold nothing pops, too hot it burns (built) |
| Banana Monkey | Throw bananas: he surfs from one to the next, right through the crowd (built; in a crowd peels never stay) |
| Giant Yo-Yo | Throw it out, swing it round on its string, let go and it is pulled home through them; it runs down after 5 seconds (built) |
| Chicken Coop | Draw a line of corn: four hens run along it laying eggs. Press again and the eggs go off (built) |
| Snowball Roller | Steer the ball. Whoever you hit gets stuck in it. Burst it where it's busiest (built) |
| The Fisherman | Cast, hook, reel in, and drop your catch on the others (built) |
| Jack-in-the-Box | Turn the handle round and round. Let go and it pops: the longer the tune, the bigger the pop (built) |
| Paint Popper | Hold and the chameleon turns red, blue, yellow; let go to spit. Three side by side in one colour pop (built) |
| Hornet Hive | The swarm follows your pointer. Sweep it through the crowd (built) |
| Junk Cannon | A vacuum cleaner that shoots: hold and sweep up the junk, let go and it all comes down on them. Held too long it sneezes (built) |
| Garden Gnomes | Hold and two garden gloves cover your eyes: the gnomes only move when you do not look. At "!" let go at once (built) |
| Hot Potato | Click who gets it next, eight times. Every throw makes the bang bigger; wait too long and it goes off in their hands (built) |
| The Frog King | You are the tongue: tap a monster to snap it up. When he's full you pick where he belly-flops (built) |
| The Monster Flinger | Grab one, whirl it round, let go when the arrow points at the others (built) |
| Human Cannonball | You are the shot: steer in the air, every click is a somersault, one too many is a belly flop. A bungee pulls you back (built) |
| Disco Ball | You're the DJ: tap on the beat. Eight lamps lit and it drops: everybody dances (built) |
| Giant Cat | You hold the laser pointer. The cat goes for the dot; hold it still and she pounces (built) |
| Baby Volcano | Pat its back, fast. The more pats, the bigger the burp, and you choose where it lands (built) |
| Hungry Chest | You sit in its mouth: throw three coins to lay a trail over its tongue, then bite when it trembles (built) |
| Pinball Cannon | Two flippers at the foot of your wall, one for each hand. A line shows where the ball goes; five flips in a row and there are three balls (built) |
| Party Cake | Hand out party hats: hold and sweep over them, one each. Let go: a rocket for every hat (built) |
| Dice Thrower | Shake it, throw it, and push the die over with a big hand until a good side is on top; a six goes off at once (built) |
| Wanted Poster | Somebody in the crowd puts on a black hat and a red mask. Find the bandit and shoot first (built) |
| Genie Lamp | Rub the lamp to and fro, then pick one of three wishes: fist, anvils or golden genies. The one you took last sleeps (built) |
| Giant Bathtub | Tip the tub and you are the duck on the wave: slide along its crest and hop onto heads, up to four times (built) |
| Shrink Lamp | Press in the middle of them, pull a ring of light open until it just fits, let go (built) |
| Grave Digger | Walk about as him: a press swings the shovel once round. Green light comes out of the graves; dig there and the dead fight for you (built) |
| Castle Giant | Your two buttons are its two fists: left, right, left, right, then both at once for a clap (built) |
| Ghost Train | Snake: drive round them, and when the track closes on itself everybody inside is haunted. Hold to go faster (built) |
| Snow Globe | It comes down over them upside down. Shake it any way you like, let go: bang. Five shakes make a snowstorm (built) |
| Two Doors | One door hangs in the sky over your pointer, a press opens the other as a trapdoor under it: they fall round and round, faster and faster. Pull the sky door away and it rains monsters (built) |
| Haunted Organ | Slide over the keys: low notes are big slow ghosts, high notes small fast ones (built) |
| Tornado Jar | Lead the tornado through fire, snow and logs to load it up, then through the crowd (built) |
| Dragon Egg | Sit on the egg and it hatches sooner. After that you ride the dragon (built) |
| Chess Master | Your move: pick a piece, pick a square (built) |
| Rewind Clock | Time is a slider: to the right the giant hand mows the lane, to the left the monsters walk back and are struck again (built) |
| Weather Jar | Swipe for wind, tap for lightning, hold for hail (built) |
| Pop-Up Book | The page's word (SHARK, SHIP, KNIGHT...) stands in the crowd in giant letters: push one and they fall like dominoes, then the one it names jumps out (built) |
| Moon Winch | Dribble the moon like a ball: slam it at the top of its bounce and it gets bigger, up to a full moon (built) |
| Land Whale | Swim under the lane where you only see their feet, leap, and drop on them with your whole length (built) |
| Copycat | Point at any turret you own and play it its own way; with none beside you, you paint by hand (built) |
| Flying Saucer | Fly it (it slides), beam them up, let go at speed: the cow bowls through the row (built) |
| Star Bear | Turn the night sky until the stars make a bear; it jumps out and lands on them. The better they sit, the bigger it is (built) |
| The Cursor | It's your own mouse: drag a box round them and they go in the bin (built) |
| Pocket Black Hole | Pull a star back in a slingshot and send it round the hole: the closer over their heads, the more it slurps up (built) |
| Playtime | Past bedtime: sneak the toys through the crowd, and stop when you hear footsteps at the door (built) |
| Instant Replay | You are behind the camera: whoever stays in your picture is run over by themselves again; after three good takes THE END falls on them (built) |
| Boss on a Leash | You are the boss you beat, out on your chain: throw your ball, be there when it lands, catch it and slam (built) |

## Playing with friends: one castle, a side each (2026-12-31, for "can u come up with a system for playing with friends then")
Now: in a party nobody's dice, upgrades or rebirths count, you can only roll beside a hut, there are no saves, and nobody can join once
it has started (CLAUDE.md D5).
1. **One castle.** Everyone builds on the same one. Bag, Coins and turret spots stay your own.
2. **A side each.** A run starts with as many sides open as there are players. The other sides open later, as when you play alone. The
   wave is split over the open sides (monsters still get 75% more health for each extra player). When a side breaks, the others run over.
3. **Your own things count:** dice, upgrades, rebirths. Everyone rolls with the best Luck in the group, so a new friend is useful at once
   and a strong one loses nothing.
4. **Turrets for two.** Human Cannonball: one aims, the other one flies. Castle Giant: an arm each. Ghost Train: one drives, one shovels coal.
   Giant Bathtub: one tips it, one rides the duck. Moon Winch: one swings it, one lets the chain out.
5. **Roll anywhere.** The roll hut goes: you can't hold your side and stand at a hut.
6. **Give a turret to a friend** from your bag. It is only theirs for this run, like everything you roll.
7. **Join and leave any time.** A friend in the lobby can join a run that is going and gets free rolls to catch up. When someone leaves, the
   run goes on and their side closes with the next wave.
8. **It saves every 25 waves** for the whole group, like alone.
9. **Bring a friend to your world,** also one they haven't unlocked. They earn Coins as in their own best world, and it doesn't unlock yours.
10. **Nobody waits for one player:** when more than half are ready, a 10 second countdown starts the next wave.

Stays: 2 to 4 players, rebirth steps count alone only (user, 2026-12-16), the wave gamble is for playing alone.
To check when it's built: the balance model (the co-op presets go), how fast a new player fills the Index with a strong friend's Luck, and that
accounts that may not use paid random items can't be given turrets that came from them.

## The tutorial (2026-12-31, only a sketch; the user asked "how good at u at designing tutorials")
About 2 minutes, by doing, no texts to read. It comes last, because piloting and the one-side start change what it has to teach.
1. You start on your castle with monsters on their way. No lobby, no menu.
2. Your first roll is always a Snowball Roller. A glowing spot shows where it goes.
3. Get on it and steer the ball into them.
4. They smash a wall. The wave ends and it builds itself back up.
5. One big rare pull with the whole show, and the real game starts.

Dice, upgrades and rebirths each show up when you can use them for the first time, never all at once. Every step is counted (Roblox has
funnel events for this), so we see where players quit. Before it's done, three people who never played it try it while nobody helps them.
