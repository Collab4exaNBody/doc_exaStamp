---
icon: material/book-open-variant
---

# API reference

`pyexastamp` re-exports the functions of `pyonika` and `pyexanbody` listed below, so `import pyexastamp as xs` is usually enough. Functions marked *pyonika* are also available as `pyonika.<name>`.

## Running

| Function | Description |
|---|---|
| `command_line(msp, *args, program="pyexastamp", overrides=None, config=None)` | Arguments for `init()`. `overrides` is merged on top of the input file's operator definitions; `config` sets `configuration:` options; `args` are appended verbatim |
| `run_file(msp, overrides=None, program="pyexastamp", **config)` | `init`, `run`, `end`; returns 0 on success |
| `init(argv) → ApplicationContext` | Load input files and plugins, build the simulation graph |
| `run(ctx)` | Execute the graph built by `init` |
| `run_node(ctx, graph)` | Execute a graph built by `build_simulation_graph` |
| `end(ctx)` | Finalize and release memory |
| `capture_output(stream=None, stderr=True)` | *pyonika*. Context manager redirecting output written by C++ to `stream` (default `sys.stdout`) |

## Results

| Function | Returns |
|---|---|
| `read_thermo(ctx_or_graph, node=None)` | thermodynamic state, see [Reading results](results.md#thermodynamic-state) |
| `read_species(ctx_or_graph, node=None)` | list of species dictionaries |
| `read_molecules(ctx_or_graph, node=None)` | flexible molecule definitions |
| `particles(ctx_or_graph, node=None)` | per-particle fields copied by `extract_particle_fields` |
| `read_cell_values(graph, field)` | per-cell field of a `grid_cell_values` slot, ghost cells removed |
| `slot_as_array(slot)` | Python object for a slot of a registered type, else `None` |

## Examples and environment

| Name | Description |
|---|---|
| `examples(category=None, contains=None)` | installed `.msp` files, relative to `XSP_DATA_DIR`; `category` is one of `EXAMPLE_CATEGORIES` |
| `find_example(name)` | absolute path from a relative path or a unique file name |
| `XSP_INSTALL_DIR`, `XSP_DATA_DIR` | `exaStamp` install prefix and its `data` directory |
| `EXAMPLE_CATEGORIES` | `("samples", "tutorial", "regression_new")` |
| `setup_env(prefixes)` | *pyonika*. Add install prefixes to the onika search paths (done at import) |

## Graph and operators

| Function / class | Description |
|---|---|
| `available_operators()` | sorted names of registered operators |
| `describe_operator(name)` | *pyonika*. Documentation and slots of an operator |
| `make_operator(name, config={})` | create a standalone operator |
| `get_operator_defaults()` / `set_operator_defaults(dict)` | read / merge operator definitions |
| `build_simulation_graph(ctx, simulation=None)` | build a graph from the input's `simulation` or from a list |
| `ApplicationContext` | `graph`, `node(path)`, `error_code`, `mpi_rank`, `mpi_nprocs`, `cpucount`, `ngpus` |
| `OperatorNode` | `name()`, `pathname()`, `documentation()`, `describe()`, `in_slots()`, `out_slots()`, `slot_values(typed=False)`, `slot_as_array(name)`, `apply_graph(callback)`, `depth()` |
| `OperatorSlotBase` | `name()`, `type_name()`, `direction()`, `is_required()`, `has_value()`, `value()`, `value_as_string()`, `documentation()`, `describe()` |
| `OnikaError` | exception raised by onika errors, subclass of `RuntimeError` |
