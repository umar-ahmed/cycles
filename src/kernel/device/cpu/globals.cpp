/* SPDX-FileCopyrightText: 2011-2022 Blender Foundation
 *
 * SPDX-License-Identifier: Apache-2.0 */

#include "kernel/device/cpu/globals.h"

#include "util/profiling.h"

CCL_NAMESPACE_BEGIN

ThreadKernelGlobalsCPU::ThreadKernelGlobalsCPU(const KernelGlobalsCPU &kernel_globals,
                                               Profiler &cpu_profiler,
                                               const int thread_index)
    : KernelGlobalsCPU(kernel_globals),
      cpu_profiler_(cpu_profiler)
{
  (void)thread_index;

}

void ThreadKernelGlobalsCPU::start_profiling()
{
  cpu_profiler_.add_state(&profiler);
}

void ThreadKernelGlobalsCPU::stop_profiling()
{
  cpu_profiler_.remove_state(&profiler);
}

CCL_NAMESPACE_END
