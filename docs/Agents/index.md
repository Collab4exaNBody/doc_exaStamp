---
icon: material/robot-outline
---

# AI Agents (MCP)

`exastamp-mcp` is an [MCP](https://modelcontextprotocol.io) server for `exaStamp`. MCP (Model Context Protocol) is the standard way for an LLM agent to call tools. Claude Code, Claude Desktop and most agent frameworks support it, and it works with any model.

The server's job is to make an agent write `exaStamp` input files that **run the first time**, instead of guessing YAML and fixing errors run after run. It gives the agent:

- **Grounding:** what this build supports, the real parameters of every block and operator (with units, defaults and allowed values), the shipped examples, the documentation and the installed potential files.
- **A structured input builder:** the agent describes the simulation (species, crystal, potential, ensemble, outputs) and the server writes a complete, commented input. Box arithmetic, lattice types, grid flavor and block order are derived, so they are right by construction.
- **Layered validation:** static checks in milliseconds, then a strict build of the operator graph, then a 2-step smoke run whose result is checked (finite energies, no temperature explosion, expected number of atoms). Every issue says where it is and, most of the time, how to fix it.
- **Local runs:** saving inputs to a workspace and running them in the background.

- [**Setup**](setup.md): install the server and register it in an MCP client
- [**Workflow**](workflow.md): a complete session, from a request to a running simulation
- [**Tools**](tools.md): every tool, the simulation description, the issue format
- [**Validation**](validation.md): what each layer checks, strict mode, known limits
- [**Evaluation**](evaluation.md): measure an agent on a set of requests

## Why a dedicated server

Without help, `exaStamp` tells an agent little about its mistakes, and tells it late:

| Mistake | Plain `exaStamp` | With the server |
|---|---|---|
| misspelled parameter (`Tstrat`) | silently ignored | error, with the closest valid name |
| unknown unit (`3.3 A`) | value becomes NaN | error, with the valid symbols |
| quantity of the wrong kind (`5 ps` for a length) | accepted | error |
| `bounds` not equal to `grid_dims` × `cell_size` | error at run time | error before running, with the corrected bounds |
| wrong number of lattice `types` | error or crash at run time | error, with the right list |
| misspelled potential file | silent failure | error, listing the installed files |
| atoms duplicated on a box face | runs, temperature explodes | detected by the smoke run |

Part of this also changed in `exaStamp` itself: unknown units, missing data files and missing required parameters now stop the run with a clear message, and unknown parameters are errors in [strict mode](validation.md#strict-mode-for-plain-runs).

## How it works

```mermaid
flowchart LR
    A[LLM agent<br/>any model] <-- MCP, stdio --> S[exastamp-mcp<br/>pure Python]
    S -- catalog, build, smoke run --> W[worker process<br/>pyexastamp]
    S -- write, run --> J[workspace<br/>input.msp, logs]
    S -. reads .-> K[block schemas<br/>examples, docs<br/>potential files]
```

The server process never loads `exaStamp`. Everything that needs it (the operator catalog, graph builds, smoke runs) runs in a short-lived child process, so an abort or a crash in a simulation cannot take the server down. The operator catalog is built once per install and cached.

!!! note "What it costs"
    The server runs locally and is free. Only the model the agent uses is billed, by its provider. In Claude Code or Claude Desktop that is your usual subscription. When you call a model through its API (for instance the [evaluation](evaluation.md) runner), tokens are billed per request.
