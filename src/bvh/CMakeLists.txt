# SPDX-FileCopyrightText: 2011-2022 Blender Foundation
#
# SPDX-License-Identifier: Apache-2.0

set(INC
  ..
)

set(INC_SYS
)

set(SRC
  octree.cpp
  bvh.cpp
  bvh2.cpp
  binning.cpp
  build.cpp
  embree.cpp
  node.cpp
  sort.cpp
  split.cpp
  unaligned.cpp
)

set(SRC_HEADERS
  octree.h
  bvh.h
  bvh2.h
  binning.h
  build.h
  embree.h
  node.h
  params.h
  sort.h
  split.h
  unaligned.h
)

set(LIB
  PUBLIC cycles_scene
  PUBLIC cycles_util
  PUBLIC bf::dependencies::optional::embree
)

include_directories(${INC})
include_directories(SYSTEM ${INC_SYS})

if(WITH_EMBREE)
  list(APPEND LIB
    ${EMBREE_LIBRARIES}
  )
endif()

cycles_add_library(cycles_bvh "${LIB}" ${SRC} ${SRC_HEADERS})
