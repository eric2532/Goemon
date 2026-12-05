#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p bin
stage="$(mktemp -d /tmp/goemon-terrain-math.XXXXXX)"
trap 'rm -rf "$stage"' EXIT
sources=(terrain_math.cpp crowd_binding.cpp crowd/core.cpp crowd/terrain.cpp crowd/air.cpp crowd/kits.cpp crowd/combat.cpp crowd/elements.cpp crowd/skullpion.cpp crowd/dark_lumina_3.cpp crowd/dark_lumina.cpp crowd/bunker.cpp crowd/instance_buffers.cpp)
if [[ "${1:-}" == "--windows" ]]; then
  compiler="${CROSS_GATE_WINDOWS_CXX:-x86_64-w64-mingw32-clang++}"
  "$compiler" -std=c++17 -O3 -ffp-contract=off -fno-fast-math -fvisibility=hidden \
    -D_USE_MATH_DEFINES -shared -static -pthread "${sources[@]}" -o "$stage/goemon_terrain_math.windows.x86_64.dll"
  mv "$stage/goemon_terrain_math.windows.x86_64.dll" bin/goemon_terrain_math.windows.x86_64.dll
  exit 0
fi
if [[ "${1:-}" == "--web" ]]; then
  em++ -std=c++17 -O3 -ffp-contract=off -fno-fast-math -fvisibility=hidden \
    -pthread -sSIDE_MODULE=2 -sWASM_BIGINT -sSUPPORT_LONGJMP=wasm -Wl,--export=goemon_terrain_math_init \
    "${sources[@]}" -o "$stage/goemon_terrain_math.wasm"
  mv "$stage/goemon_terrain_math.wasm" bin/goemon_terrain_math.wasm
  exit 0
fi
for arch in arm64 x86_64; do
  clang++ -std=c++17 -O3 -ffp-contract=off -fno-fast-math -fvisibility=hidden \
    -arch "$arch" -mmacosx-version-min=11.0 -dynamiclib "${sources[@]}" \
    -install_name @rpath/libgoemon_terrain_math.macos.universal.dylib \
    -o "$stage/libgoemon_terrain_math.$arch.dylib"
done
lipo -create "$stage/libgoemon_terrain_math.arm64.dylib" "$stage/libgoemon_terrain_math.x86_64.dylib" \
  -output "$stage/libgoemon_terrain_math.macos.universal.dylib"
codesign --force --sign - "$stage/libgoemon_terrain_math.macos.universal.dylib"
mv "$stage/libgoemon_terrain_math.macos.universal.dylib" bin/libgoemon_terrain_math.macos.universal.dylib
lipo -info bin/libgoemon_terrain_math.macos.universal.dylib
