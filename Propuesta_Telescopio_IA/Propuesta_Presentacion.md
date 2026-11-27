---
title: "Edge-AI on Low-Cost Embedded Hardware for Autonomous Celestial Object Pointing"
subtitle: "A comparative study of CPU, accelerator, and cloud inference"
author:
  - "Tuma Zambrano Nashla Carolina (NTUMA6749@pucesm.edu.ec)"
  - "Alex Fernando Ricaurte Segovia (africaurte@pucesm.edu.ec)"
institute: "Pontificia Universidad Católica del Ecuador, Sede Manabí, Portoviejo, Ecuador"
date: "Noviembre 2026"
theme: metropolis
aspectratio: 169
fontsize: 10pt
navigation: false
---

# Motivation

- Backyard astronomy industrialised without fanfare: cameras, mounts and software are commodity parts now.
- Autonomy is what never arrived. The instrument cannot find its own target, check the pointing, or correct itself.
- A \$300 telescope still needs a laptop to plate-solve, so perception sits off the mount and the mount stays open-loop.
- Inference, meanwhile, got cheap: INT8 quantization and 13 TOPS accelerators fit on a Raspberry Pi HAT.
- The open question is whether that cheap inference makes the instrument point any better.

# Problem

- Plate solving recovers pointing, scale and orientation by matching detected stars to a catalogue.
- Astrometry.net is robust and blind, but heavy by embedded standards, and it runs after the exposure, on a host.
- So the loop splits in two: perception on a laptop, actuation on the mount, and a person in between.
- In the field that split is a dependency, not a convenience. No laptop, no pointing.
- Half a degree of solver error already puts the target outside the field of view.

# Gap

- Edge-AI benchmarks report detection and classification, where a small IoU change is tolerable.
- Astronomical pointing is a regression with a physical interpretation: pixels turn into arcminutes.
- Nobody reports how quantization error propagates into pointing error.
- Instrumentation papers model pointing well, but treat computation as free.
- No one has compared CPU, accelerator and cloud on the same astronomical workload, with the same optics and mechanics.

# Contribution

1. **Reference architecture.** Perception, decision and actuation co-located on a Pi 5, plus an explicit degraded mode that keeps working offline.
2. **Comparative study.** CPU against Hailo-8L against AWS Lambda on one quantized solver, reported as pointing error, latency, energy per session and cost per thousand inferences.
3. **Public dataset.** Night-sky frames with independent astrometric solutions, and the raw logs of every episode.

The instrument is specified completely enough to rebuild from a bill of materials and a software manifest.

# Architecture

- **Compute:** Raspberry Pi 5, 8 GB. One PCIe lane for the accelerator HAT, two MIPI camera ports.
- **Sensor:** Camera Module 3 on CSI, 2304 × 1296, native libcamera.
- **Actuation:** two NEMA 17 steppers, one per axis, TMC2209 carriers at 1/256 microstepping over UART.
- **Optics:** 50 mm guidescope at 200 mm focal length, about 6.9 arcsec/pixel.
- Two loops. The fast one issues 200 Hz step pulses with rate control and backlash compensation.
- The slow one captures, solves, computes the residual and updates model and setpoint. That is the loop we instrument.
- The cloud is an optional substrate, never a dependency.

# Hardware

::: {.columns}
::: {.column width="58%"}
- 2020 aluminium wherever a member spans more than 100 mm: 0.12 mm deflection, 3.1 arcmin.
- No fork: azimuth tower, rotating arm, altitude plate.
- PETG only in short, deep brackets. A 200 mm printed cantilever would add 63 arcmin.
- Both axes take the same 17HS4401; azimuth is vertical and carries no gravity torque.
- The altitude hub crosses two 608s 24 mm apart, so the tube loads a steel bearing, not a printed cantilever.
- Altitude balanced: centroid on the axis, a ~150 g counterweight recovers ~15 mm.
- BOM: \$173 in parts, \$243 with the Hailo-8L, \$283 / \$353 with owned hardware.
:::
::: {.column width="42%"}
![Reference instrument, exploded: 2020 extrusion takes every long span, printed parts only join, and both NEMA 17s sit on the altitude plate.](../figures/assembly_exploded.png){width=94%}
:::
:::

# AI Model

- The solver has two stages: learned star detection, then deterministic geometric matching.
- Detection comes from a quantized CNN that predicts star probability and a distance transform; least squares turns those maps into sub-pixel centroids.
- The geometric stage matches centroids against a catalogue index and refines the attitude by least squares.
- Learnable parameters live only in the first stage. Geometry is identical in all three conditions, which is what isolates the substrate.
- MobileNetV3-Small serves as the primary backbone, with a distilled transformer along to test NPU operator coverage.
- Training fields are synthetic, rendered from Gaia DR3 with the instrument PSF and real sensor noise, then fine-tuned on real frames.
- Quantization is post-training static INT8, calibrated to minimise the 95th percentile of angular error instead of classification accuracy.

# Error Model

::: {.columns}
::: {.column width="60%"}
- **Periodic error** from the belt or worm reduction: one Fourier series per revolution, three harmonics retained.
- **Flexure** as a function of altitude: a low-order polynomial fitted on a pointing grid.
- **Refraction** computed from pressure and temperature, applied feed-forward before the loop closes.
- **Backlash and stiction:** directional approach plus a measured hysteresis bound.
- One fitting session of an hour, once per instrument, yields a small coefficient set.
- Budget: 10 arcmin total. At 1/256 a step costs 0.42 arcmin, 4 % of it. The ±5 % motor step error costs ±5.4 arcmin on its own, and only a 5:1 belt brings that down.
:::
::: {.column width="40%"}
![Torque budget of the altitude axis, logarithmic: 4.91 N·m unbalanced against 0.28 N·m available, and 0.045 N·m once balanced.](../figures/torque_comparison.pdf){width=100%}
:::
:::

# Control Loop

- **PID** on the pointing residual: anti-windup integral, filtered derivative, relay autotuning.
- **Linear MPC** with a ten-step horizon, the error model as predictor and stepper rate limits as constraints.
- MPC solves in under a millisecond on the Pi 5 CPU, so the inference comparison stays clean.
- The controller is a blocking factor, not a research question. If one dominates, it is adopted for the final configuration.
- Should the controller interact with latency, that interaction is itself a finding worth reporting.
- The slow loop tolerates hundreds of milliseconds. A slew and an exposure already take seconds.

# 3 Inference Architectures

Only the execution target changes; optics, mechanics, firmware, weights and control law are identical across the three conditions.

| | E1 CPU | E2 Hailo-8L | E3 Cloud |
|:---|:---|:---|:---|
| Substrate | 4× Cortex-A76 | 13 TOPS NPU | AWS Lambda |
| Runtime | ONNX Runtime + XNNPACK | HailoRT | ONNX Runtime |
| Artifact | INT8 ONNX | INT8 HEF | INT8 ONNX |
| Network | No | No | Yes |
| Marginal cost | ~0 | ~0 | Billed per ms |
| Failure mode | Slow | Operator fallback | No connectivity |

# Experimental Design

- **H1:** the Hailo-8L cuts median solve latency at least 10× against the Pi 5 CPU.
- **H2:** pointing error improves less than the latency figure suggests, because optics and mechanics dominate it.
- **H3:** at 50 solves per session and 8 per month, cloud beats the accelerator on cost per thousand inferences over 24 months.
- 3 substrates × 30 episodes = 90 episodes. Targets stay fixed across conditions, order is randomised, each block gets a 15-minute thermal soak.
- Controller sub-study: 10 episodes per substrate per controller.
- Metrics: pointing error (arcmin RMS), latency p50/p95, Wh per session, USD per 1000 inferences.
- Baseline: a commercial GoTo mount in the \$500–800 class, same targets, same sky, same verification solve.

# Expected Results

- Large latency reduction from the accelerator; small accuracy gain.
- Cloud competitive at a domestic link, not at a field site.
- Cloud cheaper at amateur utilisation, accelerator cheaper at observatory utilisation. The crossover is the number worth having.
- Out comes a reproducible reference design, a public dataset, and the first head-to-head evidence on when an accelerator earns its cost.
- Two manuscripts. *IEEE TIM* for the instrument and the measurement; *IEEE IoT Journal* for the edge–cloud allocation.
- The analysis pipeline is pre-registered and already exercised on synthetic data.

# Timeline

| Month | Milestone | Deliverable |
|:---|:---|:---|
| 1 | Mechanical assembly, drive tuning, camera bring-up | Working mount; error coefficients |
| 2 | Dataset v1, backbone training, baseline solver | Checkpoints; solver benchmark |
| 3 | INT8 quantization, E1 integration, closed-loop PID | CPU-only pointing at target accuracy |
| 4 | HEF compilation, operator audit, E2; cloud function E3 | Three runnable substrates |
| 5 | Full campaign: 90 episodes + controller sub-study | Complete dataset and logs |
| 6 | Analysis, dataset release, manuscript submission | Public dataset; two manuscripts |

Critical path: month 3. Fallback: mixed precision on the first and last layers, reported explicitly.

# References

\begin{footnotesize}
\begin{itemize}
\item D. Lang et al., "Astrometry.net: Blind astrometric calibration of arbitrary astronomical images," \emph{AJ}, 139(5), 2010.
\item P. Bharat Chandra et al., "Low-cost Raspberry Pi star sensor for small satellites," \emph{JATIS}, 8(3), 2022.
\item H. Zhao et al., "Real-time CNN-based star detection and centroiding for CubeSat star trackers," arXiv:2404.19108, 2024.
\item L. Mu, Z. Zhang, Z. Li, "Weather-aware hybrid pointing model with ML residual correction," \emph{RAA}, 2026.
\item Z. Zhang et al., "DVFO: Learning-based DVFS for energy-efficient edge-cloud collaborative inference," arXiv:2306.01811, 2023.
\item S. Zhuo et al., "An empirical study of low precision quantization for TinyML," arXiv:2203.05492, 2022.
\item K. Podbucki, B. Szalwach, "Cost-effective edge AI: Hailo-8 powered Raspberry Pi vs. Jetson AGX Orin," \emph{Electronics}, 15(17), 2026.
\end{itemize}
\end{footnotesize}

Full reference list in the proposal.
