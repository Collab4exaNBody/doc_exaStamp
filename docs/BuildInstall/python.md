---
icon: material/language-python
---

# **Python interface: `pyexastamp`**

`pyexastamp` runs exaStamp input files (`.msp`) from Python and reads the results back as Python and NumPy objects: thermodynamic state, species and molecules, per-particle fields (including vector and tensor fields). It is built on the Python packages of `exaNBody` (`pyexanbody`) and `onika` ([`pyonika`](https://collab4exanbody.github.io/doc_onika/python/pyonika.html)), and re-exports their API.

!!! note "Availability"

    `pyexastamp` is part of exaStamp `main` (merged in December 2026); it requires onika ≥ 1.2.0 and exaNBody ≥ 2.2.0. The complete reference is `python/README.md` in the exaStamp sources.

## **Build and install**

Build `onika`, `exaNBody` and `exaStamp` with their Python packages, **with the same Python interpreter** (NumPy is required):

<div class="center-table" markdown>

| Code | CMake option |
|---|---|
| `onika` | `-DONIKA_BUILD_PYTHON=ON -DPython3_EXECUTABLE=$(which python3)` |
| `exaNBody` | `-DEXANB_BUILD_PYTHON=ON` |
| `exaStamp` | `-DEXASTAMP_BUILD_PYTHON=ON` |

</div>

Each install tree then contains a pip-installable package:

```bash
pip install ${ONIKA_INSTALL_DIR}/python ${XNB_INSTALL_DIR}/python ${XSP_INSTALL_DIR}/python
```

The install paths are recorded in the packages, so no `setup-env.sh` is needed. If you source one anyway, the `ONIKA_*` variables it sets take precedence.

## **Quick start**

```python
import pyexastamp as xs

# run an input file end to end, overriding operator definitions of the file
xs.run_file("my_input.msp", overrides={"global": {"max_iteration": 100}}, omp_num_threads=4)

# keep the run alive to read results
msp = xs.find_example("regression_new/potentials/eam/eam_vniitf/single_specy.msp")
ctx = xs.init(xs.command_line(msp, overrides={
    "simulation_epilog": [{"extract_particle_fields": {"fields": ["rx", "ry", "rz", "vx", "vy", "vz"]}}],
}))
xs.run(ctx)
thermo = xs.read_thermo(ctx)     # dict: temperature, pressure, energies, ...
atoms = xs.particles(ctx)        # dict: field name -> numpy array
xs.end(ctx)
```

!!! warning

    Read the results **before** `end(ctx)`: `end()` frees the simulation graph.

## **API**

<div class="center-table" markdown>

| Function | Returns |
|---|---|
| `command_line(msp, overrides=None, config=None)` | Arguments for `init()`. `overrides` are merged on top of the operators of the file; `config` sets `configuration:` options. |
| `run_file(msp, overrides=None, **config)` | Runs `init`, `run`, `end`; returns 0 on success. |
| `examples(category=None, contains=None)` | Installed `.msp` files under `data/{samples,tutorial,regression_new}`. |
| `find_example(name)` | Absolute path, from a relative path or a unique file name. |
| `read_thermo(ctx_or_graph)` | Thermodynamic state (dict, see below). |
| `read_species(ctx_or_graph)` | List of `{type, name, mass (Da), charge (e), z, ...}`. |
| `read_molecules(ctx_or_graph)` | `{molecules, bridge_molecules}`, each with `atom_types`, `bonds`, `angles`, `torsions`, `impropers`. |
| `particles(ctx_or_graph, node=None)` | `{field: ndarray}` from an `extract_particle_fields` operator. |

</div>

The pyonika API is also available: `init`, `run`, `run_node`, `end`, `make_operator`, `available_operators`, `get_operator_defaults`, `set_operator_defaults`, `build_simulation_graph`, `slot_as_array`, `OnikaError`.

**`read_thermo`.** The values match the thermodynamic log:

- `temperature` (K) and `temperature_xyz`;
- `pressure` (Pa) and `stress` (3×3, Pa);
- `total_energy`, `kinetic_energy`, `potential_energy` (eV/atom);
- `volume`, `density` (g/cm³) and `particle_count`.

`units` gives the unit of each value, and `internal` holds the raw totals in internal units (including `virial` and `ke_tensor`).

**`particles`.** Add an `extract_particle_fields` operator to the simulation (e.g. in `simulation_epilog`, as above). Every field keeps its native type, and all fields share the same particle order. `id` is always included; an empty `fields` list copies every field of the grid flavor.

<div class="center-table" markdown>

| Field type | Shape |
|---|---|
| scalar | `(N,)` |
| `Vec3d` (`angmom`, `couple`) | `(N,3)` |
| `Mat3d` (`virial`) | `(N,3,3)` |
| `Quaternion` (`orient`) | `(N,4)`, ordered w, x, y, z |
| `cmol` | `(N,4)`, uint64 |

</div>

## **Several simulations in one process**

`init()` / `run()` / `end()` can be repeated, for instance for a parameter sweep. Change the operator definitions with `set_operator_defaults()`, then rebuild the graph:

```python
import pyexastamp as xs

msp = xs.find_example("regression_new/potentials/eam/eam_vniitf/single_specy.msp")
for sigma_v in (25.0, 50.0, 100.0):   # width of the initial velocity noise, m/s
    ctx = xs.init(xs.command_line(msp, overrides={"global": {"max_iteration": 20}}))
    setup = xs.get_operator_defaults()["setup_system"]
    for item in setup:
        if isinstance(item, dict) and "gaussian_noise_v" in item:
            item["gaussian_noise_v"]["sigma"] = f"{sigma_v} m/s"
    xs.set_operator_defaults({"setup_system": setup})
    graph = xs.build_simulation_graph(ctx)
    xs.run_node(ctx, graph)
    t = xs.read_thermo(graph)
    print(sigma_v, t["temperature"], t["pressure"])
    xs.end(ctx)
```

## **Notes**

- **Errors**: errors in the input (missing file, malformed YAML, unknown operator or field...) raise `pyonika.OnikaError` (a `RuntimeError`), and the Python session survives. With several MPI processes, onika still aborts.
- **Log**: `pyonika.capture_output(stream)` redirects the C++ log written during a block to a Python stream (Jupyter, loggers).
- **MPI**: run scripts with `mpirun -n N python script.py`. Thermodynamic values are global. Particle fields are local to each process, unless `extract_particle_fields` gets `gather: true`, which collects them on rank 0. An uncaught Python exception on one process aborts all of them.
- **Working directory**: onika writes `plugins.db` and the simulation outputs in the current directory.

Examples are in `python/examples` of the exaStamp sources (`run_eam_sample.py`, `temperature_sweep.py`); the pytest suite in `python/tests` is registered in `ctest` as `pyexastamp_tests`.
