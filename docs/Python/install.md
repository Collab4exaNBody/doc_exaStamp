---
icon: material/package-variant-closed
---

# Installation

You need three Python packages, one per layer. Each is built with its C++ project and installed under that project's install prefix, in `<prefix>/python`:
- `pyonika` with onika;
- `pyexanbody` with exaNBody;
- `pyexastamp` with exaStamp.

The three must be built for the same Python interpreter, the one of the virtual environment you will use.

## Requirements

- a Python virtual environment containing `numpy` and `pybind11` (if `pybind11` is missing, CMake downloads it at configure time);
- the usual `exaStamp` build dependencies (see [Build & Install](../BuildInstall/index.md)).

```bash
python3 -m venv pyexastamp
pyexastamp/bin/pip install numpy pybind11 pytest
```

!!! note "macOS"
    Build the three packages in the shell where the compiler variables of the [macOS prerequisites](../BuildInstall/cmake_installation.md#macos-prerequisites) are exported, like the C++ projects. Packages built with `GCC` (`libstdc++`) and with LLVM `clang` (`libc++`) cannot be mixed: if you keep both builds, give each its own virtual environment (e.g. `pyexastamp-gcc` and `pyexastamp-clang`), since installing one would replace the other.

## Build

Turn on the Python option of each project and point CMake to the virtual environment's interpreter:

| Project | CMake options |
|---|---|
| onika | `-DONIKA_BUILD_PYTHON=ON` |
| exaNBody | `-DEXANB_BUILD_PYTHON=ON` |
| exaStamp | `-DEXASTAMP_BUILD_PYTHON=ON` |
| all three | `-DPython3_EXECUTABLE=/path/to/pyexastamp/bin/python` |

For example, for exaStamp:

```bash
cmake -S exaStamp -B build-exastamp \
      -DexaNBody_DIR=/path/to/install-exanbody \
      -DEXASTAMP_BUILD_PYTHON=ON \
      -DPython3_EXECUTABLE=/path/to/pyexastamp/bin/python \
      -Dpybind11_DIR=$(/path/to/pyexastamp/bin/python -c "import pybind11; print(pybind11.get_cmake_dir())") \
      -DCMAKE_INSTALL_PREFIX=/path/to/install-exastamp
cmake --build build-exastamp -j 8 --target install
```

## Install in the virtual environment

```bash
pyexastamp/bin/pip install /path/to/install-onika/python \
                           /path/to/install-exanbody/python \
                           /path/to/install-exastamp/python
```

When you rebuild a project, run `pip install --force-reinstall --no-deps <prefix>/python` again: the version number does not change between rebuilds.

## Environment

You don't need to source `setup-env.sh`. The packages know their install prefixes, and importing `pyexastamp` sets these variables:

| Variable | Set to |
|---|---|
| `ONIKA_PLUGIN_PATH` | onika, exaNBody and exaStamp plugins |
| `ONIKA_CONFIG_PATH` | exaStamp's `data/config` (`main-config.msp`) |
| `ONIKA_DATA_PATH` | the data directories of the three installs (potential files, ...) |

Importing `pyexastamp` also initializes MPI.

If you set one of these variables yourself, for example by sourcing `bin/setup-env.sh` before starting Python, your value is kept.

!!! tip "Working directory"
    onika writes `plugins.db` (the operator → plugin index) and the simulation outputs in the current working directory, as the `exaStamp` executable does.

## Check

```bash
pyexastamp/bin/python -c "import pyexastamp as xs; print(xs.XSP_INSTALL_DIR, len(xs.examples()))"
```

This prints the exaStamp install prefix and the number of installed example input files.
