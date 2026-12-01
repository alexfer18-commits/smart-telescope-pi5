# smart-telescope-pi5

**Autores:** Tuma Zambrano Nashla Carolina (NTUMA6749@pucesm.edu.ec) · Alex Fernando Ricaurte Segovia (africaurte@pucesm.edu.ec)
**Afiliación:** Pontificia Universidad Católica del Ecuador, Sede Manabí, Portoviejo, Ecuador

A low-cost, autonomous pointing instrument: a Raspberry Pi 5 solves the sky
locally and closes the loop on two NEMA 23 steppers behind 10:1 planetary
gearboxes, with a Sony ZV-E10 II as the imaging sensor. The repository contains
the mechanical design, the control software, the inference benchmark, and the
protocol for the comparative study of CPU, accelerator, and cloud inference.

The scientific claim this code exists to test: **in a low-cost mount the
mechanical error that survives is backlash, not torque, and a learned residual
model corrects it better than buying a better gearbox.** The second half of that
sentence is measured against three inference substrates, because the correction
has to run somewhere.

## What is here

```
smart-telescope-pi5/
├── hardware/            OpenSCAD mounts, BOM, assembly guide
│   ├── params.scad              shared dimensions (Pi 5, Hailo, ZV-E10 II, NEMA 23, gearbox)
│   ├── nema23_gearbox.scad      gearbox bracket (ribbed foot) + 8→8 mm coupler
│   ├── az_axis_assembly.scad    azimuth: base, tower, deck, hub, thrust ring, platter
│   ├── alt_axis_assembly.scad   altitude: fork, 8 mm shaft, 608 bearings, saddle
│   ├── payload_mount.scad       Pi 5 tray + 11 mm Hailo standoffs, vented
│   ├── ASSEMBLY_GUIDE.md        inventory, 10 steps, warnings, pre-power checklist
│   ├── SHOPPING_LIST.md         prioritised, $195 critical path
│   ├── BOM.md                   $264 without accelerator, $334 with
│   ├── forma/                   pin map, DIP settings, bring-up order, electrical BOM
│   └── cad/                     9 .stl: 7 printable parts + 2 axis assemblies
├── firmware/            optional MCU step-pulse bridge
│   ├── stepper_bridge.ino       line protocol, per-step acknowledgement
│   └── README.md                TB6600 DIP table, protocol, why a bridge at all
├── pi5-software/        the instrument
│   ├── plate_solver.py          detect → solve → error in arcmin
│   ├── motor_controller.py      gpiozero / serial / mock back ends
│   ├── pid_controller.py        anti-windup, filtered derivative
│   ├── mqtt_bridge.py           validated commands, TLS, no retained replay
│   ├── dashboard.py             FastAPI + Plotly, token-gated
│   └── tests/                   22 tests; 6 need a running broker
├── ml-model/            detector export and quantization
│   ├── quantize_int8.py         static INT8, calibration = angular error
│   └── check_equivalence.py     FP32 vs INT8 in arcseconds
├── benchmarks/
│   ├── compare_inference.py     synthetic harness → data/ + figures/
│   └── run_real_measurements.py measured latency/energy on the Pi (no fallback)
├── experiments/         protocol v2/v3, simulator, ANOVA, workbook, measurement plan
├── figures/             benchmark comparison, assembly plates, torque, ANOVA v3
├── mobile-app/          Expo console: connect, status, history
├── docker/              mosquitto (TLS + ACLs), dashboard, InfluxDB, Grafana
├── docs/                architecture.md, security_report.md, mechanical_analysis.md
└── scripts/             deploy.sh · gen_certs.sh · setup_mqtt_auth.sh
```

**E2 needs hardware that is not the telescope.** The Hailo-8L executes a `.hef`
compiled by the Dataflow Compiler, which only runs on x86_64 Linux. The Pi is an
inference target, never a compiler target: the experiment requires a VM, a remote
server, or a dedicated x86 machine. See `docs/architecture.md`, "Hailo-8L
Compilation Constraint".

## Bill of materials

| Part | Qty | USD | Status |
|---|---|---|---|
| Raspberry Pi 5, 8 GB | 1 | 80 | owned |
| Sony ZV-E10 II + E PZ 16-50 mm | 1 | — | owned, not counted |
| Hailo-8L AI HAT+ | 0–1 | 70 | to buy |
| NEMA 23 JK57HS76-3004X-04, 1.9 N·m | 2 | 60 | owned |
| TB6600 driver, 9–42 V, 1/32 | 2 | 20 | owned |
| **Planetary gearbox 10:1** | 2 | 130 | **to buy** |
| 24 V / 10 A supply + 24→5 V buck | 1 | 42 | to buy |
| 2020 frame, bearings, shaft, fasteners | 1 | 65 | to buy |
| 2 × AS5600 + TCA9548A, GY-91, GPS, TFT | 1 | 55 | mixed |
| INA219 shunt | 1 | 5 | to buy |

**≈ $484 without the accelerator, ≈ $554 with it**; **$264 left to buy** ($334
with the HAT), because the Pi 5, both NEMA 23, both TB6600, the camera and most
of the sensors are already owned. `hardware/SHOPPING_LIST.md` sequences the
order and `hardware/BOM.md` carries the supplier links.

The gearbox is the purchase that decides the project. It multiplies torque by
ten and resolution by ten, and introduces the backlash the paper is about. No
gearbox, no experiment.

## Mechanical design

[`docs/mechanical_analysis.md`](docs/mechanical_analysis.md) works the numbers
before anything is printed:

- **Torque is solved.** 1.9 N·m × 10 × 0.9 = **17.1 N·m** at the output against
  0.74 N·m of gravity load for the camera 100 mm off-axis: **23× margin, with no
  counterweight**. The previous NEMA 17 design was short by 17× and could only
  work balanced.
- **Resolution is solved.** 1.8° / 32 / 10 = **0.3375 arcmin/step**, and the
  ±5 % step-angle error lands at ±0.54 arcmin. Together they spend under 9 % of
  the 10 arcmin budget. 1/32 is the TB6600 maximum and it is enough; there is no
  UART to ask for more.
- **Backlash is the new limit.** A gearbox declaring 15 arcmin at the output
  spends **150 % of the budget** on its own. No current, microstep or PID
  setting removes it. That is the problem the learned residual model attacks,
  and the reason the AS5600 sits on the output shaft.
- **Structure.** 2020 extrusion deflects 0.036 mm over 200 mm (0.9 arcmin) under
  the 7.36 N payload; printed PETG over the same span deflects 0.74 mm
  (19 arcmin). Long cantilevers are aluminium, short ones can be printed.

[`figures/torque_comparison.pdf`](figures/torque_comparison.pdf) plots the
required torque against both drives; it is generated by
`figures/torque_comparison.py`.

`hardware/ASSEMBLY_GUIDE.md` is the build order and `hardware/forma/wiring.md`
the electrical half (DIP switches before the motor is connected, GND before
VCC); the guide also carries the torque per fastener.
`figures/assembly_exploded.png` / `figures/assembly_side_view.png` are drawn from
the same dimensions as the `.scad` files by `figures/assembly_diagrams.py`.
The `.scad` files are **rendered**: all 9 STLs in `hardware/cad/` were
regenerated with OpenSCAD 2026.10.11 and reported `Status: NoError` (manifold).
Ready-to-print STLs are committed for every part, plus the two complete axis
assemblies, so nothing needs exporting before printing or viewing.

## Document index

Read the documents in this order. The compiled `.pdf` and `.docx` files are
generated from the `.md` files below — edit the Markdown, then regenerate.

| Orden | Documento | Para qué sirve |
|---|---|---|
| 1 | [`README.md`](README.md) | Índice del repositorio y procedimiento de ejecución |
| 2 | [`Propuesta_Telescopio_IA/Propuesta_Final_v3_ES.md`](Propuesta_Telescopio_IA/Propuesta_Final_v3_ES.md) | Paper en español (`.pdf`, `.docx`) |
| 3 | [`Propuesta_Telescopio_IA/Propuesta_Final_v3.md`](Propuesta_Telescopio_IA/Propuesta_Final_v3.md) | Paper en inglés (`.pdf`, `.docx`) |
| 4 | [`Propuesta_Telescopio_IA/Propuesta_Presentacion.md`](Propuesta_Telescopio_IA/Propuesta_Presentacion.md) | Presentación Beamer (`.pdf`) |
| 5 | [`Propuesta_Telescopio_IA/Plan_Trabajo_Alumna.md`](Propuesta_Telescopio_IA/Plan_Trabajo_Alumna.md) | Plan de trabajo de seis meses |
| 6 | [`experimental_protocol_v3.md`](experiments/experimental_protocol_v3.md) · [`experimental_protocol_v2.md`](experiments/experimental_protocol_v2.md) · [`measurement_plan.md`](experiments/measurement_plan.md) | Protocolo vigente, protocolo anterior y plan de medición |
| 7 | [`experiments/README.md`](experiments/README.md) · [`paper_paragraph_v3.md`](experiments/paper_paragraph_v3.md) · [`episode_schema.json`](experiments/episode_schema.json) | Índice de experimentos, párrafo de procedencia y esquema de episodios |
| 8 | [`docs/architecture.md`](docs/architecture.md) · [`mechanical_analysis.md`](docs/mechanical_analysis.md) · [`hardware_inventory.md`](docs/hardware_inventory.md) · [`security_report.md`](docs/security_report.md) | Arquitectura, cálculo mecánico, inventario y seguridad |
| 9 | [`hardware/ASSEMBLY_GUIDE.md`](hardware/ASSEMBLY_GUIDE.md) · [`BOM.md`](hardware/BOM.md) · [`SHOPPING_LIST.md`](hardware/SHOPPING_LIST.md) · [`forma/README.md`](hardware/forma/README.md) | Montaje, presupuesto, compras y artefactos eléctricos |
| 10 | [`figures/assembly_diagrams.py`](figures/assembly_diagrams.py) · [`torque_comparison.py`](figures/torque_comparison.py) | Generadores de las figuras compartidas |
| 11 | [`firmware/README.md`](firmware/README.md) · [`ml-model/README.md`](ml-model/README.md) · [`mobile-app/README.md`](mobile-app/README.md) | Formación de pulsos, cuantización y consola móvil |
| 12 | [`LICENSE`](LICENSE) | Licencia MIT del paquete compartido |

## Cómo correr los archivos, paso a paso

Los pasos 1–6 funcionan en cualquier máquina; el 7 necesita OpenSCAD, el 8
Docker, el 9 Node y la Pi con Expo Go, y el 10 la Pi con el modelo y el INA219.
Cada comando se ejecuta desde la raíz del repositorio salvo que se indique lo
contrario.

1. **Preparar el entorno.** En la Pi, además, instalar `sudo apt install -y
   v4l-utils ffmpeg astrometry.net`. La cámara es UVC, así que no hay
   `picamera2`: el frame llega por `/dev/video*`. En cualquier equipo:

   ```bash
   git clone https://github.com/alexfer18-commits/smart-telescope-pi5
   cd smart-telescope-pi5
   python3 -m venv .venv && . .venv/bin/activate
   pip install -r pi5-software/requirements.txt matplotlib
   ```

2. **Verificar la instalación.** 22 pruebas; 6 requieren un broker MQTT activo.

   ```bash
   pytest
   ```

3. **Benchmark sintético.** Escribe `data/benchmark_results.json` y
   `figures/benchmark_comparison.pdf`. Los números son sintéticos, no una medición.

   ```bash
   python benchmarks/compare_inference.py --episodes 300
   ```

4. **Experimento v3, en orden.** Genera `data/simulated_results_v3.csv`,
   `data/anova_results_v3.json`, `figures/anova_results_v3.pdf` y
   `experiment_results_v3.xlsx`. Las 270 filas son sintéticas.

   ```bash
   python experiments/simulate_v3.py
   python experiments/analyze_v3.py
   python experiments/build_excel_v3.py
   ```

5. **Figuras mecánicas.** Recrea las láminas de montaje y el diagrama de par a
   partir de las mismas cotas que los `.scad`.

   ```bash
   python figures/assembly_diagrams.py
   python figures/torque_comparison.py
   ```

6. **Regenerar paper y diapositivas.** Necesita `pandoc` y `xelatex`. Los
   autores y la afiliación se toman del encabezado YAML de cada `.md`.

   ```bash
   cd Propuesta_Telescopio_IA
   pandoc Propuesta_Final_v3_ES.md -o Propuesta_Final_v3_ES.pdf --pdf-engine=xelatex
   pandoc Propuesta_Final_v3_ES.md -o Propuesta_Final_v3_ES.docx
   pandoc Propuesta_Final_v3.md -o Propuesta_Final_v3.pdf --pdf-engine=xelatex
   pandoc Propuesta_Final_v3.md -o Propuesta_Final_v3.docx
   pandoc Propuesta_Presentacion.md -t beamer -o Propuesta_Presentacion.pdf --pdf-engine=xelatex
   cd ..
   ```

7. **CAD (opcional).** OpenSCAD 2026.10.11 está instalado; los 9 STL ya están
   incluidos. Para regenerarlos, cada módulo declara sus piezas con `part`:

   ```bash
   openscad -D 'part="bracket"'  -o hardware/cad/gearbox_bracket.stl   hardware/nema23_gearbox.scad
   openscad -D 'part="coupler"'  -o hardware/cad/gearbox_coupler.stl   hardware/nema23_gearbox.scad
   openscad -D 'part="platter"'  -o hardware/cad/az_platter.stl        hardware/az_axis_assembly.scad
   openscad -D 'part="hub"'      -o hardware/cad/az_hub.stl            hardware/az_axis_assembly.scad
   openscad -D 'part="shaft_hub"' -o hardware/cad/alt_shaft_hub.stl    hardware/alt_axis_assembly.scad
   openscad -D 'part="saddle"'   -o hardware/cad/camera_saddle.stl     hardware/alt_axis_assembly.scad
   openscad -D 'part="tray"'     -o hardware/cad/pi5_hailo_tray.stl    hardware/payload_mount.scad
   openscad -o hardware/cad/az_axis_assembly.stl  hardware/az_axis_assembly.scad
   openscad -o hardware/cad/alt_axis_assembly.stl hardware/alt_axis_assembly.scad
   ```

8. **Stack de broker y dashboard.** `deploy.sh` genera `.env`, la CA, el
   certificado del servidor y las identidades MQTT; ejecutarlo una sola vez.

   ```bash
   ./scripts/deploy.sh
   ```

9. **Consola móvil.** Requiere `npm` y Expo Go en el teléfono.

   ```bash
   cd mobile-app && npm install && npm run typecheck
   npx expo start                     # deja el servidor corriendo; Ctrl+C al salir
   ```

10. **Mediciones reales en la Pi.** Sustituye todos los valores sintéticos; no
    tiene fallback sintético y necesita el modelo ONNX y el INA219 conectados.

    ```bash
    python benchmarks/run_real_measurements.py --model ml-model/mnv3_int8.onnx \
        --episodes 300 --ina219
    TELESCOPE_API_TOKEN=change-me uvicorn dashboard:app --host 0.0.0.0 --port 8443
    ```

El pipeline de `ml-model/README.md` (entrenamiento → ONNX → INT8 → HEF)
necesita un checkpoint que aún no está en el repositorio y un host x86 para el
compilador de Hailo; está documentado, pero no se puede correr de punta a punta.

## Benchmark

`benchmarks/compare_inference.py` runs the same quantized graph on TFLite CPU,
ONNX CPU, Hailo-8L, and a modelled AWS Lambda call. Latest run on this host —
**synthetic latency, not a measurement**, because no runtime was installed:

| Backend | p50 (ms) | p95 (ms) | Wh / 1000 inf | USD / 1000 inf | Source |
|---|---|---|---|---|---|
| cpu_tflite | 162.2 | 234.3 | 0.346 | 0.000 | synthetic |
| cpu_onnx | 149.4 | 201.5 | 0.315 | 0.000 | synthetic |
| hailo8l | 15.9 | 19.0 | 0.044 | 0.000018 | synthetic |
| cloud_lambda | 206.2 | 429.1 | 0.060 | 0.000200 | synthetic |

Two things follow, and only the second is obvious. The accelerator delivers
**10.2× the median throughput** — H1 holds. But the cost crossover sits at
**14.6 M inferences/month** against a $70 HAT amortised over 24 months, while an
amateur run is ~400 inferences/month: the accelerator never pays back on
marginal cost. H3 holds with a wide margin.

Rerun on the Pi with a real model to replace every "synthetic" above:

```bash
python benchmarks/run_real_measurements.py --model ml-model/mnv3_int8.onnx \
    --episodes 300 --ina219
```

That script writes `data/real_measurements.json` with `"source": "measured"` and
the model hash; it has no synthetic fallback, so a missing runtime produces a
skip, not a guess. The JSON from the synthetic harness carries
`hailo_available` plus `source` per backend and `energy_source` per row; the
figure prints a red warning when any row is synthetic. Never quote a synthetic
row as a measurement. Provenance rules: `experiments/experimental_protocol_v2.md`
for the benchmark, `experiments/experimental_protocol_v3.md` for the 3 × 3
pointing experiment (whose 270 rows are all synthetic:
`data/simulated_results_v3.csv` → `figures/anova_results_v3.pdf` and
`experiment_results_v3.xlsx`).

## Power and safety

- **One 24 V / 10 A supply.** 2 × 3.0 A of motor current plus the 5 V rail
  through a buck; ≈ 177 W peak, 26 % headroom. The 2S 1100 mAh LiPo in the
  invoice runs the electronics, not the motors: 6 A would flatten it in minutes.
- Altitude soft limits `[-5°, 95°]`, azimuth bounded to one rotation, enforced
  in `MotorController` — a shared MQTT credential is not an interlock.
- Commands are JSON, ≤ 512 bytes, axis-whitelisted, degree-bounded; retained
  messages are dropped so a command cannot replay on reconnect.
- MQTT is TLS-only on 8883 (and 9001 for the app) with two identities and
  per-topic ACLs: `pi` writes state and reads commands, `phone` reads state and
  writes commands, and neither can do the other's job. Anonymous clients are
  rejected by the broker and by the bridge.
- The dashboard refuses to start without `TELESCOPE_API_TOKEN`.
- Findings and residual risks: `docs/security_report.md`.

## Status

Working: solver math and error metric (tested), stepper kinematics at 1/32 and
10:1 (tested), PID (tested), MQTT validation and **ACLs verified against a live
broker** (9 tests), benchmark and figure (runs), Docker stack (mosquitto deployed
and tested; dashboard/InfluxDB/Grafana compose-validated but not started),
OpenSCAD (9 STLs rendered and verified `NoError`, including both axis
assemblies), the v3 statistics pipeline (`simulate_v3.py` → `analyze_v3.py` →
`build_excel_v3.py`, **synthetic data only**).

Not yet done: detector training and the INT8 checkpoint, the 270-episode
campaign, real measurements on the Pi (`run_real_measurements.py` exists and is
untested against hardware), the Hailo HEF compile (needs the Dataflow Compiler on
an x86 host), the mobile app's typecheck (needs `npm install`), the gearbox
purchase, and the physical build — no part has been printed or bought.

## License

MIT. See `LICENSE`.
