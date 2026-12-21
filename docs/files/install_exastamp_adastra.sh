#!/bin/bash
# Build and install exaStamp on CINES Adastra (AMD GPUs, HIP): yaml-cpp 0.6.3 -> onika -> exaNBody -> exaStamp,
# compiled with ROCm 7.2.0's clang++. Run it on a login node (no GPU needed), from a clean shell: it loads the
# modules itself.
#
#   install_exastamp_adastra.sh --partition mi250x|mi300a --prefix <install dir> [--jobs N]
#                               [--onika REF] [--exanbody REF] [--exastamp REF]
#                               [--only onika|exanbody|exastamp] [--check] [-- <extra cmake args for exaStamp>]
#     --partition  mi250x (gfx90a, Trento, -march=znver3) or mi300a (gfx942, Genoa, -march=znver4)
#     --prefix     installs go to <prefix>/{yaml-cpp,onika,exanbody,exastamp}, sources to <prefix>/src,
#                  build logs to <prefix>/build/<code>/{cmake,make}.log
#     --jobs       parallel make jobs (default 32)
#     --onika REF, --exanbody REF, --exastamp REF
#                  branch or tag to clone. Defaults: onika and exaNBody at their latest release tag (v*),
#                  exaStamp at main. "latest-tag" = the most recent v* tag. Sources already in <prefix>/src are
#                  kept as they are (with a warning if not at REF).
#     --only       rebuild one code only (the ones below it must be installed already)
#     --check      only check the environment (modules, ROCm, clang++, GCC C++ library, MPI, CMake) and exit
#     -- ...       extra CMake arguments for exaStamp, e.g. -- -DEXASTAMP_MLIP_MACE_BUILD=OFF
#   -> <prefix>/exastamp/bin/exaStamp : the launcher (loads <prefix>/site_env.sh itself)
#
# The environment is written to <prefix>/site_env.sh and sourced by the build and by every exaStamp start: keep it
# there. One install per partition: the GPU and CPU architectures differ.
set -eu
export LC_ALL=C   # English compiler messages (the error summary greps for them)
usage() { awk 'NR>1 && /^#/ {sub(/^# ?/,""); print; next} NR>1 {exit}' "$0"; exit 1; }
PARTITION=""; PREFIX=""; JOBS=32; ONLY=""; CHECK=0; XSP_EXTRA=()
REF_onika=latest-tag; REF_exaNBody=latest-tag; REF_exaStamp=main
while [ $# -gt 0 ]; do
  case $1 in
    --partition) PARTITION=$2; shift 2;;  --prefix) PREFIX=$2; shift 2;;   --jobs) JOBS=$2; shift 2;;
    --onika) REF_onika=$2; shift 2;;      --exanbody) REF_exaNBody=$2; shift 2;;
    --exastamp) REF_exaStamp=$2; shift 2;; --only) ONLY=$2; shift 2;;      --check) CHECK=1; shift;;
    --) shift; XSP_EXTRA=("$@"); break;;
    -h|--help) usage;;
    *) echo "unknown argument: $1"; echo; usage;;
  esac
done
case "${PARTITION}" in
  mi250x) GPU_ARCH=gfx90a; CPU_ARCH_FLAGS="-march=znver3"; CPU_TARGET=craype-x86-trento;;
  mi300a) GPU_ARCH=gfx942; CPU_ARCH_FLAGS="-march=znver4"; CPU_TARGET=craype-x86-genoa;;
  *) usage;;
esac
[ -n "${PREFIX}" ] || usage
case "${ONLY}" in ""|onika|exanbody|exastamp) ;; *) echo "--only: onika, exanbody or exastamp"; exit 1;; esac
mkdir -p "${PREFIX}"; PREFIX=$(readlink -f "${PREFIX}"); SRC=${PREFIX}/src

# ---------- environment file: sourced by this script and by every exaStamp start ----------
SITE_ENV=${PREFIX}/site_env.sh
cat > "${SITE_ENV}" <<EOF
# Adastra environment of the exaStamp install ${PREFIX} (${PARTITION}), written by install_exastamp_adastra.sh.
# Sourced by the build and, through ${PREFIX}/onika/bin/setup-env.sh, by every exaStamp start: keep it here.
# If you change what it loads, rebuild everything.
if ! type module > /dev/null 2>&1; then
  for f in /etc/profile.d/lmod.sh /etc/profile.d/modules.sh /usr/share/lmod/lmod/init/bash; do
    [ -f "\${f}" ] && { source "\${f}"; break; }
  done
fi
module purge > /dev/null 2>&1
# cpe: Cray defaults; ${CPU_TARGET}: CPU target; PrgEnv-gnu: cray-mpich; rocm/7.2.0: clang++, HIP runtime; cmake >= 3.26
module load cpe ${CPU_TARGET} PrgEnv-gnu rocm/7.2.0 cmake || { echo "site_env.sh: module load failed" >&2; return 1; }
# ROCm's clang++ defaults to the system GCC 12 C++ library, with which HIP executables fail to link
export GCC_TOOLCHAIN=/opt/rh/gcc-toolset-14/root/usr
EOF
set +eu; source "${SITE_ENV}" || { echo "loading the modules failed (${SITE_ENV})"; exit 1; }; set -eu

# ---------- checks ----------
NFAIL=0
ok()   { printf '  OK    %s\n' "$*"; }
fail() { printf '  FAIL  %s\n' "$*"; NFAIL=$((NFAIL + 1)); }
echo "== environment (${PARTITION}: ${GPU_ARCH}, ${CPU_ARCH_FLAGS})"
ROCM_PATH=${ROCM_PATH:-$(hipconfig --rocmpath 2>/dev/null || true)}
CLANGXX=${ROCM_PATH}/llvm/bin/clang++; [ -x "${CLANGXX}" ] || CLANGXX=${ROCM_PATH}/lib/llvm/bin/clang++
GCC_FLAG="--gcc-toolchain=${GCC_TOOLCHAIN}"
[ -e "${ROCM_PATH}/lib/libamdhip64.so" ] && ok "ROCm ${ROCM_PATH}" || fail "ROCm not found (module rocm/7.2.0)"
[ -x "${CLANGXX}" ] && ok "clang++ ${CLANGXX}" || fail "no ROCm clang++"
[ -d "${GCC_TOOLCHAIN}" ] && ok "GCC_TOOLCHAIN=${GCC_TOOLCHAIN}" || fail "GCC_TOOLCHAIN=${GCC_TOOLCHAIN}: no such directory"
r=$(echo '#include <string>' | "${CLANGXX}" ${GCC_FLAG} -dM -E -x c++ - 2>/dev/null | awk '/define _GLIBCXX_RELEASE/ {print $3}')
[ -n "${r}" ] && [ "${r}" -ge 13 ] && ok "clang++ uses the GCC ${r} C++ library" || fail "clang++ uses the GCC ${r:-?} C++ library (< 13)"
[ -n "${CRAY_MPICH_DIR:-${MPICH_DIR:-}}" ] && ok "cray-mpich ${CRAY_MPICH_DIR:-${MPICH_DIR}}" || fail "no cray-mpich (PrgEnv-gnu)"
cv=$(cmake --version 2>/dev/null | awk 'NR==1 {print $3}')
[ -n "${cv}" ] && [ "$(printf '%s\n3.26\n' "${cv}" | sort -V | head -1)" = 3.26 ] && ok "cmake ${cv}" || fail "cmake ${cv:-missing} (>= 3.26 needed)"
command -v git > /dev/null && ok "git" || fail "no git"
[ ${NFAIL} -eq 0 ] || { echo "${NFAIL} FAIL: fix the environment before building"; exit 1; }
[ ${CHECK} -eq 0 ] || { echo "environment OK"; exit 0; }

# ---------- sources ----------
declare -A URL=([onika]=https://github.com/Collab4exaNBody/onika.git [exaNBody]=https://github.com/Collab4exaNBody/exaNBody.git
                [exaStamp]=https://github.com/Collab4exaNBody/exaStamp.git)
mkdir -p "${SRC}"
for name in onika exaNBody exaStamp; do
  r=REF_${name}; ref=${!r}
  if [ "${ref}" = latest-tag ]; then
    ref=$(git ls-remote --tags --refs --sort=-v:refname "${URL[${name}]}" 'v*' | head -1 | sed 's#.*refs/tags/##')
    [ -n "${ref}" ] || { echo "${name}: no release tag found on ${URL[${name}]}"; exit 1; }
  fi
  [ -d "${SRC}/${name}/.git" ] || git -c advice.detachedHead=false clone --quiet --branch "${ref}" "${URL[${name}]}" "${SRC}/${name}"
  head=$(git -C "${SRC}/${name}" rev-parse HEAD)
  want=$(git -C "${SRC}/${name}" rev-parse -q --verify "refs/tags/${ref}^{commit}" \
         || git -C "${SRC}/${name}" rev-parse -q --verify "origin/${ref}^{commit}" || true)
  echo "${name} (${ref}): $(git -C "${SRC}/${name}" log -1 --format='%h %cs %s')"
  [ -z "${want}" ] || [ "${head}" = "${want}" ] \
    || echo "WARNING: ${SRC}/${name} already existed and is at ${head:0:7}, not at ${ref} (${want:0:7}): kept as it is"
done

# ---------- compilers and flags: ROCm clang++ for everything, the same -march for C++ and HIP sources ----------
# onika's array layouts depend on the SIMD macros: C++ and HIP sources MUST see the same -march (ONIKA_ARCH_FLAGS),
# or the two sides disagree ("Corrupted allocation trailer" at run time)
COMMON=(-DCMAKE_BUILD_TYPE=Release -DONIKA_ARCH_FLAGS="${CPU_ARCH_FLAGS}"
        -DCMAKE_C_COMPILER="$(dirname "${CLANGXX}")/clang" -DCMAKE_CXX_COMPILER="${CLANGXX}"
        -DCMAKE_CXX_FLAGS="${GCC_FLAG}" -DCMAKE_HIP_COMPILER="${CLANGXX}"
        -DCMAKE_HIP_ARCHITECTURES="${GPU_ARCH}" -DGPU_TARGETS="${GPU_ARCH}" -DAMDGPU_TARGETS="${GPU_ARCH}"
        -DCMAKE_HIP_FLAGS="${GCC_FLAG} -Wno-pass-failed"
        -DCMAKE_EXE_LINKER_FLAGS="${GCC_FLAG} -fopenmp" -DCMAKE_SHARED_LINKER_FLAGS="${GCC_FLAG} -fopenmp"
        -DROCM_PATH="${ROCM_PATH}" -DROCM_INSTALL_ROOT="${ROCM_PATH}" -DCMAKE_PREFIX_PATH="${ROCM_PATH}")
step() {  # step <name> <source dir> <install dir> <cmake args...>
  local name=$1 src=$2 inst=$3; shift 3
  local b=${PREFIX}/build/${name}
  echo "===== ${name}: ${src} -> ${inst}"
  rm -rf "${b}"; mkdir -p "${b}"
  ( cd "${b}" && cmake "${COMMON[@]}" -DCMAKE_INSTALL_PREFIX="${inst}" "$@" "${src}" > cmake.log 2>&1 ) \
    || { tail -30 "${b}/cmake.log"; echo "===== ${name}: cmake FAILED (${b}/cmake.log)"; exit 1; }
  ( cd "${b}" && make -j "${JOBS}" install > make.log 2>&1 ) \
    || { grep -m 20 -A3 -E "error:|Error [0-9]" "${b}/make.log" || true; echo "===== ${name}: build FAILED (${b}/make.log)"; exit 1; }
}

# ---------- yaml-cpp 0.6.3 (static, PIC) ----------
if [ ! -d "${PREFIX}/yaml-cpp" ]; then
  [ -d "${SRC}/yaml-cpp" ] || git -c advice.detachedHead=false clone --quiet --depth 1 --branch yaml-cpp-0.6.3 \
                                  https://github.com/jbeder/yaml-cpp.git "${SRC}/yaml-cpp"
  COMMON_SAVE=("${COMMON[@]}")
  COMMON=(-DCMAKE_BUILD_TYPE=Release -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_POSITION_INDEPENDENT_CODE=ON
          -DCMAKE_CXX_FLAGS="-fPIC ${GCC_FLAG}" -DCMAKE_C_COMPILER="$(dirname "${CLANGXX}")/clang" -DCMAKE_CXX_COMPILER="${CLANGXX}")
  step yaml-cpp "${SRC}/yaml-cpp" "${PREFIX}/yaml-cpp" -DYAML_BUILD_SHARED_LIBS=OFF -DYAML_CPP_BUILD_TESTS=OFF \
       -DYAML_CPP_BUILD_TOOLS=OFF -DYAML_CPP_BUILD_CONTRIB=ON -DYAML_CPP_INSTALL=ON
  COMMON=("${COMMON_SAVE[@]}")
fi

# ---------- onika, exaNBody, exaStamp ----------
want() { [ -z "${ONLY}" ] || [ "${ONLY}" = "$1" ]; }
want onika && step onika "${SRC}/onika" "${PREFIX}/onika" \
     -DONIKA_BUILD_CUDA=ON -DONIKA_ENABLE_HIP=ON -DONIKA_HAS_GPU_ATOMIC_MIN_MAX_DOUBLE=ON \
     -DOpenMP_C_FLAGS=-fopenmp -DOpenMP_CXX_FLAGS=-fopenmp \
     -Dyaml-cpp_DIR="$(dirname "$(find "${PREFIX}/yaml-cpp" -name 'yaml-cpp-config.cmake' | head -1)")" \
     -DONIKA_SETUP_ENV_COMMANDS="source ${SITE_ENV}"
want exanbody && step exanbody "${SRC}/exaNBody" "${PREFIX}/exanbody" -Donika_DIR="${PREFIX}/onika" \
     -DEXANB_BUILD_CONTRIB_MD=ON
# SNAP on (off by default upstream); the native MLIPs (PACE, MTP, POD, polyMLP, n2p2, MACE) are on by default.
# LCHBOP off (does not build cleanly with clang); give -- -DONIKA_BUILD_exaStampLCHBOP=ON to try it.
want exastamp && step exastamp "${SRC}/exaStamp" "${PREFIX}/exastamp" -DexaNBody_DIR="${PREFIX}/exanbody" \
     -DEXASTAMP_MLIP_SNAP_BUILD=ON -DONIKA_BUILD_exaStampLCHBOP=OFF "${XSP_EXTRA[@]}"

[ -x "${PREFIX}/exastamp/bin/exaStamp" ] || { echo "no ${PREFIX}/exastamp/bin/exaStamp: read ${PREFIX}/build/exastamp/make.log"; exit 1; }
echo
echo "exaStamp (${PARTITION}): ${PREFIX}/exastamp/bin/exaStamp"
