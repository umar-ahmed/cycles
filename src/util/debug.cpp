/* SPDX-FileCopyrightText: 2011-2022 Blender Foundation
 *
 * SPDX-License-Identifier: Apache-2.0 */

#include "util/debug.h"

#include <cstdlib>

#include "util/log.h"

CCL_NAMESPACE_BEGIN

DebugFlags::CPU::CPU()
{
  reset();
}

void DebugFlags::CPU::reset()
{
#define STRINGIFY(x) #x
#define CHECK_CPU_FLAGS(flag, env) \
  do { \
    flag = (getenv(env) == nullptr); \
    if (!flag) { \
      LOG_INFO << "Disabling " << STRINGIFY(flag) << " instruction set."; \
    } \
  } while (0)

  CHECK_CPU_FLAGS(avx2, "CYCLES_CPU_NO_AVX2");

#undef STRINGIFY
#undef CHECK_CPU_FLAGS

  bvh_layout = BVH_LAYOUT_AUTO;
}

DebugFlags::TextureCache::TextureCache()
{
  reset();
}

void DebugFlags::TextureCache::reset()
{
  use_eviction = true;
  preserve_unused = 0;
  min_tile_size = 64;
}

void DebugFlags::reset()
{
  cpu.reset();
  texture_cache.reset();
}

CCL_NAMESPACE_END
