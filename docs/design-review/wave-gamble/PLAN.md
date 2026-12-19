# Wave gamble: plan (2026-12-19)

User ask (`docs/FIXES.md`, 2026-12-19): "allow them to gamble levels foward. they can jump forward 5 levels, but if
they lose they go back ten levels. and there's a 5 minute cooldown on the gamble". "Levels" are read as waves: in a
solo run's break a coin flip moves the run 5 waves forward or 10 waves back, then waits 5 minutes of real time.

Code: `Services.WaveGamble` (server, decides), `Controllers.WaveGambleController` (the chip), `Util.WaveGambleRules`
(the shared rules), tunables `GameConfig.WaveGamble` (the game rules) and `Data.UI.WaveGamble` (the look).

## What makes the references premium, applied here
- **One loud thing per area.** In the wave card that is the wave number and the green START strip. A side bet must
  not compete with START: it is smaller, darker, sits under the card, and turns bright only when it asks for an answer.
- **Sparse colour coding that means something.** Green = forward (+5) and START, red = back (-10), gold = the coin and
  the "are you sure?" moment, grey = waiting. Nothing else is coloured.
- **Numbers are the loudest text.** The stakes ("+5", "-10") and the countdown ("4:32") are the chip's big text; the
  only word is GAMBLE.
- **One frame language.** The chip is the wave card's charcoal with its near-black outline and faint studs, the
  START strip's height, the boss bar's width and place. No new shapes.
- **Motion with intent.** The coin toss is the chip's one moment of drama (about 1.2 s); everything else moves
  0.14 to 0.24 s with Back easing.

## Where it sits, and why
- **Desktop:** in the top-left stack (`HUD.TopStack`), right under the wave card, the stack's 6 px gap between them.
  LayoutOrder 3 is the twist tag's place: the twist tag only shows during a wave, the chip only in a break, so they
  never meet.
  - 264 px wide, the card's width. It does in a break what the boss bar does in a boss wave (a slim sub-card under the
    card), and every left edge in the stack lines up. (The first plan had it 236 wide; an inset chip didn't line up
    with the card or with the augment strip under it.)
  - The eye goes WAVE N, then START, then the chip. The chip never covers START: it is below the card, not over its foot.
  - The top centre is the roll slot (D15) and the right column is Claim, COLLECT ALL and the offer.
  - The roll slot keeps clear of the stack's right edge (`RollPresentation.AvoidLeft`); the stack is already the
    card's width, so the slot doesn't move.
- **Phone:** the same place. On touch the stack never scales under 0.85 (`WaveCard.TouchMinScale`).
  - Height: the chip is 40 tall there, as the START strip is (34 px drawn).
  - Tap target: it reaches `HitPad` (6) px above and below, 52 x 0.85 = 44 px. The pad above only covers the
    stack's gap, never the card.
  - While a menu is open on a phone, the chip hides (menus reach up over the card's foot), as the START strip does.
- **The HUD keeps the secret.** The controller parents its own frame into TopStack, as AugmentController and
  WeatherController already do; the augment strip and the hazard pill under it move down while it shows. The server
  moves the wave the moment it decides, so WAVE N and START WAVE N would show the result before the coin lands. The
  HUD therefore reads a client-only player attribute `WaveShown` before RunState Wave (three one-line hooks in
  `HUDController`): the controller sets it to the old wave at the toss, steps it to the new wave after the landing
  (the count), then clears it. A wave that starts clears it at once.

## States
1. **Hidden.** It doesn't apply in this break:
   - the lobby, co-op, a wave being fought or the run over
   - the augment pick, or the First Round Buff holding the first wave
   - before wave 10 (`FromWave`), or after wave 98 (no wave left to win)
   - an AUTO WAVE countdown under 2.5 s (`LateSeconds`: the coin lands and its result shows before the wave starts)
   - a menu open on a phone
2. **Ready** (it springs in, 0.24 s Back):
   - a charcoal chip: a gold coin, GAMBLE in gold, then a dark well holding "+5" in green, "50/50" in faint grey
     and "-10" in red
   - the coin carries a small twinkling star; there is no breathing (START breathes)
   - the stakes are the real ones: at wave 97 a win can only reach wave 99, so it says "+2"
3. **Armed** (first tap, 4 s, as SELL UNUSED):
   - the chip fills gold and grows to two lines (46 px, 52 on touch): "TAP AGAIN TO FLIP" ("CLICK ..." with a mouse,
     "PRESS ..." on a gamepad) in white, and "50/50: +5 waves or -10 waves" in dark ink
   - a darker bar drains along its foot over the 4 s
   - running out puts it back (0.14 s)
4. **Flipping** (about 1.1 s): the chip goes back to charcoal (still two lines), the coin lifts out of its slot,
   grows to 1.6x and spins.
   - Its width follows |cos|, and each half turn shows the other face: a green coin with "+5" or a red coin with
     "-10", darker as it turns edge-on. A tick plays on each half turn, and a whoosh at the toss.
   - The two lines are the two outcomes, "+5 WAVES" in green over "-10 WAVES" in red; the one whose face is up is lit,
     the other dims, so the lines flicker with the coin.
   - When the server answers, it slows and lands on the result's face with a squash.
5. **Result** (1.6 s):
   - the chip turns green ("+5 WAVES") or red ("-10 WAVES", and a small shake) with a punch
   - the wave card's WAVE N (and START WAVE N) counts to the new wave, then the number punches. It stays white: the
     HUD repaints that label's colour on every refresh, so a coloured count would flicker
   - a win plays LevelUp; a loss plays the glass shatter with a heavy buzz
6. **Cooldown:**
   - the chip is greyed: a grey coin, GAMBLE in grey, the well showing "4:32"
   - a press shakes it no with the soft error sound (as the START strip does while the free rolls hold the wave)

## The flip, frame by frame
| t | what happens |
|---|---|
| 0 | the confirm tap; the request goes; the HUD holds the old wave; the coin lifts 5 px (0.18 s) and grows towards 1.6x; whoosh |
| 0 to the answer | it spins at 7 half turns a second (at least 0.25 s), a tick each half turn |
| the answer | the landing is planned: an even number of half turns from the start for a win (the "+5" face), odd for a loss, slowing to rest over 0.5 to 1.1 s (a quadratic ease-out that starts at the spin's speed) |
| last 0.16 s | it falls back into its slot and shrinks to 1x |
| landing | squash 1.18 x 0.82, back to 1 (Back, 0.22 s); the result state; 0.15 s later the wave number counts (0.5 s) |
| refused (cooldown, too late, the wave started, no answer in 5 s) | the coin drops back; the chip shakes no; error sound |

Checked with a simulation of 20,000 flips (answers after 0.02 to 1.5 s, 15 to 144 fps): the coin always stops flat on
the answer's face; the whole flip takes 0.8 to 1.4 s for answers under 0.3 s.

## Sounds (all already in `Data.Audio`, names in `Data.UI.WaveGamble.Sounds`)
RollWhoosh + a light buzz (toss), SpinTick (each half turn), LevelUp (win), ChainShatter + the Jam haptic (loss),
Error (refused, and a press while it waits).

## What the PC should capture (desktop 1920 x 1080 and phone landscape in the device emulator)
1. Ready: a solo run at wave 12 (admin PLAY, wave 13), AUTO off. The chip sits under the card and START.
2. Armed: gold, two lines, the drain bar.
3. Mid-flip: the coin in the air (a screen recording, or two quick screenshots).
4. Win: admin TOOLS "Gamble: win next". The chip reads "+5 WAVES", the card WAVE 17 and START WAVE 18.
5. Loss: "Gamble: lose next" (clear the cooldown first). The chip reads "-10 WAVES", the card WAVE 2 and START WAVE 3.
6. Cooldown: "4:58". A press shakes it no (video, or two frames).
7. Hidden: the break after wave 9, during a wave, the augment pick after wave 10 (it shows once the pick is done),
   co-op (Test > Clients and Servers, 2 players).

Then critique round 1 (see below), fix, round 2, and save the finals and a `NOTE.md` here.

## Critique checklist for the rounds
- Does the chip read as second to START at a glance (size, brightness), on both screens?
- Are "+5" and "-10" readable on the phone (34 px chip, 15 px text x 0.85)? Is "50/50" too faint?
- Does the armed text fit on one line each at phone size?
- Does the coin overlap START or the card's text at its highest point? (It shouldn't: it rises 5 px at 1.6x in the
  46 px chip, about 2 px past the chip's top, into the stack's gap.)
- Do the two lines sit centred on the gold and red chips, given the darker lip along the bottom?
- Does the result colour clash with the card's health bar green or a boss wave's red outline?
- Is the cooldown chip calm enough to leave on screen for 5 minutes of breaks?
- Does the minus sign ("−") render in Montserrat? If not, switch the texts in `Data.UI.WaveGamble` to "-".
