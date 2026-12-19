# SPDX-FileCopyrightText: 2011-2022 Blender Foundation
#
# SPDX-License-Identifier: Apache-2.0

###########################################################################
# Helper macros
###########################################################################

macro(_set_default variable value)
  if(NOT ${variable})
    set(${variable} ${value})
  endif()
endmacro()

###########################################################################
# Precompiled libraries detection
#
# Use precompiled libraries from Blender repository
###########################################################################

if(APPLE)
  if(CMAKE_OSX_ARCHITECTURES STREQUAL "x86_64")
    set(_cycles_lib_platform "macos_x64")
  else()
    set(_cycles_lib_platform "macos_arm64")
  endif()

  # Always use system zlib
  find_package(ZLIB REQUIRED)
elseif(WIN32)
  if(CMAKE_SYSTEM_PROCESSOR STREQUAL "ARM64")
    set(_cycles_lib_platform "windows_arm64")
  else()
    set(_cycles_lib_platform "windows_x64")
  endif()
else()
  # Path to a locally compiled libraries.
  if(CMAKE_SYSTEM_PROCESSOR STREQUAL "x86_64")
    set(_cycles_lib_platform "linux_x64")
  elseif(CMAKE_SYSTEM_PROCESSOR STREQUAL "aarch64")
    set(_cycles_lib_platform "linux_arm64")
  else()
    set(_cycles_lib_platform "linux_${CMAKE_SYSTEM_PROCESSOR}")
  endif()

  if(CMAKE_COMPILER_IS_GNUCC AND
     CMAKE_C_COMPILER_VERSION VERSION_LESS 11.2)
    message(FATAL_ERROR "GCC version must be at least 11.2 for precompiled libraries, found ${CMAKE_C_COMPILER_VERSION}")
  endif()
endif()

set(_cycles_lib_dir "${CMAKE_CURRENT_SOURCE_DIR}/lib/${_cycles_lib_platform}")

if(EXISTS ${_cycles_lib_dir} AND WITH_LIBS_PRECOMPILED)
  message(STATUS "Using precompiled libraries at ${_cycles_lib_dir}")

  _set_default(ALEMBIC_ROOT_DIR "${_cycles_lib_dir}/alembic")
  _set_default(EMBREE_ROOT_DIR "${_cycles_lib_dir}/embree")
  _set_default(EPOXY_ROOT_DIR "${_cycles_lib_dir}/epoxy")
  _set_default(fmt_ROOT "${_cycles_lib_dir}/fmt")
  _set_default(IMATH_ROOT_DIR "${_cycles_lib_dir}/imath")
  _set_default(GLEW_ROOT_DIR "${_cycles_lib_dir}/glew")
  _set_default(JPEG_ROOT "${_cycles_lib_dir}/jpeg")
  _set_default(NANOVDB_ROOT_DIR "${_cycles_lib_dir}/openvdb")
  _set_default(OPENCOLORIO_ROOT_DIR "${_cycles_lib_dir}/opencolorio")
  _set_default(OPENEXR_ROOT_DIR "${_cycles_lib_dir}/openexr")
  _set_default(OPENIMAGEDENOISE_ROOT_DIR "${_cycles_lib_dir}/openimagedenoise")
  _set_default(OPENIMAGEIO_ROOT_DIR "${_cycles_lib_dir}/openimageio")
  _set_default(openjph_ROOT "${_cycles_lib_dir}/openjph")
  _set_default(OPENSUBDIV_ROOT_DIR "${_cycles_lib_dir}/opensubdiv")
  _set_default(OPENVDB_ROOT_DIR "${_cycles_lib_dir}/openvdb")
  _set_default(OSL_ROOT_DIR "${_cycles_lib_dir}/osl")
  _set_default(PUGIXML_ROOT_DIR "${_cycles_lib_dir}/pugixml")
  _set_default(SSE2NEON_ROOT_DIR "${_cycles_lib_dir}/sse2neon")
  _set_default(TBB_ROOT_DIR "${_cycles_lib_dir}/tbb")
  _set_default(ZLIB_ROOT "${_cycles_lib_dir}/zlib")
  _set_default(ZSTD_ROOT_DIR "${_cycles_lib_dir}/zstd")

  # Look in all library directories by default, except mesa and dpcpp which
  # can conflict with OpenGL and compiler detection.
  file(GLOB _cycles_lib_subdirs ${_cycles_lib_dir}/*)
  list(REMOVE_ITEM _cycles_lib_subdirs ${_cycles_lib_dir}/mesa)
  list(REMOVE_ITEM _cycles_lib_subdirs ${_cycles_lib_dir}/dpcpp)
  set(CMAKE_PREFIX_PATH ${_cycles_lib_dir}/zlib ${_cycles_lib_subdirs})

  # Ignore system libraries
  set(CMAKE_IGNORE_PATH "${CMAKE_PLATFORM_IMPLICIT_LINK_DIRECTORIES};${CMAKE_SYSTEM_INCLUDE_PATH};${CMAKE_C_IMPLICIT_INCLUDE_DIRECTORIES};${CMAKE_CXX_IMPLICIT_INCLUDE_DIRECTORIES}")
else()
  if(NOT WITH_LIBS_PRECOMPILED)
    message(STATUS "Not using precompiled libraries")
  else()
    message(STATUS "No precompiled libraries found at ${_cycles_lib_dir}")
  endif()
  message(STATUS "Attempting to use system libraries instead")
  unset(_cycles_lib_dir)
endif()

# Gather precompiled shared libraries to install.
macro(add_bundled_libraries library_dir)
  if(DEFINED _cycles_lib_dir)
    set(_library_dir ${_cycles_lib_dir}/${library_dir})
    if(WIN32)
      file(GLOB _bundled_libs ${_library_dir}/*\.dll)
    elseif(APPLE)
      file(GLOB _bundled_libs ${_library_dir}/*\.dylib*)
    else()
      file(GLOB _bundled_libs ${_library_dir}/*\.so*)
    endif()

    list(APPEND PLATFORM_BUNDLED_LIBRARY_DIRS ${_library_dir})
    if(WIN32)
      set(_bundled_libs_have_debug_variant FALSE)
      foreach(_bundled_lib ${_bundled_libs})
        if((${_bundled_lib} MATCHES "_d.dll$") OR (${_bundled_lib} MATCHES "_debug.dll$"))
          set(_bundled_libs_have_debug_variant TRUE)
          break()
        endif()
      endforeach()

      foreach(_bundled_lib ${_bundled_libs})
        if((${_bundled_lib} MATCHES "_d.dll$") OR (${_bundled_lib} MATCHES "_debug.dll$"))
          list(APPEND PLATFORM_BUNDLED_LIBRARIES_DEBUG ${_bundled_lib})
        elseif(NOT _bundled_libs_have_debug_variant)
          list(APPEND PLATFORM_BUNDLED_LIBRARIES_RELEASE ${_bundled_lib})
          list(APPEND PLATFORM_BUNDLED_LIBRARIES_DEBUG ${_bundled_lib})
        else()
          list(APPEND PLATFORM_BUNDLED_LIBRARIES_RELEASE ${_bundled_lib})
        endif()
      endforeach()

      unset(_bundled_libs_have_debug_variant)
    else()
      list(APPEND PLATFORM_BUNDLED_LIBRARIES_RELEASE ${_bundled_libs})
      list(APPEND PLATFORM_BUNDLED_LIBRARIES_DEBUG ${_bundled_libs})
    endif()

    unset(_library_dir)
    unset(_bundled_libs)
    unset(_bundled_lib)
  endif()
endmacro()

# Don't use frameworks.
set(CMAKE_FIND_FRAMEWORK NEVER)

###########################################################################
# Zlib
###########################################################################

if(MSVC AND EXISTS ${_cycles_lib_dir})
  set(ZLIB_INCLUDE_DIRS ${_cycles_lib_dir}/zlib/include)
  set(ZLIB_LIBRARIES ${_cycles_lib_dir}/zlib/lib/libz_st.lib)
  set(ZLIB_INCLUDE_DIR ${_cycles_lib_dir}/zlib/include)
  set(ZLIB_LIBRARY ${_cycles_lib_dir}/zlib/lib/libz_st.lib)
  set(ZLIB_DIR ${_cycles_lib_dir}/zlib)
  set(ZLIB_FOUND ON)
elseif(NOT APPLE)
  find_package(ZLIB REQUIRED)
endif()

###########################################################################
# PThreads
###########################################################################

if(MSVC AND EXISTS ${_cycles_lib_dir})
  set(PTHREADS_LIBRARIES "${_cycles_lib_dir}/pthreads/lib/pthreadVC3.lib")
  include_directories("${_cycles_lib_dir}/pthreads/include")
else()
  set(CMAKE_THREAD_PREFER_PTHREAD TRUE)
  find_package(Threads REQUIRED)
  set(PTHREADS_LIBRARIES ${CMAKE_THREAD_LIBS_INIT})
endif()

###########################################################################
# OpenImageIO and image libraries
###########################################################################
if(MSVC AND EXISTS ${_cycles_lib_dir})
  set(OpenImageIO_ROOT ${OPENIMAGEIO_ROOT_DIR})
  find_package(OpenImageIO REQUIRED CONFIG)

  set(PUGIXML_INCLUDE_DIR ${PUGIXML_ROOT_DIR}/include)
  set(PUGIXML_LIBRARIES
    optimized ${PUGIXML_ROOT_DIR}/lib/pugixml.lib
    debug ${PUGIXML_ROOT_DIR}/lib/pugixml_d.lib
  )
else()
  find_package(OpenImageIO REQUIRED CONFIG)
endif()

if(WIN32)
  add_bundled_libraries(openimageio/bin)
  add_bundled_libraries(aom/bin)
else()
  add_bundled_libraries(openimageio/lib)
endif()

if(OPENIMAGEIO_PUGIXML_FOUND)
  set(PUGIXML_INCLUDE_DIR "${OPENIMAGEIO_INCLUDE_DIR}/OpenImageIO")
  set(PUGIXML_LIBRARIES "")
else()
  find_package(PugiXML REQUIRED)
endif()

###########################################################################
# OpenEXR
###########################################################################

set(WITH_IMAGE_OPENEXR ON)
if(MSVC AND EXISTS ${_cycles_lib_dir})
  set(OpenEXR_ROOT ${OPENEXR_ROOT_DIR})
  set(Imath_ROOT ${IMATH_ROOT_DIR})
  find_package(OpenEXR REQUIRED CONFIG)
else()
  find_package(OpenEXR REQUIRED)
endif()

if(WIN32)
  add_bundled_libraries(openexr/bin)
  add_bundled_libraries(imath/bin)
  add_bundled_libraries(openjph/bin)
else()
  add_bundled_libraries(openexr/lib)
  add_bundled_libraries(imath/lib)
  add_bundled_libraries(openjph/lib)
endif()

###########################################################################
# OpenShadingLanguage
###########################################################################

if(WITH_CYCLES_OSL)
  if(MSVC AND EXISTS ${_cycles_lib_dir})
    set(OSL_ROOT ${OSL_ROOT_DIR})
    find_package(OSL REQUIRED CONFIG)

    set(OSL_SHADER_DIR ${OSL_ROOT_DIR}/shaders)
    if(NOT EXISTS "${OSL_SHADER_DIR}")
      set(OSL_SHADER_DIR ${OSL_ROOT_DIR}/share/OSL/shaders)
    endif()
  else()
    find_package(OSL REQUIRED CONFIG)
  endif()

  if(WIN32)
    add_bundled_libraries(osl/bin)
  else()
    add_bundled_libraries(osl/lib)
  endif()
endif()

###########################################################################
# OpenPGL
###########################################################################

if(WITH_CYCLES_PATH_GUIDING)
	if(NOT openpgl_DIR AND EXISTS ${_cycles_lib_dir})
		set(openpgl_DIR ${_cycles_lib_dir}/openpgl/lib/cmake/openpgl)
	endif()

	find_package(openpgl QUIET)
	if(openpgl_FOUND)
		if(WIN32)
			get_target_property(OPENPGL_LIBRARIES_RELEASE openpgl::openpgl LOCATION_RELEASE)
			get_target_property(OPENPGL_LIBRARIES_DEBUG openpgl::openpgl LOCATION_DEBUG)
			set(OPENPGL_LIBRARIES optimized ${OPENPGL_LIBRARIES_RELEASE} debug ${OPENPGL_LIBRARIES_DEBUG})
		else()
			get_target_property(OPENPGL_LIBRARIES openpgl::openpgl LOCATION)
		endif()
		get_target_property(OPENPGL_INCLUDE_DIR openpgl::openpgl INTERFACE_INCLUDE_DIRECTORIES)
	else()
		set_and_warn_library_found("OpenPGL" openpgl_FOUND WITH_CYCLES_PATH_GUIDING)
	endif()
endif()

###########################################################################
# OpenColorIO
###########################################################################

if(WITH_CYCLES_OPENCOLORIO)
  if(MSVC AND EXISTS ${_cycles_lib_dir})
    set(OpenColorIO_ROOT ${OPENCOLORIO_ROOT_DIR})
    find_package(OpenColorIO REQUIRED CONFIG)
  else()
    find_package(OpenColorIO REQUIRED)
  endif()

  if(WIN32)
    add_bundled_libraries(opencolorio/bin)
  else()
    add_bundled_libraries(opencolorio/lib)
  endif()
endif()

###########################################################################
# Embree
###########################################################################

if(WITH_CYCLES_EMBREE)
  set(WITH_EMBREE ON)

  if(MSVC AND EXISTS ${_cycles_lib_dir})
    set(EMBREE_ROOT_DIR ${_cycles_lib_dir}/embree)
    set(EMBREE_INCLUDE_DIRS ${EMBREE_ROOT_DIR}/include)
    set(EMBREE_MAJOR_VERSION 4)

    file(READ ${EMBREE_ROOT_DIR}/include/embree${EMBREE_MAJOR_VERSION}/rtcore_config.h _embree_config_header)
    if(_embree_config_header MATCHES "#define EMBREE_SYCL_SUPPORT")
      set(EMBREE_SYCL_SUPPORT TRUE)
    else()
      set(EMBREE_SYCL_SUPPORT FALSE)
    endif()

    set(EMBREE_LIBRARIES
      optimized ${EMBREE_ROOT_DIR}/lib/embree${EMBREE_MAJOR_VERSION}.lib
      debug ${EMBREE_ROOT_DIR}/lib/embree${EMBREE_MAJOR_VERSION}_d.lib
    )

    if(EMBREE_SYCL_SUPPORT)
      # MSVC debug version of embree may have been compiled without SYCL support.
      if(EXISTS ${EMBREE_ROOT_DIR}/lib/embree4_sycl_d.lib)
        set(EMBREE_LIBRARIES
          ${EMBREE_LIBRARIES}
          optimized ${EMBREE_ROOT_DIR}/lib/embree4_sycl.lib
          debug ${EMBREE_ROOT_DIR}/lib/embree4_sycl_d.lib
        )
      else()
        set(EMBREE_LIBRARIES
          ${EMBREE_LIBRARIES}
          optimized ${EMBREE_ROOT_DIR}/lib/embree4_sycl.lib
        )
      endif()
    endif()
  else()
    find_package(Embree 3.8.0 REQUIRED)
  endif()
  
  if(WIN32)
    add_bundled_libraries(embree/bin)
  else()
    add_bundled_libraries(embree/lib)
  endif()
endif()



###########################################################################
# Logging
###########################################################################

if(WITH_CYCLES_LOGGING)
  find_package(Glog REQUIRED)
  find_package(Gflags REQUIRED)
endif()

###########################################################################
# OpenSubdiv
###########################################################################

if(WITH_CYCLES_OPENSUBDIV)
  set(WITH_OPENSUBDIV ON)

  if(MSVC AND EXISTS ${_cycles_lib_dir})
    set(OPENSUBDIV_INCLUDE_DIRS ${OPENSUBDIV_ROOT_DIR}/include)
    set(OPENSUBDIV_LIBRARIES
      optimized ${OPENSUBDIV_ROOT_DIR}/lib/osdCPU.lib
      optimized ${OPENSUBDIV_ROOT_DIR}/lib/osdGPU.lib
      debug ${OPENSUBDIV_ROOT_DIR}/lib/osdCPU_d.lib
      debug ${OPENSUBDIV_ROOT_DIR}/lib/osdGPU_d.lib
    )
  else()
    find_package(OpenSubdiv REQUIRED)
  endif()
  
  add_bundled_libraries(opensubdiv/lib)
endif()

###########################################################################
# OpenVDB
###########################################################################

if(WITH_CYCLES_OPENVDB)
  set(WITH_OPENVDB ON)

  find_package(OpenVDB REQUIRED)

  if(WIN32)
    add_bundled_libraries(openvdb/bin)
  else()
    add_bundled_libraries(openvdb/lib)
  endif()
endif()

###########################################################################
# NanoVDB
###########################################################################

if(WITH_CYCLES_NANOVDB)
  set(WITH_NANOVDB ON)
  if(MSVC AND EXISTS ${_cycles_lib_dir})
    set(NANOVDB_INCLUDE_DIR ${NANOVDB_ROOT_DIR}/include)
    set(NANOVDB_INCLUDE_DIRS ${NANOVDB_INCLUDE_DIR})
  else()
    find_package(NanoVDB REQUIRED)
  endif()
endif()

###########################################################################
# OpenImageDenoise
###########################################################################

if(WITH_CYCLES_OPENIMAGEDENOISE)
  set(WITH_OPENIMAGEDENOISE ON)
  find_package(OpenImageDenoise REQUIRED)

  if(WIN32)
    add_bundled_libraries(openimagedenoise/bin)
  else()
    add_bundled_libraries(openimagedenoise/lib)
  endif()
endif()
###########################################################################
# TBB
###########################################################################

set(WITH_TBB ON)

if(MSVC AND EXISTS ${_cycles_lib_dir})
  set(TBB_INCLUDE_DIRS ${TBB_ROOT_DIR}/include)
  set(TBB_LIBRARIES
    optimized ${TBB_ROOT_DIR}/lib/tbb12.lib
    debug ${TBB_ROOT_DIR}/lib/tbb12_debug.lib
  )
else()
  find_package(TBB REQUIRED)
endif()

if(WIN32)
  add_bundled_libraries(tbb/bin)
else()
  add_bundled_libraries(tbb/lib)
endif()

###########################################################################
# Epoxy
###########################################################################

if(WITH_CYCLES_STANDALONE AND WITH_CYCLES_STANDALONE_GUI)
  if(MSVC AND EXISTS ${_cycles_lib_dir})
    set(Epoxy_LIBRARIES "${_cycles_lib_dir}/epoxy/lib/epoxy.lib")
    set(Epoxy_INCLUDE_DIRS "${_cycles_lib_dir}/epoxy/include")
  else()
    find_package(Epoxy REQUIRED)
  endif()

  if(WIN32)
    add_bundled_libraries(epoxy/bin)
  endif()

endif()

###########################################################################
# Alembic
###########################################################################

if(WITH_CYCLES_ALEMBIC)
  if(MSVC AND EXISTS ${_cycles_lib_dir})
    set(ALEMBIC_INCLUDE_DIRS ${_cycles_lib_dir}/alembic/include)
    set(ALEMBIC_LIBRARIES
      optimized ${_cycles_lib_dir}/alembic/lib/Alembic.lib
      debug ${_cycles_lib_dir}/alembic/lib/Alembic_d.lib)
  else()
    find_package(Alembic REQUIRED)
  endif()

  set(WITH_ALEMBIC ON)
endif()

###########################################################################
# ZSTD
###########################################################################

if(WIN32 AND DEFINED _cycles_lib_dir)
  set(ZSTD_INCLUDE_DIRS ${ZSTD_ROOT_DIR}/include)
  set(ZSTD_LIBRARIES ${ZSTD_ROOT_DIR}/lib/zstd_static.lib)
else()
  find_package(Zstd REQUIRED)
endif()

###########################################################################
# SSE2NEON
###########################################################################

# Check for ARM Neon Support
if(NOT DEFINED SUPPORTS_NEON_BUILD)
  include(CheckCXXSourceCompiles)
  check_cxx_source_compiles(
    "#include <arm_neon.h>
     int main() {return vaddvq_s32(vdupq_n_s32(1));}"
    SUPPORTS_NEON_BUILD)
endif()

if(SUPPORTS_NEON_BUILD)
  if(WIN32 AND DEFINED _cycles_lib_dir)
    set(SSE2NEON_INCLUDE_DIRS ${SSE2NEON_ROOT_DIR})
    set(SSE2NEON_FOUND True)
  else()
    find_package(sse2neon)
  endif()
endif()

###########################################################################
# System Libraries
###########################################################################

# Detect system libraries again
if(EXISTS ${_cycles_lib_dir})
  unset(CMAKE_IGNORE_PATH)
  unset(CMAKE_PREFIX_PATH)
  unset(_cycles_lib_dir)
endif()

# Restore default
set(CMAKE_FIND_FRAMEWORK FIRST)

###########################################################################
# Bundled shared libraries
###########################################################################

if(WIN32)
  set(PLATFORM_LIB_INSTALL_DIR ".")
  # Environment variables to run precompiled executables that needed libraries.
  list(JOIN PLATFORM_BUNDLED_LIBRARY_DIRS "\;" _library_paths)
  set(PLATFORM_ENV_BUILD_DIRS "${_library_paths}\;${PATH}")
  set(PLATFORM_ENV_BUILD "PATH=${PLATFORM_ENV_BUILD_DIRS}")
  unset(_library_paths)

  # Bundle crt libraries
  set(CMAKE_INSTALL_SYSTEM_RUNTIME_LIBS_SKIP TRUE)
  set(CMAKE_INSTALL_UCRT_LIBRARIES TRUE)
  set(CMAKE_INSTALL_OPENMP_LIBRARIES FALSE)
  include(InstallRequiredSystemLibraries)
  install(FILES ${CMAKE_INSTALL_SYSTEM_RUNTIME_LIBS} DESTINATION ${PLATFORM_LIB_INSTALL_DIR} COMPONENT Libraries)
elseif(APPLE)
  set(PLATFORM_LIB_INSTALL_DIR "lib")

  # For install step, set rpath relative to where shared libs will be copied.
  set(CMAKE_SKIP_INSTALL_RPATH FALSE)
  list(APPEND CMAKE_INSTALL_RPATH "@loader_path/${PLATFORM_LIB_INSTALL_DIR}")

  # For build binaries, add the original directory of all shared libraries to
  # the rpath so they can find their dependencies without environment variables.
  set(CMAKE_SKIP_BUILD_RPATH FALSE)
  list(APPEND CMAKE_BUILD_RPATH ${PLATFORM_BUNDLED_LIBRARY_DIRS})

  # Environment variables to run precompiled executables that needed libraries.
  list(JOIN PLATFORM_BUNDLED_LIBRARY_DIRS ":" _library_paths)
  set(PLATFORM_ENV_BUILD "DYLD_LIBRARY_PATH=\"${_library_paths}:$$DYLD_LIBRARY_PATH\"")
  unset(_library_paths)
elseif(UNIX)
  set(PLATFORM_LIB_INSTALL_DIR "lib")
  # For install step, set rpath relative to where shared libs will be copied.
  set(CMAKE_SKIP_INSTALL_RPATH FALSE)
  list(APPEND CMAKE_INSTALL_RPATH $ORIGIN/${PLATFORM_LIB_INSTALL_DIR})

  # For build binaries, add the original directory of all shared libraries to
  # the rpath so they can find their dependencies without environment variables.
  set(CMAKE_SKIP_BUILD_RPATH FALSE)
  list(APPEND CMAKE_BUILD_RPATH ${PLATFORM_BUNDLED_LIBRARY_DIRS})

  # Environment variables to run precompiled executables that needed libraries.
  list(JOIN PLATFORM_BUNDLED_LIBRARY_DIRS ":" _library_paths)
  set(PLATFORM_ENV_BUILD "LD_LIBRARY_PATH=\"${_library_paths}:${LD_LIBRARY_PATH}\"")
  unset(_library_paths)
endif()

