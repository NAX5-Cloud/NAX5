#!/usr/bin/env bash
# One-time MSYS2 UCRT64 or MINGW64 dependency install for NAX5 Windows builds.
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/windows-x64-env.sh"

if [[ "${SKIP_PACMAN:-0}" != "1" ]]; then
  pacman -Syu --noconfirm
  pacman -S --needed --noconfirm \
  git make unzip zip diffutils \
  $MINGW_PACKAGE_PREFIX-toolchain \
  $MINGW_PACKAGE_PREFIX-cmake \
  $MINGW_PACKAGE_PREFIX-ninja \
  $MINGW_PACKAGE_PREFIX-pkgconf \
  $MINGW_PACKAGE_PREFIX-cc \
  $MINGW_PACKAGE_PREFIX-curl \
  $MINGW_PACKAGE_PREFIX-openssl \
  $MINGW_PACKAGE_PREFIX-opus \
  $MINGW_PACKAGE_PREFIX-speexdsp \
  $MINGW_PACKAGE_PREFIX-fftw \
  $MINGW_PACKAGE_PREFIX-json-c \
  $MINGW_PACKAGE_PREFIX-libevent \
  $MINGW_PACKAGE_PREFIX-miniupnpc \
  $MINGW_PACKAGE_PREFIX-protobuf \
  $MINGW_PACKAGE_PREFIX-python \
  $MINGW_PACKAGE_PREFIX-python-protobuf \
  $MINGW_PACKAGE_PREFIX-python-numpy $MINGW_PACKAGE_PREFIX-python-pillow \
  $MINGW_PACKAGE_PREFIX-python-psutil \
  $MINGW_PACKAGE_PREFIX-python-glad \
  $MINGW_PACKAGE_PREFIX-python-jinja \
  $MINGW_PACKAGE_PREFIX-qt6-base \
  $MINGW_PACKAGE_PREFIX-qt6-declarative \
  $MINGW_PACKAGE_PREFIX-qt6-svg \
  $MINGW_PACKAGE_PREFIX-vulkan \
  $MINGW_PACKAGE_PREFIX-vulkan-headers \
  $MINGW_PACKAGE_PREFIX-shaderc \
  $MINGW_PACKAGE_PREFIX-spirv-cross \
  $MINGW_PACKAGE_PREFIX-meson \
  $MINGW_PACKAGE_PREFIX-nasm \
  $MINGW_PACKAGE_PREFIX-fast_float \
  $MINGW_PACKAGE_PREFIX-lcms2 \
  $MINGW_PACKAGE_PREFIX-libdovi
fi

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

# HIDAPI is no longer packaged for MINGW64. Keep the same native controller support.
if ! pkg-config --exists hidapi; then
  INSTALL_PREFIX=$MINGW_PREFIX bash scripts/build-hidapi.sh .
fi

if [[ ! -f $MINGW_PREFIX/bin/avcodec-61.dll ]]; then
  curl -LO https://github.com/streetpea/FFmpeg-Builds/releases/download/latest/ffmpeg-n7.1-latest-win64-gpl-shared-7.1.zip
  unzip -o ffmpeg-n7.1-latest-win64-gpl-shared-7.1.zip
  cp -a ffmpeg-n7.1-latest-win64-gpl-shared-7.1/bin/. $MINGW_PREFIX/bin/
  cp -a ffmpeg-n7.1-latest-win64-gpl-shared-7.1/include/. $MINGW_PREFIX/include/
  cp -a ffmpeg-n7.1-latest-win64-gpl-shared-7.1/lib/. $MINGW_PREFIX/lib/
fi

if [[ ! -f $MINGW_PREFIX/lib/libplacebo.dll ]]; then
  LIBPLACEBO_VERSION="${LIBPLACEBO_VERSION:-v7.360.1}"
  scripts/build-libplacebo-windows.sh
fi

if [[ ! -f $MINGW_PREFIX/lib/pkgconfig/sdl2.pc ]] || grep -q sdl2-compat $MINGW_PREFIX/lib/pkgconfig/sdl2.pc 2>/dev/null; then
  INSTALL_PREFIX=$MINGW_PREFIX scripts/build-sdl2-compat.sh .
  cp $MINGW_PREFIX/lib/pkgconfig/sdl2-compat.pc $MINGW_PREFIX/lib/pkgconfig/sdl2.pc
fi

$MINGW_PREFIX/bin/python3 -c 'import google.protobuf'

rm -rf "$ROOT/SDL3-"*.tar.gz "$ROOT/SDL3-"*/ \
  "$ROOT/ffmpeg-n7.1-latest-win64-gpl-shared-7.1.zip" \
  "$ROOT/ffmpeg-n7.1-latest-win64-gpl-shared-7.1"

echo "MSYS2 build environment is ready."
