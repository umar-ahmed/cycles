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
