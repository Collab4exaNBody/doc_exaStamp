# **Polymerisation**

Chains grow from seed atoms during the simulation : every `time_freq`, each chain end (seed) bonds to the nearest free
monomer end (acceptor), and the system then goes through a sequence of relaxation phases. Bonds, angles, torsions and
intramolecular pairs follow the new bonds. The protocol is the one of Stamp4.

## **Reactivity of atoms**

Each atom has a polymerisation state, read from the `Reactivite` section of an FAtomes file (`read_fatomes_mol`), or
from a molecule dump written with `polymer: true`. States, with a reactivity class from 1 to 4 (`ACCEPTEUR1`, ...,
no number means class 1) :

<div class="center-table" markdown>

| State | Meaning |
| :---- | :------ |
| `INERTE` | not reactive |
| `ACCEPTEUR` | free monomer end, can receive a bond |
| `DONNEUR` | other end of a free monomer : becomes a seed when its monomer is bonded |
| `GRAINE` | chain end (seed), looks for an acceptor |
| `ANCIENNEGRAINE`, `ANCIENALIBRE` | seed and acceptor bonded at the current polymerisation step |
| `ANCIEND`, `ANCIENA` | seed and acceptor bonded at a previous step |

</div>

The monomer of an atom is its molecule in the input file : it stays the same when molecules merge into chains.

## **Polymerisation step**

A seed bonds to the nearest free acceptor of the same class in another molecule, among the atoms of its process and
ghost atoms. When several seeds choose the same acceptor (or acceptors of the same monomer), the seed with the lowest
atom id keeps it. The bond is added to the connectivity, the acceptor monomer joins the seed molecule, and its donor
becomes the new seed. Then :

<div class="center-table" markdown>

| Phase | Until | Description |
| :---- | :---- | :---------- |
| 1 | links short enough | approach : monomers move as rigid bodies, monomers of the new seeds frozen, clock and physical time frozen. Angle and torsion terms of the new bonds are off. Ends when all new and old links are shorter than `max_bond_length`, or after `tmax_approach` steps if at most `frac_long_bonds` of them are too long : these links are destroyed. |
| 2 | `time_freq`/80 | free monomers of the links to destroy pushed away (force capped at `fmax`) |
| 3 | `time_freq`/40 | links destroyed, angle and torsion terms of the new bonds switched on, rigid monomers |
| 4 | convergence | steepest descent (clock and physical time frozen) until all force components are below `lim_force`, new seeds frozen |
| 5 | `time_freq`/4 | Langevin with friction multiplied by `coeff_langevin`, new seeds frozen |
| -1 | `time_freq` | Langevin |

</div>

Polymerisation stops when no free acceptor is left.

## **Input**

```{ .yaml title="Syntax" .syntax-block }
includes:
  - config_molecule.msp
  - config_polymerisation.msp

setup_system:
  - domain: { cell_size: 5.0 ang, periodic: [ true, true, true ], expandable: false }
  - read_fatomes_mol: { filename: "FAtomes_pb_condensed", stampinput: "DONNEES_pb_condensed" }

polymerisation_init:
  time_freq: 1. ps
  gamma: 1. ps                # Langevin damping time
  coeff_langevin: 100.
  max_bond_length: 3.3 ang
  tmax_approach: 12000
  frac_long_bonds: 0.5
  fmax: 5.0e-8 J/m
  lim_force: 1.0e-7 J/m
  destroy_search_radius: 9. ang

langevin_thermostat: { T: 413. K, seed: 2026 }

numerical_scheme: verlet_polymerisation
```

<div class="center-table" markdown>

| Parameter | Default | Description |
| :-------- | :-----: | :---------- |
| `time_freq` | required | time between two polymerisation steps |
| `time_start`, `time_end` | 0, none | no polymerisation step outside this interval |
| `gamma` | required | Langevin damping time (as in `langevin_thermostat`) |
| `coeff_langevin` | 1 | friction factor of phase 5 |
| `max_bond_length` | required | longest new or old link at the end of the approach |
| `tmax_approach` | 10000 | approach steps before long links may be destroyed |
| `frac_long_bonds` | 0 | largest fraction of long links that may be destroyed |
| `fmax` | required | cap of the force pushing away the monomers of destroyed links |
| `lim_force` | required | convergence of the minimisation (largest force component) |
| `conv_force_max` | none | force components are clipped to this value in the minimisation |
| `destroy_search_radius` | required | free monomers closer than this to a long old link have their link destroyed |
| `state_file` | none | polymerisation state to restart from |

</div>

`polymer_state_stats` prints the number of atoms in each state, of monomers and of molecules
(`link_lengths: true` : lengths of the bonds created by polymerisation).

!!! note "Restart"

    Restarts written with `config_polymerisation.msp` hold the state of each atom, and the protocol state is written
    next to them (`<restart>.poly`). Restart with :

    ```yaml
    setup_system:
      - read_dump_molecule: { filename: "molecule_000005000.MpiIO", polymer: true }
    polymerisation_init:
      state_file: "molecule_000005000.MpiIO.poly"
      # same parameters as the original run
    ```

!!! warning

    Atoms of a monomer and of the bonded terms of a new bond must be present on each process (atoms or ghosts) : a
    monomer must be smaller than the ghost layer. The force field must define the terms of the bonds created by
    polymerisation (for polybutadiene : CT-CT bond, angles and torsions).
