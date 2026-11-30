---
icon: material/vector-triangle
---

# **SNAP - Spectral Neighbor Analysis Potential**

## **Description**

SNAP writes the energy of atom $i$ as a linear (or quadratic) function of its bispectrum components $B_{i,k}$, which are computed from the neighbor density projected on 4D hyperspherical harmonics:

$$
E_i = \beta_{0}^{\alpha_i} + \sum_{k=1}^{K} \beta_{k}^{\alpha_i} B_{i,k}
$$

where $\alpha_i$ is the species of atom $i$ and $\beta^{\alpha}$ are the fitted coefficients of that species. The potential is defined by two files in the standard SNAP format:

- a **parameter file** (`.snapparam`): `rcutfac`, `twojmax`, `rfac0`, `rmin0`, flags such as `bzeroflag`, `chemflag`, `switchflag`, ...
- a **coefficient file** (`.snapcoeff`): for each element, a header line `name radelem weight` followed by its coefficients.

The per-pair cutoff is $(r^{elem}_{i}+r^{elem}_{j})\times$ `rcutfac`.

!!! note "Build"

    Configure exaStamp with `-DEXASTAMP_MLIP_SNAP_BUILD=ON`. SNAP relies on exaNBody's SNAP kernels, so exaNBody must have been built with `-DEXANB_BUILD_CONTRIB_MD=ON`.

## **Force operators**

Two operators evaluate SNAP energies, forces and virial:

<div class="center-table" markdown>

| Operator | Precision |
| :------- | :-------- |
| `snap_force_fp32` | single precision |
| `snap_force_fp64` | double precision |

</div>

!!! tip

    `snap_force_fp32` is faster, especially on GPU, but energies and forces carry single-precision round-off. Use `snap_force_fp64` when you need accurate energies, energy conservation over long NVE runs, or comparisons with reference data. The precision of both operators does not depend on how exaNBody was built.

```{ .yaml title="Syntax" .syntax-block }
snap_force_fp64:
  parameters:
    param: <string>
    coef: <string>
    nt: <int>
  conv_coef_units: <bool>
  bispectrumchkfile: <string>
  check_bs_max_error: <float>
```

```{ .yaml title="Parameters" .params-block }
parameters.param:    string, required       # SNAP parameter file (.snapparam), searched in the data paths.
parameters.coef:     string, required       # SNAP coefficient file (.snapcoeff).
parameters.nt:       int, default 2         # Number of species (informative).
conv_coef_units:     bool, default false    # Convert the coefficients to internal units once at read time instead of converting energies/forces at each step.
bispectrumchkfile:   string, optional       # Reference bispectrum file used to check the bispectrum values (debug).
check_bs_max_error:  float, default 1e-12   # Maximum L2 error allowed when checking against bispectrumchkfile.
```

SNAP is usually combined with a short-range ZBL repulsion, by listing both operators in `compute_force`.

```yaml title="Usage example"
includes:
  - config_update_symmetric_forces.msp

species:
  - Ta: { mass: 180.88 Da , z: 73 , charge: 0.0 e- }

zbl_multi_force:
  rcut: 4.8 ang
  parameters:
    - { type_a: Ta , type_b: Ta , rcut: 4.8 ang , parameters: { r1: 4.0 ang , rc: 4.8 ang } }

compute_force:
  - zbl_multi_force
  - snap_force_fp64:
      parameters:
        nt: 1
        param: "Ta06A.snapparam"
        coef:  "Ta06A.snapcoeff"
```

Complete examples for Mo, Ni, Ta, W, WBe and InP are in `exaStamp/data/regression_new/mliaps/snap/<element>/<element>_exaStamp.msp`.

!!! note "Multi-species potentials"

    Elements are matched **by position**: the first species declared in the `species` block uses the first element block of the coefficient file, and so on. Declare the species in the same order as the coefficient file.

## **`snap_init`**

`snap_init` reads the SNAP files once in `init_parameters` and builds the SNAP context used by the [descriptor operators](descriptors.md) (`compute_descriptor_snap`, `compute_descriptor_snap_global`). It also raises `rcut_max` to the SNAP cutoff. The force operators above do **not** need it.

```{ .yaml title="Syntax" .syntax-block }
snap_init:
  parameters:
    param: <string>
    coef: <string>
  conv_coef_units: <bool>
```

```yaml title="Usage example"
init_parameters:
  - species
  - snap_init:
      parameters: { param: "W.snapparam", coef: "W.snapcoeff" }
```

## **Other SNAP implementations**

`snaplegacy_force` (built with `EXASTAMP_MLIP_SNAP_BUILD`) and `snaplmp_force` (built with `EXASTAMP_MLIP_SNAPLMP_BUILD`, requires an external reference SNAP source tree given by `EXASTAMP_MLIP_SNAPLMP_LMP_SRC_DIR`) are older CPU implementations kept for validation. They take the same `parameters` block. Use `snap_force_fp32` / `snap_force_fp64` for production runs.
