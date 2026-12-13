# Reference notes: what makes the references look premium

Sources:
- `docs/reference/art-direction/mood_*.jpg` (night village, phone recording; consistency, light and mood only)
- the lobby reference video (snowy dusk cove, themed portals, flagstone floor; frames were studied in the session)
- the earlier roll-game recording (layouts and menu formats; see CLAUDE.md "Reference pass")

We copy qualities, never their buildings, characters, UI art, names or text.

## World (mood_2, 5, 9, 10, 12)
1. **Restraint in colour.** The palette is muted and earthy: desaturated greens, warm browns, dusty stone. Saturation is spent only on light sources (lantern glow, potion icons, a purple stall cloth). Our lobby does the opposite: rainbow bulbs, pink flowers, saturated teal trees and orange pots everywhere, so nothing stands out.
2. **Light does the work.** Most of the frame is dark and low-contrast. Small warm practical lights (a hanging lantern, a forge, windows) create soft pools on the ground, and the eye goes to them. The darkness is a deliberate value range, not murk. Few lights, each one placed for a reason.
3. **One material family.** Timber with chunky beams, plastered walls with stone patches, wooden fences and stone curbs. Every prop shares the same bevel size, wood tone and wear level, so nothing looks imported.
4. **Silhouette over detail.** Props read by shape at distance: post plus hanging lantern, fence runs, the roof line of a stall. Surfaces are mostly flat colour with very little texture noise.
5. **Purposeful dressing.** Props cluster where people would put them (a fence along a path, a lamp at a corner, a signboard at a shop front), not as a uniform scatter.
6. **Depth via fog.** Background trees and buildings dissolve into a dark blue fog. The edge of the world is never visible.

## UI (mood_* HUD)
1. **Minimal and quiet.** The HUD occupies the frame edges only, and the centre is untouched.
2. **One frame language.** Dark translucent square slots (not rounded pills), thin light corner brackets, item art centred, a one-word label. The same treatment everywhere: hotbar, minimap and buff row.
3. **Icons are illustrations, not glyphs.** Consistent painted item art (pickaxe, bow, portal) with one lighting direction and perspective; potion icons share one bottle shape and differ only in colour.
4. **Numbers are the loudest text.** "$4,588.19" in a warm off-white bold sans with a soft shadow; small secondary labels ("Level 9") sit above in a lighter weight. No outlines thicker than needed; readability comes from a subtle shadow and the dark scene.
5. **Typography:** one clean geometric sans for labels, and a serif only for the compass letters (a touch of world flavour). Never a bubbly cartoon font.
6. **Colour coding is sparse:** a single blue highlight marks the selected slot; buff timers are plain white.

## Lobby video
- A cove enclosed by snowy cliffs. Pools of warm light on a blue dusk scene.
- Portals are the hero props: each has a themed frame (ice chunks for the snow world) and they are the brightest, most detailed things in view.
- The floor is premium because its stones share one palette and bevel size and have visible grout, not because of high saturation.

## Implications for Roll a Defense
- Lower the overall saturation of world props; keep saturation for light sources, portals, rarity colours and VFX.
- Fewer, better-placed practical lights; rely on darkness and fog for contrast at night.
- UI: drop the bubbly font and the navy/purple gradient pills. Move to a tactile, chunky but disciplined frame language: one slot style, one panel style, consistent illustrated icons, and big numbers with a clean display face.
