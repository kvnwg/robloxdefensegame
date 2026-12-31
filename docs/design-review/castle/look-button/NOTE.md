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

**How far a tap reaches:** one button, 1 PART / ROW / ALL. ROW = parts of the same kind that touch, side by side or on top of each other.

**Drawing:** a wall is never made again for another colour. Banners and flags hang as small looks of their own, the same in every
material; a roof or battlements in another colour or form is one more look, merged on the player's machine the first time it is needed.
Only what the four materials wear by themselves is baked in Studio.

**Data:** `Data.CastleTrims` (colours, tops, signs, the 55 outfits), `Util.CastleTrim` (a part's choice as a short text, who may wear what).
