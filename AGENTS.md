# AGENTS.md

## What this is

Cycles is Blender's production **path tracing renderer**, maintained as a standalone C++ project (Apache 2.0). ~193k lines of C++20. Version 5.2.0.

Upstream: `https://projects.blender.org/blender/cycles`

## Build

Prerequisites: Git, Git LFS, Python 3, CMake.

```sh
make update          # downloads precompiled libs into lib/<platform>_<arch> via git submodules
make                 # cmake configure + build + install (release)
make debug           # debug build
```

- Out-of-source build only (CMake errors on in-source). Build dir: `./build/`, install dir: `./install/`.
- `make update` runs `python3 src/cmake/make_update.py` which does `git pull --rebase` + updates the platform lib submodule.
- For Houdini or older USD compat, use `make update_legacy` (checks out `blender-v4.3-release` branch libs).
- Binary lands at `./install/cycles`. Run: `./install/cycles [--samples N] [--output file.png] scene.xml`

### CMake options that matter

| Option | Default | Notes |
|---|---|---|
| `WITH_CYCLES_DEVICE_CUDA` / `OPTIX` | ON (non-Apple) | NVIDIA GPU |
| `WITH_CYCLES_DEVICE_HIP` | ON (non-Apple) | AMD GPU |
| `WITH_CYCLES_DEVICE_METAL` | ON (Apple) | Apple GPU |
| `WITH_CYCLES_DEVICE_ONEAPI` | OFF | Intel GPU |
| `WITH_CYCLES_HYDRA_RENDER_DELEGATE` | ON | USD Hydra delegate |
| `WITH_CYCLES_OSL` | ON | Open Shading Language |
| `WITH_CYCLES_NATIVE_ONLY` | OFF | Build only for host CPU (dev only) |
| `WITH_CYCLES_STANDALONE_GUI` | OFF | Needs OpenGL + GLEW + SDL (not in precompiled libs) |

## Test and format

```sh
make test            # runs ctest in build dir (requires WITH_GTESTS=ON in cmake)
make format          # clang-format on all src/ files
```

Note: `make format` script has a hardcoded clang-format path for the maintainer. You likely need to edit `src/cmake/make_format.py` or run clang-format directly using the repo `.clang-format`.

## Code style

- clang-format config in `.clang-format` (Blender style): 2-space indent, 99-column limit, no tabs, braces after functions, sorted includes.
- Namespace: all code is in `ccl` namespace, wrapped via macros `CCL_NAMESPACE_BEGIN` / `CCL_NAMESPACE_END`.
- License header on every file: `SPDX-FileCopyrightText` + `SPDX-License-Identifier: Apache-2.0`.
- C++20 (`6a66c1bf2`), but the kernel subset must compile as CUDA/HIP/Metal/oneAPI too.

## Architecture (what is non-obvious)

### Source modules (`src/`)

| Module | Role |
|---|---|
| `kernel/` | Core rendering code. Compiles for CPU **and** every GPU backend. Restricted C++ subset (no recursion, no dynamic alloc, no doubles, no virtual functions). Uses `ccl_device`, `ccl_global` etc. qualifiers. |
| `kernel/closure/` | BSDF/BSSRDF/volume closures (header-only) |
| `kernel/integrator/` | Path tracing state machine kernels (header-only) |
| `kernel/svm/` | Shader Virtual Machine bytecode interpreter |
| `kernel/device/` | Per-backend kernel entry points (`cpu/`, `cuda/`, `hip/`, `metal/`, `oneapi/`, `optix/`, `gpu/`) |
| `scene/` | Host-side scene graph: geometry, shaders, lights, cameras, images. Compiles SVM bytecode. |
| `device/` | Device abstraction (memory, queues, BVH building). One subdir per backend. |
| `integrator/` | Host-side path tracing orchestration, tile scheduling, denoising, adaptive sampling. |
| `session/` | Session lifecycle, render buffers, output/display drivers. |
| `bvh/` | BVH construction (Embree, OptiX, Metal, HIPRT, custom fallback). |
| `graph/` | Generic typed node system used by the scene graph. |
| `subd/` | Subdivision surfaces (OpenSubdiv). |
| `hydra/` | USD Hydra render delegate. |
| `app/` | Standalone binary entry point (`cycles_standalone.cpp`), XML scene reader. |
| `util/` | Math, types, SIMD, threading, strings, paths. Shared everywhere. |

### Key architectural facts

- **GPU wavefront path tracing**: GPU uses wavefront (split-kernel) scheduling, not megakernels. Each path state is an `IntegratorState` in SoA layout. CPU uses a megakernel (single path per thread).
- **Kernel scheduling**: paths are sorted/compacted per kernel. `shade_surface` sorts by shader for coherence.
- **Multi-device**: image split horizontally, rebalanced by performance. Multi-device only multiplexes memory/BVH; kernel execution is per-device in `integrator/`.
- **BVH per device**: Embree (CPU/Intel), OptiX (NVIDIA), HIPRT (AMD), MetalRT (Apple), custom BVH2 fallback.
- **Memory model**: explicit host<->device copies, no unified memory. `device_vector` for shared data, `device_only_memory` for device-local, `device_texture` for images.
- **Constant data**: `KernelData kernel_data` is the single constant memory struct. Large arrays accessed via `kernel_tex_*()`.

### Kernel language constraints

Code in `src/kernel/` must obey these rules to compile across all backends:
- No call stack, recursion, function pointers, or virtual functions
- No dynamic memory allocation
- No doubles (float and half only)
- Vector types: `float2`, `float3`, `float4`, `int2`, etc., constructed with `make_float3(...)` etc.
- Qualifiers: `ccl_device` (functions), `ccl_global` (global memory pointers), `ccl_local`, `ccl_shared`, `ccl_constant`

### Third-party (bundled)

`third_party/`: CUEW (CUDA wrapper), HIPEW (HIP wrapper), Hosek-Wilkie sky model, mikktspace tangent space, atomic ops. Major deps (OIIO, TBB, Embree, OIDN, OpenVDB, OSL, USD, etc.) come from precompiled libs.

## Developer docs

`blender-developer-docs/docs/features/cycles/` contains architecture docs (navigation in `navigation.md`). Many sections are still TODO stubs. The most useful completed docs cover kernel scheduling, devices, BVH, sampling patterns, light linking, and kernel language.

## Gotchas

- The `.gitignore` ignores all dotfiles (`.*`), which means this `AGENTS.md` will be tracked but a `.env` or `.clangd` won't be.
- `build*/` and `install*/` are gitignored.
- Precompiled libs are large Git LFS submodules (~GBs). `make update` is required before first build and pulls only the current platform.
- The `make format` script path to clang-format is hardcoded to a specific developer's machine -- run clang-format manually if it fails.
- GPU kernel changes require recompilation of device-specific kernels (CUDA PTX, OptiX, Metal shaders, etc.), which can be slow. Use `WITH_CYCLES_NATIVE_ONLY=ON` for faster CPU-only dev iteration.
