/* SPDX-FileCopyrightText: 2011-2022 Blender Foundation
 *
 * SPDX-License-Identifier: Apache-2.0 */

#pragma once

#include <cstdlib>

/* Standard Integer Types */

#if !defined(__KERNEL_GPU__)
#  include <cstdint>  // IWYU pragma: export
#  include <cstdio>
#endif

#include "util/defines.h"

#ifndef __KERNEL_GPU__
#  include "util/optimization.h"  // IWYU pragma: export
#  include "util/simd.h"          // IWYU pragma: export
#endif

CCL_NAMESPACE_BEGIN

/* Types
 *
 * Define simpler unsigned type names, and integer with defined number of bits.
 * Also vector types, named to be compatible with OpenCL builtin types, while
 * working for CUDA and C++ too. */

/* Shorter Unsigned Names */

using uchar = unsigned char;
using uint = unsigned int;
using ushort = unsigned short;

/* Fixed Bits Types */

#ifndef __KERNEL_GPU__
/* Generic Memory Pointer */

using device_ptr = uint64_t;
#endif /* __KERNEL_GPU__ */

/* Make offset a multiple of alignment, rounding up. Alignment must be a power of two. */
ccl_device_inline size_t align_up(const size_t offset, const size_t alignment)
{
  return (offset + alignment - 1) & ~(alignment - 1);
}

/* Divide x by y, rounding up. */
ccl_device_inline size_t divide_up(const size_t x, const size_t y)
{
  return (x + y - 1) / y;
}

/* Divide x by (1 << y), rounding up. */
ccl_device_inline size_t divide_up_by_shift(const size_t x, const size_t y)
{
  return (x + ((1 << y) - 1)) >> y;
}

/* Make x a multiple of another number, rounding up. */
ccl_device_inline size_t round_up(const size_t x, const size_t multiple)
{
  return ((x + multiple - 1) / multiple) * multiple;
}

/* Make x a multiple of another number, rounding down. */
ccl_device_inline size_t round_down(const size_t x, const size_t multiple)
{
  return (x / multiple) * multiple;
}

/* Test if x is a power of two. */
ccl_device_inline bool is_power_of_two(const size_t x)
{
  return (x & (x - 1)) == 0;
}

CCL_NAMESPACE_END

/* Device side printf is only supported on the CPU. */
#ifndef __KERNEL_GPU__
#  define __KERNEL_PRINTF__
#endif

ccl_device_inline void print_float(const ccl_private char *label, const float a)
{
#ifdef __KERNEL_PRINTF__
  printf("%s: %.8f\n", label, (double)a);
#endif
}

/* Most GPU APIs have matching native vector types, so we only need to implement them for
 * the CPU. */
#ifdef __KERNEL_GPU__
#  define __KERNEL_NATIVE_VECTOR_TYPES__
#endif
