---
icon: material/atom
---

# **PACE - Atomic Cluster Expansion**

## **Description**

The Atomic Cluster Expansion (ACE) expands the energy of an atom on a complete set of body-ordered basis functions of its neighborhood. PACE is the ML-PACE form of ACE (C-tilde basis). The potential is read from a `.yace` (YAML) or `.ace` (text) coefficient file.

exaStamp evaluates PACE with its own ACE engine (shared with [YE3T](ye3t.md)): native kernels, on GPU when one is available, otherwise with OpenMP. No external library is needed.

Supported models: `ChebExpCos`, `ChebPow` and `SBessel` radial bases, core repulsion with the `density` (energy cutoff on $\rho_{core}$) or `distance` (`rcut_in`, `dcut_in`) inner cutoff, `FinnisSinclair` / `FinnisSinclairShiftedScaled` embeddings with any number of densities. The ZBL inner cutoff is **not** supported. B-basis `.yaml` files must first be converted with `pace_yaml2yace` (from the `python-ace` package).

!!! note "Build"

    PACE is built by default (`-DEXASTAMP_MLIP_PACE_BUILD=ON`). It has no external dependency.

    Before exaStamp `main` of December 2026, PACE was compiled from an external library cloned at configure time (`EXASTAMP_MLIP_PACE_GIT_REPO`, `EXASTAMP_MLIP_PACE_GIT_TAG`). These options no longer exist.

## **Operators**

`pace_init` reads the potential file once, in `init_parameters`, and raises `rcut_max` to the PACE cutoff. `pace_force` computes energies, forces and the virial in `compute_force`.

```{ .yaml title="Syntax" .syntax-block }
init_parameters:
  - species
  - pace_init:
      parameters:
        coef: <string>
        chunksize: <int>
        mem_gb: <float>
        analytic: <bool>

compute_force:
  - pace_force
```

```{ .yaml title="Parameters" .params-block }
parameters.coef:       string, required      # ACE potential file (.yace or .ace).
parameters.chunksize:  int, default 0        # Central atoms per kernel chunk (0: computed from mem_gb).
parameters.mem_gb:     float, default 1.0    # Memory budget of the per-chunk buffers, in GB.
parameters.analytic:   bool, default false   # Evaluate the radial functions directly instead of the splines of the model (debug).
parameters.algorithm:  string, ignored       # Accepted for compatibility: "recursive" and "product" evaluate the same expansion.
parameters.nspecies:   int, ignored          # Accepted for compatibility.
```

`pace_init` needs the `species` operator to have run before it, so list `species` first in `init_parameters`. Species are matched to the ACE elements **by name**. A species that is not an element of the model prints a warning, and its atoms are ignored by `pace_force`.

`pace_force` accumulates forces on ghost atoms: include `config_update_symmetric_forces.msp` (see [Ghost contributions](index.md#init-force-pattern)).

```yaml title="Usage example"
includes:
  - config_update_symmetric_forces.msp

species:
  - Cu: { mass: 63.546 Da, z: 29, charge: 0 e- }

init_parameters:
  - species
  - pace_init:
      parameters:
        coef: "Cu-PBE-core-rep.ace"

compute_force:
  - pace_force
```

Examples are in `exaStamp/data/regression_new/mliaps/pace/` (`Cu_pace.msp`, `CH_pace.msp`, `NH_pace.msp`) and in `exaStamp/data/regression_new/physics_regression/mlip_pace_*`.

The per-atom energy is the atomic energy $E_i$ of the model. The per-atom virial puts the whole virial of each bond on its central atom.
