#!/bin/bash
# pictures.sh: looks at new turrets outside Studio (TURRET-BUILD.md, "Looking at it"). From anywhere:
#   tools/turrets/pictures.sh look <Id> ...               close by, beside a player, on a phone, on a wall -> <Id>.jpg
#   tools/turrets/pictures.sh fight <Id> [seconds ...]    its real act and show against a small horde   -> <Id>_fight.jpg
#   tools/turrets/pictures.sh fight <Id>:24:close [...]   from a wall 24 studs high (0: the ground), nearer (or top, phone)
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
*) sed -n 2,9p "$0" ;;
esac
