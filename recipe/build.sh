#!/bin/bash

set -euxo pipefail

mkdir build && cd build
# FMA contraction on aarch64, ppc64le and arm64 flips fcl's degenerate-case
# branches (parallel capsule segments, a colinear EPA vertex) that its tests pin
# to the x86-64 results upstream checks, so build without it everywhere.
export CXXFLAGS="${CXXFLAGS} -ffp-contract=off"

if [ "${target_platform}" == "osx-arm64" ] || [ "${target_platform}" == "linux-aarch64" ] || [ "${target_platform}" == "linux-ppc64le" ]; then
	USE_SSE="OFF"
else
	USE_SSE="ON"
fi

cmake $SRC_DIR \
	${CMAKE_ARGS} \
	-G Ninja \
	-B build \
	-DBUILD_TESTING=ON \
	-DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_INSTALL_LIBDIR=lib \
	-DFCL_USE_X64_SSE=$USE_SSE

cmake --build build --parallel

if [[ "${CONDA_BUILD_CROSS_COMPILATION:-}" != "1" || "${CROSSCOMPILING_EMULATOR}" != "" ]]; then
	# Emulated ppc64le runs the OctoMap distance test past CTest's default
	# 1500 s per-test timeout (about 50x slower than native).
	ctest --test-dir build --output-on-failure --timeout 3600
fi

cmake --build build --parallel --target install
