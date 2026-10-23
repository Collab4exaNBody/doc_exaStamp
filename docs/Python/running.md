---
icon: lucide/square-play
---

# Running simulations

## End to end

`run_file` runs an input file as the `exaStamp` executable would: initialization, run, finalization. It returns `0` on success.

```python
import pyexastamp as xs

xs.run_file("my_input.msp")
xs.run_file("my_input.msp", omp_num_threads=4)           # configuration options
```

## Overriding the input file

`overrides` is a nested dictionary merged on top of the operator definitions of the input file, exactly as if the same keys were written at the end of the file. Use it to change a parameter without editing the file:

```python
xs.run_file("my_input.msp", overrides={
    "global": {"max_iteration": 5000, "dt": "0.5e-3 ps"},
    "langevin_thermostat": {"T": "600 K"},
})
```

Values follow the `.msp` syntax: quantities with units are strings (`"600 K"`), numbers and booleans can be plain Python values.

!!! note "Lists are replaced, not merged"
    Overriding a list (e.g. `setup_system`, `compute_force`) replaces the whole list; mappings are merged key by key. As in `.msp` files, prefixing the key with `+` appends to the list instead: `{"+simulation_epilog": [...]}`.

Keyword arguments other than `overrides` are `configuration:` options, e.g. `omp_num_threads=4` or `logging={"debug": True}`.

## Keeping the simulation alive

To read results, split the run into `init`, `run` and `end`. `command_line` builds the arguments of `init` with the same `overrides` and `config` options:

```python
ctx = xs.init(xs.command_line("my_input.msp", overrides={"global": {"max_iteration": 100}}))
if ctx.error_code >= 0:          # the input asked to stop early (e.g. --help)
    raise SystemExit(ctx.error_code)
xs.run(ctx)
thermo = xs.read_thermo(ctx)     # see Reading results
xs.end(ctx)
```

`init` loads the input files and plugins and builds the simulation graph. `run` executes it, and `end` finalizes it (profiling summary if enabled) and releases memory.

## Several runs in one process

`init` / `run` / `end` can be repeated. MPI is initialized once when `pyexastamp` is imported and finalized when Python exits.

```python
results = {}
for T in (300, 600, 900):
    ctx = xs.init(xs.command_line("my_input.msp", overrides={"langevin_thermostat": {"T": f"{T} K"}}))
    xs.run(ctx)
    results[T] = xs.read_thermo(ctx)["pressure"]
    xs.end(ctx)
```

## Installed examples

The input files installed with `exaStamp` (`data/samples`, `data/tutorial`, `data/regression_new`) can be listed and located:

```python
xs.examples(contains="eam")                    # paths relative to xs.XSP_DATA_DIR
xs.examples("tutorial")
xs.find_example("rigid_molecule/O2/o2.msp")    # absolute path
```

## Errors

In a single-process run, errors raise `pyonika.OnikaError` (a subclass of `RuntimeError`) instead of stopping the program, and the Python session can continue. This covers:
- a missing or malformed input file;
- an unknown operator;
- incompatible parameters;
- an operator's fatal error.

```python
try:
    ctx = xs.init(["pyexastamp", "broken.msp"])
except xs.OnikaError as e:
    print("input rejected:", e)
```

After an error raised by `run`, the simulation is in an undefined state. Call `end(ctx)` and start again from `init`.

!!! warning "MPI runs"
    With several MPI processes, and inside multithreaded regions, a fatal error still aborts the whole run: the other processes could not continue anyway.

## Capturing the log

`exaStamp` writes its log from C++, directly to the terminal, so Jupyter notebooks and Python loggers don't see it. `capture_output` redirects it while a block runs:

```python
import io, pyonika

log = io.StringIO()
with pyonika.capture_output(log):
    xs.run(ctx)
print(log.getvalue().splitlines()[-5:])
```

## MPI

Run the Python script with `mpirun` like the executable:

```bash
mpirun -np 4 python my_script.py
```

Every process runs the script. The functions in [Reading results](results.md) return the data of the calling process:
- thermodynamic values are global, identical on every process;
- particle fields contain the local particles only, unless `extract_particle_fields` is given `gather: true` (see [Particle fields](results.md#particle-fields)).

Use `ctx.mpi_rank` to print or save results from one process only:

```python
if ctx.mpi_rank == 0:
    print(xs.read_thermo(ctx)["temperature"])
```

An uncaught Python exception on one process aborts all of them (`MPI_Abort`) after printing its traceback, so the other processes don't wait forever.
