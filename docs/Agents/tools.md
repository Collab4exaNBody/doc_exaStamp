---
icon: material/tools
---

# Tools

## Tool list

| Tool | Purpose | Changes files |
|---|---|---|
| `get_workflow()` | the recommended sequence of calls and the input-file rules | |
| `list_capabilities()` | potentials (with example counts and whether `build_input` handles them), numerical schemes, lattice structures, snapshot writers, grid flavors | |
| `describe_block(name)` | curated schema of a block (types, unit dimensions, defaults, allowed values, required keys, verified snippet, doc link) plus the operator's real parameters and documentation | |
| `search_operators(query)` | registered operators whose name or documentation contains every word | |
| `search_examples(query, tags, limit)` | shipped examples, ranked; `tags` filters on exact values (e.g. `["verlet_nhnpt"]`) | |
| `get_example(path)` | full text of an example and the files next to it | |
| `search_docs(query)` / `get_doc(page)` | sections of this documentation, each with the outline of its page; whole pages (needs `--doc-dir`) | |
| `list_potential_files(operator, element)` | installed potential files, with elements and cutoff for EAM alloy files | |
| `build_input(spec, validate)` | simulation description → commented input, notes, validation report | |
| `validate_input(yaml, level, steps)` | `static`, `build` or `smoke` validation (see [Validation](validation.md)) | |
| `write_input(path, yaml, force)` | validate, then save in the workspace; refused while errors remain unless `force` | yes |
| `run_input(path, nprocs, omp_threads, max_iteration)` | run an input of the workspace in the background, log in `<path>.log` | yes |
| `job_status(job_id, tail)` / `stop_job(job_id)` | state, exit code and end of the log of a run / stop it | |
| `index_examples()` | build every example once and cache which ones work (about a minute) | cache only |

Tool results are JSON. Expected failures (an unknown block name, a path outside the workspace) come back as tool errors with an explanation, e.g. `unknown block or operator 'langevin_thermostatt'; did you mean langevin_thermostat, ...?`.

The server also provides the resources `exastamp://workflow` and `exastamp://block/{name}`, and the prompt `build_exastamp_input(request)`, which wraps a request in the workflow.

## The simulation description

`build_input` takes a `SimulationSpec`. Quantities are strings with units, e.g. `"3.3 ang"`, `"300 K"`, `"1.0e-3 ps"`. The JSON schema is published with the tool, so the model sees every field and its description.

| Field | Content | Default |
|---|---|---|
| `title` | first comment line of the file | |
| `species` | list of `{name, mass, z, charge}`; use chemical symbols (they must match the elements of an EAM file) | `mass` and `z` from the periodic table, `charge` 0 e- |
| `system` | `{kind: lattice, structure, lattice_parameter, repeats, types, periodic}` or `{kind: xyz_file, filename, periodic}` | `types`: the first species everywhere; fully periodic |
| `potential` | `{kind: eam_alloy, file, rcut}` or `{kind: lj, epsilon, sigma, rcut}` | EAM `rcut`: the file's cutoff |
| `ensemble` | `{kind: nve \| langevin \| berendsen, temperature \| temperature_start + temperature_stop, gamma, tau}` | `nve`, `gamma` 0.1 ps^-1, `tau` 0.1 ps |
| `initial_temperature` | Maxwell-Boltzmann velocities (lattice systems) | the ensemble's temperature, none for NVE |
| `timestep`, `steps` | time step and number of steps | 1.0e-3 ps, 1000 |
| `outputs` | `{thermo_every, snapshot: none \| xyz \| paraview \| lammps_data, snapshot_every, restart_every}` | thermo every 10 steps, no snapshots or restarts |
| `rcut_inc` | neighbor list skin | 1.0 ang |
| `grid_flavor` | `grid_flavor_full`, `grid_flavor_multimat` or `grid_flavor_minimal` | `multimat` with several species, else the default |
| `extra` | raw YAML appended to the input | |

What `build_input` derives:

- **Domain:** box = `repeats` × lattice parameter; `cell_size` is the common divisor of the box edges closest to `rcut + rcut_inc`, so that `grid_dims` × `cell_size` equals `bounds` exactly. When the edges have no common divisor (2BCT, HCP, unequal repeats), cubic grid cells are stretched to the box with a diagonal `xform`.
- **Lattice:** one type per atom of the unit cell, each a declared species, and a shift of 0.001 lattice parameter.
- **Setup order:** `domain`, `init_rcb_grid`, `lattice`, `init_temperature_new`.
- **Integrator:** `numerical_scheme` and the matching thermostat block.
- **Checks before writing:** species against the EAM file's elements, `rcut` against the file's cutoff, the number of lattice types. Errors come back as `{"ok": false, "error": "..."}` with what to change.

## Validation issues

`validate_input`, `build_input` and `write_input` return a report:

```json
{
  "ok": false,
  "stage_reached": "static",
  "issues": [
    {"stage": "static", "level": "error", "path": "langevin_thermostat.Tstrat",
     "message": "unknown parameter 'Tstrat'", "suggestion": "Tstart",
     "doc": "https://collab4exanbody.github.io/doc_exaStamp/Beginner/StarterPack/6_numerical_scheme"}
  ]
}
```

| Key | Meaning |
|---|---|
| `stage` | `static`, `build` or `smoke` |
| `level` | `error` (the input will not run or will run wrong), `warning`, `info` |
| `path` | where: a top-level block, `setup_system[i].operator`, then parameter names |
| `message` / `suggestion` | what is wrong, and a fix when one is known |
| `doc` | documentation page of the block |

After a successful smoke run, the report also has `thermo_after_smoke` (particle count, energies per atom, temperature, pressure, volume, density) and `elapsed_s`. After a failed build or run, `log_tail` holds the end of the `exaStamp` log.
