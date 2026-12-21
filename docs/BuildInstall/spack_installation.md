---
icon: simple/linux
---

# **Installation with Spack**

Installation with `Spack` is easy and preferable for users who don't want to develop in `exaStamp`. `Spack` installs the stable releases of `exaStamp` and, with `exastamp@main`, the `main` branch; other development branches are not available (the instructions below use `Spack` version `1.1.0`; the recipes need `Spack` 1.0 or later).

## **Minimal requirements**

### **Spack package manager**

Below are instructions to first retrieve spack sources and install it on your system. First, clone the corresponding git repository and source the appropriate environment.

```bash linenums="1" hl_lines="1 7"
# 1. Retrieve Spack and add the path to your .bashrc

mkdir ${HOME}/dev && cd ${HOME}/dev
git clone --depth=2 --branch=v1.1.0 https://github.com/spack/spack.git
export SPACK_ROOT=${HOME}/dev/spack

# 2. Activate the Spack environment

source ${SPACK_ROOT}/share/spack/setup-env.sh
```

### **YAML library**

All three platforms extensively use the ``YAML`` library. It can be easily installed through `spack` as follows:

```bash linenums="1"
spack install yaml-cpp@0.6.3
spack load yaml-cpp@0.6.3
```
    
At this point, you should have YAML installed on your system. Please note that the installation procedure of YAML from sources using `CMake` also works on HPC clusters. In the following, remember to add the `-DCMAKE_PREFIX_PATH=${YAML_CPP_INSTALL_DIR}` argument to your cmake command.

## **exaStamp installation**

First, clone the `spack-repos` GitHub repository on your computer and add this repository to spack. This repository contains `onika`, `exaNBody` and `exaStamp` recipes allowing for their installation.
  
```bash linenums="1"
git clone https://github.com/Collab4exaNBody/spack-repos.git
spack repo add spack-repos
```

Then, `exaStamp` can be installed using the following command:
  
```bash linenums="1"
spack install exastamp
```

If you are lucky enough to have a `GPU` on your machine, you can also ask for a `CUDA` installation through the following command:

```bash linenums="1"
spack install exastamp+cuda
```

The default version that will be installed systematically corresponds to the latest stable release. If for any reason you want to install a specific (older) version, you can require it as follows:
  
```bash linenums="1"
spack install exastamp@v3.8.1
spack install exastamp@v3.8.0
spack install exastamp@v3.7.5
spack install exastamp@v3.7.4
spack install exastamp@v3.7.3
spack install exastamp@v3.7.2
```

Version names start with `v` (`exastamp@3.8.0` is not found). `spack install exastamp@main` builds the `main` branches of exaStamp, exaNBody and onika.

If you want to use the machine learning potentials `POD` and `PACE` with a release up to 3.8.1, you can also ask for additional packages to be installed through the following command (since exaStamp 3.8.2 the build options were renamed, and on `main` PACE is built by default):

```bash linenums="1"
spack install exastamp+mlips
spack install exastamp+cuda+mlips
```

Other optional packages (MTP, SNAP, n2p2, compile-time limits, ...) are only available through the [CMake installation](cmake_installation.md#build-options-and-optional-packages).

Thanks to the `spack` ecosystem, appropriate versions of `cmake`, `yaml-cpp`, `onika` and `exaNBody` will be automatically installed, as well as any package required by `exaStamp`.
