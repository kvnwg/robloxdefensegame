# Gold on the ground (2026-12-16)

User ask: "money shouldn't go directly into ur pocket. u should have to go collect the gold on the ground."

- A kill drops a pile of gold where the monster fell, for every player in the run (each client only sees its own).
  Drops within 7 studs of one of your piles join it (the stack grows). Walk within 9 studs and every pile that close
  flies into you; then the Coin chip counts up with the usual coin fly. Piles last 90 s after their last drop and
  blink for the last 8. A world clear pays the gold still lying around; game over loses it.
- Wave-clear, world-clear, selling, daily and quest Coins still go straight in.
- Look: a small stack of flat coins under an upright coin with the game's crown coin face on both sides, spinning and
  bobbing, a few sparkles rising; a coin marker over piles farther than 45 studs.
- Tested (desktop, `desktop-kill-to-pickup-sheet.png`, `desktop-gold-and-pickup.png`): wave 1, 12 monsters near the
  player, KillAll: 11 piles on the ground, the balance went 300 -> 360 (the wave-clear bonus plus piles that landed
  at the player's feet), then walking over 4 piles: 378, 392, 408, 416, each pile gone as it was collected.
- Phone (`phone-gold-after-kill.jpg`): the piles read on the plaza at phone size. The pickup is the same server code;
  it was recorded on desktop only (clicks don't reach the game inside the emulator).
- Critique: the upright crown coins match the HUD coin and read at a distance; the rising sparkles barely show in
  daylight (minor, the spinning coin carries it).
