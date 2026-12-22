#!/bin/sh
# Builds the Windows console xNetHack (tty interface, sys/windows) with
# upstream's sys/windows/GNUmakefile in MSYS2: UCRT64 with gcc for x64,
# CLANGARM64 with clang for ARM64 (CC=clang). No NetHackW (the GUI), no
# curses, Lua linked in, the data in one nhdat file. Leaves the game and
# its files in out-win/, with the program named xnethack.exe for av.
#   CC=gcc sh asciiverse/build-windows.sh       (in an MSYS2 shell)
# Saves, bones and the record go to the per-user folders upstream's
# Windows port already uses (PORTABLE_DEVICE_PATHS in sysconf.template).
set -eu
cd "$(dirname "$0")/.."
cc=${CC:-gcc}
case $cc in clang*) cxx=clang++ ;; *) cxx=g++ ;; esac

lua=lua-$(sed -n 's/^LUA_VERSION *= *//p' sys/unix/Makefile.top)
if [ ! -f "lib/$lua/src/lua.h" ]; then
  mkdir -p lib
  curl -fsSL --retry 8 --retry-delay 15 --retry-all-errors --connect-timeout 30 \
    -o "lib/$lua.tar.gz" "https://www.lua.org/ftp/$lua.tar.gz"
  want=$(awk -v f="$lua.tar.gz" '$2 == f { print $1 }' submodules/CHKSUMS)
  got=$(sha256sum "lib/$lua.tar.gz" | cut -d' ' -f1)
  if [ -z "$want" ] || [ "$want" != "$got" ]; then
    echo "$lua.tar.gz: checksum $got, expected ${want:-none}" >&2
    exit 1
  fi
  tar -xzf "lib/$lua.tar.gz" -C lib
  rm -f "lib/$lua.tar.gz"
fi

# the GNUmakefile still names two files as NetHack's: the sample options
# file and the plain-text manual page
cp sys/windows/xnethackrc.template sys/windows/nethackrc.template
cp doc/xnethack.txt doc/nethack.txt
cp sys/windows/GNUmakefile* src
(cd src && make INTERNET_AVAILABLE=N GIT_AVAILABLE=N SKIP_NETHACKW=Y USE_LUADLL=N \
  DEBUGINFO=N "cc=$cc -c" "cxx=$cxx -c" "ld=$cc" rc=windres binary)

rm -rf out-win && mkdir out-win
cp -R binary/. out-win/
mv out-win/NetHack.exe out-win/xnethack.exe
ls -l out-win
