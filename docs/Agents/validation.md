---
icon: material/check-decagram-outline
---

# Validation

`validate_input(yaml, level="smoke")` runs three layers, cheapest first. A layer runs only when the previous one found no error. Relative file names (potential files, XYZ inputs, included files) are looked up in the workspace, then in the install's data directories.

| Layer | Time | Runs `exaStamp` | Catches |
|---|---|---|---|
| `static` | milliseconds | no | parameter names, units, values, file names, consistency between blocks |
| `build` | about a second | builds the operator graph, in strict mode | operators missing from this build, parameter types, everything the static rules do not know |
| `smoke` | a few seconds | builds and runs 2 time steps, outputs disabled | set-up errors at run time, unstable or wrong systems |

## Static checks

- **YAML:** syntax; tab characters are accepted with a warning, as `exaStamp` accepts them. `includes:` files are merged the way `exaStamp` merges them before checking.
- **Names:** unknown operators in `setup_system` (and in inline batches), unknown parameters of an operator, with the closest valid name. Structural keys (`rebind`, `condition`, `body`…) are allowed everywhere. An unknown `global` key is a warning: it defines a new global variable.
- **Values:** quantities must have a known unit of the right dimension (`5 ps` is not a length; `g/mol` and `kcal/mol` are accepted for masses and energies); a bare number for a dimensioned parameter is a warning, since it is read in internal units. Integers, booleans, `[i, j, k]` triplets and allowed values (`numerical_scheme`, `grid_flavor`, `write_snapshot`, lattice `structure`…) are checked. Missing required parameters are errors.
- **Domain:** along each axis, `bounds` must equal `grid_dims` × `cell_size` exactly; an expandable, fully periodic domain is flagged.
- **Lattice:** the number of `types` must match the structure (SC 1, BCC 2, FCC/HCP/2BCT 4, diamond and graphite 8), each type must be a declared species, `init_rcb_grid` must come between `domain` and `lattice`, and along periodic axes the box should be a whole number of lattice cells.
- **Potential files:** an EAM alloy file must exist in the workspace or the data directories, and every species must be one of its elements.
- **Thermostats:** `verlet_lnvt` and `verlet_bnvt` need their `langevin_thermostat` or `berendsen_thermostat` block with exactly one of `T`, `Tstart`+`Tstop` or `tserie`+`Tserie`; a thermostat block whose scheme is not selected is flagged, since it has no effect.
- **Missing pieces:** no `species` block, or no `compute_force` (the default is `nop`), are warnings.

The static rules were checked against the shipped examples: they report no error on any example that builds.

## Build and smoke layers

Both run in a child process with a timeout, in a fresh directory that links the workspace files, so outputs of the check do not land among your files.

The **build** layer builds the operator graph in strict mode: an unknown parameter anywhere, including in nested batches the static rules do not walk, is an error. It also catches operators whose plugin is not part of this build.

The **smoke** layer overrides `max_iteration` to 2 steps, turns off snapshots, restarts and the thermodynamic file, runs, then reads the thermodynamic state and checks:

- every value is finite;
- the temperature has not exploded (more than 10 times the target, and 5000 K above it), a sign of overlapping atoms or a too large time step;
- for a lattice in a fully periodic box, the number of atoms matches box and lattice.

`exaStamp` fatal errors are mapped back to the block they mention.

### Duplicated atoms on box faces

When `n` × lattice parameter rounds to just below the box edge in floating point, the lattice generator places the atoms of the upper face as well as those of the lower one: a whole layer is duplicated. With `size: 3.3026 ang` and a 66.052 ang box, 17261 atoms are created instead of 16000 and the temperature explodes. A small lattice `shift` (0.001 lattice parameter) avoids it. `build_input` always adds one, and the static checks warn when the case can happen without a shift.

## Strict mode for plain runs

The checks that matter most are also in `exaStamp` itself:

- unknown units (`3.3 A`) and missing required parameters stop the run with a clear message, instead of a NaN or an abort;
- a data file that cannot be found prints the searched directories;
- unknown parameters print a warning listing the valid ones, and become errors in strict mode:

```yaml
configuration:
  debug:
    strict_slots: true
```

The server always validates in strict mode. Use it for your own runs too: a misspelled parameter then stops the run instead of being ignored.

## Limits

- `build_input` handles lattice and extended-XYZ systems, EAM alloy and Lennard-Jones potentials, NVE, Langevin and Berendsen. Other set-ups start from an example, or use the `extra` field.
- Curated schemas cover the blocks of the [Starter Pack](../Beginner/StarterPack/index.md) and the main potentials and thermostats; other operators are checked against their declared parameters only.
- Some shipped examples do not build with every install (plugin not compiled, outdated parameters). Run `exastamp-mcp --index-examples` so that `search_examples` marks them `builds: false`.
- The smoke run is sequential. Runs on several MPI processes are started with `run_input(nprocs=N)`, without a prior multi-process check.
