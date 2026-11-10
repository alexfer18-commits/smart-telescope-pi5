# Forma artifacts — alt-azimuth pointing mount

Produced with the `forma-hardware` skill: the agent authored the Hardware IR and
Forma normalized it, ran the deterministic electrical checks and rendered the
diagrams.

| File | What it is |
|---|---|
| `hardware-ir.json` | Agent-authored Hardware IR (v0.2, 27 components, 22 nets). The editable source. |
| `compiled-project.json` | Forma's normalized, persisted result (project `15306a31-3dc4-464d-9c7b-1bcc18566e28`). |
| `validation.json` | Deterministic electrical validation: no critical, warning or info findings. |
| `wiring.mmd` | Mermaid netlist graph. |
| `schematic.svg` | SVG schematic render. |
| `BOM.md` | Human-readable bill of materials with prices and totals. |
| `wiring.md` | Pin map, driver-to-motor wiring, Vref and bring-up order. |
| `mechanical-notes.md` | Balance target, frame, print settings, assembly order, limits. |

## Recompiling after an IR edit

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
  The artifacts are genuine Forma output; only the transport differs.
- **The client rewrites its input.** `compile --update-project` replaces the IR
  file you pass with a manifest wrapper (`{project_id, project_ir, ...}`).
  Compiling that wrapper back fails, and `hardware-ir.json` here was rebuilt
  from `compiled-project.json` → `project_ir` for that reason. Keep a copy of
  the bare IR before each compile.
- **Guidescope category.** `OPT1` is `Optics` with one passive `BARREL` pin
  (dovetail, no electrical terminals). The validator's rule is "pins are only
  optional for mechanical parts", not "optics must be electrical".
- **CAD stage.** The optional OpenCAD adapter reported `failed` in the compile
  metadata; no STEP/STL model was produced. Mechanical dimensions here are
  design estimates from `docs/mechanical_analysis.md`, not CAD-verified.
