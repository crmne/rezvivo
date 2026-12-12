#!/usr/bin/env bash
# Build REZVIVO for Linux (or macOS) with the same options as the Windows
# release build (rezvivo-osm-bckl/build-performance-release.ps1).
#
#   tools/linux/build.sh [--engine DIR] [--debug]
#
# The pinned Castle Game Engine fork from dependencies/engine.json is fetched
# and verified on first use. Output: rezvivo-osm-bckl/castle-engine-output/
# linux-release/rezvivo (also copied next to the project as ./rezvivo).
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/../.." && pwd)
project_root="$repo_root/rezvivo-osm-bckl"
engine_root="${REZVIVO_ENGINE:-}"
mode=release

while [ $# -gt 0 ]; do
  case "$1" in
    --engine) engine_root=$2; shift 2 ;;
    --debug) mode=debug; shift ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

if [ -z "$engine_root" ]; then
  if [ -d /cache ] && [ -w /cache ]; then cache=/cache; else cache="$repo_root/.deps"; fi
  commit=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["commit"])' "$repo_root/dependencies/engine.json")
  engine_root="$cache/cge-$commit"
fi

if [ ! -d "$engine_root/src" ]; then
  python3 "$repo_root/tools/fetch-engine.py" --destination "$engine_root"
else
  python3 "$repo_root/tools/fetch-engine.py" --destination "$engine_root" --verify-only
fi

# Engine fixes the fork doesn't have yet (dependencies/cge-patches) go into a
# patched copy, so the pinned checkout itself stays verifiable.
shopt -s nullglob
patches=("$repo_root"/dependencies/cge-patches/*.patch)
if [ ${#patches[@]} -gt 0 ]; then
  patch_id=$(cat "${patches[@]}" | sha256sum | cut -c1-12)
  patched_root="$engine_root-patched-$patch_id"
  if [ ! -d "$patched_root/src" ]; then
    rm -rf "$patched_root.tmp"
    mkdir -p "$patched_root.tmp"
    cp -a "$engine_root/src" "$patched_root.tmp/src"
    git init -q "$patched_root.tmp"
    for patch in "${patches[@]}"; do git -C "$patched_root.tmp" apply "$patch"; done
    rm -rf "$patched_root.tmp/.git"
    mv "$patched_root.tmp" "$patched_root"
  fi
  engine_root=$patched_root
fi

case "$(uname -s)" in
  Darwin) os=darwin ;;
  *) os=linux ;;
esac
build_root="$project_root/castle-engine-output/$os-$mode"
unit_root="$build_root/units"
mkdir -p "$unit_root"

opts=(-MObjFPC -Scghi -Ci -l -vewnibq -vh- -vn- -vw-)
if [ "$mode" = release ]; then
  opts+=(-O2 -gw3 -gl -dRELEASE)
else
  opts+=(-O1 -gw3 -gl -dDEBUG)
fi

for dir in "$project_root" "$project_root/code" \
           Bikeparametric TerrainGenerator Osm3d Mcp tree-editor/core tree-editor/render; do
  case "$dir" in /*) ;; *) dir="$repo_root/$dir" ;; esac
  [ -d "$dir" ] || continue
  opts+=("-Fu$dir" "-Fi$dir")
done

engine_units=(
  src/audio src/audio/fmod src/audio/ogg_vorbis src/audio/openal
  src/base src/base_rendering src/base_rendering/dglopengl
  src/castlescript src/delphi src/deprecated_library src/deprecated_units
  src/files src/files/indy src/files/tools src/fonts src/images src/lcl
  src/physics/kraft src/scene src/scene/load src/scene/load/collada
  src/scene/load/ifc src/scene/load/md3 src/scene/load/pasgltf
  src/scene/load/spine src/scene/x3d src/services src/services/steam
  src/transform src/ui
  src/vampyre_imaginglib/src/Source src/vampyre_imaginglib/src/Source/JpegLib
  src/vampyre_imaginglib/src/Source/ZLib
  src/vampyre_imaginglib/src/Extensions src/vampyre_imaginglib/src/Extensions/LibTiff
  src/window src/window/deprecated_units src/window/gtk
  src/window/gtk/gtk3/gtk3bindings src/window/unix
)
engine_includes=(
  src/scene src/common_includes src/base src/audio src/audio/fmod src/audio/openal
  src/base/auto_generated_persistent_vectors src/base/unix
  src/base_rendering src/base_rendering/auto_generated_persistent_vectors
  src/base_rendering/glsl/generated-pascal
  src/delphi src/deprecated_units src/deprecated_units/auto_generated_persistent_vectors
  src/files src/fonts src/images src/lcl src/physics/kraft
  src/scene/auto_generated_persistent_vectors src/scene/glsl/generated-pascal
  src/scene/load src/scene/load/collada src/scene/load/ifc src/scene/load/md3
  src/scene/load/spine src/scene/transform_manipulate_data/generated-pascal
  src/scene/x3d src/scene/x3d/auto_generated_node_helpers
  src/scene/x3d/auto_generated_teapot src/services
  src/transform src/transform/auto_generated_persistent_vectors
  src/ui src/ui/auto_generated_persistent_vectors src/ui/designs
  src/vampyre_imaginglib/src/Source src/vampyre_imaginglib/src/Source/JpegLib
  src/vampyre_imaginglib/src/Source/ZLib
  src/window src/window/gtk src/window/gtk/gtk3 src/window/unix
)
for dir in "${engine_units[@]}"; do [ -d "$engine_root/$dir" ] && opts+=("-Fu$engine_root/$dir"); done
for dir in "${engine_includes[@]}"; do [ -d "$engine_root/$dir" ] && opts+=("-Fi$engine_root/$dir"); done

opts+=("-FU$unit_root" "-FE$build_root" "-o$build_root/rezvivo")

cd "$project_root"
fpc "${opts[@]}" third_person_navigation_standalone.dpr
cp "$build_root/rezvivo" "$project_root/rezvivo"
echo "$project_root/rezvivo"
