# Lobby: design reset (in progress)

Audit: saturation everywhere (rainbow bulbs, neon pads, glowing flora in 5 colours, a cyan spawn disc), an
evenly violet-lit scene with no focal point, and violet flagstones.

Goal (reference note 1): one warm light family, neutral dusk, and the portals as the brightest, most
colourful things.

## Round 1 (before.jpg -> r1.jpg)
- 180 string-light bulbs in 5 neon colours -> one warm white.
- 672 glowing flora parts (bushes, flowers, mushrooms, crystals) -> matte, saturation x0.6, nudged toward
  a muted green-grey; their coloured point lights are off.
- 2,066 flagstones: violet grey -> neutral warm stone (same value variation).
- The cyan neon spawn disc and the purple pad plinths -> dark slate.
- `Data.Lobby.Lighting`: violet ambient/atmosphere -> neutral blue dusk; ColorCorrection saturation
  0.18 -> 0, warm tint; exposure 0.55 -> 0.35, so the lamp pools read.

## Round 2 (r2.jpg)
- Pads: neon frames in 6 colours -> brushed brass, faint warm rune; pad tops coral/yellow/green/... ->
  dark slate with cream numbers.
- Lamp heads: saturated yellow -> warm amber (255,190,110) with warm lights.
- Cove/edge/island stone: violet hue -> blue-grey at 40% saturation.
- Pad party panel on the tokens: picked = gold, options Raised, locked worlds Well + lock icon (no emoji),
  START gold, CANCEL red, labels in Text/TextDim.

Still to check with screenshots (screen capture stopped responding): the pad panel and new pad tops,
the phone view, the Dice Shop / Museum neon signs.
