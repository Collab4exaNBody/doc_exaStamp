---
icon: material/import
---

# **Input**

Particles can be created in a simulation two ways: replicated from a crystal lattice (or packed via Random Sequential Addition) directly by `exaStamp`, or read from an external file. See [Domain & Regions](../D_DomainRegions/domain/alternative.md#built-in-particles-creators) for how each of these interacts with the `domain` definition.

## **Built-in particle creation**

For molecular crystals (flexible molecules, space group and molecule templates), see
[`lattice_molecule`](#lattice_molecule), and for random molecular phases [`insert_molecules`](#insert_molecules).
Atomic crystals in any orientation, surfaces, bicrystals and grain boundaries (`oriented_lattice`) and polycrystals
(`polycrystal`) are described in [Crystals, interfaces and polycrystals](crystals.md).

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

### Flexible molecules

Inputs for flexible molecules include `config_molecule.msp`, which sets the molecule-specific neighbor lists, force
operators and restart files, and provides `replicate_molecule_domain` (see below). For the choice of the grid cell size, see
[Choosing `cell_size`](../D_DomainRegions/domain/defining.md#choosing-cell_size).

#### `read_fatomes_mol`

```yaml
read_fatomes_mol:
  filename: required               # FAtomes file : species, force field, cell, positions, velocities, bonds, pair weights.
  stampinput: optional             # DONNEES file : reaction field and long range correction settings.
  reaction_field: optional         # instead of the DONNEES file : { epsilon: 2.2, rc: 12.5 ang, self_pairs: false }
  long_range_correction: false     # long range correction of the pair energy and virial.
  force_field_only: false          # true : species and force field only, no atom created, domain unchanged.
```

Reads a complete flexible-molecule system, force field included. Positions outside the cell are wrapped along
periodic axes. Molecules are numbered from the bonds (`idmol` field, see `molecule_numbering`).

The DONNEES file is optional: the reaction field and the long range correction can be given in the input file.
`reaction_field` adds the reaction field to every pair (pairs without pair potential get a reaction-field-only
potential); `rc` defaults to the largest LJ/Exp6 cutoff and `self_pairs` to `false`. `reaction_field` and
`stampinput` are exclusive. Without either there is no reaction field, and without `long_range_correction: true` (or
`CorrectionVdwLongueDistance 1` in the DONNEES file) no long range correction. The DONNEES keys read are
`ReactionField`, `ReactionField_epsilon`, `ReactionField_rc` (in m, negative for the largest LJ/Exp6 cutoff),
`ReactionField_selfpairs` and `CorrectionVdwLongueDistance`; a DONNEES file that cannot be opened is an error.

With `force_field_only: true`, only the species and the force field (with the reaction field and long range
correction settings) are read: no atom is created and the domain is not changed. The system is then built by another
operator, typically [`lattice_molecule`](#lattice_molecule) with a molecule of the same FAtomes file as template (see
the example there).

!!! example "FAtomes without DONNEES file"

    ```yaml
    - read_fatomes_mol:
        filename: "FAtomes_tatb_condensed"
        reaction_field: { epsilon: 2.2, rc: 12.5 ang }
        long_range_correction: true
    ```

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

#### `lattice_molecule`

Builds a molecular crystal from the cell parameters, the space group and molecule templates, or from a CIF file
(see [below](#from-a-cif-file)), then repeats the unit cell, or an oriented supercell (`orientation`, `supercell`,
`size`, `termination`, `extension`), and builds bicrystals and interfaces (`bicrystal`, `append`, `match`, `gap`,
`layers`, `min_distance`, `region`): see [below](#orientation-surfaces-and-bicrystals). The domain (triclinic cell and grid) is computed: only `cell_size` and the periodicity (periodic in the 3
directions) come from the `domain` operator. Give the force field with
[`molecule_force_field`](../G_ForceFields/Intramolecular/index.md) after it.

```yaml
lattice_molecule:
  cell: { a: 9.01 ang, b: 9.03 ang, c: 6.81 ang, alpha: 108.6 degree, beta: 91.8 degree, gamma: 120.0 degree }
  space_group: P-1               # or symmetry_operations: [ "x,y,z", "-x,-y,-z" ]
  repeat: [ 4, 4, 4 ]            # unit cells along a, b, c
  symmetry_tolerance: 0.1        # ang, see special positions below
  templates:
    - name: TATB                 # molecule name
      file: tatb.mol2            # or atoms: [ [ species, x, y, z ], ... ]
      species_key: name          # mol2 atom name column = species
```

- **Cell**: lengths in Å and angles in degrees when no unit is given; angles default to 90°. `a` is along x and `b`
  in the xy plane: cartesian template coordinates are in this frame.
- **Symmetry**: `space_group` takes a name from the table below (spaces and `_` are ignored: `P 21/n`, `P2_1/n` and
  `P 1 21/n 1` are the same group), `symmetry_operations` any list of operations written as in CIF files
  (`-x+1/2,y+1/2,-z+1/2`). The operations are checked to form a group (identity included, closed modulo lattice
  translations), which catches typing errors.

    | Space group | Operations | Space group | Operations |
    |---|---|---|---|
    | `P1` | 1 | `P21212` | 4 |
    | `P-1` | 2 | `P212121` | 4 |
    | `P21` (unique axis b) | 2 | `Pca21` | 4 |
    | `Cc` | 4 | `Pna21` | 4 |
    | `P2/c` | 4 | `Pbca` | 8 |
    | `P21/c`, `P21/n`, `P21/a` | 4 | `Fdd2` | 16 |
    | `C2/c` | 8 | `P-421c` | 8 |

    Standard settings, with unique axis b for monoclinic groups. For another group or setting, give the operations.

- **Unit cell content**: each symmetry operation is applied to each template; the image keeps the molecule whole and
  is translated so that its centre (mean of the fractional coordinates) is in the unit cell. Every image is a
  molecule (dense `idmol`, numbered by unit cell, then image), atom ids are numbered by unit cell (c fastest), then
  molecule, then template atom.
- **Special positions**: give the whole molecule. An image whose atoms all coincide (same species, closer than
  `symmetry_tolerance`) with an existing molecule is dropped: in `P21/n`, a centrosymmetric molecule centred on an
  inversion centre appears twice per cell instead of four times. An image that only partly overlaps another molecule
  is an error. The number of molecules per cell (Z) of each template is printed.

Template keys:

| Key | Description |
|---|---|
| `name` | molecule name (required). |
| `atoms` | inline atoms, `[ species, x, y, z ]` or `[ species, x, y, z, charge ]`. |
| `file` | template file instead of `atoms`: `.mol`/`.sdf` (MDL V2000, element symbols), `.mol2` (Tripos), or Stamp FAtomes file; cartesian coordinates. |
| `format` | `mol`, `sdf`, `mol2` or `fatomes`. Default: from the extension, `fatomes` for file names starting with `FAtomes`. |
| `molecule` | FAtomes file holding several molecules: index of the molecule to use (molecules numbered from the bonds, in increasing order of their smallest atom id, as `idmol` with `read_fatomes_mol`). |
| `coordinates` | `cartesian` (default) or `fractional` (inline atoms only). |
| `species_key` | `.mol2` column giving the species: `type` (default), `name` or `element`. The type column holds SYBYL types (`C.ar`, `N.pl3`, `O.2`, `H`) that visualisation tools read as `element.hybridization`: to keep the file standard, put the species names in the atom name column and use `name`. |
| `species_map` | map from the file key to a species, e.g. `{ C.ar: Cno2, H: H }`. |
| `species` | list of species names, one per atom, overriding the file. Needed when atoms of one element have several species. |
| `bonds` | 1-based pairs `[ [1,2], [1,6], ... ]`, or `auto`. Default: bonds of the file, `auto` for inline atoms. |
| `connectivity` | instead of `bonds`: ordered list of the 1-based neighbours of each atom, `[ [6,2,7], [3,1,16], ... ]`. |
| `bond_tolerance` | `auto` bonds: atoms closer than `bond_tolerance` × (sum of covalent radii) are bonded (default 1.15). Needs the atomic number of the species (`z`) or element symbols in the file. |
| `charges` | `species` (charges of the species) or `template` (charges of `atoms`, of the `.mol2` file or of the FAtomes file). Default: `template` for FAtomes files (individual charges of the file, as `read_fatomes_mol`), `species` otherwise. |
| `reactivity` | polymerisation reactivity of each atom (`ACCEPTEUR`, `DONNEUR`, `GRAINE`, `INERTE`, ...), see [polymerisation](../G_ForceFields/Intramolecular/polymerisation.md). |

!!! warning "Neighbour order and improper torsions"

    The atoms of an improper torsion are taken in the order of the neighbours of its central atom. With `bonds` (or a
    template file), neighbours come in the order of the bond list; `connectivity` sets the order explicitly. To
    reproduce a system read from an FAtomes or `read_xyz_molecules` file, use `connectivity` with the same neighbour
    order as the file, otherwise the improper energies can differ.

!!! example "TATB crystal"

    ```yaml
    includes:
      - config_molecule.msp
      - tatb_ff.cfg                  # species and molecule_force_field
    setup_system:
      - domain: { cell_size: 8.0 ang, periodic: [ true, true, true ], expandable: false }
      - lattice_molecule:
          cell: { a: 8.900 ang, b: 8.937 ang, c: 6.947 ang, alpha: 111.3 degree, beta: 86.7 degree, gamma: 120.0 degree }
          space_group: P-1
          repeat: [ 4, 4, 1 ]
          templates:
            - name: TATB
              file: tatb.mol2        # SYBYL atom types, species names in the atom name column
              species_key: name
              charges: template
      - molecule_force_field
    ```

    Complete cases: `data/regression_new/flexible_molecule/lattice_molecule`.

##### Force field and molecule from an FAtomes file

An FAtomes file can provide both the force field and the molecule: `read_fatomes_mol` with `force_field_only: true`
reads the species and the force field, and the file is the molecule template of `lattice_molecule`. The atom types
of the file (`nom`) are the species, the bonds and their neighbour order come from the `Zmatrice` section (so
improper torsions are those of a `read_fatomes_mol` run), charges from the file (individual changes included) and
the reactivity from the `Reactivite` section if any. The molecule is made whole with the cell of the file. Its
cartesian coordinates must be in the frame of the crystal cell (a along x, b in the xy plane), as for the other
template files.

```yaml
setup_system:
  - domain: { cell_size: 8.0 ang, periodic: [ true, true, true ], expandable: false }
  - read_fatomes_mol:
      filename: "FAtomes_tatb_condensed"
      stampinput: "DONNEES_tatb_condensed"
      force_field_only: true
  - lattice_molecule:
      cell: { a: 8.900 ang, b: 8.937 ang, c: 6.947 ang, alpha: 111.3 degree, beta: 86.7 degree, gamma: 120.0 degree }
      space_group: P-1
      repeat: [ 4, 4, 1 ]
      templates:
        - { name: TATB, file: FAtomes_tatb_condensed, molecule: 0 }   # molecule 0 of the 2 of the file
```

No `molecule_force_field` is needed. With a single-molecule file in a P1 cell equal to the cell of the file, this
gives the same system as reading the file with `read_fatomes_mol` (case
`physics_regression/molecule_tatb_gas_fatomes_lattice`).

##### From a CIF file

With `cif`, the cell, the symmetry and the atoms come from a CIF file (crystallographic information file), instead of
`cell`, `space_group` / `symmetry_operations` and `templates`:

```yaml
lattice_molecule:
  cif:
    file: tatb.cif
    name: TATB                   # molecule name of all the molecules
    species_map: { C1: Cno2, C2: Cnh2, N1: No2, O1: O, H1: H, ... }
  repeat: [ 4, 4, 1 ]
```

| Key | Description |
|---|---|
| `file` | CIF file (required). |
| `name` | molecule name (required). |
| `block` | data block (`data_<block>`), default: the first block. |
| `species_key` | site column giving the species: `label` (default, `C1`, `N2`, ...) or `symbol` (element, `C`, `N`, ...). |
| `species_map` | map from label (or symbol) to species, e.g. `{ C1: Cno2, C2: Cnh2 }`. Without it, labels (or symbols) must be species names. |
| `bond_tolerance` | atoms closer than `bond_tolerance` × (sum of covalent radii) are bonded (default 1.15). |

- **Read from the file**: `_cell_length_*` and `_cell_angle_*` (standard uncertainties such as `8.900(2)` are
  accepted), the symmetry operations (`_space_group_symop_operation_xyz` or `_symmetry_equiv_pos_as_xyz`; if they are
  not listed, the space group name `_space_group_name_H-M_alt` or `_symmetry_space_group_name_H-M` is looked up in
  the table above), and the `atom_site` loop (label, type symbol, fractional coordinates).
- **Molecules**: the sites of the asymmetric unit are expanded by symmetry. Images closer than `symmetry_tolerance`
  are one atom, so a molecule on a special position may be given by part of its atoms (half a molecule on an
  inversion centre). Atoms are then bonded by covalent radii, across periodic boundaries, and each group of bonded
  atoms is a molecule, made whole and centred in the unit cell. The number of sites, unit cell atoms and molecules
  is printed.
- **Neighbour order** (see the warning above): the atoms of a molecule, and the neighbours of each atom, are ordered
  by site (order of the file), then by symmetry operation.
- **Charges** are those of the species.
- **Not supported** (error): disordered sites (occupancy below 1, disorder groups: keep one component), molecules
  bonded to their own periodic images (polymeric or framework crystals). Hydrogen atoms must be in the file: X-ray
  structures sometimes omit them.

!!! tip "Precision of the coordinates"

    CIF files usually give 4 to 5 decimals. A system built from them differs from one built with more precise
    coordinates (for instance a template file) by about 1e-4 Å, which is enough to change a trajectory after a few
    hundred steps.

##### Orientation, surfaces and bicrystals

`lattice_molecule` takes the keys of `oriented_lattice` that orient the crystal and build interfaces:
[orientation, supercell, size, termination and extension](crystals.md#orientation-and-supercell),
[bicrystal, and append with match, origin, gap, layers, min_distance and region](crystals.md#bicrystals-and-interfaces).
For molecules:

- **`termination: auto`** puts the faces on the plane that crosses the fewest molecules, then on the one farthest
  from any atom (molecules are kept whole). `termination` takes `none`, `auto` or a fraction of A3.
- **`bicrystal`** gives the second crystal by its `cell` (required; the symmetry and templates are those of the call).
  `layers` and `gap` need the same crystal in both grains.
- **`match`** strains the molecule centres by the printed principal strains and rotates each molecule rigidly by the
  twist: molecules are not deformed.
- **`min_distance`** skips a molecule that has an atom closer than this to an atom already there; **`region`** keeps the
  molecules whose centre is inside. The appended molecules get the next atom ids, `idmol` and molecule types.

```yaml title="Usage example: (1-10) slab of TATB with 20 ang of vacuum"
lattice_molecule:
  cell: { a: 8.900 ang, b: 8.937 ang, c: 6.947 ang, alpha: 111.3 degree, beta: 86.7 degree, gamma: 120.0 degree }
  space_group: P-1
  orientation: { plane: [ 1, -1, 0 ] }
  size: [ 30 ang, 30 ang, 30 ang ]
  termination: auto
  extension: 20 ang
  templates:
    - { name: TATB, file: FAtomes_tatb_pb_templates, molecule: 0 }
```

!!! example "TATB (001) / (1-10) molecular bicrystal"

    ```yaml
    - lattice_molecule:
        cell: { a: 8.900 ang, b: 8.937 ang, c: 6.947 ang, alpha: 111.3 degree, beta: 86.7 degree, gamma: 120.0 degree }
        space_group: P-1
        orientation: { plane: [ 0, 0, 1 ] }
        bicrystal:
          cell: { a: 8.900 ang, b: 8.937 ang, c: 6.947 ang, alpha: 111.3 degree, beta: 86.7 degree, gamma: 120.0 degree }
          plane: [ 1, -1, 0 ]
          max_strain: 0.01
          min_length: 30 ang
          max_length: 60 ang
          layers: 2
          gap: 3 ang
        repeat: [ 1, 1, 3 ]
        termination: auto
        templates:
          - { name: TATB, file: FAtomes_tatb_pb_templates, molecule: 0 }
    - lattice_molecule:
        append: true
        cell: { a: 8.900 ang, b: 8.937 ang, c: 6.947 ang, alpha: 111.3 degree, beta: 86.7 degree, gamma: 120.0 degree }
        space_group: P-1
        orientation: { plane: [ 1, -1, 0 ] }
        termination: auto
        match: { max_strain: 0.01, max_index: 12 }
        gap: 3 ang
        layers: 2
        min_distance: 2.2 ang
        templates:
          - { name: TATB, file: FAtomes_tatb_pb_templates, molecule: 0 }
    ```

    Cases `data/regression_new/flexible_molecule/lattice_molecule/tatb_bicrystal_{match,parallel,directions}.msp`.

#### `insert_molecules`

Inserts molecules at random positions and orientations in the domain or in a region: liquids, melts, monomers
around a crystal. The domain and the existing particles are kept; new molecules get the next atom and molecule ids.

```{ .yaml title="Syntax" .syntax-block }
insert_molecules:
  templates: [<map>, ...]
  fractions: [<float>, ...]
  count: <int>
  density: <float>
  min_distance: <float>
  max_attempts: <int>
  seed: <int>
  rotation: <string>
  region: <string>
```

```{ .yaml title="Parameters" .params-block }
templates:     list, required          # Molecule templates, as in lattice_molecule (inline atoms, .mol, .mol2, FAtomes molecule).
fractions:     list, optional          # Number fraction of each template (default: equal).
count:         int, optional           # Number of molecules to insert.
density:       float, optional         # Instead of count: mass density over the region (g/cm^3 for a plain number, or with a unit: 830 kg/m^3).
min_distance:  float, default 2.0 ang  # Smallest distance between an inserted atom and any other atom.
max_attempts:  int, default 1000       # Random trials per molecule before it is given up.
seed:          int, default 0          # Random seed: the same seed gives the same system on any number of processes.
rotation:      string, default random  # random (uniform random orientation of each molecule) or none.
region:        string, optional        # Molecule centres are drawn in this region (or boolean expression of regions).
```

Each molecule is placed by random sequential insertion: a centre drawn in the domain (kept if it is in the region), a
random rotation, and the molecule is accepted if none of its atoms is closer than `min_distance` to another atom,
periodic images included. The number inserted and the density reached are printed. A random insertion reaches
about 60 % of a liquid density (jamming): compress afterwards (NPT) to the target density.

!!! example "TATB crystal and a polybutadiene melt"

    ```yaml
    setup_system:
      - particle_regions:
          - MELT:
              bounds: [ [ -1000 ang, -1000 ang, 27.6 ang ], [ 1000 ang, 1000 ang, 60.4 ang ] ]
      - domain: { cell_size: 8. ang, periodic: [ true, true, true ], expandable: false }
      - read_fatomes_mol: { filename: "FAtomes_tatb_pb_templates", stampinput: "DONNEES_tatb_pb_templates", force_field_only: true }
      - lattice_molecule:
          cell: { a: 8.900 ang, b: 8.937 ang, c: 6.947 ang, alpha: 111.3 degree, beta: 86.7 degree, gamma: 120.0 degree }
          space_group: P-1
          orientation: { plane: [ 0, 0, 1 ] }
          repeat: [ 4, 4, 4 ]
          termination: auto
          extension: 40. ang
          templates:
            - { name: TATB, file: FAtomes_tatb_pb_templates, molecule: 0 }
      - insert_molecules:
          templates:
            - { name: PB, file: FAtomes_tatb_pb_templates, molecule: 1 }
          region: MELT
          density: 0.45
          min_distance: 2.0 ang
          seed: 2026
    ```

    Cases `data/regression_new/flexible_molecule/lattice_molecule/{tatb_pb_interface,pb_insert_density}.msp`.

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
