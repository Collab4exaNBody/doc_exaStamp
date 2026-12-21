---
icon: simple/cmake
---
  
# **Installation with CMake**

`exaStamp` installation first consists in building both the `onika` HPC layout as well as the `exaNBody` particles simulation framework. Below are instructions for building both as well as final instruction for building `exaStamp`. Please note that the required minimal `CMake` version is `3.26`. 

## **Minimal requirements**

### **YAML library**

All three platforms extensively use the ``YAML`` Library. To build ``YAML`` from sources, read the following instructions. Installations procedures using `apt-get`, `spack`  or `CMake` are provided.

=== "`apt-get`"

    ```bash linenums="1"
    sudo apt-get install libyaml-cpp-dev
    ```
    
=== "`Spack`"

    ```bash linenums="1"
    spack install yaml-cpp@0.6.3
    spack load yaml-cpp@0.6.3
    ```

=== "`CMake`"

    ```bash linenums="1" hl_lines="1 7 11 25"
    # 1. Retrieve yaml-cpp-0.6.3 sources into temporary folder
    
    YAMLTMPFOLDER=${path_to_tmp_yaml}
    mkdir ${YAMLTMPFOLDER} && cd ${YAMLTMPFOLDER}
    git clone --depth 1 --branch yaml-cpp-0.6.3 git@github.com:jbeder/yaml-cpp.git

    # 2. Setup environment variable for installation directory (add this to your .bashrc)
    
    export YAML_CPP_INSTALL_DIR=${HOME}/local/yaml-cpp-0.6.3

    # 3. Build and install using CMake
    
    cd ${YAMLTMPFOLDER} && mkdir build && cd build
    cmake -DCMAKE_BUILD_TYPE=Debug \
          -DCMAKE_INSTALL_PREFIX=${YAML_CPP_INSTALL_DIR} \
          -DYAML_BUILD_SHARED_LIBS=OFF \
          -DYAML_CPP_BUILD_CONTRIB=ON \
          -DYAML_CPP_BUILD_TESTS=OFF \
          -DYAML_CPP_BUILD_TOOLS=OFF \
          -DYAML_CPP_INSTALL=ON \
          -DCMAKE_CXX_FLAGS=-fPIC \
          ../yaml-cpp
    make -j4 install
    
    # 4. Remove the temporary folder
    cd ../../
    rm -r ${YAMLTMPFOLDER}
    ```
    
At this point, you should have YAML installed on your system. Please note that the installation procedure of YAML from sources using `CMake` also works on HPC clusters. In the following, remember to add the `-DCMAKE_PREFIX_PATH=${YAML_CPP_INSTALL_DIR}` argument to your `CMake` command.

### **Onika**

`onika` (Object Network Interface for Knit Applications), is a component based HPC software platform to build numerical simulation codes. It is the foundation for the `exaNBody` particle simulation platform but is not bound to N-Body problems nor other domain specific simulation code. `onika` uses industry grade standards and widely adopted technologies such as `CMake` and `C++20` for development and build, `YAML` for user input files, `MPI` and `OpenMP` for parallel programming, `Cuda` and `HIP` for GPU acceleration. To build `onika` from sources, read the following instructions. First, create and go to a directory in which you'll download the sources and declare some environment variables.

```bash linenums="1"
cd ${HOME}/dev
git clone git@github.com:Collab4exaNBody/onika.git
export ONIKA_SRC_DIR=${HOME}/dev/onika
export ONIKA_INSTALL_DIR=${HOME}/local/onika
```

Finally, build and install `onika` using the following instructions depending on the platform. Available instructions are for Linux machines without GPU, with `Cuda` (NVIDIA) and with `HIP` (AMD) support.

=== "`Linux x GCC`"

    ```bash linenums="1"
    mkdir build_onika && cd build_onika
    ONIKA_SETUP_ENV_COMMANDS=""
    eval ${ONIKA_SETUP_ENV_COMMANDS}
    cmake -DCMAKE_BUILD_TYPE=Release \
          -DCMAKE_INSTALL_PREFIX=${ONIKA_INSTALL_DIR} \
          -DCMAKE_PREFIX_PATH=${YAML_CPP_INSTALL_DIR} \
          -DONIKA_BUILD_CUDA=OFF \
          -DONIKA_SETUP_ENV_COMMANDS="${ONIKA_SETUP_ENV_COMMANDS}" \
          ${ONIKA_SRC_DIR}
    make -j4 install
    ```
  
=== "`Linux x GCC x CUDA`"
            
    ``` bash linenums="1"
    mkdir build_onika && cd build_onika
    ONIKA_SETUP_ENV_COMMANDS=""
    PATH_TO_NVCC=$(which nvcc)
    eval ${ONIKA_SETUP_ENV_COMMANDS}
    cmake -DCMAKE_BUILD_TYPE=Release \
          -DCMAKE_INSTALL_PREFIX=${ONIKA_INSTALL_DIR} \
          -DCMAKE_PREFIX_PATH=${YAML_CPP_INSTALL_DIR} \
          -DONIKA_BUILD_CUDA=ON \
          -DCMAKE_CUDA_COMPILER=${PATH_TO_NVCC} \
          -DCMAKE_CUDA_ARCHITECTURES=${ARCH} \
          -DONIKA_SETUP_ENV_COMMANDS="${ONIKA_SETUP_ENV_COMMANDS}" \
          ${ONIKA_SRC_DIR}
    make -j4 install
    ```
  
=== "`Linux x GCC x HIP`"

    ``` bash linenums="1"
    mkdir build_onika && cd build_onika
    ONIKA_SETUP_ENV_COMMANDS=""
    eval ${ONIKA_SETUP_ENV_COMMANDS}
    cmake -DCMAKE_BUILD_TYPE=Release \
          -DCMAKE_INSTALL_PREFIX=${ONIKA_INSTALL_DIR} \
          -DCMAKE_PREFIX_PATH=${YAML_CPP_INSTALL_DIR} \
          -DONIKA_BUILD_CUDA=ON \
          -DONIKA_ENABLE_HIP=ON \
          -DROCM_INSTALL_ROOT=/opt/rocm \
          -DCMAKE_HIP_ARCHITECTURES=${ARCH} \
          -DONIKA_SETUP_ENV_COMMANDS="${ONIKA_SETUP_ENV_COMMANDS}" \
          ${ONIKA_SRC_DIR}
    make -j4 install
    ```

!!! note "GPU options"

    `ONIKA_BUILD_CUDA=ON` enables GPU acceleration. With `ONIKA_ENABLE_HIP=ON`, `HIP` is used instead of `Cuda`. `ROCM_INSTALL_ROOT` defaults to `/opt/rocm`. `${ARCH}` is the target GPU architecture (e.g. `80` for an NVIDIA A100 with `Cuda`, `gfx90a` for an AMD MI250 with `HIP`). On CINES Adastra, see the [Adastra HIP installation](adastra_hip.md): one script builds the three codes with the right compilers and flags.

### **exaNBody**

`exaNBody` is a software platform to build-up numerical simulations solving N-Body like problems. To build `exaNBody` from sources, read the following instructions. First, create and go to a directory in which you'll download the sources and declare some environment variables.

```bash linenums="1"
cd ${HOME}/dev
git clone git@github.com:Collab4exaNBody/exaNBody.git
export XNB_SRC_DIR=${HOME}/dev/exaNBody
export XNB_INSTALL_DIR=${HOME}/local/exaNBody
```

Finally, build and install `exaNBody` using the following instructions. First sourcing the `onika` environment will automatically update whether `cuda` support is available.

```bash linenums="1"
mkdir build_exaNBody && cd build_exaNBody
source ${ONIKA_INSTALL_DIR}/bin/setup-env.sh
cmake -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=${XNB_INSTALL_DIR} \
      -Donika_DIR=${ONIKA_INSTALL_DIR} \
      -DEXANB_BUILD_CONTRIB_MD=ON \
      -DEXANB_BUILD_MICROSTAMP=ON \
      -DEXANB_BUILD_CONTRIB_PI=ON \
      -DEXANB_BUILD_MICROCOSMOS=ON \
      ${XNB_SRC_DIR}
make -j4 install
```

!!! note "SNAP potentials"

    `-DEXANB_BUILD_CONTRIB_MD=ON` builds the molecular dynamics contribs of `exaNBody`, which provide the SNAP kernels used by `exaStamp`. Keep it `ON` to be able to build SNAP in `exaStamp` (see [machine learning potentials](#machine-learning-potentials)). The SNAP force operators of `exaStamp` have an explicit precision (`snap_force_fp32`, `snap_force_fp64`), independent of the `exaNBody` option `SNAP_FP32_MATH`.

## **exaStamp installation**

To build `exaStamp` from sources, read the following instructions. First, create and go to a directory in which you'll download the sources and declare some environment variables.

```bash linenums="1"
cd ${HOME}/dev
git clone git@github.com:Collab4exaNBody/exaStamp.git
export XSP_SRC_DIR=${HOME}/dev/exaStamp
export XSP_INSTALL_DIR=${HOME}/local/exaStamp
```

Finally, build and install `exaStamp` using the following instructions. First sourcing the `exaNBody` environment will automatically update whether GPU support is available.

```bash linenums="1"
mkdir build_exaStamp && cd build_exaStamp
source ${XNB_INSTALL_DIR}/bin/setup-env.sh
cmake -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=${XSP_INSTALL_DIR} \
      -DexaNBody_DIR=${XNB_INSTALL_DIR} \
      ${XSP_SRC_DIR}
make -j4 install
```

### **macOS (CPU only)**

Since onika 1.2.0 / exaNBody 2.2.0 and exaStamp `main` (December 2026), the three codes build on macOS for **CPU** execution (no GPU support); this configuration is tested in the continuous integration on Apple Silicon with Homebrew. Apple clang has no OpenMP: use Homebrew LLVM, also behind the Open MPI wrappers.

```bash linenums="1"
brew install cmake ninja llvm open-mpi yaml-cpp
BREW=$(brew --prefix)
export OMPI_CC=${BREW}/opt/llvm/bin/clang OMPI_CXX=${BREW}/opt/llvm/bin/clang++
COMMON="-G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=${OMPI_CC} -DCMAKE_CXX_COMPILER=${OMPI_CXX}"

cmake -S ${ONIKA_SRC_DIR} -B build_onika ${COMMON} -DCMAKE_INSTALL_PREFIX=${ONIKA_INSTALL_DIR} \
      -DMPI_C_COMPILER=${BREW}/bin/mpicc -DMPI_CXX_COMPILER=${BREW}/bin/mpicxx \
      -Dyaml-cpp_DIR=${BREW}/opt/yaml-cpp/lib/cmake/yaml-cpp
cmake --build build_onika --target install -j 4

cmake -S ${XNB_SRC_DIR} -B build_exaNBody ${COMMON} -DCMAKE_INSTALL_PREFIX=${XNB_INSTALL_DIR} \
      -Donika_DIR=${ONIKA_INSTALL_DIR} -DEXANB_BUILD_CONTRIB_MD=ON -DEXANB_BUILD_MICROSTAMP=ON
cmake --build build_exaNBody --target install -j 4

cmake -S ${XSP_SRC_DIR} -B build_exaStamp ${COMMON} -DCMAKE_INSTALL_PREFIX=${XSP_INSTALL_DIR} \
      -DexaNBody_DIR=${XNB_INSTALL_DIR}
cmake --build build_exaStamp --target install -j 4
```

On macOS, `EXASTAMP_DEEPMD_BLAS` is ON by default and uses the Accelerate framework. Thread pinning (`--pinethreads`) and floating-point exception trapping are not available. More details on the onika side are in the [onika installation guide](https://collab4exanbody.github.io/doc_onika/getting-started/installation.html#macos).

Optional features and packages are enabled by adding `-D<OPTION>=<VALUE>` arguments to the `cmake` command above (or interactively with `ccmake .` in the build directory). They are described in the next section.

## **Build options and optional packages**

### **General options**

<div class="center-table" markdown>

| Option | Default | Description |
|---|---|---|
| `CMAKE_BUILD_TYPE` | `Release` | `Release`, `RelWithDebInfo` or `Debug` |
| `EXASTAMP_ENABLE_MOLECULE` | `ON` | Support for rigid and flexible molecules |
| `EXASTAMP_ENABLE_MECHANICAL` | `ON` | Support for mechanical analysis operators |
| `EXASTAMP_ENABLE_PAIR_WEIGHTING` | `ON` | Support for weighted pair potentials |
| `EXASTAMP_BUILD_CONTRIBS` | `OFF` | Build the contributed tools in `contribs/` |
| `EXASTAMP_BUILD_PYTHON` | `OFF` | Build the `pyexastamp` Python package (see [Python interface](python.md)) |
| `EXASTAMP_DATA_DIR` | `~/.local/exaStamp_data` | Folder of data files kept out of the repository (restarts, large configurations), added to the data search path when it exists |
| `USE_RSA` | `OFF` | Random sequential adsorption package (`init_rsa`), requires the `rsa_mpi` library |
| `YAML_CPP_INSTALL_DIR` | empty | `yaml-cpp` installation directory |

</div>

### **Compile-time limits**

Some data structures have a fixed maximum size set at compile time. Increase these values only if a simulation requires it, since they impact memory usage and performance.

<div class="center-table" markdown>

| Option | Default | Description |
|---|---|---|
| `XSTAMP_MAX_MOLECULE_ATOMS` | `24` | Maximum number of atoms in a flexible molecule |
| `XSTAMP_MAX_MOLECULE_BONDS` | `24` | Maximum number of bonds in a molecule |
| `XSTAMP_MAX_MOLECULE_BENDS` | `24` | Maximum number of bends (angles) in a molecule |
| `XSTAMP_MAX_MOLECULE_TORSIONS` | `24` | Maximum number of torsions in a molecule |
| `XSTAMP_MAX_MOLECULE_IMPROPERS` | `24` | Maximum number of impropers in a molecule |
| `XSTAMP_MAX_MOLECULE_PAIRS` | `32` | Maximum number of distant atom pairs in a molecule |
| `XSTAMP_MAX_RIGID_MOLECULE_ATOMS` | `4` | Maximum number of atoms in a rigid molecule |
| `XSTAMP_MEAM_MAX_NEIGHBORS` | `32` | MEAM maximum number of neighbors per atom |
| `XSTAMP_MEAM_MULTIMAT_MAX_TYPES` | `4` | MEAM maximum number of atom types |
| `XSTAMP_MEAM_ENFORCE_OVERFLOW_CHECK` | `OFF` | MEAM compute buffer overflow checking |
| `XSTAMP_MEAM_MERGE_FORCE_UPDATES` | `ON` | MEAM merged force updates |
| `XSTAMP_MEAM_USE_SHARED_MEM` | `OFF` | MEAM uses more GPU shared memory and fewer local variables |

</div>

### **Machine learning potentials**

Each machine learning potential lives in its own plugin, switched on or off with the corresponding `EXASTAMP_MLIP_<NAME>_BUILD` option. Nothing from a disabled package is compiled. The potentials with native kernels and no external dependency (PACE, YE3T, PolyMLP) are built by default, as is DeePMD (no option); the others are disabled by default.

<div class="center-table" markdown>

| Option | Default | Potential | Plugin | External dependency |
|---|---|---|---|---|
| `EXASTAMP_MLIP_SNAP_BUILD` | `OFF` | SNAP (and legacy SNAP) | `exaStampMlipSnap`, `exaStampMlipSnapLegacy` | `exaNBody` built with `EXANB_BUILD_CONTRIB_MD=ON` |
| `EXASTAMP_MLIP_POD_BUILD` | `OFF` | POD | `exaStampMlipPOD` | BLAS and LAPACK |
| `EXASTAMP_MLIP_MTP_BUILD` | `OFF` | MTP | `exaStampMlipMTP` | none |
| `EXASTAMP_MLIP_PACE_BUILD` | `ON` | ACE (PACE) | `exaStampMlipPace` | none |
| `EXASTAMP_MLIP_YE3T_BUILD` | `ON` | linear ACE (YE3T) | `exaStampMlipYe3t` | none |
| `EXASTAMP_MLIP_POLYMLP_BUILD` | `ON` | polynomial MLP | `exaStampMlipPolymlp` | none (pypolymlp only to convert models) |
| *(always built)* | `ON` | DeePMD | `exaStampMlipDeepmd` | none (DeePMD-kit only to export models); BLAS recommended, see below |
| `EXASTAMP_MLIP_N2P2_BUILD` | `OFF` | Behler-Parrinello NNP (n2p2) | `exaStampMlipN2P2` | n2p2 installation |
| `EXASTAMP_MLIP_SNAPLMP_BUILD` | `OFF` | SNAP, reference implementation | `exaStampMlipSnapLMP` | external SNAP reference source tree, `exaNBody` built with `EXANB_BUILD_CONTRIB_MD=ON` |

</div>

=== "SNAP"

    ```bash
    -DEXASTAMP_MLIP_SNAP_BUILD=ON
    ```

    The SNAP kernels are provided by `exaNBody`, which must be built with `-DEXANB_BUILD_CONTRIB_MD=ON`. If they are not available, the option has no effect. Both precisions are always available: `snap_force_fp32` computes in single precision and `snap_force_fp64` in double precision, whatever the `exaNBody` option `SNAP_FP32_MATH`.

=== "POD"

    ```bash
    -DEXASTAMP_MLIP_POD_BUILD=ON \
    -DEXASTAMP_MLIP_POD_BLAS_VENDOR=OpenBLAS
    ```

    POD requires BLAS and LAPACK. `EXASTAMP_MLIP_POD_BLAS_VENDOR` (default empty, CMake auto-selects) is passed to CMake's `BLA_VENDOR` to select a specific implementation, e.g. `OpenBLAS`, `Intel10_64lp` or `Generic`.

=== "MTP"

    ```bash
    -DEXASTAMP_MLIP_MTP_BUILD=ON
    ```

    MTP has no external dependency.

=== "ACE (PACE, YE3T)"

    ```bash
    -DEXASTAMP_MLIP_PACE_BUILD=ON \
    -DEXASTAMP_MLIP_YE3T_BUILD=ON
    ```

    Both are ON by default and share the native ACE engine of exaStamp (`src/potential/mlips/utils`): no external library. The former external PACE library and its options `EXASTAMP_MLIP_PACE_GIT_REPO` / `EXASTAMP_MLIP_PACE_GIT_TAG` were removed.

=== "PolyMLP"

    ```bash
    -DEXASTAMP_MLIP_POLYMLP_BUILD=ON
    ```

    ON by default, no external dependency. Models are converted beforehand with `scripts/polymlp_export`, which needs pypolymlp (see [PolyMLP](../User/G_ForceFields/MLIP/polymlp.md)).

=== "DeePMD"

    ```bash
    -DEXASTAMP_DEEPMD_BLAS=ON
    ```

    Always built, no external dependency at run time. `EXASTAMP_DEEPMD_BLAS` (default ON on macOS, OFF elsewhere) computes the DPA2 / DPA3 / DPA4 host matrix products with `cblas_dgemm` (Accelerate on macOS, otherwise a BLAS found by CMake); without it they use built-in loops, about 7 times slower for DPA4. The model size limits `XSTAMP_DEEPMD_MAX_*` are listed on the [DeePMD](../User/G_ForceFields/MLIP/deepmd.md) page.

=== "n2p2"

    ```bash
    -DEXASTAMP_MLIP_N2P2_BUILD=ON \
    -DEXASTAMP_MLIP_N2P2_ROOT_DIR=${HOME}/local/n2p2
    ```

    `EXASTAMP_MLIP_N2P2_ROOT_DIR` (default `/usr/local/n2p2`) must point to an n2p2 installation containing `include/`, `lib/libnnp.so` and `lib/libnnpif.so`. If the directory does not exist, the package is disabled with a configure message.

=== "SNAP reference"

    ```bash
    -DEXASTAMP_MLIP_SNAPLMP_BUILD=ON \
    -DEXASTAMP_MLIP_SNAPLMP_LMP_SRC_DIR=/path/to/reference/source/tree
    ```

    This package compiles the SNAP kernels of an external SNAP reference source tree, pointed to by `EXASTAMP_MLIP_SNAPLMP_LMP_SRC_DIR`. It is mostly useful for validation. It is disabled with a configure message if the directory does not exist or if `exaNBody` was built without `EXANB_BUILD_CONTRIB_MD=ON`.

!!! warning "Renamed options"

    The machine learning options were renamed. Update your build scripts if they use the old names:

    | Old option | New option |
    |---|---|
    | `EXASTAMP_BUILD_PACE` | `EXASTAMP_MLIP_PACE_BUILD` |
    | `PACE_GIT_REPO`, `PACE_GIT_TAG` | removed (PACE has native kernels, no external library) |
    | `EXASTAMP_BUILD_POD` | `EXASTAMP_MLIP_POD_BUILD` |
    | `EXASTAMP_POD_BLAS_VENDOR` | `EXASTAMP_MLIP_POD_BLAS_VENDOR` |
    | `N2P2_ROOT_DIR` | `EXASTAMP_MLIP_N2P2_ROOT_DIR` (and `EXASTAMP_MLIP_N2P2_BUILD=ON`) |
    | `LMP_SRC_DIR` | `EXASTAMP_MLIP_SNAPLMP_LMP_SRC_DIR` (and `EXASTAMP_MLIP_SNAPLMP_BUILD=ON`) |
    | SNAP built automatically with `exaNBody`'s MD contribs | `EXASTAMP_MLIP_SNAP_BUILD=ON` |

    The plugins were renamed accordingly (`exaStampSnap` → `exaStampMlipSnap`, `exaStampPOD` → `exaStampMlipPOD`, ...). When re-installing into an existing prefix, remove the old plugin libraries from `${XSP_INSTALL_DIR}/plugins` so they are not loaded together with the new ones.

### **Atom file readers**

The [fast atom readers](../User/F_Particles/input.md#fast-atom-readers) (`read_extxyz`, `read_lammps_data`, `read_lammps_dump`, `read_hdf5`) read compressed files and HDF5 files through optional libraries. Each one is searched for at configure time when its option is `ON`; a library that is not found only disables the corresponding feature, with a configure message, and a file that needs it is then rejected with an explicit error at run time.

<div class="center-table" markdown>

| Option | Default | Library | Enables |
|---|---|---|---|
| `WITH_ZLIB` | `ON` | zlib | `.gz` input |
| `WITH_BZIP2` | `ON` | bzip2 | `.bz2` input |
| `WITH_LZMA` | `ON` | liblzma | `.xz` input |
| `WITH_HDF5` | `ON` | HDF5 (C) | `read_hdf5` |

</div>

The readers require a C++20 compiler and a POSIX system. `.zst` files are not supported. `read_hdf5` requires HDF5 1.12 or later.

!!! note "SIMD text parsing"

    The text readers parse with AVX2 instructions when the compiler targets AVX2 (e.g. `-mavx2` or `-march=native` in the compile flags), and with a portable scalar version otherwise. Add `-DAIO_SIMD_SCALAR=1` to the compile flags to force the scalar version.

!!! note "Parallel HDF5"

    `read_hdf5` reads with MPI-IO on every rank only if the HDF5 library was built with parallel support; with a serial library, rank 0 reads the whole file. Select a given installation with `-DHDF5_ROOT=<prefix>`. The configure output reports the version found and whether it is parallel:

    ```
    -- HDF5 1.14.x found (parallel: TRUE) — enabling AIO_WITH_HDF5
    ```

### **Long-range electrostatics (PPPM)**

The FFT backend used by the `coulombic_pppm` operator is selected automatically from the `onika` GPU configuration. No option is required.

<div class="center-table" markdown>

| `onika` build | FFT backend | Requirement |
|---|---|---|
| CPU only | pocketfft (bundled) | none |
| `Cuda` | cuFFT | Cuda toolkit (always available with `Cuda`) |
| `HIP` | hipFFT | hipFFT found in `ROCM_INSTALL_ROOT` (default `/opt/rocm`) or `$ROCM_PATH`; falls back to pocketfft on CPU otherwise |

</div>
