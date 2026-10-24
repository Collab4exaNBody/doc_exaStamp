---
icon: material/routes
---

# Workflow

This page follows a real session, step by step. The outputs below were produced by the server, only shortened. An agent normally chains these calls itself; you only type the request.

> *Ta BCC, 20×20×20 unit cells, EAM potential of Ravelo 2013, Langevin NVT at 300 K for 10 ps with a 1 fs time step, xyz snapshot every 1 ps.*

## 1. Look up what exists

`list_capabilities` tells the agent which potentials, numerical schemes, lattice structures and output writers this build has, and which ones `build_input` handles. `list_potential_files` gives the installed files, with their elements and cutoff, so the agent never guesses a file name:

```json
[
  {"file": "Ta.eam.alloy",              "operator": "eam_alloy_force", "elements": ["Ta"], "cutoff_ang": 5.3},
  {"file": "Ta1_Ravelo_2013.eam.alloy", "operator": "eam_alloy_force", "elements": ["Ta"], "cutoff_ang": 5.3},
  {"file": "Ta2_Ravelo_2013.eam.alloy", "operator": "eam_alloy_force", "elements": ["Ta"], "cutoff_ang": 5.5819}
]
```

## 2. Describe the simulation

The request fits the structured description, so the agent calls `build_input` with a `SimulationSpec` (fields in [Tools](tools.md#the-simulation-description)):

```json
{
  "title": "Ta BCC 20x20x20, EAM Ravelo 2013, Langevin NVT 300 K, 10 ps",
  "species": [{"name": "Ta"}],
  "system": {"kind": "lattice", "structure": "BCC", "lattice_parameter": "3.3026 ang", "repeats": [20, 20, 20]},
  "potential": {"kind": "eam_alloy", "file": "Ta1_Ravelo_2013.eam.alloy"},
  "ensemble": {"kind": "langevin", "temperature": "300 K"},
  "timestep": "1.0e-3 ps",
  "steps": 10000,
  "outputs": {"snapshot": "xyz", "snapshot_every": 1000}
}
```

The server returns the input file, notes on what it derived, and the validation report:

```yaml
# Ta BCC 20x20x20, EAM Ravelo 2013, Langevin NVT 300 K, 10 ps

# --- Particle species (https://collab4exanbody.github.io/doc_exaStamp/Beginner/StarterPack/2_species)
species:
- Ta:
    mass: 180.948 Da
    z: 73
    charge: 0 e-

# --- Domain and initial system (https://collab4exanbody.github.io/doc_exaStamp/Beginner/StarterPack/4_setup_system)
setup_system:
- domain:
    cell_size: 6.6052 ang
    grid_dims: [10, 10, 10]
    bounds:
    - [0.0 ang, 0.0 ang, 0.0 ang]
    - [66.052 ang, 66.052 ang, 66.052 ang]
    periodic: [true, true, true]
    expandable: false
- init_rcb_grid
- lattice:
    structure: BCC
    types: [Ta, Ta]
    size: [3.3026 ang, 3.3026 ang, 3.3026 ang]
    shift: [0.003303 ang, 0.003303 ang, 0.003303 ang]
- init_temperature_new:
    T: 300 K

# --- Interatomic potential (https://collab4exanbody.github.io/doc_exaStamp/Beginner/StarterPack/5_force)
eam_alloy_force:
  rcut: 5.3 ang
  parameters:
    file: Ta1_Ravelo_2013.eam.alloy
compute_force: [eam_alloy_force]

# --- Time integration (https://collab4exanbody.github.io/doc_exaStamp/Beginner/StarterPack/6_numerical_scheme)
numerical_scheme: verlet_lnvt
langevin_thermostat:
  T: 300 K
  gamma: 0.1 ps^-1

# --- Global control (https://collab4exanbody.github.io/doc_exaStamp/Beginner/StarterPack/1_global)
global:
  max_iteration: 10000
  dt: 1.0e-3 ps
  rcut_inc: 1.0 ang
  simulation_thermostate_screen_frequency: 10
  simulation_thermostate_file_frequency: 10
  simulation_snapshot_frequency: 1000
  simulation_restart_frequency: -1
  simulation_analysis_frequency: 0

# --- Outputs (https://collab4exanbody.github.io/doc_exaStamp/Beginner/StarterPack/7_output)
write_snapshot: write_snapshot_xyz
```

```text
notes:
  mass of Ta: 180.948 Da (periodic table)
  box 66.052 x 66.052 x 66.052 ang, cell_size 6.6052 ang (10 x 10 x 10 cells), rcut + rcut_inc = 6.3 ang
  initial velocities at 300 K (ensemble temperature)
  16000 atoms
validation: ok, stage_reached: smoke, 0.7 s
  thermo_after_smoke: particle_count 16000, temperature 298.2 K, potential_energy -8.0999 eV/atom
```

Everything that must agree was derived: the box is exactly 20 lattice parameters, `cell_size` divides it, `types` has the two atoms of the BCC cell, the cutoff and the mass come from the potential file and the periodic table, and a tiny `shift` keeps atoms off the upper box faces (see [Validation](validation.md#duplicated-atoms-on-box-faces)).

!!! tip "Initial temperature of a crystal"
    Atoms that start on perfect lattice sites share their kinetic energy with the potential energy within a few hundred steps: a crystal started at 300 K settles near 150 K, and the thermostat then brings it back to 300 K over a few `1/gamma`. To reach the target sooner, ask for an `initial_temperature` of about twice the target.

## 3. Save and run

`write_input` validates again and saves the file in the workspace; it refuses an input that still has errors. `run_input` starts it in the background, and `job_status` reports its state and the end of its log:

```text
run_input {"path": "ta/ta.msp", "max_iteration": 50}  ->  job 1, running
job_status {"job_id": "1"}  ->  finished, exit code 0
      Step     Time (ps)    Particles   Tot. E. (eV/part) Kin. E. (eV/part) Pot. E. (eV/part)  Temp. (K)
        40  4.000000e-02        16000   -8.0568422498e+00  2.4860695619e-02 -8.0817029454e+00    192.321
        50  5.000000e-02        16000   -8.0538602581e+00  2.1871737504e-02 -8.0757319956e+00    169.192
```

## When the request does not fit the description

`build_input` covers lattice and extended-XYZ systems, EAM alloy and Lennard-Jones potentials, NVE, Langevin and Berendsen. For anything else (SNAP, MEAM, molecules, NPT, deformation…), the agent starts from a working example:

1. `search_examples("snap Ta")` returns tagged examples (potentials, scheme, structures, species), the ones that build with this install first;
2. `get_example(path)` gives the full text and the files next to it;
3. `describe_block(name)` gives the parameters of each block it changes;
4. `validate_input(yaml)`, fix, validate again.

The `extra` field of `build_input` also accepts raw YAML appended to a generated input, checked like the rest.

## Fixing a broken input

Here is the input above with four typical mistakes: `Tstrat` instead of `T` in the thermostat, `cell_size: 6.6 ang`, a single lattice type, and a wrong potential file name. `validate_input` stops at the static layer and returns:

| path | message | suggestion |
|---|---|---|
| `langevin_thermostat.Tstrat` | unknown parameter 'Tstrat' | `Tstart` |
| `setup_system[0].domain.bounds` | along x: bounds size 66.052 ang != grid_dims 10 x cell_size 6.6 ang = 66 ang (same along y and z) | cell_size 6.6052 ang (keeps the bounds), or bounds max 66 ang |
| `setup_system[2].lattice.types` | BCC needs 2 types (one per atom of the unit cell), got 1 | `types: ['Ta', 'Ta']` |
| `eam_alloy_force.parameters.file` | potential file 'Ta_Ravelo.eam.alloy' not found in the data directories | one of: Ta2_Ravelo_2013.eam.alloy, Ta1_Ravelo_2013.eam.alloy, Ta.eam.alloy |
| `langevin_thermostat` | give exactly one of: T \| Tstart+Tstop \| tserie+Tserie | |

Each issue also carries a link to the documentation page of the block. Plain `exaStamp` would have ignored `Tstrat` and run without a target temperature.
