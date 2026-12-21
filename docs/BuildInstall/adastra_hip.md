---
icon: simple/amd
---

# **Installation on Adastra (AMD GPUs, HIP)**

This page builds `onika`, `exaNBody` and `exaStamp` with `HIP` on the GPU partitions of [CINES Adastra](https://www.cines.fr/calcul/adastra/). The compiler is ROCm 7.2.0's `clang++`, and the MPI library is `cray-mpich`. It covers both GPU partitions:

| partition | Slurm constraint | node | one MPI rank per | GPU arch | CPU flags |
|---|---|---|---|---|---|
| `mi250x` | `MI250` | 4 MI250X (8 GCDs) + 1 AMD Trento 64-core CPU | GCD (8 per node, 8 cores each) | `gfx90a` | `-march=znver3` |
| `mi300a` | `MI300` | 4 MI300A APUs, 24 Zen 4 cores each | APU (4 per node, 24 cores each) | `gfx942` | `-march=znver4` |

Build one install per partition: the GPU and CPU architectures differ, so one install cannot run on both.

## **Automatic installation (recommended)**

Download [`install_exastamp_adastra.sh`](../files/install_exastamp_adastra.sh) and run it on a login node from a clean shell. You don't need to load modules first: the script loads them itself. No GPU is needed for the build.

```bash linenums="1"
chmod +x install_exastamp_adastra.sh
./install_exastamp_adastra.sh --partition mi250x --prefix ${HOME}/local/exaStamp_mi250x --check   # environment only
./install_exastamp_adastra.sh --partition mi250x --prefix ${HOME}/local/exaStamp_mi250x
./install_exastamp_adastra.sh --partition mi300a --prefix ${HOME}/local/exaStamp_mi300a
```

The script:

1. writes the environment to `<prefix>/site_env.sh`: modules `cpe`, the CPU target, `PrgEnv-gnu`, `rocm/7.2.0` and `cmake`, plus `GCC_TOOLCHAIN`. It then checks ROCm, `clang++`, the GCC C++ library `clang++` uses, `cray-mpich` and the `CMake` version;
2. clones the sources into `<prefix>/src`:
    - `onika` and `exaNBody` at their latest release tag;
    - `exaStamp` at `main`;
    - `yaml-cpp` at 0.6.3;
3. builds and installs `yaml-cpp` (static), then `onika`, `exaNBody` and `exaStamp` (with SNAP), with the same compilers and flags for all of them.

The result is the launcher `<prefix>/exastamp/bin/exaStamp`. The build logs are in `<prefix>/build/<code>/{cmake,make}.log`. If a step fails, the script prints the failing lines and the path of the log.

| option | effect |
|---|---|
| `--onika REF`, `--exanbody REF`, `--exastamp REF` | branch or tag to clone, e.g. `--onika v1.2.0 --exanbody v2.2.0 --exastamp v3.8.2`; `latest-tag` means the most recent `v*` tag |
| `--only onika\|exanbody\|exastamp` | rebuild one code only, e.g. after changing the `exaStamp` sources in `<prefix>/src/exaStamp` |
| `--jobs N` | parallel `make` jobs (default 32) |
| `--check` | check the environment and exit |
| `-- <cmake args>` | extra `CMake` arguments for `exaStamp`, e.g. `-- -DEXASTAMP_MLIP_MACE_BUILD=OFF` (see [build options](cmake_installation.md#build-options-and-optional-packages)) |

Sources already present in `<prefix>/src` are kept as they are. If they are not at the requested version, the script prints a warning. To change the version, delete them or check out the version you want yourself.

!!! warning "Keep `<prefix>/site_env.sh`"

    The launcher sources `<prefix>/site_env.sh` at every start, through `<prefix>/onika/bin/setup-env.sh`. Do not move or delete it. If you change the modules it loads, rebuild everything.

??? example "Content of `install_exastamp_adastra.sh`"

    ```bash linenums="1"
    --8<-- "docs/files/install_exastamp_adastra.sh"
    ```

## **Manual installation**

These are the steps the script runs. Shown for `mi250x`; for `mi300a`, use the values of the table above (`craype-x86-genoa`, `gfx942`, `-march=znver4`).

### **Environment**

Put the environment in a file and source that file, instead of loading modules by hand. The `onika` install records the file, and every `exaStamp` start sources it again.

```bash linenums="1"
export PREFIX=${HOME}/local/exaStamp_mi250x
mkdir -p ${PREFIX}/src
cat > ${PREFIX}/site_env.sh <<'EOF'
module purge > /dev/null 2>&1
module load cpe craype-x86-trento PrgEnv-gnu rocm/7.2.0 cmake
export GCC_TOOLCHAIN=/opt/rh/gcc-toolset-14/root/usr
EOF
source ${PREFIX}/site_env.sh
```

### **Common CMake arguments**

The same compilers and flags are used for every code:

```bash linenums="1"
ROCM_PATH=$(hipconfig --rocmpath)
CLANGXX=${ROCM_PATH}/llvm/bin/clang++
GPU_ARCH=gfx90a
GCC_FLAG="--gcc-toolchain=${GCC_TOOLCHAIN}"
COMMON=(-DCMAKE_BUILD_TYPE=Release -DONIKA_ARCH_FLAGS=-march=znver3
        -DCMAKE_C_COMPILER=${ROCM_PATH}/llvm/bin/clang -DCMAKE_CXX_COMPILER=${CLANGXX}
        -DCMAKE_CXX_FLAGS="${GCC_FLAG}" -DCMAKE_HIP_COMPILER=${CLANGXX}
        -DCMAKE_HIP_ARCHITECTURES=${GPU_ARCH} -DGPU_TARGETS=${GPU_ARCH} -DAMDGPU_TARGETS=${GPU_ARCH}
        -DCMAKE_HIP_FLAGS="${GCC_FLAG} -Wno-pass-failed"
        -DCMAKE_EXE_LINKER_FLAGS="${GCC_FLAG} -fopenmp" -DCMAKE_SHARED_LINKER_FLAGS="${GCC_FLAG} -fopenmp"
        -DROCM_PATH=${ROCM_PATH} -DROCM_INSTALL_ROOT=${ROCM_PATH} -DCMAKE_PREFIX_PATH=${ROCM_PATH})
```

!!! note "Why these flags"

    - **`--gcc-toolchain`**: ROCm's `clang++` uses the system GCC 12 C++ library by default. With it, HIP executables fail to link (`undefined _M_replace_cold`). The flag selects GCC 14's library.
    - **`ONIKA_ARCH_FLAGS`**: given to every C++ **and** HIP source of the three codes. `onika`'s array layouts depend on the SIMD macros, so all sources must be compiled with the same `-march`. With mixed flags, the host and GPU sides disagree on the layouts, and the run fails with "Corrupted allocation trailer". Use the ISA of the compute nodes (`znver3` for Trento, `znver4` for Genoa).

### **yaml-cpp, onika, exaNBody, exaStamp**

```bash linenums="1"
cd ${PREFIX}/src
git clone --depth 1 --branch yaml-cpp-0.6.3 https://github.com/jbeder/yaml-cpp.git
git clone --branch v1.2.0 https://github.com/Collab4exaNBody/onika.git        # latest release tags
git clone --branch v2.2.0 https://github.com/Collab4exaNBody/exaNBody.git
git clone https://github.com/Collab4exaNBody/exaStamp.git

# yaml-cpp: static, position independent
cmake -S yaml-cpp -B ${PREFIX}/build/yaml-cpp -DCMAKE_BUILD_TYPE=Release -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
      -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DCMAKE_CXX_FLAGS="-fPIC ${GCC_FLAG}" \
      -DCMAKE_C_COMPILER=${ROCM_PATH}/llvm/bin/clang -DCMAKE_CXX_COMPILER=${CLANGXX} \
      -DCMAKE_INSTALL_PREFIX=${PREFIX}/yaml-cpp -DYAML_BUILD_SHARED_LIBS=OFF -DYAML_CPP_BUILD_TESTS=OFF \
      -DYAML_CPP_BUILD_TOOLS=OFF -DYAML_CPP_BUILD_CONTRIB=ON -DYAML_CPP_INSTALL=ON
cmake --build ${PREFIX}/build/yaml-cpp --target install -j 32

# onika: HIP; ONIKA_SETUP_ENV_COMMANDS is replayed by every launcher
cmake -S onika -B ${PREFIX}/build/onika "${COMMON[@]}" -DCMAKE_INSTALL_PREFIX=${PREFIX}/onika \
      -DONIKA_BUILD_CUDA=ON -DONIKA_ENABLE_HIP=ON -DONIKA_HAS_GPU_ATOMIC_MIN_MAX_DOUBLE=ON \
      -DOpenMP_C_FLAGS=-fopenmp -DOpenMP_CXX_FLAGS=-fopenmp \
      -Dyaml-cpp_DIR=$(dirname $(find ${PREFIX}/yaml-cpp -name yaml-cpp-config.cmake)) \
      -DONIKA_SETUP_ENV_COMMANDS="source ${PREFIX}/site_env.sh"
cmake --build ${PREFIX}/build/onika --target install -j 32

# exaNBody
cmake -S exaNBody -B ${PREFIX}/build/exanbody "${COMMON[@]}" -DCMAKE_INSTALL_PREFIX=${PREFIX}/exanbody \
      -Donika_DIR=${PREFIX}/onika -DEXANB_BUILD_CONTRIB_MD=ON
cmake --build ${PREFIX}/build/exanbody --target install -j 32

# exaStamp
cmake -S exaStamp -B ${PREFIX}/build/exastamp "${COMMON[@]}" -DCMAKE_INSTALL_PREFIX=${PREFIX}/exastamp \
      -DexaNBody_DIR=${PREFIX}/exanbody -DEXASTAMP_MLIP_SNAP_BUILD=ON -DONIKA_BUILD_exaStampLCHBOP=OFF
cmake --build ${PREFIX}/build/exastamp --target install -j 32
```

`-DONIKA_BUILD_exaStampLCHBOP=OFF` leaves out the LCHBOP potential, which does not build cleanly with `clang`. Other exaNBody applications (e.g. `exaDEM`) build against the same install in the same way as `exaStamp`, with `-DexaNBody_DIR=${PREFIX}/exanbody` and the same `COMMON` arguments.

## **Running on Adastra**

Use one MPI rank per GCD (MI250X) or APU (MI300A), and bind each rank to the cores closest to its GPU:

=== "`MI250X`"

    ```bash linenums="1"
    salloc --constraint=MI250 --exclusive --nodes=1 --time=1:00:00 --account=<project>
    export HSA_XNACK=1 HSA_ENABLE_SDMA=0 MPICH_OFI_NIC_POLICY=NUMA
    export OMP_NUM_THREADS=8 OMP_PROC_BIND=true OMP_PLACES=cores
    srun --ntasks-per-node=8 --cpus-per-task=8 --threads-per-core=1 --gpus-per-task=1 --gpu-bind=closest \
         ${HOME}/local/exaStamp_mi250x/exastamp/bin/exaStamp myinput.msp
    ```

=== "`MI300A`"

    ```bash linenums="1"
    salloc --constraint=MI300 --exclusive --nodes=1 --time=1:00:00 --account=<project>
    export HSA_XNACK=1 MPICH_OFI_NIC_POLICY=NUMA
    export OMP_NUM_THREADS=24 OMP_PROC_BIND=true OMP_PLACES=cores
    srun --ntasks-per-node=4 --cpus-per-task=24 --threads-per-core=1 --gpus-per-task=1 --gpu-bind=closest \
         ${HOME}/local/exaStamp_mi300a/exastamp/bin/exaStamp myinput.msp
    ```

!!! warning "Run environment"

    - **`HSA_XNACK=1` is required.** `onika`'s particle grid is managed memory, used by both the host and the GPU. Without it, the first GPU kernel fails.
    - **`HSA_ENABLE_SDMA=0`** (MI250X): without it, multi-node runs sometimes hung in a host-to-device copy.
    - **MPI is not GPU-aware** with this build: `cray-mpich`'s GPU transport layer needs ROCm 6. Ghost exchanges go through host buffers.

!!! tip "Ghost buffers packed by the CPU"

    By default, the ghost buffers are packed by GPU kernels and then copied to the host. Add this block to the input file to have the CPU pack them directly in managed memory instead. The trajectory is the same.

    ```yaml linenums="1"
    update_ghost_config:
      update_ghost_config:
        gpu_buffer_pack: false
    ```

    On MI250X this was faster at every scale: with SNAP W on 1M atoms, the strong-scaling efficiency at 8 nodes went from 78% to 89%. On MI300A it was 3–5% slower on 1–2 nodes, equal at 4 nodes and 4% faster at 8 nodes.
