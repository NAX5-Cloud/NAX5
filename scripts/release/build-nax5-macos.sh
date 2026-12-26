#!/bin/bash
# Run in a clean checkout with Homebrew or explicit Qt and media prefixes.
set -eo pipefail
cd "$(dirname "$0")/../.."
[[ "$(uname -s)" == Darwin ]] || { echo "macOS required" >&2; exit 1; }
for path in NAX5.app NAX5.dmg; do
    [[ ! -e "$path" ]] || { echo "Move existing $path before packaging" >&2; exit 1; }
done
build="$(mktemp -d "$PWD/build-mac.XXXXXXXX")"
prefix="$build/sdl"
if [[ -n "${NAX5_MEDIA_PREFIX:-}" ]]; then
    media="$NAX5_MEDIA_PREFIX"
    qt="${NAX5_QT_PREFIX:?Set NAX5_QT_PREFIX to the Qt SDK root}"
    ssl="$media"
    proto="$media"
    ffmpeg="$media"
    miniupnpc=ON
    export PATH="$media/bin:$qt/bin:$PATH"
else
    media="$(brew --prefix)"
    qt="$(brew --prefix qt@6)"
    ssl="$(brew --prefix openssl@3)"
    proto="$(brew --prefix protobuf@29)"
    ffmpeg="$(brew --prefix ffmpeg)"
    miniupnpc=OFF
fi
INSTALL_PREFIX="$prefix" scripts/build-sdl2-compat.sh "$(basename "$build")"
export PKG_CONFIG_PATH="$prefix/lib/pkgconfig:$ssl/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
export CPATH="$ssl/include:$ffmpeg/include"
cmake -S . -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DNAX5_STREAM_REPLAY=OFF -DCHIAKI_ENABLE_TESTS=ON -DCHIAKI_ENABLE_CLI=OFF \
    -DCHIAKI_LIB_MINIUPNPC_EXTERNAL_PROJECT="$miniupnpc" -DCHIAKI_ENABLE_STEAMDECK_NATIVE=OFF -DOPENSSL_ROOT_DIR="$ssl" \
    -DOPENSSL_INCLUDE_DIR="$ssl/include" -DOPENSSL_CRYPTO_LIBRARY="$ssl/lib/libcrypto.dylib" \
    -DOPENSSL_SSL_LIBRARY="$ssl/lib/libssl.dylib" -DCMAKE_PREFIX_PATH="$prefix;$ssl;$qt;$proto"
cmake --build "$build" --parallel 3
ctest --test-dir "$build" -R "^nax5-" --no-tests=error --output-on-failure
"$build/test/chiaki-unit"
cp -a "$build/gui/chiaki.app" NAX5.app
# Both distributions include libraries built for macOS 15.
/usr/libexec/PlistBuddy -c "Set :LSMinimumSystemVersion 15.0" NAX5.app/Contents/Info.plist
cp -R gui/src/qml "$build/qml"
if [[ -d "$qt/lib/QtWebEngineCore.framework" ]]; then
    cp scripts/qtwebengine_import.qml "$build/qml/"
fi
"$qt/bin/macdeployqt" NAX5.app -qmldir="$build/qml" -libpath="$media/lib"
mkdir -p NAX5.app/Contents/Resources/vulkan/icd.d
curl -fL --retry 3 https://github.com/KhronosGroup/MoltenVK/releases/download/v1.4.2/MoltenVK-macos.tar -o "$build/MoltenVK.tar"
tar xf "$build/MoltenVK.tar" -C "$build"
cp "$build"/MoltenVK/MoltenVK/dynamic/dylib/macOS/* NAX5.app/Contents/Resources/vulkan/icd.d
"$qt/bin/macdeployqt" NAX5.app -qmldir="$build/qml" -libpath="$media/lib"
if [[ -d NAX5.app/Contents/Frameworks/QtWebEngineCore.framework/Helpers/QtWebEngineProcess.app ]]
then
  helper=NAX5.app/Contents/Frameworks/QtWebEngineCore.framework/Helpers/QtWebEngineProcess.app/Contents
  ln -s ../../../../../../../Frameworks "$helper"
  # macdeployqt leaves absolute Homebrew dependencies in the embedded helper.
  # Use its existing Frameworks rpath, as for QtWebEngineCore itself.
  executable="$helper/MacOS/QtWebEngineProcess"
  otool -L "$executable" | awk '/^[[:space:]]+\/opt\/homebrew\/.*\.framework\// {print $1}' > "$build/helper-deps"
  while IFS= read -r dep; do
      relative="${dep#*/lib/}"
      test -f "NAX5.app/Contents/Frameworks/$relative"
      install_name_tool -change "$dep" "@rpath/$relative" "$executable"
  done < "$build/helper-deps"
fi
cp "$prefix"/lib/libSDL3.dylib NAX5.app/Contents/MacOS/libSDL3.dylib
cp "$prefix"/lib/libSDL2-2.0.0.dylib NAX5.app/Contents/MacOS/libSDL2-2.0.0.dylib
install_name_tool -id @executable_path/libSDL3.dylib NAX5.app/Contents/MacOS/libSDL3.dylib
install_name_tool -id @executable_path/libSDL2-2.0.0.dylib NAX5.app/Contents/MacOS/libSDL2-2.0.0.dylib
install_name_tool -change "$prefix/lib/libSDL3.dylib" @executable_path/libSDL3.dylib NAX5.app/Contents/MacOS/libSDL2-2.0.0.dylib || true
install_name_tool -change @rpath/libSDL3.dylib @executable_path/libSDL3.dylib NAX5.app/Contents/MacOS/libSDL2-2.0.0.dylib || true
install_name_tool -change /opt/homebrew/lib/libSDL3.dylib @executable_path/libSDL3.dylib NAX5.app/Contents/MacOS/libSDL2-2.0.0.dylib || true
install_name_tool -change "$prefix/lib/libSDL2-2.0.0.dylib" @executable_path/libSDL2-2.0.0.dylib NAX5.app/Contents/MacOS/chiaki || true
install_name_tool -change @rpath/libSDL2-2.0.0.dylib @executable_path/libSDL2-2.0.0.dylib NAX5.app/Contents/MacOS/chiaki || true
install_name_tool -change /opt/homebrew/lib/libSDL2-2.0.0.dylib @executable_path/libSDL2-2.0.0.dylib NAX5.app/Contents/MacOS/chiaki || true
if [[ -f NAX5.app/Contents/Frameworks/libvulkan.1.dylib ]]; then
    ln -sf libvulkan.1.dylib NAX5.app/Contents/Frameworks/vulkan
fi
# The Qt SDK ships optional SQL plugins with external DB client dependencies.
# Keep SQLite, which is self-contained.
for plugin in qsqlmimer qsqlodbc qsqlpsql; do
    rm -f "NAX5.app/Contents/PlugIns/sqldrivers/lib$plugin.dylib"
done
lipo NAX5.app/Contents/MacOS/chiaki -verify_arch "$(uname -m)"
codesign --force --entitlements gui/entitlements.xml --deep --sign - NAX5.app
codesign --verify --deep --strict NAX5.app
python3 scripts/tests/desktop-smoke.py NAX5.app/Contents/MacOS/chiaki
hdiutil create -srcfolder NAX5.app NAX5.dmg
codesign --force --entitlements gui/entitlements.xml --deep --sign - NAX5.dmg
shasum -a 256 NAX5.dmg
