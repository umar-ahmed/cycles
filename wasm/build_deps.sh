#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Blender Authors
#
# SPDX-License-Identifier: Apache-2.0

# Build the libraries Cycles depends on for WebAssembly with Emscripten.
#
# Usage: wasm/build_deps.sh <work-dir>
#
# Sources are cloned into <work-dir>/src, built in <work-dir>/build and installed into
# <work-dir>/prefix. Emscripten must be active (source emsdk_env.sh first).
#
# All libraries are built with -pthread and -fwasm-exceptions, since objects compiled with
# different threading or exception settings can not be linked together.

set -euo pipefail

if [ $# -ne 1 ]; then
  echo "Usage: $0 <work-dir>"
  exit 1
fi

if ! command -v emcmake >/dev/null; then
  echo "Emscripten not found, source emsdk_env.sh first"
  exit 1
fi

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
WORK=$(realpath -m "$1")
SRC=$WORK/src
BUILD=$WORK/build
PREFIX=$WORK/prefix
JOBS=${JOBS:-$(nproc)}

mkdir -p "$SRC" "$BUILD" "$PREFIX"

export CFLAGS="-pthread -fwasm-exceptions -O2"
export CXXFLAGS="-pthread -fwasm-exceptions -O2"
export LDFLAGS="-pthread -fwasm-exceptions"

clone() {
  local name=$1 tag=$2 url=$3
  if [ ! -d "$SRC/$name" ]; then
    git clone -q -c advice.detachedHead=false --depth 1 -b "$tag" "$url" "$SRC/$name"
  fi
}

# Configure, build and install one CMake project.
build() {
  local name=$1
  shift
  if [ -f "$BUILD/$name/.installed" ]; then
    echo "== $name: already installed"
    return
  fi
  echo "== $name"
  emcmake cmake -S "$SRC/$name" -B "$BUILD/$name" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$PREFIX" \
    -DCMAKE_PREFIX_PATH="$PREFIX" \
    -DCMAKE_FIND_ROOT_PATH="$PREFIX" \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
    -DBUILD_SHARED_LIBS=OFF \
    -DBUILD_TESTING=OFF \
    "$@" >"$BUILD/$name.configure.log" 2>&1 || {
    tail -40 "$BUILD/$name.configure.log"
    exit 1
  }
  cmake --build "$BUILD/$name" -j "$JOBS" >"$BUILD/$name.build.log" 2>&1 || {
    grep -m 20 -B 2 -A 8 "error" "$BUILD/$name.build.log" || tail -40 "$BUILD/$name.build.log"
    exit 1
  }
  cmake --install "$BUILD/$name" >"$BUILD/$name.install.log" 2>&1
  touch "$BUILD/$name/.installed"
}

clone zlib v1.3.1 https://github.com/madler/zlib.git
clone libdeflate v1.21 https://github.com/ebiggers/libdeflate.git
clone zstd v1.5.6 https://github.com/facebook/zstd.git
clone imath v3.1.12 https://github.com/AcademySoftwareFoundation/Imath.git
clone openexr v3.2.4 https://github.com/AcademySoftwareFoundation/openexr.git
clone jpeg 3.0.4 https://github.com/libjpeg-turbo/libjpeg-turbo.git
clone png v1.6.44 https://github.com/pnggroup/libpng.git
clone libtiff v4.6.0 https://gitlab.com/libtiff/libtiff.git
clone pugixml v1.14 https://github.com/zeux/pugixml.git
clone tbb v2022.2.0 https://github.com/uxlfoundation/oneTBB.git
clone fmt 11.1.4 https://github.com/fmtlib/fmt.git
clone robinmap v1.4.0 https://github.com/Tessil/robin-map.git
clone ocio v2.4.1 https://github.com/AcademySoftwareFoundation/OpenColorIO.git
clone oiio v3.0.6.1 https://github.com/AcademySoftwareFoundation/OpenImageIO.git

# Apply a patch from wasm/patches once, right after cloning.
apply_patch() {
  local name=$1
  if [ ! -f "$SRC/$name/.patched" ]; then
    git -C "$SRC/$name" apply "$SCRIPT_DIR/patches/$name.patch"
    touch "$SRC/$name/.patched"
  fi
}

# OpenImageIO does not know Emscripten, use its Linux code paths for system queries.
apply_patch oiio

build zlib -DZLIB_BUILD_EXAMPLES=OFF
# zlib always builds a shared library too; remove it so dependencies link the static one.
rm -f "$PREFIX"/lib/libz.so*

build libdeflate \
  -DLIBDEFLATE_BUILD_SHARED_LIB=OFF \
  -DLIBDEFLATE_BUILD_GZIP=OFF

(
  # zstd keeps its CMake project in a subdirectory.
  SRC=$SRC/zstd/build
  build cmake \
    -DZSTD_BUILD_PROGRAMS=OFF \
    -DZSTD_BUILD_SHARED=OFF \
    -DZSTD_BUILD_TESTS=OFF \
    -DZSTD_MULTITHREAD_SUPPORT=OFF
)

build imath -DIMATH_INSTALL_PKG_CONFIG=OFF

build openexr \
  -DOPENEXR_BUILD_TOOLS=OFF \
  -DOPENEXR_BUILD_EXAMPLES=OFF \
  -DOPENEXR_INSTALL_EXAMPLES=OFF \
  -DOPENEXR_INSTALL_TOOLS=OFF \
  -DOPENEXR_FORCE_INTERNAL_DEFLATE=OFF \
  -DOPENEXR_FORCE_INTERNAL_IMATH=OFF

build jpeg \
  -DENABLE_SHARED=OFF \
  -DWITH_SIMD=OFF \
  -DWITH_TURBOJPEG=OFF \
  -DWITH_TOOLS=OFF

build png \
  -DPNG_SHARED=OFF \
  -DPNG_TESTS=OFF \
  -DPNG_TOOLS=OFF \
  -DPNG_HARDWARE_OPTIMIZATIONS=OFF

build libtiff \
  -Dtiff-tools=OFF \
  -Dtiff-tests=OFF \
  -Dtiff-contrib=OFF \
  -Dtiff-docs=OFF \
  -Djbig=OFF \
  -Dlzma=OFF \
  -Dwebp=OFF \
  -Dlerc=OFF \
  -Dzstd=OFF \
  -Dlibdeflate=OFF \
  -Djpeg=ON \
  -Dzlib=ON

build pugixml -DPUGIXML_BUILD_TESTS=OFF

# TBB's concurrent_queue.h uses std::equal without including <algorithm>.
build tbb \
  -DCMAKE_CXX_FLAGS="$CXXFLAGS -include algorithm" \
  -DTBB_TEST=OFF \
  -DTBB_EXAMPLES=OFF \
  -DTBB_STRICT=OFF \
  -DTBBMALLOC_BUILD=OFF \
  -DTBB_DISABLE_HWLOC_AUTOMATIC_SEARCH=ON

# fmt 11.1 calls free() without including <cstdlib>, which libc++ in Emscripten does not
# include indirectly. Newer fmt has this fixed, but OpenImageIO 3.0 needs fmt 11.1 or older, and
# fmt 11.0 fails to compile with recent clang in C++20.
FMT_CXXFLAGS="$CXXFLAGS -include cstdlib"
build fmt -DFMT_DOC=OFF -DFMT_TEST=OFF -DCMAKE_CXX_FLAGS="$FMT_CXXFLAGS"

build robinmap

# Minimal OpenColorIO, required by OpenImageIO 3. Its own dependencies (expat, yaml-cpp,
# pystring, minizip-ng) are fetched and built by OpenColorIO itself, which replaces the compiler
# flags for some of them, so pass ours explicitly.
build ocio \
  -DOCIO_BUILD_APPS=OFF \
  -DOCIO_BUILD_TESTS=OFF \
  -DOCIO_BUILD_GPU_TESTS=OFF \
  -DOCIO_BUILD_DOCS=OFF \
  -DOCIO_BUILD_PYTHON=OFF \
  -DOCIO_BUILD_OPENFX=OFF \
  -DOCIO_USE_SIMD=OFF \
  -DOCIO_INSTALL_EXT_PACKAGES=MISSING \
  -Dyaml-cpp_CXX_FLAGS="$CXXFLAGS" \
  -Dpystring_CXX_FLAGS="$CXXFLAGS" \
  -DEXPAT_C_FLAGS="$CFLAGS" \
  -DEXPAT_CXX_FLAGS="$CXXFLAGS"
# OpenColorIO links its private dependencies statically but its CMake config still looks for
# them, so install them too.
cp -R "$BUILD/ocio/ext/dist/." "$PREFIX/"

build oiio \
  -DCMAKE_CXX_FLAGS="$FMT_CXXFLAGS" \
  -DOIIO_BUILD_TOOLS=OFF \
  -DOIIO_BUILD_TESTS=OFF \
  -DBUILD_DOCS=OFF \
  -DINSTALL_DOCS=OFF \
  -DINSTALL_FONTS=OFF \
  -DUSE_PYTHON=OFF \
  -DUSE_SIMD=0 \
  -DLINKSTATIC=ON \
  -DOIIO_BUILD_MISSING_DEPS=OFF \
  -DENABLE_DCMTK=OFF \
  -DENABLE_FFmpeg=OFF \
  -DENABLE_Freetype=OFF \
  -DENABLE_GIF=OFF \
  -DENABLE_Libheif=OFF \
  -DENABLE_LibRaw=OFF \
  -DENABLE_OpenCV=OFF \
  -DENABLE_OpenJPEG=OFF \
  -DENABLE_OpenVDB=OFF \
  -DENABLE_Ptex=OFF \
  -DENABLE_WebP=OFF \
  -DENABLE_libuhdr=OFF \
  -DENABLE_JXL=OFF \
  -DENABLE_Qt5=OFF \
  -DENABLE_Qt6=OFF \
  -DENABLE_TBB=OFF \
  -DENABLE_OpenGL=OFF

echo "Dependencies installed in $PREFIX"
