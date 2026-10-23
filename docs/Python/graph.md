---
icon: lucide/workflow
---

# Simulation graph

An `exaStamp` simulation is a graph of operators (see [Building blocks](../Beginner/GettingStarted/building_blocks.md)). The Python API gives access to that graph. You can:
- inspect available operators and their parameters;
- walk the graph built from an input file;
- change operator definitions before building a graph yourself.

Operators come from plugins, which `init()` loads, so call `init()` first.

## Available operators

```python
ctx = xs.init(xs.command_line(xs.find_example("eam_vniitf/single_specy.msp")))   # any input file
ops = xs.available_operators()            # sorted list of names
[o for o in ops if "thermostat" in o]
```

`describe_operator` returns an operator's documentation and its slots (parameters, inputs and outputs):

```python
import pyonika
d = pyonika.describe_operator("langevin_thermostat")
print(d["documentation"])
for s in d["slots"]:
    print(s["name"], s["type"], s["direction"], s["required"], s["value"], s["documentation"])
```

Each slot is described by:
- `name`;
- `type`, a readable C++ type such as `double` or `std::vector<double>`;
- `direction`: `in`, `out` or `inout`;
- `required`;
- `value`: its default value parsed as YAML, or `None`;
- `documentation`.

The same information is printed by `exaStamp --help <operator>`.

## Walking the graph

`ctx.graph` is the root of the graph built by `init()` (named `exaStamp_simulation` with the default configuration), and `ctx.node(path)` returns an operator from its path:

```python
ctx.graph.apply_graph(lambda op: print("  " * op.depth() + op.name()))

op = ctx.node("exaStamp_simulation.first_iteration.simulation_thermodynamic_state")
for name, slot in op.in_slots():
    print(name, slot.type_name(), slot.value())
# mpi     ompi_communicator_t*   0x106eac178
# grid    Grid<soatl::FieldIds<ep,ax,ay,az,vx,vy,vz,id,type>>   <?>
# domain  Domain   bounds=(0,0,0)-(60,60,60), dims=10,10,10, cell_size=6, ...
```

Operator paths are printed by `apply_graph` as above, or found with `op.pathname()`.

Nodes and slots obtained this way stay valid as long as Python references them, even after `end()`; they then hold no value.

## Operator definitions

Every top-level key of an input file (except `configuration` and `simulation`) is an operator definition. `get_operator_defaults()` returns all definitions loaded by `init()` as a dictionary, and `set_operator_defaults()` merges new ones into them:

```python
defs = xs.get_operator_defaults()
defs["global"]["dt"]                     # '1.0e-3 ps'

xs.set_operator_defaults({"global": {"max_iteration": 200}})
```

Values read this way can be modified and passed back unchanged. Strings stay strings (`"yes"`, `"007"`, `"1.0 ang"`), integers and floats keep their type.

## Building and running a graph

Definitions changed after `init()` are used by graphs built afterwards. `build_simulation_graph(ctx)` rebuilds the simulation of the input file, and `run_node` runs it:

```python
ctx = xs.init(xs.command_line("my_input.msp"))
setup = xs.get_operator_defaults()["setup_system"]
# ... modify the list (e.g. lattice size) ...
xs.set_operator_defaults({"setup_system": setup})

graph = xs.build_simulation_graph(ctx)
xs.run_node(ctx, graph)
thermo = xs.read_thermo(graph)
xs.end(ctx)
```

`build_simulation_graph(ctx, [...])` also accepts an explicit list of operators, written like the `simulation:` block of a `.msp` file.

To change parameters of an input file, the `overrides` argument of `command_line` / `run_file` is usually simpler (see [Running simulations](running.md)). Rebuilding the graph is useful when Python needs to inspect definitions before deciding what to change, as in the [temperature sweep example](examples.md#parameter-sweep).
