/* SPDX-FileCopyrightText: 2011-2022 Blender Foundation
 *
 * SPDX-License-Identifier: Apache-2.0 */

#pragma once

#include <cassert>

#include "bvh/params.h"

CCL_NAMESPACE_BEGIN

/* Global storage for all sort of flags used to fine-tune behavior of particular
 * areas for the development purposes, without officially exposing settings to
 * the interface.
 */
class DebugFlags {
 public:
  /* Descriptor of CPU feature-set to be used. */
  struct CPU {
    CPU();

    /* Reset flags to their defaults. */
    void reset();

    /* Flags describing which instructions sets are allowed for use. */
    bool avx2 = true;
    bool sse42 = true;

    /* Check functions to see whether instructions up to the given one
     * are allowed for use.
     */
    bool has_avx2()
    {
      return has_sse42() && avx2;
    }
    bool has_sse42()
    {
      return sse42;
    }

    /* Requested BVH layout.
     *
     * By default the fastest will be used. For debugging the BVH used by other
     * CPUs and GPUs can be selected here instead.
     */
    BVHLayout bvh_layout = BVH_LAYOUT_AUTO;
  };

  /* Descriptor of Texture Cache feature-set to be used. */
  struct TextureCache {
    TextureCache();

    /* Reset flags to their defaults. */
    void reset();

    /* Enable texture cache eviction. */
    bool use_eviction = true;

    /* Preserve unused image cache tile memory in megabytes. */
    int preserve_unused = 0;

    /* Minimum tile size, loading multiple smaller file tiles at once if
     * a tx files contains tiles smaller than this. */
    int min_tile_size = 64;
  };

  /* Get instance of debug flags registry. */
  static DebugFlags &get()
  {
    static DebugFlags instance;
    return instance;
  }

  /* Reset flags to their defaults. */
  void reset();

  /* Requested CPU flags. */
  CPU cpu;

  /* Requested Texture Cache flags. */
  TextureCache texture_cache;

 private:
  DebugFlags() = default;

 public:
  explicit DebugFlags(const DebugFlags & /*other*/) = delete;
  void operator=(const DebugFlags & /*other*/) = delete;
};

using DebugFlagsRef = DebugFlags &;
using DebugFlagsConstRef = const DebugFlags &;

inline DebugFlags &DebugFlags()
{
  return DebugFlags::get();
}

CCL_NAMESPACE_END
