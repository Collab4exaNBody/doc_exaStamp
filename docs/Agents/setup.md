---
icon: material/connection
---

# Setup

## Install

The server ships with `pyexastamp`, as the optional `mcp` extra. First build and install the [Python API](../Python/install.md), then install the extra in the same virtual environment:

```bash
pyexastamp/bin/pip install "/path/to/install-exastamp/python[mcp]"
```

This adds the [`mcp`](https://pypi.org/project/mcp/) SDK and `pyyaml`, and the `exastamp-mcp` command. The generic building blocks (worker, catalog, unit checks) are in `onika_mcp`, installed with `pyonika`.

## The `exastamp-mcp` command

```bash
exastamp-mcp --workspace my_runs --doc-dir /path/to/doc_exaStamp/docs
```

| Option | Default | Meaning |
|---|---|---|
| `--workspace DIR` | current directory, or `EXASTAMP_MCP_WORKSPACE` | where inputs are written and run; paths outside it are refused |
| `--doc-dir DIR` | `EXASTAMP_DOC_DIR` | the `docs/` folder of this documentation, for `search_docs`; optional |
| `--max-run-steps N` | `EXASTAMP_MCP_MAX_RUN_STEPS`, no cap | cap every `run_input` to N time steps (the agent's runs only check that the input starts) |
| `--index-examples` | | build every shipped example once, record which ones work with this build, and exit |

The server speaks MCP over stdio: an MCP client starts it, you do not run it by hand except for `--index-examples`.

!!! tip "Index the examples once"
    Some shipped examples do not build with every install (plugin not compiled, outdated parameters). Run `exastamp-mcp --index-examples` once after each install (about a minute): `search_examples` then marks them `builds: false` and ranks them last. The result is cached with the operator catalog in `~/.cache/onika-mcp`, keyed by the plugin and configuration directories, so a rebuilt install refreshes it.

## Register the server

=== "Claude Code"

    In the project directory:

    ```bash
    claude mcp add exastamp -- /path/to/pyexastamp/bin/exastamp-mcp --workspace .
    ```

    or commit a `.mcp.json` next to your inputs:

    ```json
    {
      "mcpServers": {
        "exastamp": {
          "command": "/path/to/pyexastamp/bin/exastamp-mcp",
          "args": ["--workspace", "."],
          "env": { "EXASTAMP_DOC_DIR": "/path/to/doc_exaStamp/docs" }
        }
      }
    }
    ```

=== "OpenCode"

    Add an `mcp` section to `~/.config/opencode/opencode.json` (all projects) or to an `opencode.json` at the project root:

    ```json
    {
      "$schema": "https://opencode.ai/config.json",
      "mcp": {
        "exastamp": {
          "type": "local",
          "command": ["/path/to/pyexastamp/bin/exastamp-mcp", "--workspace", "."],
          "environment": { "EXASTAMP_DOC_DIR": "/path/to/doc_exaStamp/docs" },
          "enabled": true,
          "timeout": 600000
        }
      }
    }
    ```

    `timeout` (milliseconds) also bounds each tool call: the default of 30 s is too short for `index_examples` and for the first catalog build. Check with `opencode mcp list`, which should show `exastamp connected`.

=== "Claude Desktop"

    Add the same `mcpServers` entry to `claude_desktop_config.json` (Settings, Developer, Edit Config), with an absolute `--workspace`, then restart the application.

=== "Your own framework"

    Any MCP client works. With the Python `mcp` SDK:

    ```python
    import asyncio
    from mcp import ClientSession
    from mcp.client.stdio import stdio_client, StdioServerParameters

    async def main():
        server = StdioServerParameters(command="/path/to/pyexastamp/bin/exastamp-mcp",
                                       args=["--workspace", "my_runs"])
        async with stdio_client(server) as (read, write):
            async with ClientSession(read, write) as session:
                await session.initialize()
                tools = await session.list_tools()      # hand these to your model
                result = await session.call_tool("list_potential_files", {"element": "Cu"})
                print(result.content[0].text)

    asyncio.run(main())
    ```

    The recommended workflow is sent to the client as the server's instructions, and is also available as the `get_workflow` tool and the `build_exastamp_input` prompt, so it reaches models that ignore server instructions.

!!! note "Environment"
    Do not source `setup-env.sh` for the server: `pyexastamp` finds its plugins, configuration and data from its install prefix. If `ONIKA_PLUGIN_PATH`, `ONIKA_CONFIG_PATH` or `ONIKA_DATA_PATH` are set, they take precedence, as for the Python API.

## Using it in Claude Code or OpenCode

Start the agent in the directory where you want the inputs (the workspace is `.` in the configurations above), then ask in plain words:

> *Write an exaStamp input for Cu FCC, 10×10×10 cells, Cu EAM potential, Langevin NVT at 600 K for 20 ps, xyz snapshots every 1 ps, save it as cu_nvt.msp and run the first 100 steps.*

Guidelines:

- **Name the server the first time** ("use the exastamp tools") if the agent starts writing YAML by itself; once it has called `get_workflow` it follows the workflow.
- **Give the physics, not the YAML:** species, crystal and size, potential (or "the Ta EAM file of Ravelo"), ensemble and temperature, duration and time step, outputs. Missing values get documented defaults, which the agent reports in the notes of `build_input`.
- **Ask for the validation summary:** "show me the validation report" makes the agent quote the issues and the smoke-run thermodynamics instead of just saying "done".
- **Keep long runs outside the agent:** `run_input` is for short checks; for production runs, ask for the input only and run it yourself (`exaStamp input.msp`, `mpirun`, a batch job).
- **Permissions:** the read-only tools can be allowed permanently. `write_input` and `run_input` only act inside the workspace. In Claude Code, `/permissions` or `{"permissions": {"allow": ["mcp__exastamp"]}}` in `.claude/settings.json` allows them all; in OpenCode, the `permission` section of the configuration does the same.
- **Local models (OpenCode with LM Studio, Ollama…):** choose a model with reliable tool calling. Small models do best with `build_input`, which needs one structured call, rather than editing YAML by hand. If the model loses track, `get_workflow` puts the rules back in its context.

!!! tip "With OVITO"
    The server combines well with [OVITO Pro's MCP server](https://www.ovito.org) (`ovito-mcp`, installed with `pip install ovito-mcp` in the same environment and registered the same way): one agent writes and runs the simulation with `exastamp`, then opens the snapshots in a running OVITO Pro session to analyse and render them.
