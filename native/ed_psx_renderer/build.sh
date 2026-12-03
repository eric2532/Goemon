#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p bin
stage="$(mktemp -d /tmp/ed-psx-renderer.XXXXXX)"
trap 'rm -rf "$stage"' EXIT
if [[ "${1:-}" == "--windows" ]]; then
  compiler="${CROSS_GATE_WINDOWS_CXX:-x86_64-w64-mingw32-clang++}"
  "$compiler" -std=c++17 -O3 -ffp-contract=off -fno-fast-math -fvisibility=hidden \
    -shared -static -pthread binding.cpp rasterizer.cpp -o "$stage/ed_psx_renderer.windows.x86_64.dll"
  mv "$stage/ed_psx_renderer.windows.x86_64.dll" bin/ed_psx_renderer.windows.x86_64.dll
  exit 0
fi
if [[ "${1:-}" == "--web" ]]; then
  em++ -std=c++17 -O3 -fvisibility=hidden \
    -pthread -sSIDE_MODULE=2 -sWASM_BIGINT -sSUPPORT_LONGJMP=wasm -Wl,--export=ed_psx_renderer_init \
    binding.cpp rasterizer.cpp -o "$stage/ed_psx_renderer.wasm"
  mv "$stage/ed_psx_renderer.wasm" bin/ed_psx_renderer.wasm
  exit 0
fi
for arch in arm64 x86_64; do
  clang++ -std=c++17 -O3 -fvisibility=hidden -arch "$arch" -mmacosx-version-min=11.0 \
    -dynamiclib binding.cpp rasterizer.cpp -install_name @rpath/libed_psx_renderer.macos.universal.dylib \
    -o "$stage/libed_psx_renderer.$arch.dylib"
done
lipo -create "$stage/libed_psx_renderer.arm64.dylib" "$stage/libed_psx_renderer.x86_64.dylib" \
  -output "$stage/libed_psx_renderer.macos.universal.dylib"
codesign --force --sign - "$stage/libed_psx_renderer.macos.universal.dylib"
mv "$stage/libed_psx_renderer.macos.universal.dylib" bin/libed_psx_renderer.macos.universal.dylib
lipo -info bin/libed_psx_renderer.macos.universal.dylib
