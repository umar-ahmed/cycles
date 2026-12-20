Building Cycles
===============

This fork of Cycles is being trimmed down for a WebAssembly and WebGPU port. Only the CPU
device is built; the CUDA, OptiX, HIP, oneAPI and Metal backends, the Hydra render delegate and
the Embree, OSL, OpenPGL, Alembic and OpenVDB dependencies have been removed. The generic GPU
infrastructure (`GPUDevice`, `DeviceQueue`, the wavefront kernels in `src/kernel/device/gpu`) is
kept as the basis for the WebGPU device.

## Prerequisites

Ensure the following software is installed and available in the PATH:
- Git
- Git LFS
- Python 3
- CMake

## Standalone Build with Precompiled Libraries

Get the source code, download the precompiled libraries and build:

    make update
    make

The resulting binary will be at:

    ./install/cycles

## Standalone Build with System Libraries

The precompiled libraries are not required. On Ubuntu 24.04 the CPU build works with system
packages:

    sudo apt install cmake ninja-build libopenimageio-dev libtbb-dev libpugixml-dev \
      libopenexr-dev libimath-dev libfmt-dev libboost-dev libzstd-dev zlib1g-dev libepoxy-dev

    cmake -B build -G Ninja \
      -DWITH_LIBS_PRECOMPILED=OFF \
      -DWITH_CYCLES_OPENCOLORIO=OFF \
      -DWITH_CYCLES_OPENIMAGEDENOISE=OFF \
      -DWITH_CYCLES_OPENSUBDIV=OFF
    cmake --build build

Notes for Ubuntu 24.04:
- OpenColorIO 2.1 from Ubuntu is too old, so it is disabled above.
- The OpenImageIO CMake config references `/usr/include/opencv4`. If OpenCV is not installed,
  configuration fails until that directory exists (an empty directory is enough).

## WebAssembly Build

Cycles builds for WebAssembly with [Emscripten](https://emscripten.org), using the CPU device
with threads. Install and activate the Emscripten SDK:

    git clone https://github.com/emscripten-core/emsdk.git
    ./emsdk/emsdk install latest
    ./emsdk/emsdk activate latest
    source ./emsdk/emsdk_env.sh

Build the dependencies (OpenImageIO, OpenEXR, TBB and their dependencies) into a work directory.
This clones each library at a pinned version, takes about five minutes and installs into
`<work-dir>/prefix`:

    wasm/build_deps.sh ../cycles-wasm-deps

Then configure and build Cycles against them:

    emcmake cmake -B build-wasm -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_PREFIX_PATH=$PWD/../cycles-wasm-deps/prefix \
      -DCMAKE_FIND_ROOT_PATH=$PWD/../cycles-wasm-deps/prefix \
      -DWITH_LIBS_PRECOMPILED=OFF \
      -DWITH_CYCLES_OPENCOLORIO=OFF \
      -DWITH_CYCLES_OPENIMAGEDENOISE=OFF \
      -DWITH_CYCLES_OPENSUBDIV=OFF
    cmake --build build-wasm

This builds two versions of the standalone application in `build-wasm/bin`:

- `cycles.js` runs in Node.js and reads and writes files on the host, like the native
  application:

      cd examples
      node ../build-wasm/bin/cycles.js --background --samples 32 --output out.exr scene_monkey.xml

- `cycles_web.js` runs in a browser, with the example scenes preloaded. `wasm/web` has a page
  that renders them. Threads need a cross-origin isolated page, so serve it with the COOP and COEP
  headers, for example with the included server:

      node wasm/web/serve.mjs build-wasm/bin

  and open http://localhost:8000.

The kernel is compiled without SIMD, so renders match a native build with SSE disabled, up to
floating point differences. Compared with the default native build, which uses SSE, the noise
differs, and `scene_caustics.xml` comes out about 12% brighter. That difference between the
scalar and SSE code paths also exists in native builds and is not investigated yet.

## Build System

Cycles uses the CMake build system. As an alternative to the `make` wrapper, CMake can be manually
configured. See the CMake configuration to enable and disable features.

The precompiled libraries are shared with Blender, and are downloaded from the Blender repository
with `make update`. This populates a submodule in the `lib/` folder, matching the platform.

The unit tests (`WITH_GTESTS`) currently only build as part of Blender.

## Dependencies

Required:
- OpenImageIO
- TBB

Optional:
- OpenColorIO
- OpenImageDenoise (CPU only, native builds)
- OpenSubdiv

For GUI support, the following libraries are required. The SDL library must be manually provided,
it's not part of the precompiled libraries.
- OpenGL
- GLEW
- SDL
