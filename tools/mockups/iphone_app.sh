#!/usr/bin/env bash
# Puts one stage of stones on the owner's iPhone. It runs on the Mac, since only Xcode can sign.
#
#   iphone_app.sh PROJECT WORK LIST NAME XCODE [DEVICE]
#
# PROJECT    a copy of the game without changes of its own (git archive); it is used up
# WORK       a folder for the work
# LIST       the stage and its switches, such as stage9_looks/tryout.json
# NAME       the name below the icon, such as "Mirror 9"
# XCODE      an Xcode project that Godot exported for the iPhone, with the team set in it; it is copied
# DEVICE     the identifier of the iPhone (xcrun devicectl list devices); without it nothing is installed
#
# PACK_ONLY=1 stops after the game's data, which any machine can make.
# The app has its own identifier, so the whole game on the phone stays as it is.
set -euo pipefail
[ $# -ge 5 ] || { sed -n 2,16p "$0"; exit 2; }
godot=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
project=$1; mkdir -p "$2"; work=$(cd "$2" && pwd); name=$4; xcode=$5; device=${6:-}
id="org.mirrorgame.$(echo "$name" | tr 'A-Z' 'a-z' | tr -cd 'a-z0-9')"
[ "$3" -ef "$project/tools/mockups/tryout.json" ] || cp "$3" "$project/tools/mockups/tryout.json"
sed -i.old -e "s|^config/name=.*|config/name=\"$name\"|" \
	-e 's|^run/main_scene=.*|run/main_scene="res://tools/mockups/tryout.tscn"|' "$project/project.godot"
cat > "$project/export_presets.cfg" <<END
[preset.0]
name="iphone"
platform="iOS"
runnable=false
export_filter="all_resources"
include_filter="tools/mockups/tryout.json,stones/*.json"
exclude_filter="*.old,docs/*,tests/*,art_sources/*,art_trial/*,assets/reference/*,${LEAVE:-}"
export_path=""
[preset.0.options]
application/bundle_identifier="$id"
application/export_project_only=true
architectures/arm64=true
END
say() { tail -25 "$1"; exit 1; }
"$godot" --headless --path "$project" --import < /dev/null > "$work/import.txt" 2>&1 || say "$work/import.txt"
"$godot" --headless --path "$project" --export-pack iphone "$work/Mirror.pck" < /dev/null > "$work/pack.txt" 2>&1 || say "$work/pack.txt"
[ -s "$work/Mirror.pck" ] || say "$work/pack.txt"
echo "data $(($(wc -c < "$work/Mirror.pck") / 1000000)) MB"
[ -z "${PACK_ONLY:-}" ] || exit 0

mkdir "$work/xcode"
cp -R "$xcode/." "$work/xcode/"
cp "$work/Mirror.pck" "$work/xcode/Mirror.pck"
plutil -replace CFBundleDisplayName -string "$name" "$work/xcode/Mirror/Mirror-Info.plist"
# The release settings name another certificate than automatic signing wants; this one is right.
xcodebuild -project "$work/xcode/Mirror.xcodeproj" -scheme Mirror -configuration Release \
	-destination 'generic/platform=iOS' -derivedDataPath "$work/derived" \
	PRODUCT_BUNDLE_IDENTIFIER="$id" CODE_SIGN_IDENTITY="Apple Development" ${SIGNING:-} build \
	> "$work/xcode.txt" 2>&1 || { grep -E "error:|FAILED" "$work/xcode.txt" | sort -u | head; exit 1; }
app="$work/derived/Build/Products/Release-iphoneos/Mirror.app"
codesign --verify --deep "$app" && echo "built and signed: $app"
[ -n "$device" ] || exit 0
xcrun devicectl device install app --device "$device" "$app" 2>&1 | tail -6
