# Loading screen redesign: plan (2026-12-15)

User: "intiial load in screen is low quality and obviously ai generated, please look at other loading screens online for inspiration".

The old screen (`../play-ui/final_loading_desktop.jpg`): a painted Grasslands vista of flat 2D hills, clouds and sun
rings, a gold logo with a red ribbon, three turrets on the hill, a striped bar and a TIP pill. Everything on it is
drawn in the same flat clip-art way, every element competes, and nothing on it is the actual game.

## References studied (Game UI Database, loading screens)
- **Overwatch:** a real render of the map, full-bleed. The map name is big at the bottom right, a small tip box sits at
  the bottom left. The art is the game itself; the interface is two small blocks.
- **Brawl Stars:** full-bleed key art, a small logo at the top left, a compact percent and a thin bar.
- **#DRIVE, A Hat in Time:** one logo on a plain field, a thin bar under it. Nothing else.
- **A Quiet Place:** a dark scene with one line of tip text.

What makes them look premium:
1. **The backdrop is the game,** not an illustration of it. No clip-art hills.
2. **One strong logo,** one focal point. No ribbons, badges or showcases around it.
3. **The loader is small and thin:** a hairline bar, a percent, one status word. Not a chunky striped bar.
4. **Slow motion only:** drifting, breathing, a single gesture that repeats. Nothing bounces for attention.
5. **Lots of dark negative space,** with the light concentrated where the eye should go.

## Plan
- **Boot:** the lobby's own night sky (navy to lavender, a soft horizon glow, fine stars, a few rising motes), so the
  screen is already "in" the world the player is about to see. One lockup in the middle: the Dice Shop's pair of
  rounded dice as real 3D models (not an icon), which roll and land on a six every few seconds, over the wordmark
  "ROLL A / DEFENSE" with a gold face, a dark extrusion and a thin tagline. At the bottom: a hairline gold progress
  line with a glowing head, the status in small caps on the left, the percent on the right, and one tip line.
- **Reveal:** instead of a fade, the sky lifts off the real lobby and the camera glides from an establishing shot
  (the plaza with the Dice Shop, the Hall of Rarities, the fountain and the portals) down into the player's camera
  while the logo rises away. The HUD comes back as the camera lands. In a run, a crane shot behind the character.
- **Type study:** the wordmark is the one display element. Candidates: Luckiest Guy (chunky, game-like), Montserrat
  Black (clean, modern), Bangers (comic). Labels in Montserrat Bold/Heavy.
- **Check:** desktop (1450 × 772) and phone (iPhone, 750 × 381) screenshots of the held boot screen and of frames of
  the glide, at least 2 critique rounds, final shots and NOTE.md here.
