# Structure models from the Creator Store: shortlist (2026-12-16)

The user, word for word:
> also use roblox assets for really nice structures that we can use

This is a desk scout by a cloud session, which has no Studio. **Nothing here has been seen in the game yet.** The
in-context screenshots, the pick and the wiring are the PC session's job: see `BRIEF.md` in this folder.
I looked at the sellers' own thumbnails and preview images. They are not in this repo (third-party images in a
public repo), so every asset is a link: `https://create.roblox.com/store/asset/<id>`.

## How I searched

- **Searches:** 134 search terms on the Creator Store API, 2 pages each, and 15 core terms 8 pages deep. Every kind
  we build got at least 7 terms:
  - walls: castle wall, palisade, log wall, stake wall, battlement ...
  - barricades: spiked barricade, sandbag barricade, cheval de frise, anti cavalry spikes ...
  - huts and rooms: low poly hut, wooden hut, toon house, viking house, barracks ...
  - towers and keeps: castle keep, watchtower, guard tower, archer tower, modular castle ...
  - platforms: wooden platform, wooden deck, scaffold, watch platform ...
  - spikes: wooden spikes, spike trap, pike wall, wooden stakes ...
  - whole kits: castle kit, medieval kit, synty, kaykit, quaternius, kenney castle, tower defense kit ...
- **What I read:** the details of 8,012 models (triangles, MeshParts, scripts, votes, price, date, creator). I looked
  at the thumbnail of every model that passed the filters, and at the preview images of every pack below.
- **Downloaded:** the 3 Roblox-owned Synty Dungeon packs, listed piece by piece. They are the only kits the asset
  service serves without a login.
- **Filters** (Design quality bar, Asset rules):
  - no scripts;
  - at most about 8k triangles per wall or hut piece and 25k per keep;
  - no realistic or photo textures;
  - **recolourable**: our 10 tiers, 12 styles and 4 mutations are colours;
  - one family for every kind;
  - a trustworthy source: no re-uploads of other people's packs;
  - looks right in a bright, chunky, low-poly world.

## Ours today (the bar to beat)

`ItemModels` builds every structure from boxes: flat colours, gold trims from Legendary, merlons, banners, and no
sloped roofs or modelled detail. See `../fortresses/after-desktop-legendary.jpg`,
`../fortresses/after-desktop-infinite-player-view.jpg` and `../falling-stacks/01-keep-on-shack.jpg`. Next to the soft
Grasslands world (round trees, grass, the carved plaza) they read as toy blocks: one shape (a box), one material, and
details glued on.

A kit wins only if it brings real shapes (pitched and cone roofs, timber frames, ladders, stairs, spikes) **and**
keeps our tier colours.

## Verdict

1. **Try first: RabiMaster9, "【RTS】Medieval Fantasy Low Poly".**
   - It is the only family whose parts take `Color` (no image textures, recolourable folders), so tiers, styles and
     mutations keep working.
   - It is the only one that covers every kind we build, plus spikes and a barracks.
   - The free 16-model sampler can be judged in the game today. The full pack is $2.99 (the user buys it).
   - Risk: a brand-new seller with 0 votes who mass-produces packs. Its look is simple, made to be seen from high
     above. It has to beat ours in the screenshots, or we don't use it.
2. **Runner-up: Flojuhu "Low Poly Medieval Pack" with the "Plaza Kit".**
   - The prettiest renders: a storybook castle in cream stone with red cone roofs.
   - But every piece is coloured by one shared texture (no tier colours), the set is small (no spikes, few towers),
     and the seller is new too.
   - Free 8-part sample to try if the first fails.
3. **Free and trusted, for single pieces only: Roblox's Synty Dungeon packs.**
   - Spiked barricades, sharpened stakes, a wooden deck with supports, a brazier.
   - Dark, gritty and texture-coloured, so not a family for us. Use a piece only if it beats ours next to the chosen
     family.
4. **Everything else: rejected.** See the tables below, with the reason for each.
5. **Stays code-built whatever is picked:** the invisible hitbox, turret slots, collision walls, passages, fortress
   collapse cells, and any kind where no kit piece wins in the screenshots. The kit only replaces the look
   (`Util.StructureKits`, `BRIEF.md`).

## Families tried

Columns: triangles, MeshParts and scripts are from the Creator Store data ("–" = not listed). Votes are up/down.

### 1. RabiMaster9: 【RTS】Medieval Fantasy Low Poly (try first)

| Asset | Tris | MeshParts | Scripts | Votes | Price | Date |
|---|---|---|---|---|---|---|
| [16 Free Models (sampler) 103418393425079](https://create.roblox.com/store/asset/103418393425079) | 16,116 | 189 | 0 | 0/0 | free | 2026-09-24 |
| [1300 Models (full pack) 140095403706545](https://create.roblox.com/store/asset/140095403706545) | – | – | – ("Static models. No scripts.") | 0/0 | $2.99 | 2026-09-24 |

- **Look:** flat-shaded low poly with no textures at all; chunky, simple shapes. From the previews:
  - a grey crenellated castle keep with teal cone turrets and stone stairs;
  - a thatched round cottage;
  - a red-roofed barracks with columns;
  - a wooden watchtower on stilts with a ladder;
  - a windmill and a spiked roller.

  The renders use a muted grey, teal and terracotta palette, all of it recolourable.
- **What's in it** (seller's counts):
  - 132 defenses, walls, towers and traps;
  - 134 buildings and landmarks;
  - 88 magical facilities and encampment pieces;
  - 160 vehicles, ships and siege engines;
  - 136 waterfront and public works;
  - also 105 soldiers, 173 monsters, 54 animals.

  The sampler has: castle keep, barracks, thatched cottage, windmill, bombard cannon, spiked roller, fishing boat,
  handcart, 4 units, 3 creatures and an oak tree.
- **Why it wins:**
  - **Recolouring.** "No image textures; recolor parts with Studio's Color tool", "TeamColor and NonTeamColor folders",
    "separate meshes". Our tier and style colours paint straight onto it, and `addMutationEffect` (a Color lerp) works.
  - **Coverage.** By the seller's categories, every kind we need, and likely pieces for items named after things:
    Log Hut, Tent Camp, Tower Hut, Watchtower Post, Scaffold Deck, Barn Fortress, Stilt Platform (check after
    purchase: only the sampler's 16 are known). The sampler already has the Barracks of the new fix-list line.
  - **Light:** about 1,000 triangles per sampler model.
  - **Cheap,** with a free sampler to judge first. Static.
- **Risks:**
  - 27 packs in under 5 months (3,000 foods, 986 trees, 1,300 RTS models ...) with no ratings yet: almost certainly a
    scripted pipeline. Pieces may be plain or uneven.
  - Made for a top-down strategy camera, so up close at our camera it may look bare.
  - Check every piece in context, and reject any that looks generated or empty.

### 2. Flojuhu: Low Poly Medieval Pack and Plaza Kit (runner-up)

| Asset | Tris | MeshParts | Scripts | Votes | Price | Date |
|---|---|---|---|---|---|---|
| [Medieval Pack, Castle & Village (20) 100600199138529](https://create.roblox.com/store/asset/100600199138529) | 3,768 | 26 | 0 | 0/0 | $2.99 | 2026-10-11 |
| [Plaza Kit, 55 Modular Parts 100410269412377](https://create.roblox.com/store/asset/100410269412377) | 7,402 | 72 | 0 | 0/0 | $4.99 | 2026-10-09 |
| [Plaza Kit Free Sample (8 parts) 70725527478070](https://create.roblox.com/store/asset/70725527478070) | 1,200 | 11 | 0 | 0/0 | free | 2026-10-09 |
| [Mega Bundle, 5 packs 85434617576495](https://create.roblox.com/store/asset/85434617576495) | 25,022 | 161 | 0 | 0/0 | $9.99 | 2026-10-12 |
| [Medieval Village, ready map 82397396858988](https://create.roblox.com/store/asset/82397396858988) | 28,570 | 326 | 0 | 0/0 | $5.99 | 2026-10-11 |

- **Look:** a bright storybook castle: cream stone, red cone roofs with flags, green banners with a gold diamond,
  orange timber doors, braziers that glow. Clean silhouettes; the best renders of any family here.
- **Built well:**
  - an 8-stud grid with pivots on grid points;
  - collision proxies on the gate and door walls;
  - very light: about 190 triangles per piece.
- **Why not first:**
  - The colour comes from one shared 256 × 256 palette texture. `Color` doesn't tint a MeshPart that has a
    `TextureID`, so there are no tier colours, no Magma or Crystal styles and no mutation tints without new palette
    textures.
  - Small set: castle wall, round tower, tower roof, gate, 3 half-timbered walls and props, plus the Plaza Kit's
    walls, floors, stairs, platforms, railings and roofs. No spikes, no barricade, one tower.
  - New seller, 0 votes.

### 3. Roblox: Synty Dungeon packs (free, official; single pieces only)

| Asset | Tris | MeshParts | Scripts | Votes | Price | Date |
|---|---|---|---|---|---|---|
| [Basement & Goblin Camp 6933905899](https://create.roblox.com/store/asset/6933905899) | 102,885 | 179 | 0 | 288/12 | free | 2021-06-10 |
| [Cave & Castle Interiors 6934021345](https://create.roblox.com/store/asset/6934021345) | 162,088 | 271 | 0 | 679/21 | free | 2021-06-10 |
| [Weapons & Props 6933790012](https://create.roblox.com/store/asset/6933790012) | 141,121 | 234 | 0 | 282/18 | free | 2021-06-10 |

- **Trust:** uploaded by Roblox and "officially licensed for use in any Roblox game". The most trusted source here.
- **Pieces that fit our kinds** (I listed the downloaded files; sizes in studs as stored):

  | Use | Pieces |
  |---|---|
  | spiked barricades | `SM_Prop_Goblin_Spikes_01`–`04` (6 × 9 × 7 to 15 × 10 × 4) |
  | sharpened stakes | `SM_Prop_Log_Spike_01`–`09` (7–11 tall), `Log_Spike_Large_01/02` (16 tall) |
  | spiked fences | `SM_Env_SpikeFence_01/02` (17 and 9 long) |
  | palisade | `SM_Prop_Goblin_Fence_01/02` (7 long) |
  | lookout | `SM_Prop_Goblin_Tower_01` (11 × 21 × 10) |
  | tents | `SM_Prop_Goblin_Tent_01`–`03` |
  | wooden decks | `SM_Env_Wood_Platform_01`–`04` (15 × 12 and 17 × 18), `Wood_Supports_01/02`, `Wood_Railing_01/02` |
  | other | `SM_Prop_Brazier_01`, `SM_Env_Portcullis_01`, `SM_Prop_Trap_Spikes_01` |

- **Why not the family:**
  - A dungeon and goblin camp in Synty's darker, gritty palette.
  - Every mesh is coloured by one shared atlas texture, so no tinting.
  - No castle exteriors.

  Worth a look only for the spiked ring (another builder makes it) or a deck, next to the chosen family.

### 4. Lukami_th: Modular Castle Kit x60 and Hut Pack x30

| Asset | Tris | MeshParts | Scripts | Votes | Price | Date |
|---|---|---|---|---|---|---|
| [Low Poly Modular Castle Kit x60 130789024085050](https://create.roblox.com/store/asset/130789024085050) | 59,186 | 60 | 0 | 0/0 | $2.99 | 2026-10-07 |
| [Low Poly Hut Pack x30 101810778069551](https://create.roblox.com/store/asset/101810778069551) | 153,564 | 30 | 0 | 0/0 | $2.99 | 2026-09-30 |

- **Look:**
  - The castle kit has light grey brick-textured walls, square and round towers with blue slate cone roofs,
    gatehouses with a portcullis and a drawbridge, and ruined variants.
  - The hut pack has charming chunky cabins: log, thatch, leafy roofs, stilt huts, a watchtower.
- **Verdict: no.**
  - One MeshPart per model, each with its own texture: no recolouring, and a fortress room would crumble as one block.
  - The seller mass-produces: 430 assets in 4 months, many of them with scripts.
  - About 5k triangles per hut, and a brick texture that clashes with flat low poly.
  - The huts are a good reference for our own rooms' shapes.

### 5. NoduoDev: Fantasy Defense Kit and Tower Defense Kit Vol. 2

| Asset | Tris | MeshParts | Scripts | Votes | Price | Date |
|---|---|---|---|---|---|---|
| [Fantasy Defense Kit, 13 Stylized Builds 126145822876325](https://create.roblox.com/store/asset/126145822876325) | 52,817 | 13 | 0 | 0/0 | $4.99 | 2026-09-30 |
| [Tower Defense Kit Vol. 2 94086031449985](https://create.roblox.com/store/asset/94086031449985) | 166,596 | 17 | 0 | 0/0 | $4.99 | 2026-10-03 |

- **Look:** hand-painted towers, a spiked barricade, a spike trap plate, ballista towers, a keep.
- **Verdict: no.**
  - The seller says the models are AI-generated (Meshy), the look the user calls cheap.
  - One MeshPart each, about 10k triangles and a 1024 px texture each, no recolouring.

### 6. itsurixd666: Low Poly Fantasy Lobby Asset Kit (Lite, Painted, Detailed)

| Asset | Tris | MeshParts | Scripts | Votes | Price | Date |
|---|---|---|---|---|---|---|
| [Lite 93644627437175](https://create.roblox.com/store/asset/93644627437175) | 75,928 | 518 | 0 | 0/0 | free | 2026-11-08 |
| [Painted 134262948509240](https://create.roblox.com/store/asset/134262948509240) | – | – | – | 0/0 | $4.99 | 2026-11-08 |
| [Detailed 109782243689722](https://create.roblox.com/store/asset/109782243689722) | 884,090 | 518 | **2** | 0/0 | $9.99 | 2026-11-08 |

- **Verdict:** no for Painted and Detailed. Their textures are muddy and look generated; Detailed has scripts and 884k
  triangles.
- Lite has the same shapes in flat colours (only a tiny thumbnail to judge). It is a lobby kit: walls, towers, gates,
  fences, tents, no spikes. **A third try**, only if 1 and 2 both fail.

### 7. Other kits looked at and dropped

| Creator: asset | Tris | Scripts | Votes | Price | Why not |
|---|---|---|---|---|---|
| StellaStudioGames: [Medieval Castle Pack 88892417702361](https://create.roblox.com/store/asset/88892417702361), [Fantasy Kingdom Pack 83943650201907](https://create.roblox.com/store/asset/83943650201907) | 7,286 / 8,474 | 0 | 0/0 | $2.99 each | noisy realistic stone texture on plain cylinders and boxes; few pieces |
| Tridgery: [Castle/Medieval Asset Pack 12007890134](https://create.roblox.com/store/asset/12007890134) | 192,339 | 0 | 39/1 | free | grey default-material walls with merlons, a plain round tower: dated and flat next to our world; heavy |
| xytlay: [Castle Kit, 19 pieces 132876393502425](https://create.roblox.com/store/asset/132876393502425) | 51,048 | 0 | 0/0 | $6.99 | realistic sandstone textures |
| tmhorvath: [Castle Wall Kit 71055421708348](https://create.roblox.com/store/asset/71055421708348) | 6,992 | 0 | 0/0 | $4.99 | realistic cobblestone texture |
| Iampopo1701: [120+ Fantasy Dungeon & Castle Kit 78750224504581](https://create.roblox.com/store/asset/78750224504581) | 6,324 | 0 | 0/0 | $14.99 | plain primitive blocks, no better than ours |
| dgd419: [Medieval Village Kit - Lite 70880145003040](https://create.roblox.com/store/asset/70880145003040) | 1,558 | 0 | 0/0 | free | flat-coloured but primitive (AssetForge blocks); full kits paid |
| B00Mio: [Low Poly Village Kit 6985263563](https://create.roblox.com/store/asset/6985263563) | 77,256 | 0 | 87/3 | free | textured timber houses, no defenses |
| Mehdiw8: [Village Pack Low Poly 9069668223](https://create.roblox.com/store/asset/9069668223) | 72,693 | 0 | 78/2 | free | looks like a re-upload of a paid pack: licence unclear |
| silestiarii: [Fantasy Houses Pack 99035061910645](https://create.roblox.com/store/asset/99035061910645) | 267,115 | 0 | 0/0 | free | storybook mushroom houses: off-theme and heavy |
| AFK Works: [Asset Pack Medieval 121230482146932](https://create.roblox.com/store/asset/121230482146932) | 22,663 | 0 | 0/0 | free | tents and props only |
| ShadowSteps: [Low Poly Medieval Pack, 50 props 102758664412688](https://create.roblox.com/store/asset/102758664412688) | 22,988 | 0 | 0/0 | $2.99 | props only, no buildings |

### 8. Spike-only models (if the chosen family has no spikes)

All free with no scripts, from mixed sources and mostly older:
- Kaneke: [Spike Barricade 3045545633](https://create.roblox.com/store/asset/3045545633) (1,834 tris; chunky
  sharpened stakes, the best of these) and [Sandbag Spike Barricade 3045544506](https://create.roblox.com/store/asset/3045544506)
  (6,378 tris).
- OmegonRex: [Spiked Barricade 541710315](https://create.roblox.com/store/asset/541710315) (35/5 votes, 3,888 tris; a
  cheval de frise with a 2016 look).
- ZectorHQ: [Spiked barricade 11945679138](https://create.roblox.com/store/asset/11945679138) (2,868 tris).
- dertysst: [Pallisade 83615372137551](https://create.roblox.com/store/asset/83615372137551) (1,632 tris; dark logs
  with rope bands).
- GUYMEME1: [Wooden spike 9186087845](https://create.roblox.com/store/asset/9186087845) (198 tris).

Mixing these with a kit breaks "one family"; prefer the family's own traps, or Synty's spikes.

### Rejected as a class

- **The most-voted old "castle" models:** 2010s builds from parts with realistic stone textures, or rips of other
  games and films.
- **Re-uploads with injected scripts:** the description says "no scripts" and the data says there are some. Also
  re-uploads of paid packs (Synty and others) under other names: licence unclear.
- **AI meshes:** "cube3D" models and single-mesh ~20k-triangle models from 2025.

## How they compare

| Family | Fits our look | Takes our colours | Covers our kinds | Weight | Trust | Price |
|---|---|---|---|---|---|---|
| RabiMaster9 RTS | probably, if it isn't too bare up close | **yes** (Color, team-colour folders) | **all**, plus spikes and a barracks | very light | new seller, 0 votes | sampler free, full $2.99 |
| Flojuhu | **best renders** | no (one texture) | walls, towers, gates, decks | very light | new seller, 0 votes | $2.99–$9.99, 8-part sample free |
| Synty Dungeon | darker, dungeon | no (atlas) | spikes, decks, braziers | medium | **Roblox, licensed** | free |
| Lukami_th | huts yes, castle no | no | partly | heavy per piece | mass seller | $2.99 each |
| NoduoDev | AI meshes | no | towers, spikes | heavy | says AI | $4.99 each |

## Mapping, if the RabiMaster9 sampler passes

The models are miniatures (made for a strategy map). `Util.StructureKits` scales each one uniformly to the footprint;
nothing is stretched, and flat colours scale up without blur.

**Turret roof slots sit on the box's top**, so anything that carries turrets needs a flat top at that height. Choose
flat-topped pieces (keeps, crenellated towers, decks) for rooms, platforms and fortress rooms. Pitched roofs only work
where no turret goes.

| Ours (Kind, tiers) | Footprint (studs) | Kit piece | Fit | Notes |
|---|---|---|---|---|
| Wall, Common–Rare | 8×4×1 to 10×5×2 | full pack: palisade or stone wall segments (Defenses) | `Width` | thickness may stick out a little; no slots |
| Barricade, Common–Rare | 5×3×3 to 8×5×3 | sampler "Spiked Roller"; full pack spiked barricades | `Footprint` | no slots |
| Room, Common–Rare | 12×8×12 to 16×10×16 | items that name a hut, tent, barn or tower: the matching full-pack piece; sampler "Thatched Cottage", "Barracks" | `Footprint`, `MaxHeight` ~1.2 | needs a flat top for the roof slot; door at the front centre, at least 4 wide; passages (see BRIEF) |
| Platform, Rare–Cosmic | 12×1×12 to 22×1×22, deck 6–16 high | full pack watchtower and scaffold decks (Defenses, Waterfront); else Synty decks | `Footprint` | deck top = box top (turrets stand there) |
| Fortress keep: the centre of a 3 × 3 (Divine+ rooms, Infinite barricade) | room 14–17 wide, 1.6× room height | sampler "Castle Keep" | `Footprint`, `MaxHeight` ~1.1 | flat crenellated top: suits the roof slot |
| Fortress tower: corners of grids 3+ wide or deep (Legendary+ walls, Mythic+ rooms, Celestial+ barricades) | room 12–17 wide, 1.35× | full pack towers (Defenses) | `Footprint` | crenellated tops; cone roofs only if no turret goes there |
| Fortress plain room, Epic+ | room 11–17 wide, about 0.72× (barricades 0.6×) | stays code-built, or a full-pack stone hall | | they crumble room by room; keep the floor slab |
| Lantern | | (lanterns are being removed) | | |

Per item, `Data.StructureKits.Items` can pick a piece by name. Log Hut, Tent Camp, Tower Hut, Watchtower Post, Scaffold
Deck, Barn Fortress and Stilt Platform are likely to have a match in a 1,300-model medieval pack (check after
purchase).

## Pieces for the new structures (other fix-list lines)

Not this line's job (other builders make these), but the same family helps keep one look:

| New structure | Where a piece may come from |
|---|---|
| Spiked ring | full RTS pack traps; Synty `Goblin_Spikes_01`–`04`, `Log_Spike_*`; Kaneke 3045545633 |
| Barracks (trains soldiers) | RTS sampler "Barracks"; the full pack's 105 soldiers (static: they would need our own animation) |
| Flame brazier | Flojuhu brazier (texture-coloured); Synty `SM_Prop_Brazier_01`; full RTS pack (check) |
| War bell, lightning pylons | full RTS pack "magical facilities", "townscape" (check after purchase) |
| Pendulum axe arch, launch pad | nothing seen; build them |
