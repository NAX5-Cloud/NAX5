# Sourced by the NAX5 Windows x64 setup and packaging scripts.
case "${MSYSTEM:-MINGW64}" in
  UCRT64) export MSYSTEM=UCRT64 MINGW_PREFIX=/ucrt64 MINGW_PACKAGE_PREFIX=mingw-w64-ucrt-x86_64 ;;
  MINGW64) export MSYSTEM=MINGW64 MINGW_PREFIX=/mingw64 MINGW_PACKAGE_PREFIX=mingw-w64-x86_64 ;;
  *) echo "Use an MSYS2 UCRT64 or MINGW64 shell." >&2; return 1 ;;
esac
export PATH="$MINGW_PREFIX/bin:/usr/bin:/bin:$PATH"
export PKG_CONFIG_PATH="$MINGW_PREFIX/lib/pkgconfig"
