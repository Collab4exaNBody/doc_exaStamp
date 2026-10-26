---
icon: material/clipboard-check-outline
---

# Evaluation

`exaStamp/python/mcp_eval/` measures how well an agent turns requests into working inputs. It holds 30 requests, each with machine-checkable expectations: 20 fit `build_input` (from a plain EAM crystal to a non-cubic tin cell or a temperature ramp), 10 do not (SNAP, NPT, multimat, rigid water, restart, regions, an unavailable feature...). Results: [Evaluation results](results.md).

## Cases

`cases.yaml` lists the requests:

```yaml
- id: ta_bcc_eam_nvt
  prompt: "Ta BCC, 20x20x20 unit cells, EAM potential of Ravelo 2013 (Ta1), Langevin NVT at 300 K for 10 ps with a 1 fs time step, xyz snapshot every 1 ps."
  expect: {potential: eam_alloy_force, scheme: verlet_lnvt, species: [Ta], structure: BCC,
           atoms: 16000, temperature: 300, steps: 10000, snapshot: write_snapshot_xyz}
  reference:            # a SimulationSpec that meets the expectations
    species: [{name: Ta}]
    system: {kind: lattice, structure: BCC, lattice_parameter: 3.3026 ang, repeats: [20, 20, 20]}
    ...
```

A case passes when the agent saved `input.msp` in its workspace, the input passes the smoke validation, and every expectation holds: force operator in `compute_force`, numerical scheme, declared species, lattice structure, atom count after the smoke run, target temperature, `max_iteration`, snapshot writer.

## Running

```bash
cd exaStamp/python/mcp_eval
python run_eval.py --reference                 # no model: every case is feasible with this install
python run_eval.py --claude-code               # Claude Code drives the server, with your Claude account
python run_eval.py --claude-code --only ta_bcc_eam_nvt,sn_2bct --workspaces runs --out results.json
python run_eval.py --api-model claude-opus-5-5 # Anthropic API, billed per token
python run_eval.py --opencode opencode/big-pickle   # opencode, any provider/model it knows
python run_eval.py --claude-code --doc-dir ../../../doc_exaStamp/docs   # with search_docs
```

```text
PASS ta_bcc_eam_nvt         calls= 0 first_try=True
PASS cu_fcc_eam_nve         calls= 0 first_try=True
...
20/20 pass, 20/20 pass first try, workspaces in /tmp/exastamp-mcp-eval-...
```

| Metric | Meaning |
|---|---|
| pass | the case passes (see above) |
| first try | passed with a single build or validate call before the write: no fix-and-retry round |
| calls | number of tool calls |

`--reference` writes each case's reference spec with `build_input` and grades it. It calls no model and costs nothing; it checks that the cases and the install agree.

`--claude-code` runs each case with the Claude Code CLI (`claude -p`), signed in with your Claude account: it counts against your subscription's usage limits and is not billed per token. API key variables are removed from its environment, so it cannot fall back to API billing. It sees only the `exastamp` tools (built-in tools are disabled), and `--model` selects the model (e.g. `--model sonnet`). Each case takes 20 to 60 s.

`--opencode provider/model` runs each case with the opencode CLI, against a private `opencode serve` started in the case's workspace with its own configuration: only the `exastamp` MCP server, shell, edits, web access and paths outside the workspace denied. The free `opencode/*` models and local models (e.g. `lmstudio/...`) cost nothing. opencode calls MCP tools from JavaScript in its `execute` tool; the calls are counted from that code. Each case's opencode events are kept in `opencode-events.jsonl` in its workspace.

Options common to the agent modes:

| Option | Default | Effect |
|---|---|---|
| `--doc-dir DIR` | `$EXASTAMP_DOC_DIR` | `doc_exaStamp/docs`: enables `search_docs` and `get_doc` |
| `--max-run-steps N` | 1 | the server caps `run_input` to N steps: an agent's run only checks that the input starts (0: no cap) |
| `--model` | Claude Code's default | with `--claude-code`: model alias or name (`opus`, `sonnet`) |
| `--only a,b` | all cases | run these cases |
| `--workspaces DIR` | temporary | keep each case's workspace in `DIR/<case>` |
| `--out FILE` | | write the results (JSON) |

`--api-model` calls the Anthropic API directly through the `anthropic` SDK (`pip install "anthropic[mcp]"`, API key needed). The API bills every request per token, and an agent resends the tool definitions and the whole conversation at each step: count roughly 0.5 to 2 dollars per case.

## Your own framework

The grader does not depend on how the input was produced. Run your framework, with any model, on the prompts of `cases.yaml`, saving each result as `input.msp` in one directory per case, then grade:

```python
import yaml
from onika_mcp.catalog import Catalog
from run_eval import grade

catalog = Catalog("pyexastamp")
for case in yaml.safe_load(open("cases.yaml")):
    print(case["id"], grade(case, f"runs/{case['id']}", catalog))
```

## Extending

- **A request:** add a case to `cases.yaml` with its `reference`, and check it with `--reference`.
- **A block:** add its schema to `exaStamp/python/exastamp_mcp/schemas.yaml` (types, unit dimensions, defaults, allowed values, a snippet). The test suite checks every snippet.
- **A rule:** add it to `exastamp_mcp/checks.py`, with a failing and a fixed input in `exaStamp/python/tests/test_mcp.py`.
