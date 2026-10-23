---
icon: lucide/file-code
---

# Examples

The scripts below are installed in `<exastamp-prefix>/python/examples`. They use input files installed with `exaStamp`.

## EAM crystal: thermodynamics, species, particles

Runs the Sn EAM sample and copies every particle field at the end of the run. It also works under `mpirun`: particles are gathered on rank 0, which prints.

```python
import sys
import numpy as np
import pyexastamp as xs

msp = xs.find_example("regression_new/potentials/eam/eam_vniitf/single_specy.msp")

ctx = xs.init(xs.command_line(msp, overrides={
    "simulation_epilog": [{"extract_particle_fields": {"gather": True}}],
}))
if ctx.error_code >= 0:
    sys.exit(ctx.error_code)
xs.run(ctx)

if ctx.mpi_rank != 0:   # results are printed once, by rank 0
    xs.end(ctx)
    sys.exit(0)

thermo = xs.read_thermo(ctx)
for key in ("particle_count", "temperature", "pressure", "total_energy", "potential_energy", "volume", "density"):
    print(f"  {key:18s} {thermo[key]:.6g} {thermo['units'].get(key, '')}")

for s in xs.read_species(ctx):
    print(f"  {s['type']}: {s['name']}  mass={s['mass']} Da  z={s['z']}")

atoms = xs.particles(ctx)
for name, a in atoms.items():
    print(f"  {name:8s} dtype={a.dtype}  shape={a.shape}")

xs.end(ctx)
```

Output (8000 Sn atoms, 10 iterations); the values match the last thermodynamic log line:

```text
  particle_count     8000
  temperature        36.5491 K
  pressure           1.86871e+07 Pa
  total_energy       -2.96543 eV/atom
  potential_energy   -2.97015 eV/atom
  volume             216000 ang^3
  density            7.30084 g/cm^3
  0: Sn  mass=118.71 Da  z=50
  ax       dtype=float64  shape=(8000,)
  ...
  id       dtype=uint64  shape=(8000,)
  type     dtype=uint8  shape=(8000,)
```

## Parameter sweep

Runs the same input three times in one Python process, changing the initial velocity noise, and collects the final temperature and pressure:

```python
import pyexastamp as xs

msp = xs.find_example("regression_new/potentials/eam/eam_vniitf/single_specy.msp")

results = []
for sigma_v in (25.0, 50.0, 100.0):  # width of the initial velocity noise, m/s
    ctx = xs.init(xs.command_line(msp, overrides={"global": {"max_iteration": 20}}))
    setup = xs.get_operator_defaults()["setup_system"]
    for item in setup:
        if isinstance(item, dict) and "gaussian_noise_v" in item:
            item["gaussian_noise_v"]["sigma"] = f"{sigma_v} m/s"
    xs.set_operator_defaults({"setup_system": setup})
    graph = xs.build_simulation_graph(ctx)
    xs.run_node(ctx, graph)
    t = xs.read_thermo(graph)
    results.append((sigma_v, t["temperature"], t["pressure"]))
    xs.end(ctx)

if ctx.mpi_rank != 0:   # thermodynamic values are global: print once
    raise SystemExit(0)

print(f"{'sigma_v (m/s)':>14} {'T (K)':>10} {'P (Pa)':>12}")
for sigma_v, temp, press in results:
    print(f"{sigma_v:14.1f} {temp:10.2f} {press:12.4g}")
```

```text
 sigma_v (m/s)      T (K)       P (Pa)
          25.0      10.64    5.438e+06
          50.0      36.71    1.877e+07
         100.0     140.30    7.173e+07
```

## Rigid molecules

Reads the orientation and angular momentum of rigid O₂ molecules:

```python
import numpy as np
import pyexastamp as xs

ctx = xs.init(xs.command_line(xs.find_example("rigid_molecule/O2/o2.msp"), overrides={
    "global": {"max_iteration": 3},
    "simulation_epilog": [{"extract_particle_fields": {"fields": ["orient", "angmom", "couple"]}}],
}))
xs.run(ctx)
p = xs.particles(ctx)
p["orient"].shape                               # (N, 4): unit quaternions w, x, y, z
np.linalg.norm(p["orient"], axis=1)             # all 1
[s["rigid_atoms"] for s in xs.read_species(ctx) if "rigid_atoms" in s]
xs.end(ctx)
```
