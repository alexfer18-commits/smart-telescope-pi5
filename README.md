# smart-telescope-pi5

**Autores:** Tuma Zambrano Nashla Carolina (NTUMA6749@pucesm.edu.ec) · Alex Fernando Ricaurte Segovia (africaurte@pucesm.edu.ec)
**Afiliación:** Pontificia Universidad Católica del Ecuador, Sede Manabí, Portoviejo, Ecuador

A low-cost, autonomous pointing instrument: a Raspberry Pi 5 solves the sky
locally and closes the loop on two NEMA 17 steppers. The repository contains the
mechanical design, the control software, the inference benchmark, and the
protocol for the comparative study of CPU, accelerator, and cloud inference.

The scientific claim this code exists to test: **an accelerator buys latency,
not accuracy, in a pointing instrument — and at amateur utilisation the cloud is
cheaper per inference.** Both halves of that sentence are measured, not assumed.

## What is here

```
smart-telescope-pi5/
├── hardware/            OpenSCAD mounts, BOM, assembly guide
│   ├── params.scad              shared dimensions (Pi 5, Camera 3, HAT, NEMA 17)
│   ├── pi5_camera_mount.scad    4 × M4 tube clamp, vented Pi tray, camera bracket
│   ├── nema17_coupling.scad     motor bracket (ribbed base) + 5→5 mm coupler
│   ├── az_axis_assembly.scad    azimuth: base, tower, coupler, thrust ring, platter
│   ├── alt_axis_assembly.scad   altitude: fork, 8 mm shaft, bearings, saddle
│   ├── hailo_hat_mount.scad     HAT+ standoffs
│   ├── ASSEMBLY_GUIDE.md        inventory, 10 steps, warnings, pre-power checklist
│   ├── SHOPPING_LIST.md         prioritised, $70 critical path
│   ├── BOM.md                   $283 without accelerator, $353 with
│   └── cad/                     17 .stl: 12 printable parts, 2 axis assemblies, 3 top-level modules
├── firmware/            optional MCU step-pulse bridge
│   ├── stepper_bridge.ino       line protocol, per-step acknowledgement
│   └── README.md                TMC2209 current limit, microstepping, protocol
├── pi5-software/        the instrument
│   ├── plate_solver.py          detect → solve → error in arcmin
│   ├── motor_controller.py      gpiozero / serial / mock back ends
│   ├── pid_controller.py        anti-windup, filtered derivative
│   ├── mqtt_bridge.py           validated commands, TLS, no retained replay
│   ├── dashboard.py             FastAPI + Plotly, token-gated
│   └── tests/                   26 tests; 6 need a running broker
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

| Part | Qty | USD |
|---|---|---|
| Raspberry Pi 5, 8 GB | 1 | 80 |
| Camera Module 3 | 1 | 25 |
| Hailo-8L AI HAT+ (optional) | 0–1 | 70 |
| NEMA 17 17HS4401 | 2 | 30 |
| TMC2209 carrier | 2 | 15 |
| 12 V / 5 A supply + 5 V buck | 1 | 23 |
| Frame, belts, bearings | 1 | 50 |
| 50 mm guidescope, 200 mm FL | 1 | 55 |
| INA219 shunt | 1 | 5 |

**≈ $283 without the accelerator, ≈ $353 with it**; **$173 left to buy** ($243
with the HAT), because the Pi 5 and both NEMA 17 are already owned.
`hardware/SHOPPING_LIST.md` sequences the order, `hardware/BOM.md` carries the
supplier links, and the two corrections to the original sketch (the 12 V rail
cannot feed the Pi; the guidescope is what makes the error measurable) are in
the BOM.

The Hailo-8L line also implies a host that is not in this table: compiling the
HEF needs an x86_64 Linux machine (VM, remote server, or workstation). Budget
that separately — see `docs/architecture.md`.

## Mechanical design

[`docs/mechanical_analysis.md`](docs/mechanical_analysis.md) works the numbers
before anything is printed:

- **Torque.** An unbalanced 2.5 kg tube on a 20 cm lever needs 4.91 N·m; the
  NEMA 17 gives 0.28 N·m at the 1.2 A the TMC2209 can supply. Direct drive is short
  by 17× (0.06× of the required torque). Balanced, the same drive needs
  0.045 N·m and has a **6.2× margin**, tolerating ±8 mm of centroid offset — so
  the build balances the tube instead of buying a gearbox.

> The mount MUST be balanced (counterweight ~150g) to stay within the NEMA 17
> torque envelope. Unbalanced, the motor cannot move the tube.

[`figures/torque_comparison.pdf`](figures/torque_comparison.pdf) plots the three
numbers against the motor limit; it is generated by
`figures/torque_comparison.py`.
- **Resolution.** 1.8°/16 = 6.75 arcmin/step against a 10 arcmin target: fits,
  but spends 68 % of the budget. The real limiter is the ±5 % step-angle error
  (±5.4 arcmin), which microstepping does not fix and a 5:1 belt does.
- **Structure.** 2020 extrusion deflects 0.12 mm over 200 mm (3.1 arcmin);
  printed PETG over the same span deflects 2.45 mm (63 arcmin). Long cantilevers
  are aluminium, short ones can be printed.

`hardware/ASSEMBLY_GUIDE.md` is the build order and `hardware/forma/wiring.md`
the electrical half (Vref before the motor is connected, GND before VMOT); the
guide also carries the torque per fastener. `figures/assembly_exploded.png` / `figures/assembly_side_view.png` are drawn
from the same dimensions as the `.scad` files by `figures/assembly_diagrams.py`.
The `.scad` files are **rendered**: all 17 STLs in `hardware/cad/` were
regenerated with OpenSCAD 2026.10.11 and reported `Status: NoError` (manifold).
The four `*_print.scad` wrappers produce the bracket and hub STLs in print
orientation; exporting their base `.scad` directly would flip those parts.
Ready-to-print STLs are committed for every part, plus the two complete axis
assemblies and the three top-level modules, so nothing needs exporting before
printing or viewing.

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
   python3-picamera2 libcamera-apps astrometry.net`. En cualquier equipo:

   ```bash
   git clone https://github.com/alexfer18-commits/smart-telescope-pi5
   cd smart-telescope-pi5
   python3 -m venv .venv && . .venv/bin/activate
   pip install -r pi5-software/requirements.txt matplotlib
   ```

2. **Verificar la instalación.** 26 pruebas; 6 requieren un broker MQTT activo.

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
   pandoc Propuesta_Presentacion.md -o Propuesta_Presentacion.pdf --pdf-engine=xelatex
   cd ..
   ```

7. **CAD (opcional).** OpenSCAD 2026.10.11 está instalado; los 17 STL ya están
   incluidos. Para regenerarlos (usando el wrapper `*_print` cuando existe):

   ```bash
   cd hardware/cad
   for f in *.scad; do
     [[ "$f" == *_print.scad ]] && continue
     b=${f%.scad}
     src="$f"
     [[ -f "${b}_print.scad" ]] && src="${b}_print.scad"
     openscad -o "$b.stl" "$src"
   done
   cd ..
   for f in *.scad; do
     [ "$f" = params.scad ] && continue
     openscad -o "cad/${f%.scad}.stl" "$f"
   done
   cd ..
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

## Control and safety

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

Working: solver math and error metric (tested), stepper kinematics (tested), PID
(tested), MQTT validation and **ACLs verified against a live broker** (9 tests),
benchmark and figure (runs), Docker stack (mosquitto deployed and tested;
dashboard/InfluxDB/Grafana compose-validated but not started), OpenSCAD (17 STLs
rendered and verified `NoError`, including both axis assemblies), the v3
statistics pipeline (`simulate_v3.py` → `analyze_v3.py` → `build_excel_v3.py`,
**synthetic data only**).

Not yet done: detector training and the INT8 checkpoint, the 90-episode campaign,
real measurements on the Pi (`run_real_measurements.py` exists and is untested
against hardware), the Hailo HEF compile (needs the Dataflow Compiler on an x86
host), the mobile app's typecheck (needs `npm install`), and the physical build —
no part has been printed or bought.

## License

MIT. See `LICENSE`.
