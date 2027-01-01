#!/usr/bin/env bash
# Makes a Mac app in which the owner plays one stage and switches its looks.
# How to use it: docs/art/mockups.md.
#
#   GODOT=/path/to/godot TEMPLATES=/folder tools/mockups/mac_app.sh PROJECT WORK LIST NAME
#
# PROJECT    the copy of the game that has the looks; it is not changed
# WORK       a folder for the work; the app is WORK/NAME.zip
# LIST       the stage and its switches, such as stage9_looks/tryout.json
# NAME       the name of the app, such as "Mirror Stage 9"
# TEMPLATES  the folder with macos.zip from Godot's export templates of the same version
#
# LEAVE="assets/sets/bridge/*,levels/*" leaves out files that the stage does not use.
# LINUX=1 also makes WORK/linux/app, the same game for this machine, to try it without a Mac.
# It needs linux_release.x86_64 in TEMPLATES.
set -eu
[ $# -eq 4 ] || { sed -n 2,18p "$0"; exit 2; }
project=$(realpath "$1"); mkdir -p "$2"; work=$(realpath "$2"); list=$(realpath "$3"); name=$4
: "${GODOT:?set GODOT to the Godot program}" "${TEMPLATES:?set TEMPLATES to the folder with macos.zip}"
templates=$(realpath "$TEMPLATES")
copy="$work/project"
mkdir -p "$copy"
# The copy leaves out what the app does not need.
tar -C "$project" --exclude=./.git --exclude=./docs --exclude=./art_sources --exclude=./art_trial \
	--exclude=./tests --exclude=./test-output --exclude=./build --exclude=./assets/reference -cf - . | tar -C "$copy" -xf -
cp "$list" "$copy/tools/mockups/tryout.json"
id="org.mirrorgame.$(echo "$name" | tr 'A-Z' 'a-z' | tr -cd 'a-z0-9')"
sed -i.old -e "s|^config/name=.*|config/name=\"$name\"|" \
	-e 's|^run/main_scene=.*|run/main_scene="res://tools/mockups/tryout.tscn"|' "$copy/project.godot"
# Built-in signing without a certificate: a Mac with an Apple chip does not start an app that
# has no signature at all.
cat > "$copy/export_presets.cfg" <<END
[preset.0]
name="mac"
platform="macOS"
runnable=true
export_filter="all_resources"
include_filter="tools/mockups/tryout.json,stones/*.json"
exclude_filter="*.old,${LEAVE:-}"
export_path=""
[preset.0.options]
custom_template/release="$templates/macos.zip"
binary_format/architecture="universal"
application/bundle_identifier="$id"
application/short_version="0.1.0"
application/version="1"
display/high_res=true
codesign/codesign=1
notarization/notarization=0
[preset.1]
name="linux"
platform="Linux"
runnable=true
export_filter="all_resources"
include_filter="tools/mockups/tryout.json,stones/*.json"
exclude_filter="*.old,${LEAVE:-}"
export_path=""
[preset.1.options]
custom_template/release="$templates/linux_release.x86_64"
binary_format/architecture="x86_64"
binary_format/embed_pck=true
END
export_() {
	"$GODOT" --headless --path "$copy" --export-release "$1" "$2" < /dev/null > "$work/$1.txt" 2>&1 || { tail -20 "$work/$1.txt"; exit 1; }
	[ -s "$2" ] || { tail -20 "$work/$1.txt"; exit 1; }
	echo "$2 $(($(wc -c < "$2") / 1000000)) MB"
}
export_ mac "$work/$name.zip"
if [ -n "${LINUX:-}" ]; then mkdir -p "$work/linux"; export_ linux "$work/linux/app"; fi
