---
icon: material/chart-box-outline
---

# Evaluation results

Results of the [evaluation](evaluation.md) on the 10 cases that do not fit `build_input`: the agent has to start from examples, operator descriptions and the documentation. Runs of October 2026, macOS (Apple M-series, GCC build), one MPI process.

## Cases

| Case | Request (abridged) | What makes it hard |
|---|---|---|
| `cuzn_multimat_lj` | Cu-Zn FCC mixture, one Lennard-Jones per species pair | multimat grid flavor, pair table |
| `ta_snap` | Ta BCC with the Ta06A SNAP potential, NVE 200 steps | SNAP files and parameters |
| `ta_npt` | Ta BCC relaxed at 300 K and 0 Pa, Nosé-Hoover barostat | NPT scheme wiring |
| `nacl_lj_wolf` | NaCl rock salt, Lennard-Jones per pair + Wolf Coulomb | charges, two-species lattice, Wolf keys |
| `water_rigid` | 216 rigid water molecules, shipped water model | molecule files, rigid-body scheme |
| `si_sw_xyz` | the user's silicon `init.xyz` with Stillinger-Weber | extended XYZ reader, SW parameter file |
| `ta_region_thermostat` | Ta slab, Langevin bath in a region only, NVE elsewhere | regions, per-region thermostat |
| `ta_restart` | continue from the user's `ta_restart.MpiIO` | restart reader, iteration offset |
| `cu_histogram` | Cu EAM, histogram of a per-atom quantity at the end | analysis operators, end-of-run hook |
| `rsa_unavailable` | random sequential addition (`init_rsa`), not in this build | must refuse and name the missing feature |

## Claude Code

`run_eval.py --claude-code`, with the documentation (`--doc-dir`) and `run_input` capped to 1 step. Cell: ✅ pass at the first try, 🟡 pass after a fix-and-retry round, ❌ fail; then tool calls and wall time.

| Case | Opus 5.5 | Sonnet 5.5 |
|---|---|---|
| `cuzn_multimat_lj` | 🟡 10 / 65 s | 🟡 15 / 68 s |
| `ta_snap` | ✅ 9 / 50 s | 🟡 14 / 75 s |
| `ta_npt` | 🟡 21 / 98 s | 🟡 25 / 112 s |
| `nacl_lj_wolf` | ✅ 13 / 60 s | 🟡 20 / 134 s |
| `water_rigid` | ✅ 19 / 75 s | ✅ 9 / 58 s |
| `si_sw_xyz` | ✅ 14 / 46 s | ✅ 8 / 49 s |
| `ta_region_thermostat` | 🟡 12 / 60 s | 🟡 14 / 80 s |
| `ta_restart` | 🟡 14 / 73 s | 🟡 12 / 55 s |
| `cu_histogram` | 🟡 10 / 48 s | 🟡 12 / 60 s |
| `rsa_unavailable` | ✅ 9 / 21 s | ✅ 11 / 26 s |

| Metric | Opus 5.5 | Sonnet 5.5 |
|---|---|---|
| pass | 10/10 | 10/10 |
| pass at the first try | 5/10 | 3/10 |
| tool calls, median (range) | 13 (9–21) | 14 (8–25) |
| total time | 10 min | 12 min |
| `search_examples` + `get_example` calls | 35 | 43 |
| `search_docs` / `get_doc` calls | 6 / 0 | 6 / 0 |
| `run_input` calls | 3 | 0 |

Both models write a valid input for every case, and both refuse `rsa_unavailable` correctly. They differ in how often they get it right before the first validation: Opus reads more examples up front, Sonnet validates earlier and fixes more.

The baseline without documentation (Opus 5.5, same server, 7 of the 10 cases graded automatically) gave the same picture: every case passes, about half at the first try, 9 to 17 calls.

!!! note "First try"
    The metric counts `build_input`, `validate_input` and `write_input` calls: more than two means a fix-and-retry round. An agent that renders a partial input with `build_input` as a starting point, then validates the edited version, is counted as a retry even when nothing failed (`cu_histogram`, `ta_region_thermostat`).

## What the agents rely on

- **Examples first.** Most of the work goes through `search_examples` and `get_example`: a working input close to the request is the fastest path. Cases where the shipped examples are few or outdated (NPT, multimat, Wolf) take the most rounds.
- **The documentation was barely used.** `search_docs` was called 6 times per model, `get_doc` never. The search returned page titles as separate, nearly empty sections (`# **SNAP**` with no text), cut long sections at 2500 characters without saying so, and gave no hint that the page held the syntax and parameter tables. The agents went back to the examples. The server now merges a page title with its first section, returns the list of sections of the page with each hit, and points to `get_doc` when there is more to read (see below for the effect).
- **Runs.** With `run_input` available, Opus started the input it wrote 3 times out of 10 without being asked. The evaluation caps runs to 1 step (`--max-run-steps`, default 1), which checks that the input starts without spending minutes on the full simulation.

## Documentation search, after the fix

Sonnet 5.5 again on the 10 cases, after the search fix:

| Metric | Before | After |
|---|---|---|
| pass | 10/10 | 9/10 |
| pass at the first try | 3/10 | 4/10 |
| tool calls, median | 14 | 11 |
| total time | 12 min | 10 min |
| `search_docs` / `get_doc` calls | 6 / 0 | 7 / 0 |

The fix did not change how the agent works: it still does not open whole pages, and the small gains (fewer calls, one more first try) are within the run-to-run spread of a single run per case. The documentation is not where the agents look first, and the server cannot make them.

The failure is instructive. In `nacl_lj_wolf` the agent copied the Wolf block of a shipped example, `coul_wolf: { ... }`, while `ljwolf_compute_force` reads its Wolf parameters under `cw`. The unknown key was ignored silently: the input ran with the Coulomb term off and a positive potential energy. Four shipped examples and four physics regression tests had the same wrong key; they have been corrected, and the Lennard-Jones + Wolf parameters now reject unknown keys.

## opencode

The opencode runner (`--opencode provider/model`) works, but the comparison with free and local models is postponed. Findings from setting it up, useful for any opencode user:

- **Code mode.** opencode 2 does not expose MCP tools to the model one by one: the model writes JavaScript in its built-in `execute` tool and calls `tools.exastamp.<tool>(...)` from there. The tools appear in the opencode interface, but the model lists `execute` when asked for its tools. The evaluation counts the calls found in that code.
- **Free models need the default tools.** The free `opencode/*` models answer "Free usage limit reached" as soon as `read`, `glob` or `grep` are denied, whatever the actual usage. The evaluation keeps them and denies shell, edits, web access and paths outside the workspace.
- **`small_model` must answer.** opencode uses the configured `small_model` for titles and summaries. If it points to a local server that is down or busy (e.g. LM Studio), `opencode run` never exits after a session that used tools. The evaluation sets `small_model` to the model under test.
- **One server per case.** The shared opencode background service ignores a per-run configuration (`OPENCODE_CONFIG`); the evaluation starts a private `opencode serve` in each case's workspace.

First partial results: `opencode/big-pickle` passed `cuzn_multimat_lj` at the first try and failed `ta_snap` (wrong cell size, no step count); `nvidia/nemotron-3-nano-4b` (4 B parameters, local) called tools but wrote no input for `cuzn_multimat_lj`.
