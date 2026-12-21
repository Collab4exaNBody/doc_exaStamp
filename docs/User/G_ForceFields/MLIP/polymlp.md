---
icon: material/function-variant
---

# **PolyMLP - Polynomial Machine Learning Potential**

## **Description**

The polynomial machine-learning potentials of A. Seko write the energy of an atom as a polynomial of invariant features of its neighborhood. These are the models of [pypolymlp](https://github.com/sekocha/pypolymlp) and of the Polynomial MLP Repository, used in LAMMPS through `lammps-polymlp-package` (`pair_style polymlp`). exaStamp evaluates them with native kernels, on GPU when one is available, otherwise with OpenMP. Only Gaussian radial functions are supported.

!!! note "Build"

    PolyMLP is built by default (`-DEXASTAMP_MLIP_POLYMLP_BUILD=ON`). It has no external dependency at run time.

## **Converting a model: `polymlp_export`**

`polymlp_init` does not read `polymlp.lammps` / `polymlp.yaml` files directly. Convert them first with the tool in `exaStamp/scripts/polymlp_export`, which enumerates the invariant features with the C++ core of pypolymlp (only the tool depends on it):

```bash
pip install pypolymlp
cd exaStamp/scripts/polymlp_export
make -j4 POLYMLP_SRC=$(python -c "import pypolymlp, os; print(os.path.dirname(pypolymlp.__file__))")/cxx/src
./polymlp_export polymlp.lammps polymlp.exastamp.yaml
```

The tool was tested with pypolymlp 0.22.1. On macOS, pip may need an OpenMP-capable compiler to build pypolymlp (e.g. `CC=$(brew --prefix llvm)/bin/clang CXX=$(brew --prefix llvm)/bin/clang++`).

## **Operators**

`polymlp_init` reads the converted model once, in `init_parameters`, and raises `rcut_max` to the model cutoff. `polymlp_force` computes energies, forces and the virial in `compute_force`.

```{ .yaml title="Syntax" .syntax-block }
init_parameters:
  - species
  - polymlp_init:
      parameters:
        file: <string> or [ <string>, ... ]
        mem_gb: <float>

compute_force:
  - polymlp_force
```

```{ .yaml title="Parameters" .params-block }
parameters.file:    string or list, required   # Model converted by polymlp_export, or a list of files for a hybrid model.
parameters.mem_gb:  float, default 1.0         # Memory budget of the per-chunk buffers, in GB.
```

Species are matched to the model elements **by name**. A species that is not an element of the model prints a warning, and its atoms are ignored. `polymlp_force` accumulates forces on ghost atoms: include `config_update_symmetric_forces.msp` (see [Ghost contributions](index.md#init-force-pattern)).

```yaml title="Usage example"
includes:
  - config_update_symmetric_forces.msp

species:
  - Ti: { mass: 47.867 Da, z: 22, charge: 0 e- }
  - Al: { mass: 26.9815 Da, z: 13, charge: 0 e- }

init_parameters:
  - species
  - polymlp_init:
      parameters: { file: "tial.polymlp.yaml" }

compute_force:
  - polymlp_force
```

!!! note "Hybrid models"

    A hybrid model is a sum of several polynomial MLPs fitted together (pypolymlp files `polymlp.yaml.1`, `polymlp.yaml.2`, ...). Convert each part with `polymlp_export` and give the list of files:

    ```yaml
    - polymlp_init:
        parameters: { file: [ "polymlp.1.exastamp.yaml", "polymlp.2.exastamp.yaml" ] }
    ```

    The parts must have the same elements in the same order; each one keeps its own cutoff.

Examples are in `exaStamp/data/regression_new/physics_regression/mlip_polymlp_tial` and `mlip_polymlp_tial_hybrid` (Ti-Al potential of the Polynomial MLP Repository, see `ATTRIBUTION.txt` there).

The per-atom energy is the atomic energy $E_i$ of the model (the polynomial of the features of atom $i$). The per-atom virial puts the whole virial of each bond on its central atom.
