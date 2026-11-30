---
icon: material/import
---

# **Input**

Particles can be created in a simulation two ways: replicated from a crystal lattice (or packed via Random Sequential Addition) directly by `exaStamp`, or read from an external file. See [Domain & Regions](../D_DomainRegions/domain/alternative.md#built-in-particles-creators) for how each of these interacts with the `domain` definition.

## **Built-in particle creation**

### `lattice` and `bulk_lattice`

```{ .yaml title="Syntax: lattice" .syntax-block }
lattice:
  structure: <string>
  types: [<string>, ...]
  size: [<float>, <float>, <float>]
  positions: [[<float>, <float>, <float>], ...]
  shift: [<float>, <float>, <float>]
  deterministic_noise: <bool>
```

```{ .yaml title="Syntax: bulk_lattice" .syntax-block }
bulk_lattice:
  structure: <string>
  types: [<string>, ...]
  size: [<float>, <float>, <float>]
  positions: [[<float>, <float>, <float>], ...]
  shift: [<float>, <float>, <float>]
  deterministic_noise: <bool>
  repeat: [<int>, <int>, <int>]
```

```{ .yaml title="Parameters" .params-block }
structure:            string, required           # Crystal structure: SC, BCC, FCC, 2BCT, HCP, h-DIA, c-DIA, graphite, or CUSTOM.
types:                list of strings, required  # Particle type name(s) for each atom in the unit cell (count depends on structure).
size:                 Vec3d, required            # Unit cell edge lengths.
positions:            list of Vec3d, optional    # Fractional atom positions — required only for structure: CUSTOM.
shift:                Vec3d, default [0,0,0]     # Shifts all generated atomic positions.
deterministic_noise:  bool, default false        # Deterministic seed for any random noise, independent of the MPI/OpenMP decomposition.
repeat:               IJK, default [1,1,1]       # bulk_lattice only — unit-cell replications along x, y, z; also drives the derived domain size.
```

Both replicate a crystallographic unit cell into 3D space and share the parameters above. See [Domain & Regions](../D_DomainRegions/domain/alternative.md#built-in-particles-creators) for the key difference between the two: `lattice` needs a pre-defined `domain` and a preceding `init_rcb_grid`, while `bulk_lattice` derives the domain from `repeat` and manages its own grid partitioning internally (and unconditionally forces full 3D periodicity).

Required `types` length per `structure`:

| `structure` | atoms per unit cell |
|---|---|
| `SC` | 1 |
| `BCC` | 2 |
| `FCC`, `2BCT`, `HCP` | 4 |
| `c-DIA`, `h-DIA`, `graphite` | 8 |
| `CUSTOM` | as given (must match `positions`) |

```yaml title="Usage example"
lattice:
  structure: BCC
  types: [ Ta, Ta ]
  size: [ 3.3 ang, 3.3 ang, 3.3 ang ]
```

#### Cutting voids

`void_mode` carves particles out of the generated lattice:

```{ .yaml title="Parameters" .params-block }
void_mode:           string, default "none"      # none, simple (a single spherical void) or porosity (randomly-placed voids to a target porosity).
void_center:         Vec3d, default [0,0,0]      # Center of the void — simple mode only.
void_radius:         float, default 0.           # Radius of the void — simple mode only.
void_porosity:       float, default 0.           # Target porosity fraction — porosity mode only.
void_mean_diameter:  float, default 0.           # Mean void diameter — porosity mode only.
```

#### Restricting where particles are placed

By default, `lattice`/`bulk_lattice` fill the entire domain. Three independent, combinable filters can restrict that — a particle is only generated where *all* of the filters that were given agree:

```{ .yaml title="Parameters" .params-block }
region:                string, optional          # Region name or boolean expression referencing `particle_regions`.
grid_cell_values:      GridCellValues, optional  # Named field built with set_cell_values/read_cell_values.
grid_cell_mask_name:   string, optional          # Field name to test.
grid_cell_mask_value:  float, optional           # Value the field must exactly equal.
user_function:         source term, optional     # Scalar source-term function (wavefront, sphere, constant).
user_threshold:        float, default 0.0        # Minimum value user_function must reach.
```

`grid_cell_values`/`grid_cell_mask_name`/`grid_cell_mask_value` restrict to grid (sub)cells whose named field — built with `set_cell_values` or `read_cell_values` — is exactly equal to `grid_cell_mask_value`.

```yaml title="Usage example"
particle_regions:
  - HALFSPACE:
      quadric: { shape: { plane: [ 1, 0, 0, 0 ] } }

lattice:
  structure: BCC
  types: [ Ta, Ta ]
  size: [ 3.3 ang, 3.3 ang, 3.3 ang ]
  region: HALFSPACE
  grid_cell_mask_name: POROSITY_MASK
  grid_cell_mask_value: 1
```

See [Defining regions](../D_DomainRegions/regions/geometric.md) for how quadric shapes work, [Combining regions](../D_DomainRegions/regions/restricting.md#combining-regions) for `region` boolean expressions, [Grid mask defined regions](../D_DomainRegions/regions/restricting.md#grid-mask-defined-regions) for building/using a `grid_cell_mask`, and [User-defined source term](../D_DomainRegions/regions/restricting.md#user-defined-source-term) for `user_function`.

### `init_rsa`

```{ .yaml title="Syntax" .syntax-block }
init_rsa:
  bounds: [[<float>, <float>, <float>], [<float>, <float>, <float>]]
  type: <int_or_string>
  radius: <float>
  nb_particles: <int>
  rsa_species: [[<float>, <int>, <string>], ...]
  enlarge_bounds: <float>
  pbc_adjust_xform: <bool>
  seed: <int>
  verbose: <bool>
```

```{ .yaml title="Parameters" .params-block }
bounds:            AABB, optional             # Region to pack; domain is built from bounds if not already defined.
type:              int or string, optional    # Single-species particle type. Ignored if rsa_species is set.
radius:            float, optional            # Single-species particle radius. Ignored if rsa_species is set.
nb_particles:      int, optional              # Single-species exact particle count; packs as densely as possible if unset.
rsa_species:       list, optional             # Multi-species packing: [radius, nb_particles, type] entries — overrides radius/type/nb_particles.
enlarge_bounds:    float, default 0.          # Enlarges the packing region beyond bounds.
pbc_adjust_xform:  bool, default true         # Adjusts the domain's xform to identity before packing (needed for periodicity to work correctly).
seed:              int, default 0             # Seed for the RSA pseudo-random generator.
verbose:           bool, default false        # Print per-round packing diagnostics (miss rate, shot counts).
```

Packs particles via Random Sequential Addition (randomly-placed, non-overlapping spheres) rather than a crystal lattice.

```yaml title="Usage example"
init_rsa:
  bounds: [[0 ang,0 ang,0 ang],[200 ang,200 ang,200 ang]]
  rsa_species:
    - [ 0.5 ang, 100, Ta ]
    - [ 0.25 ang, 200, Cu ]
```

### `grid_insert_particles`

```{ .yaml title="Syntax" .syntax-block }
grid_insert_particles:
  particles:
    - { pos: [<float>, <float>, <float>], vel: [<float>, <float>, <float>], type: <string> }
```

```{ .yaml title="Parameters" .params-block }
pos:   Vec3d, required     # Particle position.
vel:   Vec3d, optional     # Particle velocity.
type:  string, default "0" # Particle type name.
```

Inserts an explicit, hand-written list of particles directly into the grid — useful for a handful of manually-placed particles rather than a generated system.

```yaml title="Usage example"
grid_insert_particles:
  particles:
    - { pos: [0. ang, 0. ang, 0. ang], type: Ta }
    - { pos: [5. ang, 0. ang, 0. ang], type: Ta, vel: [0.1 ang/ps, 0., 0.] }
```

## **Reading external files**

Two different needs fall under "reading files": resuming a simulation from `exaStamp`'s own binary checkpoint, and reading a system built or exported by another tool.

### Restart files (binary dumps)

`read_dump_atoms`, `read_dump_molecule`, `read_dump_rigidmol` resume a simulation from `exaStamp`'s own binary restart/dump file — for atomic systems, flexible molecules, and rigid molecules respectively. They share a common core of parameters; `mirror` uses the same string codes as [`domain`](../D_DomainRegions/domain/defining.md).

#### `read_dump_atoms`

```{ .yaml title="Syntax" .syntax-block }
read_dump_atoms:
  filename: <string>
  scale_cell_size: <float>
  periodic: [<bool>, <bool>, <bool>]
  mirror: [<string>, ...]
  expandable: <bool>
  bounds: [[<float>, <float>, <float>], [<float>, <float>, <float>]]
  shrink_to_fit: <bool>
```

```{ .yaml title="Parameters" .params-block }
filename:         string, required          # Path to the restart file.
timestep:         int, output               # Overwritten with the iteration number stored in the file.
physical_time:    float, output             # Overwritten with the physical time stored in the file.
scale_cell_size:  float, optional           # Rescales the cell size stored in the file by this factor.
periodic:         3 booleans, optional      # Overrides the domain's periodicity stored in the file.
mirror:           list of strings, optional # Overrides the domain's mirror flags stored in the file (same codes as `domain`).
expandable:       bool, optional            # Overrides the domain's expandability stored in the file.
bounds:           AABB, optional            # Overrides the domain's bounds, filtering out particles that fall outside the new bounds.
shrink_to_fit:    bool, optional            # If true (and bounds was given), shrinks the domain's grid to the minimum size enclosing the new bounds.
```

Resumes an atomic-system simulation. This is the minimal variant — a `species` block declared earlier is optional (falls back to whatever the file itself provides).

```yaml title="Usage example"
read_dump_atoms:
  filename: "checkpoint_000100.dump"
```

#### `read_dump_molecule`

```{ .yaml title="Syntax" .syntax-block }
read_dump_molecule:
  filename: <string>
  scale_cell_size: <float>
  periodic: [<bool>, <bool>, <bool>]
  mirror: [<string>, ...]
  expandable: <bool>
  bounds: [[<float>, <float>, <float>], [<float>, <float>, <float>]]
  shrink_to_fit: <bool>
```

```{ .yaml title="Parameters" .params-block }
filename:         string, required          # Path to the restart file.
species:          required                  # Must already be declared (via `species`/`particle_types`) — unlike read_dump_atoms, this is mandatory here.
scale_cell_size:  float, optional           # Rescales the cell size stored in the file by this factor.
periodic:         3 booleans, optional      # Overrides the domain's periodicity stored in the file.
mirror:           list of strings, optional # Overrides the domain's mirror flags stored in the file (same codes as `domain`).
expandable:       bool, optional            # Overrides the domain's expandability stored in the file.
bounds:           AABB, optional            # Overrides the domain's bounds, filtering out particles that fall outside the new bounds.
shrink_to_fit:    bool, optional            # If true (and bounds was given), shrinks the domain's grid to the minimum size enclosing the new bounds.
```

Resumes a flexible-molecule simulation. It additionally restores every intramolecular force-field parameter from the dump file's own header — `potentials_for_bonds`, `potentials_for_angles`, `potentials_for_torsions`, `potentials_for_impropers`, `potentials_for_pairs`, `mol_pair_weights`, and the `molecules` topology itself — see [Bonding Potentials](../G_ForceFields/Intramolecular/index.md).

```yaml title="Usage example"
read_dump_molecule:
  filename: "checkpoint_000100.dump"
```

#### `read_dump_rigidmol`

```{ .yaml title="Syntax" .syntax-block }
read_dump_rigidmol:
  filename: <string>
  scale_cell_size: <float>
  periodic: [<bool>, <bool>, <bool>]
  mirror: [<string>, ...]
  expandable: <bool>
  bounds: [[<float>, <float>, <float>], [<float>, <float>, <float>]]
  shrink_to_fit: <bool>
```

```{ .yaml title="Parameters" .params-block }
filename:         string, required          # Path to the restart file.
species:          required                  # Must already be declared, same as read_dump_molecule.
scale_cell_size:  float, optional           # Rescales the cell size stored in the file by this factor.
periodic:         3 booleans, optional      # Overrides the domain's periodicity stored in the file.
mirror:           list of strings, optional # Overrides the domain's mirror flags stored in the file (same codes as `domain`).
expandable:       bool, optional            # Overrides the domain's expandability stored in the file.
bounds:           AABB, optional            # Overrides the domain's bounds, filtering out particles that fall outside the new bounds.
shrink_to_fit:    bool, optional            # If true (and bounds was given), shrinks the domain's grid to the minimum size enclosing the new bounds.
```

Resumes a rigid-molecule simulation. Rigid-body orientation and angular momentum are restored as ordinary per-particle grid fields read straight from the file, not as separate operator parameters.

```yaml title="Usage example"
read_dump_rigidmol:
  filename: "checkpoint_000100.dump"
```

### Files generated by external tools

`read_xyz_file` and `read_xyz_file_with_xform` read a plain `.xyz` file — typically a system built or converted by an external tool (e.g. Atomsk, OVITO) rather than written by `exaStamp` itself.

#### `read_xyz_file`

```{ .yaml title="Syntax" .syntax-block }
read_xyz_file:
  file: <string>
  species: [<string>, ...]
  bounds_mode: <FILE_or_COMPUTED_or_DOMAIN>
  enlarge_bounds: <float>
  pbc_adjust_xform: <bool>
```

```{ .yaml title="Parameters" .params-block }
file:              string, required         # Path to the .xyz file.
species:           list, optional           # Species list to validate/assign particle types; auto-allocated from the file if omitted.
bounds_mode:        enum, default FILE       # FILE (bounds stored in file), COMPUTED (min/max of read positions), or DOMAIN (use domain: block's own bounds).
enlarge_bounds:    float, default 0.        # Enlarges the computed/file bounds by this amount on every side.
pbc_adjust_xform:  bool, default false      # Reset the domain's xform to identity before periodic-boundary adjustments (xform must already be identity).
```

Reads particles from a bare, non-extended `.xyz` file: a particle count line, one line consumed as the box size, then one `type x y z` row per particle.

```text title="File format"
<atom count>
<box_size_x> <box_size_y> <box_size_z>
<type_1> <x_1> <y_1> <z_1>
<type_2> <x_2> <y_2> <z_2>
...
```

```yaml title="Usage example"
read_xyz_file:
  file: input.xyz
  bounds_mode: COMPUTED
```

!!! warning "The second line is not a free comment"

    Despite what the operator's own source comment claims ("a comment, not read by the code"), the second line **is** parsed — as three numbers, `box_size_x box_size_y box_size_z` — and used as the domain bounds when `bounds_mode: FILE`. A genuinely free-text comment line here will fail to parse as three numbers. This is a real mismatch between the code's own comment and its actual behavior, not just a docs gap.

    Also note: the atom-count on line 1 is parsed but not actually enforced — the reader keeps going until end of file regardless of that number.

No unit conversion is applied to the coordinates: numbers in the file are read as-is in `exaStamp`'s internal length unit (Å). If `species` is omitted, type IDs are auto-allocated in the order each type name is first encountered.

#### `read_xyz_file_with_xform`

```{ .yaml title="Syntax" .syntax-block }
read_xyz_file_with_xform:
  filename: <string>
  species: [<string>, ...]
  bounds_mode: <FILE_or_COMPUTED_or_DOMAIN>
  read_velocities: <bool>
```

```{ .yaml title="Parameters" .params-block }
filename:         string, required     # Path to the .xyz file.
species:          list, optional       # Species list to validate/assign particle types.
bounds_mode:      enum, default FILE   # See note below — behaves like `read_xyz_file` for DOMAIN, but FILE and COMPUTED are the same thing here.
read_velocities:  bool, default false  # Also read per-particle velocities from the file — requires velocity columns to be declared (see Properties= below).
```

Reads the **extended XYZ** format (OVITO/ASE-compatible) instead of the bare format above — the same particle data, but with the simulation cell and column layout described in the file itself rather than assumed:

```text title="File format"
<atom count>
Lattice="a1x a1y a1z b1x b1y b1z c1x c1y c1z" Properties=species:S:1:pos:R:3[:velo:R:3]
<type_1> <x_1> <y_1> <z_1> [<vx_1> <vy_1> <vz_1>]
...
```

`Lattice="..."` (a quoted, row-major 3×3 cell matrix) is **mandatory** — the operator aborts if it's missing. `Properties=...` is optional: if it isn't given, the reader falls back to a plain `species x y z` column layout (this is in fact what every real `.xyz`/regression file in the repo relies on — none of them actually specify `Properties=`). `read_velocities: true` requires a `:velo:R:3` entry in `Properties=`; without one, the operator aborts rather than silently skipping velocities.

```text title="Real example (exaStamp/data/regression_new/mliaps/pod/Ta_disturbed.xyz)"
16000
Lattice="6.600000000000e+01 0.000000000000e+00 0.000000000000e+00 0.000000000000e+00 6.600000000000e+01 0.000000000000e+00 0.000000000000e+00 0.000000000000e+00 6.600000000000e+01"
Ta        3.3832764081e+00  3.2242631539e+00  3.2969133505e+00
...
```

```yaml title="Usage example"
read_xyz_file_with_xform:
  filename: "input_Ta.xyz"
  read_velocities: true
```

!!! note "`bounds_mode` behaves slightly differently here than in `read_xyz_file`"

    `FILE` uses the box edge lengths derived from `Lattice=`'s row vectors, same as you'd expect. `COMPUTED`, however, does **not** compute a separate bounding box from the particle positions actually read (unlike `read_xyz_file`) — internally it reuses the exact same `Lattice=`-derived bounds as `FILE`, so the two modes are equivalent for this operator. `DOMAIN` still means "ignore the file, keep the `domain:` block's own bounds," as elsewhere.

!!! warning "`enlarge_bounds` / `pbc_adjust_xform` don't exist on this operator"

    Unlike `read_xyz_file`, `read_xyz_file_with_xform` has no `enlarge_bounds` or `pbc_adjust_xform` slot at all — despite a couple of the repo's own regression files (e.g. `mliaps/pace/NH_pace.msp`) passing `pbc_adjust_xform: true` to it. Unknown YAML keys are silently ignored by the underlying operator framework rather than raising an error, so that key currently has no effect wherever it's used with this operator.

`read_xyz_file_with_xform` is also registered under the alias `read_extended_xyz_file` — same class, same slots, same behavior, just a second name (not currently used by any real config in the repo, but valid to use).

### Fast atom readers

`read_extxyz`, `read_lammps_data`, `read_lammps_dump` and `read_hdf5` read the first frame of an atomic system written in a common exchange format. They share one reading engine and one set of parameters, and differ from the readers above in a few ways:

- **Compressed files** (`.gz`, `.bz2`, `.xz`) are read directly, without a temporary file. The compression is detected from the file content, not from its extension. Each codec must be available at build time (see [Atom file readers](../../BuildInstall/cmake_installation.md#atom-file-readers)). `zstd` files are recognized but not supported yet: the reader stops with an error.
- **Any cell**: orthogonal and triclinic cells are supported. The file cell is the physical system and is never changed: the `domain` block only chooses how it is represented (cell size, periodicity, expandability), and the domain `xform` is always fitted to the file cell.
- **Atom ids** come from the file when it has an id column (`remap_atom: false`, ids `1..N` become `0..N-1`), otherwise from the order of the atoms in the file.
- **Extra per-atom columns** can be stored as generic fields (`fields`, see [below](#generic-fields)).
- **Speed**: the text formats are read by rank 0 and inserted into the grid in one pass (one resize per cell). `read_hdf5` can read in parallel on every rank with MPI-IO.

Lines of the text formats are limited to 64 KiB. Only positions, types, ids and velocities go to the grid. Masses and charges always come from the [`species`](species.md) definitions, whatever the file contains. Numbers are read as-is, in `exaStamp`'s internal units (Å for positions, Å/ps for velocities): no unit conversion is applied.

Like the other readers, they are used inside `setup_system`, after a `domain` block giving at least the cell size and the periodicity:

```yaml title="Usage example"
setup_system:
  - domain:
      cell_size: 6.6 ang
      periodic: [ true, true, true ]
      expandable: false
  - read_lammps_data:
      file: system.lmp.gz
```

#### Common parameters

```{ .yaml title="Parameters" .params-block }
file:             string, required          # Input file. .gz/.bz2/.xz compression is detected from the content.
read_velocities:  bool, default true        # false: velocities in the file are not parsed, every velocity is set to zero.
remap_atom:       bool, default false       # true: particle ids follow the order in the file. false: id = file id - 1.
bounds_mode:      enum, default COMPUTED    # Leave the default: FILE and COMPUTED both use the file cell. DOMAIN keeps the grid size of the domain block.
species:          optional                  # Declared species. Used to map the file types, see below.
```

**Types**: a numeric type `t` in the file becomes the species of index `t-1`, in the order of the `species` block. When the file gives a type *name* (an element column, a species symbol, a type label), it is matched to the species names instead, and the reader stops if a name matches no species.

**Periodicity**: the periodic flags of the `domain` block are always used. When the file states its own periodicity (extended XYZ `pbc=`, dump `BOX BOUNDS` flags, HDF5 `pbc`), a warning is printed if it differs from the domain.

**Errors**: a malformed file, an atom type out of range, an atom outside the domain on a non-periodic axis or a missing selected field stop the run on every MPI rank, with the file name and the line number when there is one.

At the end of the read, the operator prints a summary (number of atoms, read and grid insertion times, domain bounds, xform, grid dimensions, generic fields created) that is useful to check that the domain was built as intended.

#### `read_extxyz`

```{ .yaml title="Syntax" .syntax-block }
read_extxyz:
  file: <string>
  fields: [<string>, ...]
  read_velocities: <bool>
  remap_atom: <bool>
```

```{ .yaml title="Parameters" .params-block }
fields:   list of strings, default []   # Other per-atom properties to store as generic fields. "*" = all of them.
```

Reads the first frame of an **extended XYZ** file. `Lattice="..."` (the cell) is required. `Properties=` gives the column layout: `pos` for the positions, `species`, `type` or `Z` for the types, `velo` for the velocities and `id` for the atom ids. A `species` block is required: species symbols (or the element of `Z`) are matched to the species names, while a numeric `type` column follows the `t → t-1` rule.

```text title="File format"
<atom count>
Lattice="ax ay az bx by bz cx cy cz" pbc="T T T" Properties=species:S:1:pos:R:3:velo:R:3:energy:R:1
Ta 26.387206 0.025572 26.388695 -0.368630 -1.088121 -0.249563 -8.103715
...
```

```yaml title="Usage example"
read_extxyz:
  file: Ta_bcc.xyz
  fields: [ energy ]
```

!!! note "`read_extxyz` or `read_xyz_file_with_xform`?"

    Both read extended XYZ. `read_extxyz` also reads compressed files, `id`, `type` and `Z` columns and extra properties (`fields`), and reads velocities by default. `read_xyz_file_with_xform` remains available for existing input decks.

#### `read_lammps_data`

```{ .yaml title="Syntax" .syntax-block }
read_lammps_data:
  file: <string>
  atom_style: <string>
  read_velocities: <bool>
  remap_atom: <bool>
```

```{ .yaml title="Parameters" .params-block }
atom_style:  string, default ""   # Atom style, only needed when the file has no "# <style>" comment after the Atoms keyword.
```

Reads a **data file**: header (atom and type counts, box bounds, optional `xy xz yz` tilt factors for a triclinic box), `Masses`, `Atoms` and optional `Velocities` sections. The column layout of `Atoms` follows the atom style written as a comment after the keyword (`Atoms # atomic`, `Atoms # full`, ...); without that comment, `atom_style` gives it, otherwise `atomic` or `full` is guessed from the number of columns. Image flags at the end of the atom lines are accepted. Only id, type, positions and velocities are read: other columns (charges, molecule ids, ...) are skipped.

A type label, written as a comment in the `Masses` section (`1 180.95 # Ta`) or given in an `Atom Type Labels` section, is matched to the species names when a `species` block is declared. The `species` block is optional here: without it, type `t` is species `t-1`.

```text title="File format"
Ta BCC, 1024 atoms

1024 atoms
1 atom types

0.0 26.4000 xlo xhi
0.0 26.4000 ylo yhi
0.0 26.4000 zlo zhi

Masses

1 180.95 # Ta

Atoms # atomic

1 1 26.387206 0.025572 26.388695
...

Velocities

1 -0.368630 -1.088121 -0.249563
...
```

```yaml title="Usage example"
read_lammps_data:
  file: Ta_bcc.lmp.gz
```

#### `read_lammps_dump`

```{ .yaml title="Syntax" .syntax-block }
read_lammps_dump:
  file: <string>
  fields: [<string>, ...]
  read_velocities: <bool>
  remap_atom: <bool>
```

```{ .yaml title="Parameters" .params-block }
fields:   list of strings, default []   # Other per-atom columns to store as scalar generic fields. "*" = all of them.
```

Reads the **first frame** of a text dump file. `ITEM: BOX BOUNDS` gives the cell (orthogonal or triclinic) and `ITEM: ATOMS` the column names. A `species` block is required, since a dump does not state the number of types: the `type` column follows the `t → t-1` rule, otherwise an `element` column is matched to the species names.

Positions are taken from the first complete family of columns among `x y z`, `xs ys zs` (scaled, converted to real coordinates), `xu yu zu` (unwrapped, wrapped back into the box) and `xsu ysu zsu`. Velocities come from `vx vy vz`.

```text title="File format"
ITEM: TIMESTEP
0
ITEM: NUMBER OF ATOMS
1024
ITEM: BOX BOUNDS pp pp pp
0.0 26.4000
0.0 26.4000
0.0 26.4000
ITEM: ATOMS id type x y z vx vy vz c_pe
1 1 26.387206 0.025572 26.388695 -0.368630 -1.088121 -0.249563 -8.1000
...
```

```yaml title="Usage example"
read_lammps_dump:
  file: Ta_bcc.dump
  fields: [ c_pe ]
```

#### `read_hdf5`

```{ .yaml title="Syntax" .syntax-block }
read_hdf5:
  file: <string>
  schema:
    positions: <path_or_[x, y, z]>
    velocities: <path_or_[x, y, z]>
    ids: <path>
    types: <path>
    cell: <path>
    origin: <path>
    pbc: <path>
    fields: { <name>: <path>, ... }
  mpio: <bool>
  read_velocities: <bool>
  remap_atom: <bool>
```

```{ .yaml title="Parameters" .params-block }
schema:       map, required       # Location of each quantity in the file, see below.
mpio:         bool, default true  # Every rank reads its share of the atoms with MPI-IO (parallel HDF5 only).
stream_sink:  bool, default false # Debug / benchmark: read on rank 0 through the text-reader path.
```

```{ .yaml title="Schema keys" .params-block }
positions:   required   # One (N,3) dataset, or a list of three (N) datasets [x, y, z].
velocities:  optional   # Same forms as positions. Read when read_velocities is true.
ids:         optional   # (N) integers in 1..N. Required unless remap_atom: true (atoms are then numbered in row order).
types:       optional   # (N) integers, type t is species t-1. Without it, every atom has type 1.
cell:        required   # 3x3 matrix (rows = cell vectors a, b, c) or (3) diagonal.
origin:      optional   # (3) cell origin.
pbc:         optional   # (3) integers, compared with the domain periodicity (warning if different).
fields:      optional   # { name: path } per-atom datasets (N) or (N,k), stored as generic fields.
```

Reads atoms from an **HDF5** file whose layout is described by `schema`: each key gives the path of a dataset in the file. `cell`, `origin` and `pbc` can also be attributes, written `object@name` (e.g. `/box@h` is the attribute `h` of the object `/box`). Every per-atom dataset has `N` rows. Atom ids are checked: they must lie in `1..N` and be unique.

With a parallel HDF5 library and `mpio: true`, every MPI rank reads its own slab of rows and inserts the atoms into its own grid; the load balancing that follows in `setup_system` then sends the atoms to their owners, as after any read. Otherwise, rank 0 reads the whole file (with a warning when several ranks run with a serial HDF5 library).

```yaml title="Usage example"
read_hdf5:
  file: Ta_bcc.h5
  schema:
    positions: /atoms/pos
    velocities: /atoms/vel
    ids: /atoms/id
    types: /atoms/type
    cell: /box@h
    origin: /box/origin
    pbc: /box@pbc
    fields: { force: /atoms/force }
```

`read_hdf5` is only available when `exaStamp` is built with HDF5 (see [Atom file readers](../../BuildInstall/cmake_installation.md#atom-file-readers)); otherwise the operator stops with an error message.

#### Generic fields

`read_extxyz`, `read_lammps_dump` and `read_hdf5` can store per-atom quantities that have no slot in the grid (per-atom energies, forces or stresses computed by another code, labels, ...) as generic fields. The field takes the name of the column, and its kind follows the number of components:

| components | generic field |
|---|---|
| 1 | scalar |
| 3 | `Vec3` |
| 9 | `Mat3` (row major) |
| other `k` | `k` scalars `name_0` … `name_{k-1}` |

Integer and logical values are stored as doubles. Columns that are not selected are skipped without being parsed, so selecting nothing (the default) costs nothing. A name must be at most 15 characters long and must not be the name of a grid field (`id`, `type`, `vx`, `position`, `velocity`, `force`, ...): the reader stops if such a column is selected by name, and skips it with a message if it comes from `"*"`. A selected name that is not in the file also stops the reader.

!!! warning "Generic fields are only valid right after reading"

    Generic fields can be exchanged with ghost particles, but they are **not moved with the particles**. Load balancing, migration between MPI ranks and the rebuild of the ghost layers move the atoms of the grid without moving the generic field values. After the first of these steps, the values no longer match the atoms. Use fields read from a file within `setup_system`, right after the reader (for instance read → project on a grid → write), not during the time integration.

    `ghost_update_opt` copies the generic fields of owner particles to their ghosts, and `update_opt_from_ghost` adds the ghost values back into their owners. The `opt_fields` list of regular expressions selects the fields. These operators only exchange values that are valid on the owners, so they cannot repair a field read from a file after the particles have moved. A quantity needed during the run must be recomputed from the grid fields, and then exchanged:

    ```yaml
    - ghost_update_opt: { opt_fields: [ "my_field" ] }
    ```

### Flexible molecules

Inputs for flexible molecules include `config_molecule.msp`, which sets the molecule-specific neighbor lists, force
operators and restart files, and provides `replicate_molecule_domain` (see below). For the choice of the grid cell size, see
[Choosing `cell_size`](../D_DomainRegions/domain/defining.md#choosing-cell_size).

#### `read_fatomes_mol`

```yaml
read_fatomes_mol:
  filename: required     # FAtomes file : species, force field, cell, positions, velocities, bonds, pair weights.
  stampinput: optional   # DONNEES file : reaction field and long range correction settings.
```

Reads a complete flexible-molecule system, force field included. Positions outside the cell are wrapped along
periodic axes. Molecules are numbered from the bonds (`idmol` field, see `molecule_numbering`).

#### `read_xyz_molecules`

```yaml
read_xyz_molecules:
  filename: required       # system file, format below.
  molecule_name: optional  # molecule type of all atoms, instead of the first column of the file.
```

Reads atoms and bonds, without force field: give it with
[`molecule_force_field`](../G_ForceFields/Intramolecular/index.md) after the reader. Species must be declared. The file
holds the number of atoms, the cell matrix (9 values, row major, the cell vectors are the columns), then one line
per atom:

```
<molecule type> <species> <molecule id> <atom id> <x> <y> <z> <b1> <b2> <b3> <b4> <b5> <charge>
```

`b1` to `b5` are the ids of bonded atoms (`-1` for none, 4 bonds at most) and positions are in Å. The molecule id
column is not used: molecules are numbered from the bonds. `scripts/python/fatomes_to_yaml.py --xyz` writes a system
read from an FAtomes file in this format, with its force field.

#### Flexible molecule tools

- `replicate_molecule_domain` (defined in `config_molecule.msp`): replicates the system read in `setup_system`,
  `replicate_domain_cmol: { repeat: [ 2, 2, 1 ] }` setting the number of copies. Molecules are unfolded first (a bond
  crossing a periodic boundary would otherwise join two atoms of the same copy), and renumbered after.
- `molecule_numbering`: sets `idmol` to the molecule index, `0 <= idmol <` number of molecules, molecules (groups of
  bonded atoms, across MPI processes) being numbered in increasing order of their smallest atom id. Readers already
  number molecules; use it after a replication done by hand, or after reading an older dump.
- `molecule_unfold`: moves bonded atoms to their periodic images closest to each other, so that each molecule is
  whole. With `continuous: true` (default) each molecule is placed at the image closest to its previous unfolding
  (kept in restart files), so that successive unfolded outputs form a continuous trajectory. Use
  `molecule_restore_positions` after the output to restore the folded positions before the simulation goes on.
- `molecule_check_numbering`: stops with an error if the molecule numbering is wrong (`expected_molecules`
  optionally checks the number of molecules). For tests.

!!! example "Unwrapped trajectory output of flexible molecules"

    ```yaml
    write_snapshot:
      - molecule_unfold
      - timestep_file: "unwrapped_%05d.xyz"
      - write_xyz: { fields: [ "id" , "idmol" ] , units: { position: "ang" } }
      - molecule_restore_positions
    ```

### Other formats

A few more readers exist for specific legacy formats — `read_xyz_rigidmol`, `read_stamp_v3`, `read_stamp_v4`. These aren't part of the common workflow above and see comparatively little use; some cover formats specific to older, predecessor codes and may eventually be retired.
