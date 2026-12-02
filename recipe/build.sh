#!/bin/bash
set -ex

cmake_args=(
  -DCMAKE_BUILD_TYPE=Release
  -DCMAKE_INSTALL_PREFIX="${PREFIX}"
  -DCMAKE_INSTALL_LIBDIR=lib
  -DBUILD_SHARED_LIBS=ON
  -DENABLE_FORTRAN=ON
  -DENABLE_BLASLAPACK=ON
  -DENABLE_EIGEN=ON
  -DEIGEN3_DIR="${PREFIX}/include/eigen3"
  -DENABLE_HDF5=ON
  -DHDF5_ROOT="${PREFIX}"
  # Use h5cc/h5pcc rather than hdf5-config.cmake, so the exported MOAB target
  # links HDF5 by path instead of naming targets (hdf5-shared, ...) that
  # MOABConfig.cmake does not define for downstream projects
  -DHDF5_NO_FIND_PACKAGE_CONFIG_FILE=ON
  -DENABLE_METIS=ON
  -DMETIS_DIR="${PREFIX}"
  -DENABLE_PYMOAB=OFF
  -DENABLE_TESTING=ON
)

if [[ "${target_platform}" == osx-* ]]; then
  # MOAB adds -lstdc++ to its link interface (for Fortran programs linking a
  # static libMOAB) when a test link with clang++ succeeds; gfortran then fails
  # to find libstdc++, which macOS does not have. libMOAB is shared and already
  # links libc++, so skip the check.
  cmake_args+=(-DMOAB_HAVE_LIBSTDCXX=OFF)
fi

if [[ "${mpi}" != "nompi" ]]; then
  # Build with the MPI compiler wrappers, as the autotools build did: MOAB's
  # Fortran MPI tests link only the C MPI library otherwise
  export CC=mpicc CXX=mpicxx FC=mpifort
  cmake_args+=(
    -DENABLE_MPI=ON
    -DENABLE_ZOLTAN=ON
    -DZOLTAN_DIR="${PREFIX}"
  )
fi

if [[ "${tempest}" == "tempest" ]]; then
  cmake_args+=(
    -DENABLE_TEMPESTREMAP=ON
    -DTEMPESTREMAP_DIR="${PREFIX}"
    -DENABLE_NETCDF=ON
    -DNETCDF_DIR="${PREFIX}"
    # Skip nc-config: `nc-config --libs --static` lists every static dependency
    # and our LDFLAGS, which would end up in MOAB's exported link interface
    -DNC_CONFIG_EXECUTABLE=OFF
  )
  if [[ "${mpi}" != "nompi" ]]; then
    cmake_args+=(
      -DENABLE_PNETCDF=ON
      -DPNETCDF_DIR="${PREFIX}"
    )
  fi
fi

cmake -S . -B build -G Ninja ${CMAKE_ARGS} "${cmake_args[@]}"
cmake --build build --parallel "${CPU_COUNT}"

if [[ "${CONDA_BUILD_CROSS_COMPILATION:-}" != "1" || "${CROSSCOMPILING_EMULATOR:-}" != "" ]]; then
  if [[ "${mpi}" == "openmpi" ]]; then
    export OMPI_MCA_rmaps_base_oversubscribe=yes
    export OMPI_MCA_plm=isolated
    export OMPI_MCA_btl_vader_single_copy_mechanism=none
    export PRTE_MCA_rmaps_default_mapping_policy=:oversubscribe
  fi
  ctest_args=(--test-dir build --output-on-failure --parallel "${CPU_COUNT}")
  if [[ "${tempest}" == "tempest" ]]; then
    # The full suite with TempestRemap (including the iMOAB regression
    # harness) takes too long on CI, so run a selected subset.
    ctest_args+=(-R '^(imoab_test|imoab_remap|test_remapping|imoab_coupler|imoab_coupler_bilin|imoab_coupler_twohop)$')
  fi
  ctest "${ctest_args[@]}"
fi

cmake --install build
