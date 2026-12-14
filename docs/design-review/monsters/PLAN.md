# Monster overhaul: plan (user request 2026-12-14)

> "full monster design overhaul. i need actual monsters, designed well and looking really cool with smooth
> animations. there should be some really good ones in the creator store u can use"

## Source: one asset family
Free Creator Store monsters fall into three groups:
- **Fan copies of other games** (SCP, Godzilla, Rainbow Friends, Bendy, Fortnite, Fallout). Not allowed: no recreating other games' characters.
- **Old part-built models**: dated and inconsistent.
- **The "cube3D" library**: one consistent set of stylized textured meshes covering almost every creature type.

Rule from the quality bar: one asset family per game, so the monsters come from the cube3D library. Each candidate is
inserted, its scripts stripped, and screenshotted next to the others and in the world before it is used.

## Candidates (cube3D, free)
| Archetype | Candidates (asset id) |
|---|---|
| Biped brute / ogre | Cyclops Creature 91525684510002, Cryptid 86674870335743, Yeti 83262567074825, Monster 86457146175047 |
| Small imp / runner | Demon Imp 101937420896514, Baby Monster 120714450466007 |
| Bug / crawler | Robot Beetle 125026522655974, Lava Bug 136772096670849, Scorpion Monster 80371260034753, Scorpion Creature 137654262833008, Robotic Scorpion 87792539450404 |
| Blob / slime | Blob Monster 118199202383887, Ovoid Creature 80634528335331, Monster Block 98821431446238 |
| Eye / caster | Eye Monster 109279733723566, Eyeball Monster 72542899422238 |
| Plant / tree | Root Monster 122111681855773, Treant 77794249514836, Monster Tree 110122373737625 |
| Ghost | Specter 79167182084392, Phantom Creature 76280417664732, Spectral Beast 133462583032477 |
| Sea | Sea Serpent 132242083560237, Fish-person 117420549160722, Dragon-cephalopod 72608423593112 |
| Crystal / ice | Crystal Creature 114557588941870 |

Still to search: bats / birds / hawks (flyers), crab, gargoyle, golem, hydra, wolf/jackal, mushroom, turtle, knight armour,
witch, angel/sky guardian.

## Animation (smooth, not floaty)
- **Bipeds** (imp, cyclops, yeti, fish-person, cryptid): `auto_setup_avatar` (Development) rigs the mesh as an R15
  character, then it gets real walk / run / attack animations, played by an Animator on the client.
- **Everything else** (bugs, blobs, serpents, eyes, trees): `segment_mesh` splits the mesh into up to 5 named parts
  (body, head, legs, tail); Motor6Ds join them and the existing client `EnemyAnimController` drives them procedurally
  (legs scuttle, tails sway, blobs squash and stretch, flyers flap).
- Monsters animate only within the existing 150-stud radius; distant ones stay static (performance).

## Integration
- Prepared models go in `ServerStorage.MonsterKit.<Id>` (scripts stripped, anchored-free, PrimaryPart root at the feet,
  `Kit` attributes for height and walk style).
- `EnemyModels` clones the kit model when `Enemies.<e>.Model` names one (else today's procedural archetype), scales it
  to `Size`, tints it with the enemy `Color` only where the design asks, and keeps the hitbox and health-bar contract.
- Bosses use the same family at 3–6x with an aura and a crown/horn accessory.
- Review: screenshots at the player camera and on a phone, per world, in `docs/design-review/monsters/`.
