---
icon: material/hexagon-multiple-outline
---

# **Crystals, interfaces and polycrystals**

Two builders create atomic crystals together with the domain that holds them:

| Operator | Builds |
|---|---|
| [`oriented_lattice`](#oriented_lattice) | a crystal in any orientation (built-in structures, cell and positions, CIF file): single crystals, slabs and surfaces, bicrystals |
| [`polycrystal`](#polycrystal) | polycrystals (tessellation of the box into grains, orientation distribution) |

`oriented_lattice` puts a crystal plane normal to z, cuts surfaces with a chosen termination, adds a vacuum layer, and
builds bicrystals (two grains sharing a periodic in-plane box) for grain boundaries and interfaces.

## **Oriented crystals**

### Orientation and supercell

These keys of `oriented_lattice` choose the crystal plane and the box:

```{ .yaml title="Syntax" .syntax-block }
orientation:
  plane: [<int>, <int>, <int>]
  x_direction: [<int>, <int>, <int>]
  max_index: <int>
  orthogonal: <bool>
supercell: [[<int>, <int>, <int>], [<int>, <int>, <int>], [<int>, <int>, <int>]]
repeat: [<int>, <int>, <int>]
size: [<float>, <float>, <float>]
termination: <string>
extension: <float>
```

```{ .yaml title="Parameters" .params-block }
orientation:   map, optional            # The plane (hkl) normal to z.
  plane:         [h,k,l], default [0,0,1] # Miller indices of the plane, in the (conventional) cell of the crystal.
  x_direction:   [u,v,w], optional      # A lattice direction in the plane, along x. Default: the shortest in-plane lattice vector.
  max_index:     int, default 6         # Largest component searched for the in-plane and out-of-plane vectors.
  orthogonal:    bool, default false    # Third vector along the normal (and second normal to the first): an orthorhombic box.
supercell:     3 vectors, optional      # Instead of orientation: the three supercell vectors in the basis of the cell.
repeat:        IJK, default [1,1,1]     # Number of (super)cells along the three vectors.
size:          Vec3d, optional          # Target lengths (ang) along the three vectors, instead of repeat (rounded to whole cells).
termination:   string, default none     # Position of the faces normal to the third vector: none, auto, a species or a fraction of A3.
extension:     float, default 0         # Length (ang) added to the box along the third vector, left empty above the crystal.
```

- **Oriented supercell**: `orientation` chooses three lattice vectors A1, A2, A3. A1 and A2 span the plane (hkl), A1
  along x and A2 in the xy plane, forming the smallest in-plane cell (its area is printed). A3 is the shortest lattice
  vector out of the plane: it is generally tilted (the log prints its angle from the normal), and the box is
  triclinic. The domain is the supercell, periodic in the 3 directions. The supercell holds as many unit cells as
  the volume ratio, with no gap and no overlap.
- **`orthogonal: true`**: A3 is the shortest lattice vector along the normal and A2 the shortest in-plane vector
  normal to A1. The box is then orthorhombic, but larger (e.g. 6 primitive cells for FCC (111) instead of 1). Such
  vectors exist for cubic, tetragonal and orthorhombic crystals and for low-index planes. With `bicrystal` or `match`,
  only A3 is changed: the in-plane box comes from the search.
- **Centred crystals** (FCC, BCC, diamond, ...): Miller indices and directions are those of the conventional cell.
  The search runs in the primitive cell, so the supercells are the smallest ones. Directions are printed in the
  conventional cell, with fractions when needed (`[1/2,-1/2,0]`).
- **`termination`** shifts the crystal along A3 before cutting, so that the two faces (the bottom of the box and its
  top, or the vacuum with `extension`) are the chosen planes:

    | Value | Faces |
    |---|---|
    | `none` | lattice origin at the bottom |
    | `auto` | the middle of the widest gap between atomic planes |
    | a species name | just below a plane of this species (e.g. `Cl`, `O`: polar faces) |
    | a number | fraction of A3 |

- **`extension`** lengthens A3, so that the crystal fills only the lower part of the box: a slab with a free surface
  (vacuum), or room for a second grain.

The log reports the chosen vectors:

```text
Orientation      = plane (1 1 1) normal along z, d_hkl 2.08712 ang, plane cell area 5.65871 ang^2
                   A1 = [1/2,-1/2,0] along x (2.55619 ang), A2 = [1/2,0,-1/2] (2.55619 ang), A3 = [1/2,0,1/2] (2.55619 ang, 35.2644 degree from the normal)
                   orthogonal : A1 = [1/2,-1/2,0] (2.55619 ang), A2 = [1/2,1/2,-1] (4.42745 ang), A3 = [1,1,1] (6.26136 ang), 6 primitive cell(s)
```

### `oriented_lattice`

Atomic crystal in any orientation: single crystals, slabs and surfaces, bicrystals. It takes the orientation keys
above, the [bicrystal keys](#bicrystals-and-interfaces) and:

```{ .yaml title="Syntax" .syntax-block }
oriented_lattice:
  crystal:
    structure: <string>
    a: <float>
    c: <float>
    u: <float>
    types: [<string>, ...]
    cell: { a: <float>, b: <float>, c: <float>, alpha: <float>, beta: <float>, gamma: <float> }
    positions: [[<float>, <float>, <float>], ...]
    space_group: <string>
    symmetry_operations: [<string>, ...]
    cif: { file: <string>, block: <string>, species_key: <string>, species_map: { <string>: <string>, ... } }
    symmetry_tolerance: <float>
  region: <string>
```

```{ .yaml title="Parameters" .params-block }
crystal:               map, required     # One of structure, cell (with positions and types) or cif.
  structure:             string          # Built-in structure (table below).
  a:                     float           # Lattice parameter (ang).
  c:                     float           # HCP, WURTZITE: c (default sqrt(8/3) a).
  u:                     float           # WURTZITE: internal parameter (default 0.375).
  types:                 list of strings # Species: one per sublattice, or one per atom of the conventional cell.
  cell:                  map             # a, b, c (ang) and alpha, beta, gamma (degree, default 90).
  positions:             list of Vec3d   # Fractional positions of the atoms (asymmetric unit with a space group).
  space_group:           string          # Space group name (Hermann-Mauguin, standard setting), expands positions.
  symmetry_operations:   list of strings # Or the operations, as in CIF files ("-x,-y,z+1/2").
  cif:                   map             # Cell, symmetry and sites from a CIF file.
    file:                  string        # CIF file.
    block:                 string        # Data block, default the first one.
    species_key:           string        # label or symbol (default symbol): the site column giving the species.
    species_map:           map           # From label (or symbol) to species name.
  symmetry_tolerance:    float, default 0.1 # Distance (ang) under which symmetry images are the same atom.
region:                string, optional  # Only the atoms inside this region (or boolean expression of regions) are created.
```

Built-in structures (`types` lists one species per sublattice, or one per atom):

| `structure` | Atoms per conventional cell | Sublattices |
|---|---|---|
| `SC` | 1 | 1 |
| `BCC` | 2 | 1 |
| `FCC` | 4 | 1 |
| `DIAMOND` (`C-DIA`) | 8 | 1 |
| `ZINCBLENDE` (`B3`, `ZNS`) | 8 | 2 |
| `ROCKSALT` (`B1`, `NACL`) | 8 | 2 |
| `FLUORITE` (`C1`, `CAF2`) | 12 | 2 (cation, anion) |
| `CSCL` (`B2`) | 2 | 2 |
| `L12` (e.g. Cu3Au) | 4 | 2 (corner, faces) |
| `PEROVSKITE` (ABO3) | 5 | 3 (A, B, O) |
| `HCP` | 2 | 1 |
| `WURTZITE` | 4 | 2 |

- The cell is the conventional one, a along x and b in the xy plane. Its lattice centring is detected from the atoms
  (any crystal, CIF included), and the primitive cell is used for the orientation search.
- Without `orientation` or `supercell`, the box is the conventional cell repeated: the same system as
  `bulk_lattice`.
- The domain and the grid are computed, split over the MPI processes. Atoms get dense ids, which do not depend on the
  number of processes.

```yaml title="Usage example: Cu (111) slab, orthorhombic box, 10 ang of vacuum"
oriented_lattice:
  crystal: { structure: FCC, a: 3.615 ang, types: [ Cu ] }
  orientation: { plane: [ 1, 1, 1 ], x_direction: [ 1, -1, 0 ], orthogonal: true }
  size: [ 25 ang, 25 ang, 25 ang ]
  termination: auto
  extension: 10 ang
```

```yaml title="Usage example: NaCl (111), Cl at the bottom face"
oriented_lattice:
  crystal: { structure: ROCKSALT, a: 5.64 ang, types: [ Na, Cl ] }
  orientation: { plane: [ 1, 1, 1 ], x_direction: [ 1, -1, 0 ] }
  repeat: [ 6, 6, 8 ]
  termination: Cl
  extension: 8 ang
```

```yaml title="Usage example: crystal from a CIF file"
oriented_lattice:
  crystal:
    cif: { file: corundum.cif, species_key: symbol }
  orientation: { plane: [ 0, 0, 1 ] }
  size: [ 30 ang, 30 ang, 30 ang ]
```

Complete cases: `data/regression_new/lattice/oriented_*.msp`.

## **Bicrystals and interfaces**

A bicrystal is built in two steps, by two `oriented_lattice` calls:

1. The first grain, with `bicrystal`: its in-plane box is chosen so that the second crystal, in its own
   orientation, fits it with a small strain. The box is periodic in x and y for both grains.
2. The second grain, with `append: true` and `match`: it is added on top of the first one, in the same domain, its
   plane lattice mapped onto the box.

The box holds two interfaces: between the grains and, through the periodic boundary along z, between the top of
the second grain and the bottom of the first.

### Common in-plane box: `bicrystal`

```{ .yaml title="Syntax" .syntax-block }
bicrystal:
  crystal: <map>                 # the second crystal (default: the same)
  plane: [<int>, <int>, <int>]
  x_direction: [<int>, <int>, <int>]
  max_index: <int>
  max_strain: <float>
  min_length: <float>
  max_length: <float>
  parallel: { first: [<int>, <int>, <int>], second: [<int>, <int>, <int>] }
  misorientation: <float>
  misorientation_tolerance: <float>
  objective: <string>
  candidates: <int>
  directions: [[<num>, <num>, <num>], [<num>, <num>, <num>]]
  layers: <int>
  gap: <float>
  termination: <string>
  orthogonal: <bool>
```

```{ .yaml title="Parameters" .params-block }
crystal:                   map, optional     # The second crystal, as crystal of oriented_lattice. Default: the same crystal.
plane:                     [h,k,l], default [0,0,1] # Plane of the second crystal at the interface.
x_direction:               [u,v,w], optional # In-plane direction of the second crystal, as in orientation.
max_index:                 int, default 6    # Largest component of the plane vectors of the second crystal.
max_strain:                float, default 0.02 # Largest principal strain of the second grain (the first one is not strained).
min_length:                float, default 25 ang # Smallest length of the box vectors.
max_length:                float, default 60 ang # Largest length of the box vectors.
parallel:                  map, optional     # first, second: a direction of each crystal along x (B1). Either may be omitted.
misorientation:            float, optional   # Twist angle (degree) about z between A1 of the first crystal and A1' of the second, or free.
misorientation_tolerance:  float, default 0.5 # Tolerance on misorientation (degree).
objective:                 string, default smallest_box # Ranking: smallest_box, smallest_strain or smallest_misorientation.
candidates:                int, default 5    # Number of candidates printed.
directions:                2 vectors, optional # The box vectors B1, B2 as directions of the first crystal: a candidate of a previous run.
layers:                    int, optional     # Layers of the second grain: the box height (extension) is computed.
gap:                       float, default 3 ang # With layers: the gap at both interfaces.
termination:               string, default auto # With layers: termination of the second grain.
orthogonal:                bool, default false # With layers: thickness of the second grain with A3 along the normal (as its orientation: orthogonal).
```

- **Search**: box vectors B1, B2 are lattice vectors of the plane of the first crystal, with lengths between
  `min_length` and `max_length`. For each pair, the plane lattice of the second crystal is searched (any twist
  about z) for a cell that maps onto (B1, B2) with a strain below `max_strain`. Candidates are ranked by `objective`
  and printed with their box, strain, misorientation and the [uvw] of the box vectors in both crystals; the first
  one is used. With `orientation: { orthogonal: true }`, only rectangular boxes (B2 normal to B1) are kept.
- **Constraints**: `parallel` fixes the directions along x (a tilt axis common to both grains, e.g. `[0,0,1]` in both
  for a [001] tilt boundary), `misorientation` the twist angle. `directions` chooses one candidate: copy the line
  printed for it.
- **`layers` and `gap`** set the height of the box: the first grain, a gap, `layers` layers of the second grain and
  a second gap (at the periodic boundary). The extension is computed, and `extension` must not be given. Append the
  second grain with the same `gap` and `layers`.

```text title="Log of the search (Cu sigma 5 tilt boundary)"
Bicrystal        = second crystal plane (3 -1 0) : plane (3 -1 0) normal along z, d_hkl 0.571582 ang, plane cell area 20.6627 ang^2
                   misorientation : angle about z from A1 of the first crystal [0,0,1] to A1' of the second [0,0,1]
                   3 candidate(s), smallest box first :
                   * 1. box 10.845 x 11.4316 ang (123.976 ang^2, plane cells 6 x 6), strain 0 %, misorientation 0 degree
                     B1 = [0,0,3] (first) || [0,0,3] (second) , B2 = [1,-3,0] (first) ~ [-1,-3,0] (second)
                     bicrystal: { directions: [ [0,0,3], [1,-3,0] ] }  match: { directions: [ [0,0,3], [-1,-3,0] ] }
```

### Second grain: `append`

```{ .yaml title="Syntax" .syntax-block }
append: <bool>
match: <bool or map>             # true or { max_strain, max_index, twist, directions }
origin: [<float>, <float>, <float>]
gap: <float>
layers: <int>
min_distance: <float>
region: <string>
```

```{ .yaml title="Parameters" .params-block }
append:        bool, default false  # Keep the domain and the existing particles; the crystal tiles the domain, new atoms get the next ids.
match:         bool or map          # Map the plane lattice of the crystal onto the first two domain vectors (true for the defaults).
  max_strain:    float, default 0.02 # Largest principal strain.
  max_index:     int, default 12    # Largest component of the plane vectors searched.
  twist:         float, optional    # Fixed twist (degree) about z, or free (default).
  directions:    2 vectors, optional # The plane vectors mapped onto B1, B2: the match line of a bicrystal candidate.
origin:        Vec3d, optional      # Origin of the crystal lattice (ang). The in-plane part shifts the second grain.
gap:           float, optional      # Distance (ang, along z) from the highest existing atom to the lowest new atom (replaces origin.z).
layers:        int, optional        # Number of whole layers (cells along A3) from the lower face. With gap alone: as many as fit.
min_distance:  float, default 0     # An atom closer than this to an existing atom is not created.
region:        string, optional     # Only the atoms inside this region are created.
```

- **`match`**: the second grain is strained by the printed principal strains (affine map of the plane lattice). The
  log also prints the plane cell of the second grain in the box: in-plane shifts of `origin` are equivalent modulo
  these vectors.
- **Spacing**: with `gap` and `layers`, the log prints the two gaps (to the first grain, and to its periodic image
  above) and, when they differ, the change of the first grain's extension that makes them equal. A second grain
  that would reach the periodic image of the first one is an error that tells the extension needed.
- **Periodicity**: a crystal is periodic across a domain face only if the domain vector is a lattice vector of the
  crystal. The log tells which domain vectors are not (B3 is expected for an interface).
- **`min_distance`** removes near-coincident sites at the interfaces. Two new atoms closer than it across a boundary
  where the crystal is not periodic are also handled: the one at the upper face is not created.

!!! example "Cu sigma 5 (310)[001] symmetric tilt grain boundary"

    ```yaml
    setup_system:
      - domain: { cell_size: 9 ang, periodic: [ true, true, true ], expandable: false }
      - oriented_lattice:
          crystal: { structure: FCC, a: 3.615 ang, types: [ Cu ] }
          orientation: { plane: [ 3, 1, 0 ], x_direction: [ 0, 0, 1 ], orthogonal: true }
          bicrystal:
            plane: [ 3, -1, 0 ]
            x_direction: [ 0, 0, 1 ]
            orthogonal: true
            parallel: { first: [ 0, 0, 1 ], second: [ 0, 0, 1 ] }   # common [001] tilt axis along x
            max_strain: 0.001
            min_length: 15 ang
            max_length: 25 ang
            layers: 4
            gap: 1.0 ang
          repeat: [ 1, 1, 4 ]
          termination: auto
      - oriented_lattice:
          append: true
          crystal: { structure: FCC, a: 3.615 ang, types: [ Cu ] }
          orientation: { plane: [ 3, -1, 0 ], x_direction: [ 0, 0, 1 ], orthogonal: true }
          termination: auto
          match: { max_strain: 0.001 }
          gap: 1.0 ang
          layers: 4
          min_distance: 1.8 ang
    ```

    Case `data/regression_new/lattice/oriented_cu_sigma5_tilt.msp` (1560 atoms, 18.1 x 22.9 x 46.6 ang).

- **Two different crystals** (an interface between phases): give the second crystal in `bicrystal` (`crystal`) and in
  the appended call; `layers` computes the thickness of any second crystal.

### Scanning the relative position of the grains

The energy of an interface depends on the in-plane shift of the second grain (`origin` x, y) and on the gap. The
script `tools/scan_interface.py` of the [exaStamp_GUI](https://github.com/Collab4exaNBody/exaStamp_GUI) repository
runs an input over an N x N grid of shifts over the plane cell of the second grain and over a list of gaps. Each run
is a single energy evaluation (no relaxation). The runs are ranked by the interface energy change per interface,
dγ = ΔE / (2 A), and the keys of the best one are printed:

```bash
tools/scan_interface.py --exastamp <prefix>/bin/exaStamp bicrystal.msp --shifts 6 --gaps 1.0 1.5 2.0 --jobs 2 --csv scan.csv
```

```text
rank shift a1 shift a2  x (ang)  y (ang)   gap dgamma (mJ/m2)  Epot (eV/atom)
   1    0.333    0.667    1.205    3.811     1           0.00     -4.15090636
   ...
best: in the appended oriented_lattice,
  origin: [ 1.2050 ang, 3.8105 ang, 0 ang ]
  gap: 1 ang
```

Runs that lose atoms to `min_distance` are listed apart (not comparable). Relax the best structures
(minimization, then annealing) before using their energies.

## **Polycrystals**

### `polycrystal`

Splits a box into grains with a tessellation, and fills each grain with the crystal in its own orientation. The
lattice of each grain is anchored at its seed: a grain that crosses a periodic face is a whole crystal. The box is
either a new orthorhombic box (`size`), or, with `append`, the domain already declared, orthorhombic or triclinic,
empty or not.

```{ .yaml title="Syntax" .syntax-block }
polycrystal:
  crystal: <map>
  size: [<float>, <float>, <float>]
  append: <bool>
  tessellation:
    type: <string>
    grains: <int>
    grain_size: <float>
    columnar: <bool>
    min_seed_distance: <float>
    radius_sigma: <float>
    arrangement: <string>
    grid: [<int>, <int>, <int>]
    jitter: <float>
    seeds: [[<float>, <float>, <float>], ...]
    weights: [<float>, ...]
    radii: [<float>, ...]
  orientations: <string or map>
  seed: <int>
  min_distance: <float>
  merge: <bool>
  grain_file: <string>
  region: <string>
```

```{ .yaml title="Parameters" .params-block }
crystal:        map, required          # The crystal of the grains, as oriented_lattice.
size:           Vec3d                  # Box lengths (ang), from the origin. Periodicity from the domain operator. Required, unless append.
append:         bool, default false    # Keep the domain and the existing particles: the grains tile the domain (inside region), new atoms get the next ids.
tessellation:   map, required          # How the box is split into grains (table below).
orientations:   string or map, default random # Orientation distribution (table below).
seed:           int, default 0         # Random seed of the seeds, radii and orientations.
min_distance:   float, default 0       # Of two atoms of different grains closer than this (ang), the one of the higher grain index is not created. With append, also a new atom closer than this to an existing atom.
merge:          bool, default false    # With min_distance: the kept atom moves to the middle of the pair.
grain_file:     string, optional       # CSV file with one line per grain.
region:         string, optional       # Only the atoms inside this region are created.
```

Tessellations:

| `type` | Grains | Keys |
|---|---|---|
| `voronoi` (default) | Voronoi cells of random seeds | `grains` or `grain_size` (equivalent sphere diameter), `min_seed_distance` |
| `laguerre` | power diagram of random seeds with weights w = r², r lognormal: a spread of grain sizes | `grains` or `grain_size`, `radius_sigma` (default 0.3), `min_seed_distance` |
| `regular` | seeds on an arrangement of `grid` cells | `arrangement`: `sc` (cubes), `bcc` (truncated octahedra), `fcc` (rhombic dodecahedra), `hex` (hexagonal columns, `grid: [nx, ny]`, needs `columnar`); `grid`; `jitter` (fraction of the spacing, default 0) |
| `explicit` | given seeds | `seeds` (ang, physical positions), and `weights` (ang²) or `radii` (ang) for a Laguerre diagram |

`columnar: true` measures distances in the xy plane only: the grains are columns along z, and `grain_size` is the
equivalent circle diameter. In a triclinic domain, the third box vector must be along z. Choose the box height as a multiple of the lattice period of the grains along z (for
example with a fiber texture along z): a columnar grain is not periodic along z otherwise, and the log tells how
many grains are not.

Orientations (Euler angles in degree, Bunge convention: O = Rz(φ1) Rx(Φ) Rz(φ2) maps the crystal frame to the box
frame):

| `type` | Orientations | Keys |
|---|---|---|
| `random` (default) | uniform | - |
| `fiber` | a crystal direction along a box direction, random rotation about it | `axis: [u,v,w]` or `plane: [h,k,l]` (its normal), `direction` (default `[0,0,1]`) |
| `near` | around one orientation | `euler: [φ1, Φ, φ2]`, or `plane` (normal to z) and `x_direction` |
| `list` | one per grain | `grains: [ { euler: [...] } or { plane, x_direction }, ... ]` |

`spread` (degree, any type) rotates each grain by an angle |N(0, spread)| about a random axis: a texture with a
spread, or a set of low-angle boundaries with `near`.

- **Grain boundaries**: atoms of neighbouring grains can be too close at the boundaries; `min_distance` removes, of
  each such pair, the atom of the higher grain index (`merge`: the kept atom moves to the middle of the pair). The
  structure of the boundaries is not relaxed: minimize the energy, then anneal, before a production run.
- **Small boxes**: a grain larger than half the box meets its own periodic image. Its two images do not match (the
  box is not a lattice vector of the grain), and `min_distance` treats this contact as a boundary. The log counts
  these atoms. More grains or a larger box avoid them.
- **Ids** are dense and grain by grain: grain k has the ids after those of the grains before it, so that a grain is
  an id range (in `grain_file`). They do not depend on the number of MPI processes, and the generated system does not
  either.
- **In an existing domain** (`append: true`): the domain comes from the `domain` operator (an empty box, with
  `xform` for a triclinic cell) or from a previous builder (a slab of `oriented_lattice`, a `lattice`...). The
  tessellation covers the whole domain with its periodicity, and `region` keeps the atoms inside a region: a
  polycrystal next to a single crystal, a layer on a substrate. `grains` counts the grains of the whole domain, so
  prefer `grain_size`, which keeps the grain size whatever the region. Grains outside the region are empty (the log
  counts them). The region boundary is a sharp cut, and `min_distance` removes the new atoms too close to the
  existing ones. The new ids follow the existing ones.
- **Performance**: every process builds only its own part of the box (with a halo for `min_distance`). 430 000 atoms
  (24 grains in a 200 Å box) take 0.35 s on one core.

`grain_file` columns: `grain, x, y, z` (seed, ang), `weight`, `phi1, Phi, phi2` (Bunge, degree), `O11 ... O33`
(orientation matrix), `atoms, first_id, last_id`, `diameter` (equivalent sphere or circle diameter, ang).

```yaml title="Usage example: Cu, 8 random Voronoi grains"
polycrystal:
  crystal: { structure: FCC, a: 3.615 ang, types: [ Cu ] }
  size: [ 50 ang, 50 ang, 50 ang ]
  tessellation: { type: voronoi, grains: 8, min_seed_distance: 15 ang }
  seed: 3
  min_distance: 2.0 ang
  grain_file: grains.csv
```

```yaml title="Usage example: columnar hexagonal grains with a [001] fiber texture"
polycrystal:
  crystal: { structure: FCC, a: 3.615 ang, types: [ Cu ] }
  size: [ 60 ang, 51.9615 ang, 21.69 ang ]     # L.y / ny = sqrt(3) L.x / nx : regular hexagons; L.z = 6 a
  tessellation: { type: regular, arrangement: hex, grid: [ 2, 1 ], columnar: true }
  orientations: { type: fiber, axis: [ 0, 0, 1 ] }
  min_distance: 2.0 ang
```

```yaml title="Usage example: Ta, Laguerre grains near the cube orientation"
polycrystal:
  crystal: { structure: BCC, a: 3.30 ang, types: [ Ta ] }
  size: [ 50 ang, 50 ang, 50 ang ]
  tessellation: { type: laguerre, grains: 10, radius_sigma: 0.4 }
  orientations: { type: near, euler: [ 0, 0, 0 ], spread: 10 }
  min_distance: 2.2 ang
  merge: true
```

The log prints the tessellation, the orientations, the grain sizes and the first grains:

```text
Tessellation     = voronoi, 8 random seeds at least 15 ang apart
Orientations     = random (uniform) (seed 3)
Grains           = 8, atoms per grain 1328 to 2939, equivalent sphere diameter 35.93 +/- 2.98 ang
Boundaries       = 1515 atom(s) closer than 2 ang to an atom of a lower grain, not created
grain   seed (ang)                         phi1    Phi   phi2   atoms
    0      50.77    53.99    41.17         275.8  100.1  311.9    2066
```

```yaml title="Usage example: polycrystal filling a triclinic domain"
setup_system:
  - domain:
      cell_size: 6 ang
      grid_dims: [ 8, 8, 8 ]
      bounds: [ [ 0 ang, 0 ang, 0 ang ], [ 48 ang, 48 ang, 48 ang ] ]
      xform: [ [ 1, 0.3, 0.2 ], [ 0, 0.95, 0.1 ], [ 0, 0, 0.9 ] ]
      periodic: [ true, true, true ]
      expandable: false
  - polycrystal:
      append: true
      crystal: { structure: FCC, a: 3.615 ang, types: [ Cu ] }
      tessellation: { type: voronoi, grains: 6 }
      seed: 3
      min_distance: 2.0 ang
      merge: true
```

```yaml title="Usage example: polycrystal on a Cu (111) single crystal"
setup_system:
  - domain: { cell_size: 8 ang, periodic: [ true, true, true ], expandable: false }
  - oriented_lattice:
      crystal: { structure: FCC, a: 3.615 ang, types: [ Cu ] }
      orientation: { plane: [ 1, 1, 1 ], x_direction: [ 1, -1, 0 ] }
      size: [ 40 ang, 40 ang, 15 ang ]
      termination: auto
      extension: 30 ang                        # room for the polycrystal
  - particle_regions:
      - TOP:
          bounds: [ [ -1000 ang, -1000 ang, 16 ang ], [ 1000 ang, 1000 ang, 1000 ang ] ]
  - polycrystal:
      append: true
      crystal: { structure: FCC, a: 3.615 ang, types: [ Cu ] }
      tessellation: { type: voronoi, grain_size: 20 ang }
      seed: 5
      min_distance: 2.0 ang                    # also from the atoms of the slab
      region: TOP
```

With `append`, the log also gives the ids and the atoms removed against the existing ones:

```text
Box              = 40.8991 x 40.8991 x 45.3371 ang, angles 90 60 60 degree (triclinic), periodic true,true,true, the declared domain
Append           = 2127 atoms after 1536 existing atoms : ids from 1536
Overlaps         = 77 atom(s) closer than 2 ang to an existing atom, not created
```

Complete cases: `data/regression_new/lattice/polycrystal_*.msp`. The grains can be checked with
[`compute_grain_clusters`](analysis.md#compute_grain_clusters) (grain segmentation from PTM orientations).
