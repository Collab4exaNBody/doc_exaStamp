---
icon: material/language-python
---

# Python API

`pyexastamp` runs `exaStamp` from Python. An input file (`.msp`) runs exactly as it would with the `exaStamp` executable, and Python can:

- override parts of the input before the run, e.g. for parameter sweeps;
- run several simulations in the same Python process;
- read results back as Python and `numpy` objects: thermodynamic state, species, molecules and per-particle fields (including vector and tensor fields such as the virial).

The package is built on two lower layers, whose functions it re-exports:

| Package | Provides |
|---|---|
| `pyonika` | the simulation platform: `init` / `run` / `end`, operator graph, slots, error handling, MPI setup |
| `pyexanbody` | particle frameworks: per-particle fields, simulation statistics, grid cell values |
| `pyexastamp` | `exaStamp` specifics: thermodynamic state, species, molecules, installed examples |

- [**Installation**](install.md): build the Python packages and install them in a virtual environment
- [**Running simulations**](running.md): run input files, override parameters, chain several runs, handle errors
- [**Reading results**](results.md): thermodynamics, species, molecules and particle fields as `numpy` arrays
- [**Simulation graph**](graph.md): inspect operators and slots, build a simulation from Python
- [**Examples**](examples.md): complete scripts
- [**API reference**](reference.md): every function in one place

To have an LLM agent write and check input files for you, see [AI Agents (MCP)](../Agents/index.md).

## A first script

```python
import pyexastamp as xs

msp = xs.find_example("regression_new/potentials/eam/eam_vniitf/single_specy.msp")

ctx = xs.init(xs.command_line(msp, overrides={
    "global": {"max_iteration": 100},
    "simulation_epilog": [{"extract_particle_fields": {}}],   # copy particle fields at the end
}))
xs.run(ctx)

thermo = xs.read_thermo(ctx)
print(thermo["temperature"], "K", thermo["pressure"], "Pa")

atoms = xs.particles(ctx)          # {"rx": array(N), ..., "virial": array(N,3,3), "id": array(N)}
xs.end(ctx)
```

!!! note "Read before `end()`"
    `end()` releases the simulation's memory. Read the results between `run()` and `end()`.
