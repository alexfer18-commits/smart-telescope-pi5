# Forma artifacts — alt-azimuth pointing mount

Produced with the `forma-hardware` skill: the agent authored a Hardware IR and
Forma normalized it, ran the deterministic electrical checks and rendered the
diagrams.

| File | What it is |
|---|---|
| `wiring.md` | Pin map, driver-to-motor wiring, DIP settings and bring-up order. |
| `wiring.mmd` | Mermaid netlist graph for the current build. |
| `BOM.md` | Electrical bill of materials with prices. |
| `mechanical-notes.md` | Backlash target, frame, print settings, assembly order, limits. |

## State after the NEMA 23 / ZV-E10 II redesign

The NEMA 17 / TMC2209 artifacts (`hardware-ir.json`, `compiled-project.json`,
`validation.json`, `schematic.svg`) described the previous build and were
removed with it rather than left to mislead. The human-readable pages above were
rewritten by hand for the new hardware.

To restore the machine-checked netlist, re-author `hardware-ir.json` with the
`forma-hardware` skill and recompile:

```bash
cd ~/.local/share/forma-oss
FORMA_MCP_URL=http://127.0.0.1:8010/mcp .venv/bin/python \
  .agents/skills/forma-hardware/scripts/forma.py compile \
  /path/to/hardware-ir.json --authoring-agent opencode \
  --output /path/to/compiled-project.json --update-project
```

## Two things to know

- **Port 8010, not 8000.** The configured Forma MCP endpoint
  (`http://127.0.0.1:8000/mcp`) is occupied by an unrelated `football-api`
  Docker service, so every native `forma.*` tool call returns HTTP 404. Forma
  was started from the checkout on port 8010 and driven with its bundled client.
- **The client rewrites its input.** `compile --update-project` replaces the IR
  file you pass with a manifest wrapper (`{project_id, project_ir, ...}`).
  Compiling that wrapper back fails; keep a copy of the bare IR before each
  compile.
