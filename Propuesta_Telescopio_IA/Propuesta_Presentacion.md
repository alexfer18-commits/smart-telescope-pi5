---
title: "Precision Pointing at the Edge"
subtitle: "Learned correction of mechanical errors in a low-cost astrophotography mount"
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
- And when the loop does close, the error that remains is not the sky model. It is the play in a cheap gearbox.
- Inference, meanwhile, got cheap: INT8 quantization and 13 TOPS accelerators fit on a Raspberry Pi HAT.

# Problem

- Plate solving recovers pointing, scale and orientation by matching detected stars to a catalogue.
- Astrometry.net is robust and blind, but heavy by embedded standards, and it runs after the exposure, on a host.
- So the loop splits in two: perception on a laptop, actuation on the mount, and a person in between.
- In the field that split is a dependency, not a convenience. No laptop, no pointing.
- The second half is mechanical. A hobbyist drivetrain has backlash, and at this scale backlash is bigger than the target.

# Gap

- Edge-AI benchmarks report detection and classification, where a small IoU change is tolerable.
- Astronomical pointing is a regression with a physical interpretation: pixels turn into arcminutes.
- Nobody reports how quantization error propagates into pointing error.
- Pointing models in the instrumentation literature are validated with hundreds or thousands of calibration points, and treat computation as free.
- Nobody has asked whether residual learning still buys anything on a two-hundred-dollar mount with thirty points and one small computer.

# Contribution

1. **Reference architecture.** Perception, decision and actuation co-located on a Pi 5, with an encoder on each output shaft so the mechanical error is measured rather than assumed.
2. **Learned correction with a bounded budget.** Thirty calibration points, one evening, no retraining night to night, reported as a learning curve rather than a single number.
3. **Comparative study.** CPU against Hailo-8L against AWS Lambda on one quantized solver, with the mechanical correction held fixed.
4. **Public dataset.** Night-sky frames with independent astrometric solutions, and the raw logs of all 270 episodes.

# Architecture

- **Compute:** Raspberry Pi 5, 8 GB. One PCIe lane for the accelerator HAT.
- **Sensor:** Sony ZV-E10 II with the 16-50 mm kit lens at 50 mm. 26 MP stills, 1080p UVC for the loop.
- **Actuation:** two NEMA 23 steppers, one per axis, each behind a 10:1 planetary gearbox, driven by a TB6600 at 1/32.
- **Feedback:** two AS5600 magnetic encoders on the output shafts, behind a TCA9548A.
- **Power:** 24 V / 10 A. 177 W of load, 26 % margin.
- Two loops. The fast one issues 200 Hz step pulses with rate control and soft limits.
- The slow one captures, solves, computes the residual and updates model and setpoint. That is the loop we instrument.
- The cloud is an optional substrate, never a dependency.

# Hardware

::: {.columns}
::: {.column width="58%"}
- 2020 aluminium wherever a member spans more than 100 mm: 0.036 mm deflection, 0.9 arcmin.
- PETG only in short, deep brackets. A 200 mm printed cantilever would add 19 arcmin.
- The 10:1 gearbox puts **17.1 N·m** on the output shaft against **0.74 N·m** of camera load: 23× margin.
- The counterweight is gone. What the gearbox gives in torque, it takes back in backlash.
- Two 608s 180 mm apart take the altitude load as a couple: 4.1 N per bearing.
- BOM: \$264 in parts, \$334 with the Hailo-8L, \$484 / \$554 with owned hardware.
:::
::: {.column width="42%"}
![Reference instrument, exploded: 2020 extrusion takes every long span, both NEMA 23s sit behind their 10:1 boxes.](../figures/assembly_exploded.png){width=94%}
:::
:::

# The Error Budget

::: {.columns}
::: {.column width="55%"}
- Target: **10 arcmin** RMS pointing error.
- Gearbox backlash, as declared: **15 arcmin**. That is 150 % of the budget on its own.
- Step-angle error, divided by the reduction: ±0.54 arcmin.
- Resolution at 1/32 with 10:1: 0.34 arcmin per step.
- Plate-solve centroid: 0.5–2 arcmin. Flexure: 0.9. Refraction residual: under 0.1.
- Everything except backlash fits inside the budget with room to spare.
- So the paper is not about stiffness or torque. It is about measuring and removing play.
:::
::: {.column width="45%"}
![Torque budget of the altitude axis, logarithmic. The gearbox makes torque a non-issue and backlash the only question that matters.](../figures/torque_comparison.pdf){width=100%}
:::
:::

# The Learned Correction

- The AS5600 sits on the output shaft: 5.27 arcmin per count. Too coarse to control, exactly right to measure.
- A move out and back gives the play directly, at every approach direction and temperature.
- The model is small: gradient-boosted trees over five inputs, predicting play in arcminutes.
- Inputs: commanded angle, approach direction, output-shaft reading, altitude, ambient temperature.
- Applied **before** the move, not after. A correction applied afterwards costs a second slew.
- Thirty calibration points, fifteen per axis, alternating direction. The paper reports the learning curve from 5 to 60.
- Nothing is retrained night to night. The coefficient set is a file.

# AI Model

- The solver has two stages: learned star detection, then deterministic geometric matching.
- Detection comes from a quantized CNN that predicts star probability and a distance transform; least squares turns those maps into sub-pixel centroids.
- The geometric stage matches centroids against a catalogue index and refines the attitude by least squares.
- Learnable parameters live only in the first stage. Geometry is identical in all three conditions, which is what isolates the substrate.
- MobileNetV3-Small serves as the primary backbone, with a distilled transformer along to test NPU operator coverage.
- Training fields are synthetic, rendered from Gaia DR3 with the instrument PSF and real sensor noise, then fine-tuned on real frames.
- Quantization is post-training static INT8, calibrated to minimise the 95th percentile of angular error instead of classification accuracy.

# Control Loop

- **PID** on the pointing residual: anti-windup integral, filtered derivative, relay autotuning.
- **Linear MPC** with a ten-step horizon, the error model as predictor and stepper rate limits as constraints.
- MPC solves in under a millisecond on the Pi 5 CPU, so the inference comparison stays clean.
- The integral is clamped against the stiction dead band, or the loop winds up on moves that never happen.
- The controller is a blocking factor, not a research question. If one dominates, it is adopted for the final configuration.
- The slow loop tolerates hundreds of milliseconds. A slew and an exposure already take seconds.

# 3 Inference Architectures

Only the execution target changes; optics, mechanics, firmware, weights, correction model and control law are identical across the three conditions.

| | E1 CPU | E2 Hailo-8L | E3 Cloud |
|:---|:---|:---|:---|
| Substrate | 4× Cortex-A76 | 13 TOPS NPU | AWS Lambda |
| Runtime | ONNX Runtime + XNNPACK | HailoRT | ONNX Runtime |
| Artifact | INT8 ONNX | INT8 HEF | INT8 ONNX |
| Network | No | No | Yes |
| Marginal cost | ~0 | ~0 | Billed per ms |
| Failure mode | Slow | Operator fallback | No connectivity |

# Experimental Design

- **H1:** the learned correction, fitted on at most 30 points, cuts RMS pointing error by at least half.
- **H2:** with the correction on, RMS pointing error is 10 arcmin or better.
- **H3:** the Hailo-8L cuts median latency at least 5× against the Pi 5 CPU, without degrading pointing.
- **H4:** the cloud loses on energy per session and on availability.
- 3 substrates × 3 skies × 30 episodes = **270 episodes**, and every episode is read twice: once after the slew, once after the correction.
- Pairing is the design decision: 540 readings instead of 540 episodes, and seeing cancels in the difference.
- Controller sub-study: 10 episodes per substrate per controller.
- Metrics: paired error reduction, arcmin RMS, latency p50/p95, Wh per session, USD per 1000 inferences.
- Baseline: a commercial GoTo mount in the \$500–800 class, same targets, same sky, same verification solve.

# Expected Results

- A small model over five inputs removes most of a 15-arcminute backlash and lands the mount inside 10 arcminutes.
- The learning curve saturates well before 60 points. If it does not, that number is the result.
- Large latency reduction from the accelerator; small accuracy gain, because the error is mechanical.
- Cloud competitive at a domestic link, not at a field site.
- Cloud cheaper at amateur utilisation, accelerator cheaper at observatory utilisation. The crossover is the number worth having.
- Out comes a reproducible reference design, a public dataset, and the first head-to-head evidence on when an accelerator earns its cost.
- Two manuscripts. *IEEE TIM* for the instrument and the measurement; *IEEE IoT Journal* for the edge–cloud allocation.

# Timeline

| Month | Milestone | Deliverable |
|:---|:---|:---|
| 1 | Gearbox purchase, Pi 5 bring-up, UVC camera, TB6600 drive test | Working axes; first frame |
| 2 | Mechanical assembly, **backlash characterisation with the AS5600** | Backlash, periodic and flexure coefficients |
| 3 | Dataset v1, backbone training, baseline solver | Checkpoints; solver benchmark |
| 4 | INT8 quantization, E1 integration, correction fitted on 30 points | Closed-loop pointing at target accuracy |
| 5 | Full campaign: 270 episodes, 540 paired readings | Complete dataset and logs |
| 6 | Analysis, dataset release, manuscript submission | Public dataset; two manuscripts |

Critical path: month 2. The gearbox is the unknown, and it is measured first, not last.

# References

\begin{footnotesize}
\begin{itemize}
\item D. Lang et al., "Astrometry.net: Blind astrometric calibration of arbitrary astronomical images," \emph{AJ}, 139(5), 2010.
\item P. Bharat Chandra et al., "Low-cost Raspberry Pi star sensor for small satellites," \emph{JATIS}, 8(3), 2022.
\item H. Zhao et al., "Real-time CNN-based star detection and centroiding for CubeSat star trackers," arXiv:2404.19108, 2024.
\item L. Mu, Z. Zhang, Z. Li, "Weather-aware hybrid pointing model with ML residual correction," \emph{RAA}, 2026.
\item B. Nyheim et al., "Machine learning based pointing corrections for radio/sub-millimeter telescopes," \emph{Nordic Machine Intelligence}, 4, 2024.
\item Z. Zhang et al., "DVFO: Learning-based DVFS for energy-efficient edge-cloud collaborative inference," arXiv:2306.01811, 2023.
\item S. Zhuo et al., "An empirical study of low precision quantization for TinyML," arXiv:2203.05492, 2022.
\item K. Podbucki, B. Szalwach, "Cost-effective edge AI: Hailo-8 powered Raspberry Pi vs. Jetson AGX Orin," \emph{Electronics}, 15(17), 2026.
\end{itemize}
\end{footnotesize}

Full reference list in the proposal.
