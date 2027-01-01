#!/bin/bash
# pictures.sh: looks at new turrets outside Studio (TURRET-BUILD.md, "Looking at it"). From anywhere:
#   tools/turrets/pictures.sh look <Id> ...               close by, beside a player, on a phone, on a wall -> <Id>.jpg
#   tools/turrets/pictures.sh fight <Id> [seconds ...]    its real act and show against a small horde   -> <Id>_fight.jpg
#   tools/turrets/pictures.sh fight <Id>:24:close [...]   from a wall 24 studs high (0: the ground), nearer (or top, phone)
#       LOOK="x,y,z,fov" before it: where the camera looks and how wide (default 0,5,-14,44; the wall is 36 wide, 9 high, at Z 0 to 6)
#       CAM="x,y,z" before it: where the camera stands (behind the wall: 20,24,34)
#       HEALTH=0.2 before it: how much health the horde has, in seconds of the turret's DPS each (default 1.5)
#       MOBS=40 GAP=0.1 FROM=-60: how many monsters, seconds between two, the Z they come from.  WAVE=2, SEED=3, NEXT=4 (seconds until the next wave)
#       STATE="Die=Ruby": a state of its show that only a real player's profile gives (Dice Thrower)
#       BOSS=1 before it: the first one is a boss (the number: how many monsters come in all)
#       JUNK="RockGoat,StoneKeep" before it: items the player's full bag deleted (Junk Cannon)
#       WAVES=8 before it: it has stood so many waves already (Baby Volcano, Party Cake)
#       NIGHT=1 before it: by night
#       ASK=Snow before it: what its player chose on its card (Weather Jar)
#       AWAY="1-2.5,4-5" before it: in these seconds the player looks the other way (Garden Gnomes)
#       OVER=12 before it: so many flyers more, over what it stands on
#       TOWER="-7,7,21,0,12" AT="-9.4,12,6,90" WITH="CastleGiant,9.4,12,6,-90": a tower (x0,x1,height,z0,depth[,height of its battlements]) instead of the wall, where
#         it stands (x,y,z,yaw) and more turrets (Id,x,y,z,yaw;...).  HERO="x,y,z,yaw": the player.  LANE=2 SPEED=6: a wider, slower horde
#       BACK="-18,18,24,9,7.5" before a pilot's: one more structure (x0,x1,height,z0,depth) behind it, in the way of the camera
#       COMBOS=1 before it: with GameConfig.Combos (coats on monsters and what sets them off).  COAT="Tarred,-30": that one on whoever comes past that Z
#   tools/turrets/pictures.sh pilot <Id> [seconds ...]    its pilot's own screen, desktop and phone -> <Id>_pilot.jpg, <Id>_pilot_phone.jpg, and what
#       somebody else sees -> <Id>_pilot_seen.jpg.  HOW=Average (Idle, Perfect), ONLY=desktop (phone, seen), HEALTH, MOBS and so on as above
#       FONTS = the folder with Montserrat (npm i @fontsource/montserrat: node_modules/@fontsource/montserrat/files)
# Needs: lune, node with playwright (global), three (npm i three), python3 with Pillow. Set
#   LUNE = the lune program (default: lune)   THREE_DIR = the folder with node_modules/three
#   OUT = where pictures go (./pictures; what they are made of stays in its folder work and is written over next time)
set -e
OUT=$(mkdir -p "${OUT:-pictures}/work" && cd "${OUT:-pictures}" && pwd); LUNE=${LUNE:-lune}
export NODE_PATH=$(npm root -g) THREE_DIR=${THREE_DIR:-.}
cd "$(dirname "$0")/../.."
what=$1; shift || true
join() { python3 - "$@" <<'PY'
import sys
from PIL import Image
out, across, *files = sys.argv[1:]
ims = [Image.open(f) for f in files]; n = int(across); w, h = ims[0].size
sheet = Image.new('RGB', (w * min(n, len(ims)), h * ((len(ims) + n - 1) // n)))
for i, im in enumerate(ims): sheet.paste(im, (i % n * w, i // n * h))
sheet.save(out, quality=90); print(out)
PY
}
case $what in
look)
	$LUNE run tools/turrets/preview.luau "$OUT/work/look.json" "$@"
	for id in "$@"; do
		p="$OUT/work/${id}_"
		node tools/turrets/preview_shot.js "$OUT/work/look.json" "one|$id|${p}1.jpg|844|600" "line|$id|${p}2.jpg|844|600" \
			"phone|$id|${p}3.jpg|844|600" "wall|$id|${p}4.jpg|844|600" > /dev/null
		join "$OUT/$id.jpg" 2 "${p}1.jpg" "${p}2.jpg" "${p}3.jpg" "${p}4.jpg"
	done ;;
fight)
	real=$1; id=${1//:/_}; shift
	[ $# = 0 ] && set -- 2 3 4 5 6 7
	$LUNE run tools/turrets/film.luau "$OUT/work/$id.json" "Real:$real" "$@"
	node tools/turrets/preview_shot.js "$OUT/work/$id.json" "film||$OUT/work/${id}_f%.jpg|900|600|0:$(($# - 1)):1" > /dev/null
	frames=(); for ((i = 0; i < $#; i++)); do frames+=("$OUT/work/${id}_f$(printf %04d $i).jpg"); done
	join "$OUT/${id}_fight.jpg" 3 "${frames[@]}" ;;
pilot)
	id=$1; shift
	[ $# = 0 ] && set -- 3 4 5 6 7 8
	for as in ${ONLY:-desktop phone seen}; do
		w=1280 h=720 sharp=1 end=_$as; unset PHONE SEEN
		case $as in desktop) end= ;; phone) export PHONE=1; w=844 h=390 sharp=1.5 ;; seen) export SEEN=1; w=900 h=600 ;; esac
		PILOT=${HOW:-Average} $LUNE run tools/turrets/film.luau "$OUT/work/${id}_$as.json" "Real:$id" "$@"
		node tools/turrets/preview_shot.js "$OUT/work/${id}_$as.json" "film||$OUT/work/${id}_${as}_f%.jpg|$w|$h|0:$(($# - 1)):1|$sharp" > /dev/null
		frames=(); for ((i = 0; i < $#; i++)); do frames+=("$OUT/work/${id}_${as}_f$(printf %04d $i).jpg"); done
		join "$OUT/${id}_pilot$end.jpg" ${ACROSS:-2} "${frames[@]}"
	done ;;
*) sed -n 2,26p "$0" ;;
esac
