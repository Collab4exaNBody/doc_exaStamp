---
icon: octicons/versions-16
---  

# Code evolution

## **Versioning**

`exaStamp` releases can be directly accessed through the following **Releases** page as `.zip` or `.tar.gz` compressed files.

<div class="grid cards" markdown>

- [:fontawesome-brands-github: exaStamp Releases](https://github.com/Collab4exaNBody/exaStamp/releases)

</div>

<hr>

## **Compatibility with onika & exaNBody**

Please note that each version of **exaStamp** is compatible with a stable version of **onika** and **exaNBody**. Below are listed the correspondences. Any build or installation that do not respect these guidelines might lead to errors. If you want us to be able to provide the appropriate support, please follow the indications below.

<div align="center" markdown="1">
  | exaStamp | exaNBody | onika  |
  |:--------:|:--------:|:------:|
  | main     | v2.2.0 (or main) | v1.2.0 (or main) |
  | v3.8.2   | v2.1.2   | v1.1.0 |
  | v3.8.1   | v2.1.1   | v1.1.0 |
  | v3.8.0   | v2.1.0   | v1.1.0 |
  | v3.7.5   | v2.0.8   | v1.0.5 |
  | v3.7.4   | v2.0.7   | v1.0.5 |
  | v3.7.3   | v2.0.6   | v1.0.4 |
  | v3.7.2   | v2.0.5   | v1.0.4 |
  | v3.7.0   | v2.0.0   | v1.0.0 |
</div>

## **Release Notes**

??? note "Upcoming release (main branch)"

    ## Upcoming release

    These features are on the `main` branch (December 2026) and will be part of the next release. They require onika 1.2.0 and exaNBody 2.2.0.

    **✨ New Features**

    - **Native DeePMD potentials** (`deepmd_init`, `deepmd_force`): se_e2_a, se_e2_r, se_e3, se_atten, se_t_tebd, hybrid, DPA2, DPA3 and DPA4 models exported from DeePMD-kit, without DeePMD-kit at run time — [#122](https://github.com/Collab4exaNBody/exaStamp/pull/122). See [DeePMD](../User/G_ForceFields/MLIP/deepmd.md).
    - **YE3T linear ACE and tagged-Cauchy models, polynomial MLP (pypolymlp)**, GPU-ready; **PACE now runs on the same native ACE engine**, without external library — [#130](https://github.com/Collab4exaNBody/exaStamp/pull/130). See [YE3T](../User/G_ForceFields/MLIP/ye3t.md), [PolyMLP](../User/G_ForceFields/MLIP/polymlp.md), [PACE](../User/G_ForceFields/MLIP/pace.md).
    - **Fast atom readers** (`read_extxyz`, `read_lammps_data`, `read_lammps_dump`, compressed files) and **`read_hdf5`** with MPI-IO — [#134](https://github.com/Collab4exaNBody/exaStamp/pull/134).
    - **Particle structure analysis**: CNA, PTM, grain segmentation (coherent interfaces, rank-independent results), optional Delaunay plugin — [#127](https://github.com/Collab4exaNBody/exaStamp/pull/127), [#128](https://github.com/Collab4exaNBody/exaStamp/pull/128).
    - **Strain functional descriptors and GMM classification** on GPU — [#129](https://github.com/Collab4exaNBody/exaStamp/pull/129).
    - **Python interface `pyexastamp`** — [#124](https://github.com/Collab4exaNBody/exaStamp/pull/124). See [Python interface](../BuildInstall/python.md).
    - **macOS (CPU) support** — [#119](https://github.com/Collab4exaNBody/exaStamp/pull/119). See [macOS](../BuildInstall/cmake_installation.md#macos-cpu-only).

    **🧪 Physics & Numerics**

    - **IGAR large fields**: binary VTK fields, field replicated per process, real-space forces with a deformed cell — [#133](https://github.com/Collab4exaNBody/exaStamp/pull/133).
    - **Rigid molecules**: fixed Langevin angular momentum and temperature output — [#121](https://github.com/Collab4exaNBody/exaStamp/pull/121).

    **🔧 Refactoring & Tooling**

    - **Input checks**: unknown parameter keys of potentials are fatal errors; default configuration and shipped examples cleaned up — [#120](https://github.com/Collab4exaNBody/exaStamp/pull/120).
    - **SNAP-TTM** (temperature-dependent SNAP coefficients) moved out of `main` — [#135](https://github.com/Collab4exaNBody/exaStamp/pull/135).

??? note "Release 3.8.2"

    ## Release 3.8.2

    Use with exaNBody 2.1.2 and onika 1.1.0.

    **✨ New Features**

    - **Unified descriptor computation for SNAP, POD, MTP and k2b**: per-atom descriptors and their derivatives, global energy/force/virial design matrices for fitting, text or `.npy` output, and loops over a database of configurations — [#110](https://github.com/Collab4exaNBody/exaStamp/pull/110).
    - **MTP potential** (`mtp_init`, `mtp_force`) — [#110](https://github.com/Collab4exaNBody/exaStamp/pull/110).
    - **Double precision SNAP force operator** (`snap_force_fp64`) — [#110](https://github.com/Collab4exaNBody/exaStamp/pull/110); SNAP GPU robustness fixes — [#116](https://github.com/Collab4exaNBody/exaStamp/pull/116).
    - **Stillinger-Weber potential** — [#118](https://github.com/Collab4exaNBody/exaStamp/pull/118).
    - **Fast global virial** computation from the forces (`compute_sum_fdotr`) — [#110](https://github.com/Collab4exaNBody/exaStamp/pull/110).
    - **Long-range electrostatics rewrite**: Ewald and PPPM (`coulombic_ewald_*`, `coulombic_pppm*`) with triclinic cells, slab correction, distributed or replicated FFT mesh and GPU FFTs (cuFFT, hipFFT); unified short-range Wolf, DSF and reaction-field operators — [#111](https://github.com/Collab4exaNBody/exaStamp/pull/111).
    - **IGAR field potential** improvements — [#115](https://github.com/Collab4exaNBody/exaStamp/pull/115).

    **🧪 Physics & Numerics**

    - **Two-temperature model rewrite**: Langevin electron-ion coupling with electronic stopping, electronic heat diffusion with sub-stepping, multi-rank initialization fixes and GPU kernels — [#109](https://github.com/Collab4exaNBody/exaStamp/pull/109).
    - **Temperature with 3N-3 degrees of freedom** in thermodynamic output and thermostats — [#104](https://github.com/Collab4exaNBody/exaStamp/pull/104).
    - **Energies and virial computed only when needed** (`thermo_state_every_step`) — [#107](https://github.com/Collab4exaNBody/exaStamp/pull/107).

    **🔧 Refactoring & Tooling**

    - **Physics regression tests** for all interatomic potentials — [#114](https://github.com/Collab4exaNBody/exaStamp/pull/114).
    - **Unified thermodynamic output** for screen and file (`log_mode`, `log_format`), with the full stress tensor and the pure virial available separately. The pressure tensor keywords were renamed from `prx`/`pry`/`prz` to `pxx`/`pyy`/`pzz`.
    - **Machine learning potential build options** renamed to `EXASTAMP_MLIP_<NAME>_BUILD` (see [build options](../BuildInstall/cmake_installation.md#build-options-and-optional-packages)).
    - **Electrostatics operators renamed**; old names are kept as aliases or abort with a migration message.

    ---

    [Full Changelog](https://github.com/Collab4exaNBody/exaStamp/compare/v3.8.1...v3.8.2)

??? note "Release 3.8.1"

    ## Release 3.8.1

    Use with exaNBody 2.1.1 and onika 1.1.0.

    **✨ New Features**

    - **k2b pair potential** — [#81](https://github.com/Collab4exaNBody/exaStamp/pull/81).
    - **Yukawa pair potential** — [#79](https://github.com/Collab4exaNBody/exaStamp/pull/79).
    - **`init_rsa`**: non-overlapping particle packing with random sequential adsorption (`rsa_mpi` library) — [#88](https://github.com/Collab4exaNBody/exaStamp/pull/88).
    - **Minimization schemes** — [#96](https://github.com/Collab4exaNBody/exaStamp/pull/96).
    - **Improved wall operators** — [#94](https://github.com/Collab4exaNBody/exaStamp/pull/94).
    - **GPU-compatible REBO** — [#90](https://github.com/Collab4exaNBody/exaStamp/pull/90).
    - **Grid cell scalar to particle on GPU** — [#85](https://github.com/Collab4exaNBody/exaStamp/pull/85).

    **🧪 Physics & Numerics**

    - **Flexible molecules on GPU**: `pow()` removed from the kernels — [#92](https://github.com/Collab4exaNBody/exaStamp/pull/92).
    - **Neighbor lists no longer rebuilt at every step** when the domain evolves (NPT, deformation): `particle_displ_over` missed `threshold_lab`.
    - **POD**: OpenMP conflicts with the BLAS library solved — [#78](https://github.com/Collab4exaNBody/exaStamp/pull/78).

    **🔧 Refactoring & Tooling**

    - **IO, compute and analysis libraries and operators reorganized** — [#83](https://github.com/Collab4exaNBody/exaStamp/pull/83), [#100](https://github.com/Collab4exaNBody/exaStamp/pull/100).
    - **Cuda warnings and `std::array` compatibility fixes** — [#86](https://github.com/Collab4exaNBody/exaStamp/pull/86); ready for the next `CudaMMVector` of onika — [#99](https://github.com/Collab4exaNBody/exaStamp/pull/99).

    ---

    [Full Changelog](https://github.com/Collab4exaNBody/exaStamp/compare/v3.8.0...v3.8.1)

??? note "Release 3.8.0"

    ## Release 3.8.0

    **✨ New Features**

    - **REBO2 potential** — [#72](https://github.com/Collab4exaNBody/exaStamp/pull/72) by @lafourcadep
    - **MLIP/POD potential support** — [#70](https://github.com/Collab4exaNBody/exaStamp/pull/70) by @lafourcadep
    - **PACE potential support** — [#71](https://github.com/Collab4exaNBody/exaStamp/pull/71) by @lafourcadep
    - **Force computation from grid cell values** — [#74](https://github.com/Collab4exaNBody/exaStamp/pull/74) by @lafourcadep
    - **EGL render contribution** — [#75](https://github.com/Collab4exaNBody/exaStamp/pull/75) by @lafourcadep

    **🧪 Physics & Numerics**

    - **Improved physics for flexible molecules + full reproduction of STAMP4 results** — [#61](https://github.com/Collab4exaNBody/exaStamp/pull/61) by @lafourcadep
    - **Rigid molecule numerical scheme** — [#64](https://github.com/Collab4exaNBody/exaStamp/pull/64) by @lafourcadep
    - **Merge flexible molecule developments into main** — [#65](https://github.com/Collab4exaNBody/exaStamp/pull/65) by @lafourcadep
    - **NPT: remove momentum drift** — [#63](https://github.com/Collab4exaNBody/exaStamp/pull/63) by @lafourcadep

    **🔧 Refactoring & Tooling**

    - **Refactor configuration files** — [#62](https://github.com/Collab4exaNBody/exaStamp/pull/62) by @lafourcadep
    - **Clean up test suite** — [#68](https://github.com/Collab4exaNBody/exaStamp/pull/68) by @lafourcadep

    **📚 Documentation**

    - **Reorganize documentation structure for summer school course** — [#67](https://github.com/Collab4exaNBody/exaStamp/pull/67) by @lafourcadep

    ---

    [Full Changelog](https://github.com/Collab4exaNBody/exaStamp/compare/v3.7.5...v3.8.0)

  
??? note "Release 3.7.5"

    ## Release 3.7.5
    
    * Update Spack version to v1.1.0 by @rprat-pro in [#51](https://github.com/Collab4exaNBody/exaStamp/pull/51)
    * Update ci process by @lafourcadep in [#52](https://github.com/Collab4exaNBody/exaStamp/pull/52)
    * fixed compile warning by @carrardt in [#57](https://github.com/Collab4exaNBody/exaStamp/pull/57)
    * Upgrade new ghost api by @carrardt in [#58](https://github.com/Collab4exaNBody/exaStamp/pull/58)
    * Ghost update config by @carrardt in [#36](https://github.com/Collab4exaNBody/exaStamp/pull/36)

    --- 

    [Full Changelog](https://github.com/Collab4exaNBody/exaStamp/compare/v3.7.4...v3.7.5)


??? note "Release 3.7.4"

    ## Release 3.7.4
    
    **EAM/alloy generation python script**

    **Related PR:**
    
    Python script to tabulate eam/alloy potentials by @lafourcadep in https://github.com/Collab4exaNBody/exaStamp/pull/49

    **Description**

    Python scripts that allow to transform analytical expressions of EAM potentals into EAM/alloy **DYNAMO setfl** tabulated file format have been added to **scripts/python/pytab-eam-alloy** folder. The available script concer the Sutton-Chen and Vniitf potentials for single species. Different forms can be easily added to that folder depending on the application.

    **Usage**
    ```{bash }
    cd exaStamp/scripts/python/pytab-eam-alloy
    python pytab-eam-alloy-sutton-chen.py
    python pytab-eam-alloy-vniitf.py
    ```

    ---

    [Full Changelog](https://github.com/Collab4exaNBody/exaStamp/compare/v3.7.3...v3.7.4)

??? note "Release 3.7.3"

    ## Release 3.7.3
    
    **Deterministic capabilities for testing and CI**

    **Related PR:**

    * Operators with deterministic random capabilities by @lafourcadep in https://github.com/Collab4exaNBody/exaStamp/pull/48

    **Description:** 

    If activated, all operators that use random generators are made deterministic i.e. the results is the same if launched using any combination of MPI processes or OMP threads.

    **Usage example:**

    ```yaml
    +compute_force:
        - langevin_thermostat: { T: 300. K, gamma: 0.1 ps^-1}

    global:
      simulation_end_iteration: 20
      simulation_log_frequency: 50
      simulation_dump_thermo_frequency: -1
      simulation_dump_frequency: -1
      deterministic_noise: true
    ```

    **Small changes**

    **File lencensing for open source release**

    * 33 file licensing by @lafourcadep in https://github.com/Collab4exaNBody/exaStamp/pull/37

    **Remove contribs/taz and place it in a separate repository

    * remove taz by @rprat-pro in https://github.com/Collab4exaNBody/exaStamp/pull/43

    **Cleanup contribs folder and reorganize folders/files in exaStamp

    * 42 cleanup contribs folder by @lafourcadep in https://github.com/Collab4exaNBody/exaStamp/pull/44

    ---

    [Full Changelog](https://github.com/Collab4exaNBody/exaStamp/compare/v3.7.2...v3.7.3)

??? note "Release 3.7.2"

    ## Release 3.7.2

    **Small changes**

    * Use the release mode as default build type mode
    * add CONTRIBUTING.md + update guidelines in README.md 
    * add SUPPORT.md
    * supressed paraview and xyz specific writers as they're obsolete. These operators are now defined in exaNBody directly

    **EAM potentials**

    EAM potentials now use exaNBody's generalized attributes for the local electronic density and embedding functions used in EAM potentials. This now allows to visualize the local electronic density as a per-atom field in OVITO or ParaView for example.  

    Usage example (if an EAM potential is used!) :

    ```yaml
    write_xyz:
      fields: [ rho_dEmb ]
    ```

    <figure markdown="span">
      ![Image title](img/eam_rho.gif){ width="300" }
      <figcaption>Image caption</figcaption>
    </figure>

    **Spatial average**

    Thanks to new functionalities added in exaNBody@v2.0.5, a spatial averaging function is now available in exaStamp. 

    Usage example: 

    ```yaml
    average_neighbors_scalar:
      nbh_field: mass
      avg_field: avgmass
      rcut: 8.0 ang
      weight_function: [ 1.0, 0.0, 0.0, 0.0 ]

    write_xyz:
      fields: [ mass, avgmass ]
      filename: "test_avg.xyz"
    ```

    Figure generated using ovito from test_avg.xyz file:

    <figure markdown="span">
      ![Image title](img/average.png){ width="300" }
      <figcaption>Image caption</figcaption>
    </figure>

    ---

    [Full Changelog](https://github.com/Collab4exaNBody/exaStamp/compare/release-v3.7.0...v3.7.2)
