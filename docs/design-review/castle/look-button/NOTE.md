# The LOOK button (2026-12-31)

The user: "but what i also want to give the players is freedom. where they can build their unique looking castles as well." and "i want it
to feel like a gaem where u can actualyl build a sick looking castle". Looks are free, change at any time, never change strength.

## Plan

**What a castle game with good looks does** (docs/reference-notes.md): the outline tells castles apart before any detail does, so the
biggest choice is what stands on top (battlements or roof, and which). Colour comes second and stays in three places: walls, roof, cloth.
The sign on the cloth is the player's own mark. Everything else (joints, stones, wood) belongs to the material and isn't a choice.

**Three choices, one at a time:**

| Tab | What | Everybody has | Comes with rolled structures |
|---|---|---|---|
| WALLS | stone, timber, sandstone, marble | all four | an outfit each: walls, top, colours and a sign of its own, in one tap |
| TOP | battlements or a roof, and the roof's colour | 4 battlements, the pointed roof, 10 colours | horns, dome, spire |
| FLAG | the sign on banners and flags, and their colour | 8 signs or none, 10 colours | a sign each (55) |

**How far a tap reaches:** one button that goes round: THIS WALL, THIS ROW: 6, ALL WALLS: 14, EVERYTHING: 41 (only those that differ). ROW = parts of
the same kind that touch, side by side or on top of each other. What will change is outlined white before one taps.

**Drawing:** a wall is never made again for another colour. Banners and flags hang as small looks of their own, the same in every
material; a roof or battlements in another colour or form is one more look, merged on the player's machine the first time it is needed.
Only what the four materials wear by themselves is baked in Studio.

**Data:** `Data.CastleTrims` (colours, tops, signs, the 55 outfits), `Util.CastleTrim` (a part's choice as a short text, who may wear what).

Names, requests, who may what: `../BUILD.md` Part G "LOOK".

## Pictures (not Studio: the real screen code and the real cubes, drawn outside the game)

| Picture | What |
|---|---|
| `choice-desktop.jpg`, `choice-phone.jpg` | WALLS, TOP, a roof's colour, FLAG for everything |
| `three-castles.jpg`, `three-castles-player.jpg` | three players, the same eight shapes: stone and timber with violet domes and stars; timber with horns, green roofs and a skull; marble with teal spires and hearts. From outside, and from where a player stands (the first desktop size, the others phone) |
| `special-rooms.jpg` | Kitchen, Forge, Windmill, Water Spout in looks somebody picked |
| `saved-and-friends-phone.jpg` | what a friend is about to build, and the saved castles, in their looks |

## Critique

**The choice, round 1.** Reads at once: colours, signs and the gold reach button need no words. Wrong: the brush looked like an eraser; the
castle parts on the cards were too small to tell stone from marble; so were the silhouettes of the tops; an empty hole before the page button; on a phone the strip
covered the lower half of the very room one is dressing. *Now:* a paint roller; pictures cropped to the part; silhouettes as wide as the card; dents for empty
places; the camera moves over when the chosen part lies low.
**Round 2.** Fine lines ran through the silhouettes on a desktop (half pixels). *Now* their squares are whole pixels. On a phone the part's foot still
goes under its name; what one is choosing (wall, top, banner) is free. A rolled look's card shows its walls and roof; its sign is small there and big under FLAG.

**The castles, round 1.** From far away they are three castles by roof and colour alone. Wrong: every window bay of a tower had a banner, four storeys high: wallpaper; the sword read as a
cross turned upside down; the marble walls' pink tiles clashed with every roof but the pink one. *Now* a storey with another one on it hangs half as many; the sword has a
broad blade, a hilt and a knob; the tiles are grey.
**Round 2.** White cloth on marble is hard to see: that is a player's choice, the strip shows it. The small banners beside a window had a plus that became a
white cross on red. *Now* a long diamond. **Still weaker than the rest:** a look from a rolled structure is one of the four walls with other trimmings; of the 55 only three have stonework of their own (`../stonework/NOTE.md`). A square
dome is flat on top from close by.
**Special rooms.** A Kitchen, Forge, Windmill or Water Spout that wears a sign had a flagpole beside its chimney or sails. *Now* none has one, and no banner hangs
behind its hatch, its fire or a lion's head (`special-rooms.jpg`); the other banners and the colours stay. How the four rooms themselves look: `../room-looks/NOTE.md`.

**Found by the tests on the way** (castles that wear everything, `cube_tests`): tiles of steep roofs and domes shimmered where two lay on top of each other; a flag's mast stood in the
corner post of a railing; the end of a dome's pennant hung too far out and dropped first. All three fixed.
In two random castles a banner hung down into the roof or the battlements of a lower part beside it. *Now* no banner hangs there.
And in the castle that builds itself up after the wave, a wall that lacked only its big front could stand still for a second: now about 0.6 s at most.

## What it costs

| | Before | Now |
|---|---|---|
| Looks baked in Studio | 614 | 625 (banners and flags on their own; the walls lost theirs) |
| A castle that wears what its material has | all baked | all baked |
| All 60 parts of the Summit in other colours, a dome and another sign | | 21 meshes more on the player's machine, about 0.27 s of merging (an estimate) spread over frames, once; 23 to 28 parts: 14 to 16 meshes, 0.2 s |
| Battlements only | | 21 small meshes, 0.12 s |
| Drawn parts, triangles (Summit) | 617, 543,000 | 691, 566,000 with banners wherever there is room |

Everybody in the run merges the colours they see for themselves; what two parts share is made once.

## Only Studio can show
How long a colour really takes to appear (the plain stones stand in until the mesh is there), whether ViewportFrame pictures on the cards come in quickly (at most 7 at a time, they don't
move), whether the white outlines stay thin on a phone, and whether anybody finds LOOK.
