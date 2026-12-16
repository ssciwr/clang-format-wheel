#!/usr/bin/env bash
# Build statically linked tablegen executables (llvm-tblgen, llvm-min-tblgen,
# clang-tblgen) for the host, for the LLVM version in clang-format_version.txt.
#
# These are used by the emulated (qemu) wheel builds via the
# LLVM_NATIVE_TOOL_DIR environment variable (absolute path): the host kernel runs these
# binaries natively inside the emulated container, so the tablegen tools don't
# need to be compiled or run under emulation. They are statically linked since
# the container doesn't contain a host libc.
#
# usage: scripts/build-native-tablegen.sh <output-dir>
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: $0 <output-dir>" >&2
  exit 1
fi

repo=$(cd "$(dirname "$0")/.." && pwd)
version=$(grep -oE '^[0-9]+\.[0-9]+\.[0-9]+' "${repo}/clang-format_version.txt")
mkdir -p "$1"
out=$(cd "$1" && pwd)
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

echo "Building native tablegen executables for LLVM ${version} in ${out}"
curl -sSfL "https://github.com/llvm/llvm-project/releases/download/llvmorg-${version}/llvm-project-${version}.src.tar.xz" \
  | tar -xJ -C "${work}"

cmake -S "${work}/llvm-project-${version}.src/llvm" -B "${work}/build" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_EXE_LINKER_FLAGS=-static \
  -DBUILD_SHARED_LIBS=OFF \
  -DLLVM_ENABLE_PROJECTS=clang \
  -DLLVM_TARGETS_TO_BUILD= \
  -DLLVM_ENABLE_WARNINGS=OFF \
  -DLLVM_ENABLE_ZLIB=OFF \
  -DLLVM_ENABLE_ZSTD=OFF \
  -DLLVM_ENABLE_LIBXML2=OFF \
  -DLLVM_ENABLE_LIBEDIT=OFF \
  -DLLVM_ENABLE_LIBPFM=OFF \
  -DLLVM_ENABLE_CURL=OFF \
  -DLLVM_ENABLE_HTTPLIB=OFF \
  -DLLVM_ENABLE_Z3_SOLVER=OFF \
  -DLLVM_INCLUDE_TESTS=OFF \
  -DLLVM_INCLUDE_BENCHMARKS=OFF \
  -DLLVM_INCLUDE_EXAMPLES=OFF \
  -DLLVM_INCLUDE_DOCS=OFF \
  -DCLANG_INCLUDE_TESTS=OFF \
  -DCLANG_INCLUDE_DOCS=OFF

# llvm-min-tblgen only exists in newer LLVM versions: build whichever tools exist
tools=()
for tool in llvm-tblgen llvm-min-tblgen clang-tblgen; do
  if ninja -C "${work}/build" -t query "bin/${tool}" > /dev/null 2>&1; then
    tools+=("${tool}")
  fi
done
cmake --build "${work}/build" --target "${tools[@]}"

for tool in "${tools[@]}"; do
  cp "${work}/build/bin/${tool}" "${out}/"
done
ls -l "${out}"
