---
icon: material/chart-line
---

# Reading results

Results are read from the simulation graph after `run()` and before `end()`. Every function accepts the context returned by `init()`, or a graph returned by `build_simulation_graph()`. All returned objects are copies: they stay valid after `end()`, and modifying them does not affect the simulation.

## Thermodynamic state

`read_thermo` returns the last state computed by `simulation_thermodynamic_state`, which also produces the thermodynamic log lines. Top-level values use the units of the log:

```python
t = xs.read_thermo(ctx)
t["temperature"], t["pressure"], t["total_energy"]
```

| Key | Unit | Description |
|---|---|---|
| `particle_count` | | number of particles |
| `temperature` | K | temperature |
| `temperature_xyz` | K | per-axis temperature, array `(3,)` |
| `pressure` | Pa | scalar pressure |
| `stress` | Pa | full stress tensor (virial + kinetic), array `(3,3)` |
| `total_energy`, `kinetic_energy`, `potential_energy` | eV/atom | energies per particle |
| `volume` | Å³ | simulation box volume |
| `density` | g/cm³ | mass density |
| `units` | | unit name of each key above |
| `internal` | internal units | raw totals: `virial`, `ke_tensor` `(3,3)`, `kinetic_energy` `(3,)`, `potential_energy`, `internal_energy`, `chemical_energy`, `total_energy`, `temperature` `(3,)`, `kinetic_momentum`, `mass`, `volume` |

The state is updated every `simulation_thermostate_screen_frequency` iterations (and at the first iteration): read after the run, it is the state of the last logged iteration.

## Species and molecules

```python
for s in xs.read_species(ctx):
    print(s["type"], s["name"], s["mass"], s["z"], s["charge"])
```

`read_species` returns one dictionary per particle type:
- `type`, `name`, `mass` (Da), `charge` (e), `z`;
- `molecule_name` and `ff_name`;
- for rigid molecules, also `rigid_atoms` (each with `name`, `type` and `position`) and `inertia`.

`read_molecules` returns `{"molecules": [...], "bridge_molecules": [...]}` for flexible molecules. Each molecule has:
- `name`;
- `atom_types`;
- `bonds`, `angles`, `torsions`, `impropers`: integer arrays of atom indices with 2, 3, 4 and 4 columns.

## Particle fields

Particle data is distributed over the cells of the grid. To get it as arrays, add the `extract_particle_fields` operator to the graph. Then read it with `particles()`:

```python
ctx = xs.init(xs.command_line("my_input.msp", overrides={
    "simulation_epilog": [{"extract_particle_fields": {"fields": ["rx", "ry", "rz", "vx", "vy", "vz", "virial"]}}],
}))
xs.run(ctx)
p = xs.particles(ctx)
positions = np.stack([p["rx"], p["ry"], p["rz"]], axis=1)    # (N, 3)
```

`extract_particle_fields` takes these parameters:

| Parameter | Default | Description |
|---|---|---|
| `fields` | `[]` | fields to copy; empty copies every field of the grid |
| `include_ghosts` | `false` | also copy ghost particles |
| `gather` | `false` | with several MPI processes, collect the particles of all processes on rank 0 (other ranks get empty arrays); otherwise each process copies its own particles |

The result is a dictionary `{field name: numpy array}`:
- every array keeps the field's native type (`id` is `uint64`, `type` is `uint8`, positions are `float64`);
- all arrays list the particles in the same order;
- `id` is always included.

Vector and tensor fields keep their structure:

| Field type | Example fields | Array shape |
|---|---|---|
| scalar | `rx`, `vx`, `fx`, `ep`, `charge`, `id`, `type` | `(N,)` |
| vector | `angmom`, `couple` | `(N, 3)` |
| tensor | `virial` | `(N, 3, 3)` |
| quaternion | `orient` (w, x, y, z) | `(N, 4)` |
| fixed-size array | `cmol` | `(N, 4)` |

The available fields depend on the [grid flavor](../User/E_Grids/flavors.md): `virial` exists in `grid_flavor_full`, `orient`/`angmom`/`couple` in `grid_flavor_rigidmol`. An unknown field name raises an error that lists the available ones.

Where to place the operator:
- in `simulation_epilog`, it copies the final state;
- in a hook called periodically, for example in place of `write_snapshot` (called every `simulation_snapshot_frequency` iterations), it keeps the last copy.

## Choosing among several operators

Some operators appear several times in the graph. For example, the thermodynamic state is computed both in the first iteration and in the time loop.

The functions above return the value of the last one in graph order, which is the most recently updated. Pass `node=` with an operator name or path to choose a specific one:

```python
xs.read_thermo(ctx, node="exaStamp_simulation.first_iteration.simulation_thermodynamic_state")
```

## Other slots

Any slot value can be read through the operator holding it:

```python
node = ctx.node("exaStamp_simulation.first_iteration.simulation_thermodynamic_state")
node.slot_values(typed=True)                 # {slot name: value}, '<?>' for types without text form
node.slot_as_array("thermodynamic_state")    # Python object for registered types, else None
```

See [Simulation graph](graph.md) for how to locate operators.
