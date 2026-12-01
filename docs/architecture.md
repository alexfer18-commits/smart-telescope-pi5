# Architecture

```
                        ┌──────────────────────────────┐
                        │  phone (Expo / React Native) │
                        │  wss 9001 · https 8443       │
                        └──────────────┬───────────────┘
                                       │ TLS
                        ┌──────────────▼───────────────┐
                        │ mosquitto (Docker, arm64)    │
                        │ 8883 mqtt · 9001 ws · ACL    │
                        └──────┬───────────────┬───────┘
                               │               │
                telescope/status/state    telescope/commands/cmd
                               │               │
        ┌──────────────────────▼───────────────▼─────────────────────┐
        │ Raspberry Pi 5, 8 GB — Raspberry Pi OS 64-bit              │
        │                                                            │
        │  ┌────────────┐   ┌──────────────┐   ┌─────────────────┐   │
        │  │ UVC 1080p  │──▶│ plate_solver │──▶│ residual model  │   │
        │  │ ZV-E10 II  │   │ detector +   │   │ + PID → rate    │   │
        │  └────────────┘   │ WCS + error  │   └────────┬────────┘   │
        │                   └──────┬───────┘            │            │
        │                          │ INT8 graph         │ steps      │
        │              ┌───────────┴──────────┐          │            │
        │              │ ONNX Runtime (CPU)   │          │            │
        │              │ HailoRT (Hailo-8L)   │          │            │
        │              └───────────┬──────────┘          │            │
        │                          │ optional offload   │            │
        └──────────────────────────┼─────────────────────┼────────────┘
                                   │                     │
                          ┌────────▼────────┐   ┌────────▼─────────┐
                          │ AWS Lambda      │   │ 2× TB6600        │
                          │ (E3 only)       │   │ 2× NEMA 23       │
                          └─────────────────┘   │ 2× gearbox 10:1  │
                                                └──────────────────┘
```

## Loops

Two rates, deliberately separate.

**Fast loop (step rate, on the Pi or the MCU).** Emits pulses, keeps the step
counter, and applies backlash compensation by always approaching a target from
the same direction. No inference, no network, no allocation. This loop must never
block.

**Slow loop (per exposure, ~0.1 Hz).** Capture → detect → solve → residual →
controller. This is where the inference substrate matters, and it is the only
loop the benchmark instruments.

Keeping them separate is what makes the cloud condition honest: a 400 ms solve
cannot destabilise a loop that runs every ten seconds, and that is precisely the
claim the experiment tests.

## Data flow per episode

1. `motor_controller` slews to the model's predicted position, approaching from
   the compensation direction the learned model selected.
2. The ZV-E10 II delivers a 1080p UVC frame; it stays in memory. Stills are
   taken separately, at full resolution, for the final image.
3. `plate_solver.detect_stars` → centroids (learned detector or OpenCV fallback).
4. Blind match: local `solve-field`, or the ONNX/Hailo stage if the model is
   deployed. Returns `SolveResult` with RA, Dec, `error_arcmin`, `latency_ms`.
5. The residual model predicts the mechanical error from the commanded move and
   the AS5600 readings; `pid_controller` converts what remains into a rate
   command.
6. `mqtt_bridge` publishes state at 1 Hz, retained, QoS 1.
7. `dashboard` keeps the last 120 solves for the plot; the experiment writes one
   JSON episode to `experiments/`.

## Failure modes, and what the design does about each

| Failure | Behaviour | Mitigation in this repo |
|---|---|---|
| Network down (E3) | solve fails | CPU path is the default; cloud is never a dependency |
| Model missing | detector falls back to OpenCV | `DEFAULT_MODEL` existence check |
| Accelerator absent | HailoRT import fails | `--runtime auto` falls back to ONNX/TFLite |
| `solve-field` absent | `SolverUnavailable` | explicit error, not a silent bad solve |
| Star field too sparse | < 3 centroids | explicit `SolverUnavailable` |
| Broker unreachable | publish error logged | control loop unaffected |
| Step loss | position drifts | serial protocol ACKs each step (MCU path) |
| **Gearbox backlash** | hysteresis on direction reversal | AS5600 on the output shaft measures it; the learned residual predicts it; every approach is single-sided |
| Camera unplugged | no frames | explicit capture error; the mount holds position and disables on timeout |
| Mount limit exceeded | move refused | soft limits in `MotorController` |

## Backlash: the loop the previous design did not need

A direct-drive NEMA 17 had no backlash and no torque. The NEMA 23 with a 10:1
planetary has 17.1 N·m and 15 arcmin of play. The play is a **state**, not a
bias: the output sits somewhere inside a 15 arcmin window that depends on the
last direction of travel, and the only sensor that sees it is the encoder on the
output shaft.

```
        commanded ──▶ [ gearbox: 15 arcmin of play ] ──▶ output
                                     ▲
                              AS5600 reads here (5.27 arcmin/count)
```

Three consequences for the software:

- **Compensation is directional.** A move that reverses direction must overshoot
  and come back, or the axis lands anywhere inside the window. `motor_controller`
  keeps the last direction per axis; the residual model learns the window width
  per axis and per position.
- **The encoder is a measurement, not a control signal.** 5.27 arcmin per count
  cannot close a 10 arcmin loop. It can characterise a 15 arcmin backlash, which
  is what the calibration campaign does.
- **The learned model is the contribution.** It maps commanded delta, direction,
  and encoder reading to a predicted pointing error, and the controller subtracts
  that prediction before the move. Whether it beats a 5 arcmin gearbox at 1/10
  the price is the experiment.

## Hailo-8L Compilation Constraint

The Hailo-8L does not run ONNX. It runs a **HEF** (Hailo Executable Format), a
pre-compiled binary produced by the **Hailo Dataflow Compiler (DFC)**, and the
DFC does not run on the Pi.

This is an architectural constraint, not a packaging inconvenience:

| Stage | Where it runs | Why |
|---|---|---|
| Train the detector | GPU host | PyTorch/TensorFlow |
| Export and quantize to INT8 ONNX | any x86 or arm64 host | ONNX Runtime |
| Parse, optimize, compile to `.hef` | **x86_64 Linux only** | DFC is distributed as x86 binaries; no arm64 build exists |
| Execute the `.hef` | Raspberry Pi 5 + Hailo-8L | HailoRT runtime only |

So the Pi is an *inference* target, never a compiler target. `HailoRT` on the Pi
loads a `.hef` and schedules it; if you hand it an ONNX file it has nothing to
do with it. Consequences for the study:

- **Condition E2 cannot be built on the instrument alone.** It needs an x86
  machine in the loop at least once, before the experimental campaign starts.
- **The compile is a one-time cost per model variant**, not per episode. Two
  backbones means two compiles, not ninety.
- **Operator coverage must be checked before the campaign.** Any layer the DFC
  cannot place on the NPU falls back to the Pi's CPU, and a partially offloaded
  graph silently destroys the latency comparison. `benchmarks/compare_inference.py`
  records `hailo_available` in its JSON for exactly this reason.

Three ways to satisfy the constraint, in ascending order of cost:

1. **x86 VM on an Apple Silicon or ARM laptop** — Parallels, UTM, or VMware
   Fusion running Ubuntu 22.04 x86_64. Sufficient: the DFC needs CPU and RAM,
   not a GPU. Slowest compile of the three, and the least reproducible when the
   VM is rebuilt, but it costs nothing new.
2. **Remote x86 server** — a university lab machine or a cloud instance, reached
   over SSH. Best throughput and the easiest to document for reproducibility;
   requires a data-transfer agreement for the model and the calibration frames.
3. **Dedicated x86 workstation** — no dependency on anyone else's hardware.
   Justified if the Hailo condition becomes a permanent part of the instrument
   rather than a one-off experiment.

Until one of these exists, E2 is documented but not measured. The benchmark
reports `hailo_available: false` rather than inventing a number, and the
proposal states the constraint explicitly rather than discovering it in month 4.

## Why one camera, and why the loop still works

The ZV-E10 II is both the pointing sensor and the imaging sensor. There is no
guidescope: a 50 mm f/8 guidescope would cost $55 and add a second optical train
whose flexure becomes a new error term nobody measures.

The trade is field of view. At 50 mm on APS-C the field is 26° × 17°, wide
enough for a blind solve with a dozen stars. A still pixel is 15.7 arcsec across;
the 1080p stream the loop actually reads is 50 arcsec. Neither is fine enough to
measure a ten-arcminute error pixel by pixel, and neither has to be, so the loop
does not measure error in pixels:

- **Pointing frame:** 1080p UVC, wide field, fast, for detection and solving.
- **Error metric:** the WCS fit from the solved frame, in arcmin, not the pixel
  offset. Plate scale cancels out of the residual.
- **Final image:** full 26 MP still, taken once the mount has settled, with the
  camera's own shutter to avoid rolling-shutter smear during a slew.

That is the honest version: a wide lens with a good solver beats a long lens with
a bad one, and it keeps the instrument inside a student budget.
