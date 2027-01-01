#!/usr/bin/env bash
# Takes the pictures of several looks, four at a time. How to use it: docs/art/mockups.md.
#
#   GODOT=/path/to/godot tools/mockups/render.sh PROJECT OUT LIST [NAME ...]
#
# PROJECT  the copy of the game that has the looks, never the game itself
# OUT      a folder for the pictures; each look gets its own folder in it
# LIST     lines of "name | switches | words" (see film.gd); # starts a remark
# NAME     take only these looks
#
# SIZE=half (the default) is for your own eyes, SIZE=full for the owner.
# STAGE=9, JOBS=4 and LIMIT=200 (seconds for one look) can be set the same way. EVERY=1 also
# saves the moving pictures between the shots.
set -u
[ $# -ge 3 ] || { sed -n 2,16p "$0"; exit 2; }
project=$(realpath "$1"); mkdir -p "$2"; out=$(realpath "$2"); list=$(realpath "$3"); shift 3
: "${GODOT:?set GODOT to the Godot program}"
case "${SIZE:-half}" in
	full) size="1170 2532 3" ;;
	half) size="878 1899 2.25" ;;
	small) size="585 1266 1.5" ;;
	*) echo "SIZE is full, half or small"; exit 2 ;;
esac
screen=""; [ "$(uname)" = Linux ] && screen="xvfb-run -a"

one() {
	local name=$1 switches=$2 words=$3
	rm -rf "${out:?}/$name"; mkdir -p "$out/$name"
	timeout "${LIMIT:-200}" $screen "$GODOT" --path "$project" --rendering-method mobile \
		--audio-driver Dummy --fixed-fps 30 -s res://tools/mockups/film.gd -- \
		"$out/$name" $size "${EVERY:-0}" "${STAGE:-9}" "$switches" "$words" --clean \
		< /dev/null > "$out/$name/log.txt" 2>&1
	local code=$? made
	made=$(find "$out/$name" -name '*.png' -o -name 'f*.jpg' | wc -l)
	if [ $code -ne 0 ] || [ "$made" -eq 0 ] || grep -q "SHADER ERROR\|SCRIPT ERROR\|film.gd: ERROR" "$out/$name/log.txt"; then
		echo "$name: FAILED (code $code, $made pictures)"; grep -m5 -A3 "ERROR" "$out/$name/log.txt"; return 1
	fi
	echo "$name: $made pictures"
}

failed=0
while IFS='|' read -r name switches words; do
	name=$(echo $name); switches=$(echo $switches); words=$(echo $words)
	case "$name" in ''|'#'*) continue ;; esac
	if [ $# -gt 0 ]; then case " $* " in *" $name "*) ;; *) continue ;; esac; fi
	while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-4}" ]; do wait -n || failed=1; done
	one "$name" "$switches" "$words" &
done < "$list"
while [ -n "$(jobs -rp)" ]; do wait -n || failed=1; done
exit $failed
