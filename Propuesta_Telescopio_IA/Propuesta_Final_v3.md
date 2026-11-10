---
title: "Edge-AI on Low-Cost Embedded Hardware for Autonomous Celestial Object Pointing: A Comparative Study of CPU, Accelerator, and Cloud Inference"
author:
  - "Author Name, Member, IEEE"
  - "Co-Author Name"
date: "Manuscript submitted November 2026"
---

**Abstract—**A robotic amateur telescope already costs a few hundred dollars. Autonomy does not come included: plate solving still runs on a laptop or in the cloud, and the mount on its own perceives nothing. This paper proposes and evaluates a reference architecture in which a Raspberry Pi 5 solves the plate locally and closes the control loop over two NEMA 17 steppers driven by TMC2209 modules at 1/256 microstepping. On that base we compare three inference substrates under identical optical and mechanical conditions: the Pi 5 CPU, a 13 TOPS Hailo-8L accelerator, and an AWS Lambda function. The solver is quantized INT8, derived from MobileNetV3-Small and a distilled transformer, and we characterise it not by classification accuracy but by what is measured in the sky: pointing error in arcminutes, together with latency (p50/p95), energy per observing session (Wh), and cost per thousand inferences (USD). The experimental design covers 90 episodes, three conditions with thirty repetitions, and is benchmarked against a commercial GoTo mount. We expect to deliver a reproducible reference design, an open dataset of night-sky captures with ground-truth astrometry, and the first direct comparative evidence on when an accelerator justifies its cost in a scientific instrument. The manuscript targets instrumentation venues and provides the measurement methodology that the edge-AI literature still lacks for astronomy.

**Index Terms—**Edge AI, plate solving, embedded systems, Raspberry Pi 5, Hailo-8L, telescope pointing, quantization, cloud inference, astronomical instrumentation.

# I. Introduction

Backyard astronomy industrialised without anyone announcing it. Cameras that once cost a month of salary now sit on a board; mounts that required machining arrived as stepper kits and aluminium extrusion; the software stack that demanded a workstation runs on a single-board computer. A motivated amateur can now assemble, for a few hundred dollars, an instrument that images objects a professional observatory catalogued barely a generation ago.

The rest is missing. The instrument cannot find its own target, check that it points where it believes, and correct itself with nobody at the eyepiece. That autonomy rests on plate solving, that is, on recovering the pointing, scale, and orientation of an image by matching detected stars against a catalogue. The classical formulation, Astrometry.net, solved the problem blind through quad hashing and candidate verification against all detected sources [1]. It remains the reference every later solver is measured against, and it also explains why perception never reached the instrument. Index construction is expensive, and each solve burns seconds of general-purpose CPU after the exposure has already been taken, downloaded to a host, and processed. The perception loop lives on the laptop, and the mount stays an open-loop machine executing a precomputed slew.

Meanwhile, another community was driving inference costs down. INT8 quantization, operator fusion, and dedicated neural accelerators pulled convolutional networks off data-centre GPUs and onto devices drawing a few watts [22], [23]. The Hailo-8L sums up that trend: thirteen TOPS in a module that mounts as a HAT on a Raspberry Pi and is sold, explicitly, for vision workloads on single-board computers. Benchmarks in adjacent domains report order-of-magnitude gains over CPU inference [19], [20], [21]. It is tempting to assume the gain transfers to astronomy.

It does not transfer by itself. Edge-AI benchmarks measure detection and classification, where a small change in intersection-over-union is tolerated. Astronomical pointing is a regression with hard physical consequences: half a degree of error leaves the target outside the field of view, and a quantization artefact that shifts a centroid by one pixel propagates into arcminutes. No work we identified reports that propagation. The edge-AI literature says what a model predicts; the instrumentation literature says what an instrument does. A low-cost autonomous telescope lives exactly in that gap.

A second assumption deserves revisiting. Edge-AI papers dismiss the cloud over latency and connectivity dependence, and in general they are right [25], [26]. But an astronomical observation is not millisecond real-time control. A slew takes seconds, an exposure takes seconds, and a solver that answers in four hundred milliseconds arrives on time. If the cloud is fast enough, and if it turns the accelerator's capital cost into a per-inference line item, the economic case for the Hailo-8L weakens, particularly in an instrument used a few nights a month. Nobody has posed that question in the instrumentation literature, and the answer does not follow from either side.

This work attacks both gaps with a single experiment. We specify a low-cost reference instrument built around a Raspberry Pi 5, a Pi Camera Module 3, and two NEMA 17 steppers with TMC2209 drivers, optionally fitted with a Hailo-8L HAT. We define three inference substrates that differ only in where the quantized solver runs, and we measure the same four quantities in each: pointing error in arcminutes, latency distribution, energy per observing session, and cost per thousand inferences. Because optics, mechanics, and weights do not change, any difference is attributable to the substrate. The contributions are three:

1. **A reference architecture** for an autonomous pointing instrument in which perception, decision, and actuation share a single-board computer, with an explicit degraded mode that keeps working without connectivity. The specification is complete enough to rebuild it from a bill of materials and a software manifest.
2. **A comparative study** of CPU, accelerator, and cloud inference for the same scientific workload. We report pointing error instead of proxy accuracy, energy per session instead of per inference, and cost per thousand inferences at realistic utilisation. To our knowledge, this is the first head-to-head comparison of inference substrates for astronomical pointing.
3. **A public dataset** of night-sky captures taken with the reference instrument, annotated with astrometric solutions from an independent solver, plus the raw timing, power, and error logs of all ninety episodes. The dataset is meant to outlive the paper: a future solver can be compared against it without rebuilding the instrument.

Section II reviews traditional plate solving, edge-AI in astronomy, and cloud-versus-edge comparisons in scientific domains. Section III describes the architecture, the solver and its quantization, the mount error model, the controller, and the three inference architectures. Section IV fixes the hypotheses, the experimental matrix, the metrics, and the commercial baseline. Sections V and VI give the timeline and the expected outcomes.

# II. Related Work

## A. Traditional plate solving

The dominant paradigm has been geometric from the start: detect stars, form asterisms, match them against an index computed from a catalogue. Astrometry.net set the template and still defines it [1]. Its robustness explains why it survives; its cost explains why it never moved onto the instrument.

What came later refined the paradigm more than it replaced it. Tiled approaches split wide fields into overlapping sub-images to control distortion, trading memory for robustness in wide-field cameras [5]. Least-squares formulations simplify the final estimation stage while keeping the geometric matching front end [6]. The most interesting departure adds information the classical solver throws away: HS-ANET folds stellar spectral type into the verification likelihood, raises normalised AUC from 0.361 to 0.669 in sparse fields, and solves images with as few as five stars where the baseline fails outright [4]. The lesson is not that spectra are necessary (a colour camera cannot supply them) but that the classical solver leaves information on the table, and that augmented approaches can exploit it.

Learned solvers arrived later. Convolutional models now detect and centroid stars directly, producing a segmentation map and a distance map from which centroids are recovered by trilateration; the best variant runs in under 300 ms on a Coral TPU [7]. Graph neural networks have been applied to identification, with SIGNN++ reporting robustness measured on real night-sky imagery rather than synthetic fields [8]. Systems close to commercial demonstrate real-time tracking assisted by learned detection [9], and regularised pattern recognition addresses lost-in-space identification for spacecraft [10]. One thing unites this body of work: the evaluation target. Identification rate, centroid accuracy, or attitude error. None reports the quantity that decides whether a telescope finds its target, which is the pointing error of a mount driven by the solver output.

## B. Edge-AI in astronomy

Embedding computation in the instrument is not new in astronomy; using it to perceive would be. Raspberry Pi boards have modernised radiometer control [29] and hosted distributed telescope control middleware [30]. The closest precedent is StarberrySense, a complete star sensor built from commercial parts around a Raspberry Pi Zero, calibrated in the laboratory, qualified through thermal-vacuum and vibration testing, and compared favourably against Astrometry.net [2]. Its second instalment reports in-flight and in-orbit behaviour, rare and valuable evidence that a low-cost sensor survives launch [3]. The authors themselves state that the next version needs more processing capability and better optics. There is the gap in miniature: the concept works, the compute does not reach.

Elsewhere in the field, learned methods appear at the edges of the pipeline rather than at its centre. Convolutional networks detect stellar occultations in data from a network of smart telescopes, but after capture and not inside the instrument [27]. Autonomous observatory software orchestrates scheduling and hardware, and delegates heavy computation to servers [28]. On-board classification has been demonstrated to prioritise downlink on a CubeSat, where the decision is which images to transmit rather than where to point [16]. The pattern repeats: perception on the ground, actuation on the mount, and a person or a server in between.

Instrumentation papers that do address pointing treat it as a modelling problem. Simplified parametric models for alt-azimuth mounts capture the dominant geometric terms [11]; regional spherical harmonic models absorb mechanical and environmental error jointly [12]; weather-aware hybrids add a machine-learning residual on top of a physical base model and report better accuracy for a one-metre Cassegrain [13]. Similar residual learning has been applied to radio and sub-millimetre telescopes, where gradient-boosted trees cut azimuth and elevation RMSE by 4.3 % and 9.5 % respectively, with the authors explicitly cautioning that the experiment was not fully realistic and that deployment needs further validation [14]. Deep networks have been compared against classical pointing models for blind corrections on MeerKAT+ [15], and reinforcement learning has tuned calibration hyperparameters [17]. Data-driven acquisition offsets have also been learned across telescope networks [18].

These are solid results, and they share two properties that matter here. First, they are validated at facilities with hundreds or thousands of calibration points, where a flexible model has enough data to fit. Second, they treat computation as free. Neither assumption survives contact with a two-hundred-dollar mount and a single-board computer, and the literature offers no evidence on whether residual learning still helps at that scale.

## C. Cloud versus edge in scientific and adjacent domains

The systems community formalised the trade-off long ago. DVFO co-optimises processor frequency and the fraction of feature maps offloaded to the cloud, and reports simultaneous reductions in energy and end-to-end latency while holding accuracy loss under one percent [25]. HE2C allocates concurrent latency-sensitive tasks across the edge-cloud continuum with admission control, balancing energy, memory, and network latency [26]. Later work extends partitioning to large language models under fluctuating bandwidth [31]. The methodology is mature: define a latency constraint, model energy on both sides of the link, and solve the allocation.

Transferring that to astronomy fails in a specific way. These frameworks assume a stable, if variable, link, and they optimise for workloads where the cloud is functionally equivalent to the edge. An observing site often has no link at all, so the optimisation becomes a feasibility question: what does the instrument do when the cloud is unreachable? Our architecture answers by construction (the cloud is an optional substrate, never a dependency), and the experiment measures the degraded mode instead of assuming it solved.

The unit of accounting changes too. Edge-AI papers report energy per inference, which is right for a device doing thousands of inferences per hour. An amateur telescope performs perhaps fifty solves in a session. The relevant unit is energy per session, and the relevant cost is amortised capital plus a per-inference charge at realistic utilisation. Comparing joules per inference between a Hailo-8L and a Lambda function would answer a question nobody asked.

# III. Methodology

## A. System architecture

The instrument is a closed-loop pointing system in which perception, decision, and actuation all live on the telescope. The compute node is a Raspberry Pi 5 with 8 GB of RAM: its PCIe lane, which carries the accelerator HAT, its two four-lane MIPI camera interfaces, and its thermal headroom under sustained load decided the choice. The sensor is a Raspberry Pi Camera Module 3 on a CSI ribbon, selected for its back-illuminated sensor and native libcamera support. Actuation is two NEMA 17 steppers, one per axis, governed by TMC2209 carriers configured over UART at 1/256 microstepping. An optional 13 TOPS Hailo-8L mounts on the PCIe HAT and appears in exactly one of the three experimental conditions.

The optical train is deliberately modest: a 50 mm guidescope at 200 mm focal length. With the Camera Module 3's 1.55 µm pixels and 2×2 binning, the plate scale lands near 6.9 arcsec per pixel. That is coarse by professional standards and appropriate for the claim: a solver that resolves pointing to a fraction of a pixel resolves it to tens of arcseconds, which is the regime where low-cost mounts actually operate.

![The reference instrument, exploded. Every long member is 2020 extrusion and the printed parts only join them, so the camera and Pi 5 tray ride on the tube while both NEMA 17 steppers sit on the altitude plate.](../figures/assembly_exploded.png){width=88%}

The control loop runs at two rates. One is fast: it reads step counts (no encoder) and issues pulse trains to the TMC2209 drivers at 200 Hz, holding the commanded rate and compensating backlash. The other captures an image, solves it, computes the residual between commanded and achieved pointing, and updates the model and the setpoint. That second loop is where the inference architecture matters, and it is the one we instrument.

| Component | Part | Cost (USD) | Status |
|:-----------|:--------------------------------------------------|----------:|:----------------|
| Compute | Raspberry Pi 5, 8 GB | 80 | in possession |
| Actuation | 2 × NEMA 17 17HS4401, 40 N·cm holding torque | 30 | in possession |
| Sensor | Camera Module 3 (standard) | 25 | to acquire |
| Actuation | 2 × TMC2209 carrier (UART, 1/256) | 15 | to acquire |
| Mechanics | 2020 aluminium frame, bearings, 8 mm shaft, fasteners | 50 | to acquire |
| Optics | 50 mm guidescope, 200 mm FL | 55 | to acquire |
| Power | 12 V/5 A supply, 5 V buck, INA219 monitor | 28 | to acquire |
| Accelerator | Hailo-8L AI HAT (optional) | 70 | optional |
| **Total to acquire** | CPU and cloud conditions | **173** | |
| **Total to acquire** | with the Hailo-8L accelerator | **243** | optional |
| **Instrument total** | including the hardware in possession | **283 / 353** | |
: Bill of materials. Prices are indicative retail at the time of writing; the Hailo-8L is optional and appears only in the accelerator condition.

The bill of materials is short (Table 1). The instrument costs approximately **\$173 in parts**, excluding the Raspberry Pi
5 and the two NEMA 17 motors already in possession, or **\$243 with the optional
Hailo-8L accelerator**; counting the owned hardware the total is \$283, or \$353
with the accelerator. Both motors are the same model, one per axis, and that
yields a practical advantage: a single driver configuration serves azimuth and
altitude. The azimuth axis turns about the vertical and carries no gravitational
load; the altitude axis is balanced about its own axis, so gravity contributes no
torque there either.

Costs are indicative retail prices at the time of writing and exclude the host used for model training.

## B. The inference model

The solver has two stages. The first is star detection: a quantized convolutional network predicts a per-pixel star probability and a distance transform to the nearest centroid, from which sub-pixel centroids are recovered by least squares, an approach already validated for star trackers in [7]. The second is geometric: centroids are matched against a catalogue index and the attitude is refined by least squares against the matched pairs. Only the first stage is learned; the second is deterministic and identical across the three conditions, which isolates the effect of the substrate.

We compare two backbone variants. The primary is MobileNetV3-Small: its depthwise-separable convolutions map cleanly onto both the CPU and the Hailo-8L operator set, and its parameter count leaves headroom for the input resolution the task demands. The alternative is a distilled transformer encoder, included on purpose because the accelerator literature reports that transformer operators are exactly where vision-oriented NPUs degrade [19]. If that finding holds here, it is a result worth reporting rather than a confound to hide.

Training uses synthetic star fields rendered from Gaia DR3 positions and magnitudes, with point-spread functions matched to the instrument and superimposed with real sensor noise and stray light captured from the Camera Module 3 in the laboratory. Ground-truth centroids are exact by construction. We then fine-tune on a small set of real night-sky frames solved independently.

Quantization is static post-training INT8, with a calibration set drawn from synthetic and real frames. Here we depart from standard practice [23]: the calibration objective is not classification accuracy but reprojection residual, and we pick the set that minimises the 95th percentile of angular error after solving, which is the quantity that propagates to pointing. Section IV specifies how we measure the resulting degradation.

## C. Mount error model

The controller corrects a physical system, so the error model determines what the solver must resolve. We model four contributions.

*Periodic error.* It comes from the worm or belt reduction and repeats once per revolution of the final drive. We measure it by capturing a star field at fixed intervals through one full revolution and fitting a Fourier series to the residual; we retain the fundamental and the first two harmonics.

*Flexure.* It depends on altitude, because the optical tube and camera load the mount differently near the zenith. We characterise it with a pointing run across a grid of altitudes and fit a low-order polynomial in altitude to the residual, with periodic error already removed.

*Refraction.* It displaces apparent position by up to roughly half a degree near the horizon. We do not learn it: we compute it from local pressure and temperature with a standard atmospheric model and apply it as a feed-forward correction before the loop closes.

*Backlash and stiction.* These are mechanical nonlinearities of the stepper drive. We handle them by directional approach: every commanded move approaches the target from the same direction, and the residual hysteresis is measured and bounded rather than modelled.

The composite model is fitted per instrument during a one-hour calibration session and stored as a small coefficient set; it is not retrained every night. Section IV measures whether that suffices, and how many calibration points are actually needed.

## D. Control algorithm

Within each inference condition we compare two controllers. The first is a PID loop on the pointing residual, with the integral term limited against windup and the derivative filtered, tuned by relay autotuning during commissioning. The second is a linear model predictive controller with a horizon of ten slow-loop steps, using the error model of Section III.C as predictor and the motor rate limits as constraints. The MPC formulation is small enough to solve on the Pi 5 CPU in under a millisecond, so it does not perturb the inference comparison.

Controller choice enters as a blocking factor, not as a research question. If one dominates across the three conditions, it is adopted for the final configuration and the comparison stands. If the interaction turns out significant (for example, if MPC's tolerance of longer inference latency changes the ranking of substrates), that interaction is itself a finding and is reported.

## E. Three inference architectures

The three conditions differ only in where the quantized model executes (Table 2). Optics, mechanics, firmware, weights, and control law are identical.

**E1, CPU.** Inference runs on the Pi 5's four Cortex-A76 cores at 2.4 GHz through ONNX Runtime with the XNNPACK execution provider. This is the baseline: no accelerator, no network, no extra cost. It represents the instrument an amateur actually builds.

**E2, accelerator.** The same quantized graph is compiled to a Hailo HEF and executed on the Hailo-8L through the HailoRT Python API. We recompile the model per backbone instead of emulating it, and we verify operator coverage before the experiment. Any layer the compiler must return to the CPU is documented, because partial offload is the mechanism by which accelerator gains evaporate.

**E3, cloud.** The image travels to an AWS Lambda function that runs the same ONNX graph and returns centroids. Latency therefore includes serialisation, uplink, cold start, and downlink. We measure two network profiles: a domestic fibre link with typical round-trip times, and a mobile hotspot representing a field site. Cold starts are included rather than suppressed, because a telescope solving every few minutes is precisely the workload that triggers them.

| | E1 CPU | E2 Hailo-8L | E3 Cloud |
|---|---|---|---|
| Substrate | 4× Cortex-A76 | 13 TOPS NPU | AWS Lambda |
| Runtime | ONNX Runtime + XNNPACK | HailoRT | ONNX Runtime (server) |
| Model artifact | INT8 ONNX | INT8 HEF | INT8 ONNX |
| Network required | No | No | Yes |
| Marginal cost per inference | ~0 | ~0 | Billed per ms |
| Failure mode | Slow | Operator fallback | No connectivity |
: The three substrates differ only in where the quantized model runs; optics, mechanics, firmware and control law are shared.

## F. Implementation details

We pin the reference implementation to the versions that follow, all current at the time of writing and all installed from distribution packages or PyPI on 64-bit Raspberry Pi OS with kernel 6.12. Camera acquisition uses **picamera2 0.3.39**, with a still stream at 2304×1296 in `BGR888` through `create_still_configuration()` and frames retrieved with `capture_array()`. Inference uses **ONNX Runtime 1.31.1** with the XNNPACK provider for E1 and the same graph on the server for E3; we perform static INT8 quantization with the ONNX Runtime tooling, `quantize_static` with a calibration reader built from the frames of Section III.B. We evaluated **tflite-runtime 2.14.0** and rejected it: it has not tracked LiteRT releases and its Python 3.13 wheels are unmaintained, so the deployment path is ONNX end to end. On the accelerator we use the **HailoRT 4.18.0** Python API (`hailo_platform`) with models compiled by the Hailo Dataflow Compiler; the `hailo-rpi5-examples` repository provides the reference pipeline for PCIe enumeration and HEF loading. Astrometric handling relies on **astropy 8.0.2**, with `WCS.pixel_to_world()` for the pixel-to-sky transform and `SkyCoord` for catalogue matching and residual computation. Image preprocessing and centroid refinement use **opencv-python 5.0.0.93** and **numpy 2.5.4**. Telemetry and remote monitoring run over **paho-mqtt 2.2.0** against a local Mosquitto broker, so the user interface observes the instrument without taking part in control. Stepper pulses come from **gpiozero 2.0.1.post3**, whose 2026 release fixed `LGPIOFactory` chip selection on the Pi 5 and is therefore a hard minimum.

## G. Mechanical design: frame, counterweight, and drivetrain

Wherever a member spans more than 100 mm, the mount is built from 2020 aluminium extrusion rather than printed structure. A 200 mm extrusion cantilever under the 24.5 N optical load deflects 0.12 mm, which is 3.1 arcmin of tilt and 31 % of the ten-arcminute budget. The same span printed in PETG deflects 2.45 mm and contributes 63 arcmin, six times the entire budget. Printed parts stay for short, deep brackets: a 50 mm PETG flight at 30 × 30 mm section contributes 0.8 arcmin. The azimuth axis is a printed tower 46 mm tall on the fixed 2020 base; a rotating 2020 arm carries the altitude assembly, which rests on four 45 mm standoffs and holds both motors on the same plate. The tube rides in a split PETG saddle clamped by two M6 bolts, and the Pi 5 and camera tray ride on the tube. There is no fork: the altitude bearing wall and the saddle are two features of one assembly, and that keeps the load path short.

The altitude output is supported at both ends, deliberately. The motor drives a printed hub through the 608 in the bearing wall; the saddle base plate carries a second 608 on the same hub, 24 mm further out. The tube's weight reaches a steel bearing instead of hanging from a 65 mm printed cantilever: the moment falls from 1.66 to 1.10 N·m, the stress in the Ø7.95 stem from 34 to 22 MPa, and the deflection from 5.6 mm to 0.10 mm. What remains is compliance, not strength. The 17 mm of PETG between the two bearings is still a spring, and a ground Ø8 steel stem is the documented next change.

![The altitude axis at the bearing wall. The bearing-wall 608 and the saddle-plate 608 sit 24 mm apart with the tube 45 mm further out, so the moment arrives as a couple and the printed stem sees compliance rather than a cantilever load.](../figures/alt_axis_detail.png){width=100%}

![Same mount, side on, with the tube balanced: the configuration that keeps direct drive viable.](../figures/assembly_side_view.png){width=100%}

Gravity, not friction, sets the altitude-axis requirement. With the tube centroid 200 mm from the axis, the gravitational torque is $m \cdot g \cdot r = 2.5 \times 9.81 \times 0.20 = 4.91$ N·m. One 17HS4401 holds 0.40 N·m at its rated 1.7 A and only 0.28 N·m at the 1.2 A we set the driver to: a deficit of 17.4×. Balancing the tube moves the centroid onto the axis, the lever arm disappears, and the requirement falls to inertia plus bearing friction, about 0.045 N·m against 0.28 N·m available, a margin of 6.3×. The design rule is explicit: the tube centroid must sit within ±8 mm of the altitude axis, and a ~150 g counterweight at the camera end recovers about 15 mm of offset when the eyepiece pushes it rearward. The azimuth axis is vertical, so gravity produces no torque about it and the same motor has more than 10× margin. The counterweight is not optional decoration: it is what makes the direct-drive architecture viable.

![Torque budget of the altitude axis, logarithmic. With a 20 cm lever the tube demands 4.91 N·m; balanced it needs 0.045 N·m, against the 0.28 N·m a NEMA 17 holds at 1.2 A.](../figures/torque_comparison.pdf){width=92%}

Each axis carries a TMC2209 at 1/256 microstepping. We chose the TMC2209 over the A4988 baseline because the 16× improvement (1/256 against 1/16) takes per-step resolution from 6.75 to 0.42 arcmin, comfortably below the 10 arcmin target. The cost difference is \$5 for the two drivers. Step size is written over UART, because the TMC2209 MS1/MS2 pins select a node address rather than a step size and stop at 1/16 in standalone mode. The same one-wire bus carries the run current and the interpolation flag, so 0.42 arcmin is a configured quantity, not a datasheet hope.

Resolution is not accuracy. The motor's ±5 % step-angle error is ±5.4 arcmin regardless of microstepping, because interpolating inside a step does not correct where the full steps fall. At 1/256 the dominant terms in the budget are mechanical: backlash in the bearing and the printed joint, and the residual of the plate solve. A 5:1 GT2 belt divides step-angle error by five to ±1.08 arcmin and is the only remaining change that buys accuracy; with the TMC2209 it gives 0.27 arcmin per step and ±1.08 arcmin of systematic error. The belt stays a documented upgrade for the student build, not a variable in the experiment, so the three inference conditions are compared on one drivetrain. Both drivers ship at Vref 0.85 V (0.60 A RMS) and are raised to 1.70 V if the altitude axis loses steps; the torque figures above assume the 1.2 A RMS the higher setting delivers.

# IV. Experimental Design

## A. Hypotheses

We state three hypotheses in advance and test them in order. The first motivates almost every accelerator adoption: **H1**, the Hailo-8L cuts median solve latency by at least 10× against the Pi 5 CPU. If H1 fails, the case for the accelerator in this application collapses whatever its TOPS rating, and that negative result is publishable.

**H2** concerns what actually matters. We hold that the Hailo-8L reduces pointing error by less than the latency reduction suggests, because error is dominated by optics, mechanics, and centroid quantization rather than inference throughput. This is the hypothesis we consider most likely and the worst represented in the literature.

**H3** is economic. At realistic utilisation of fifty solves per session and eight sessions per month, total cost per thousand inferences should be lower in the cloud than on the accelerator over a two-year horizon. This inverts the usual edge-first assumption and will probably be the most contested, so the accounting is fully specified.

## B. Variables and experimental matrix

The independent variable is the inference substrate, with three levels (E1, E2, E3). Each level runs across thirty episodes, ninety in total. An episode is one complete pointing task: slew to a target drawn without replacement from a list of thirty objects covering a range of declinations and hour angles, capture, solve, correct, verify with an independent solve, and log.

We randomise order within each block so thermal drift and seeing do not confound the comparison, and each block is preceded by a fifteen-minute thermal soak. Targets are fixed across conditions, so every substrate faces the same sky. Two blocking factors are recorded rather than randomised: ambient temperature and seeing, measured by the FWHM of the verification solve.

The controller comparison of Section III.D adds a second factor at two levels, which would give 180 episodes if fully crossed. To keep the study inside its six-month envelope we run the controller factor on a reduced design: ten episodes per substrate per controller, and the full thirty for the controller that dominates.

## C. Metrics

We report four primary metrics, each with its measurement procedure (Table 3).

*Pointing error.* Angular separation between the commanded target and the position recovered by an independent verification solve. We give it as RMS in arcminutes over the thirty episodes of each condition, with per-episode values published. The verification solver is not the experimental one, so a systematic bias in the learned model cannot mask itself.

*Latency.* From the end of the exposure to the availability of centroids, sampled per inference and reported as median and 95th percentile. For E3 it includes network transit and cold start. We report the distribution rather than the mean, because control loops care about tails.

*Energy.* An INA219 shunt monitor on the 5 V rail, integrating over a complete observing session rather than per inference, reported in watt-hours per session. Accelerator energy is isolated by measuring the HAT's own rail where the hardware allows, and otherwise by difference.

*Cost.* USD per thousand inferences under a stated utilisation model, with capital amortised over twenty-four months and the marginal cost of each substrate. Cloud billing comes from actual invoices for the experimental runs, not from list prices.

| Metric | Unit | Procedure | Target |
|---|---|---|---|
| Pointing error | arcmin RMS | Independent verification solve | < 5 |
| Latency p50 | ms | Exposure end to centroids | Report |
| Latency p95 | ms | Same, tail | < 2000 |
| Energy | Wh/session | INA219 integration | Report |
| Cost | USD/1000 inf | Amortised + marginal | Report |
: Primary metrics and how each one is obtained, with the target that would make the result publishable.

## D. Commercial baseline

We measure a commercial GoTo mount in the 500–800 USD class on the same targets under the same sky, with its native alignment routine and internal catalogue. It serves two purposes. First, it fixes the accuracy a consumer expects, which gives context to whether the proposed instrument's error is acceptable and not merely measurable. Second, it provides an energy and cost reference: the commercial mount solves the problem without a general-purpose computer, and any architecture that draws an order of magnitude more power to point as well should say so.

The comparison is unfair in one direction and fair in another. Unfair, because the commercial mount's algorithms are proprietary and have been tuned for decades. Fair, because both instruments face identical targets under identical conditions and are judged by the same verification solve.

## E. Hardware availability constraint

**Hardware availability constraint.** The E2 condition depends on hardware that is not part of the instrument. The Hailo-8L executes only a Hailo Executable Format (HEF) binary produced by the Hailo Dataflow Compiler, which ships for Linux x86_64 and has no arm64 build: the Raspberry Pi 5 is an inference target and never a compilation target. Compiling the two backbone variants therefore needs x86 access once, before the campaign starts. It is a one-time cost per model on the critical path to E2, not a per-episode one, and we will cover it with [an x86 VM / a remote server / a dedicated workstation]; any of them suffices, because the compiler needs CPU and memory rather than a GPU. The constraint does not weaken the comparison, but it fixes what can be claimed if unresolved: with an x86 host, all three substrates are measured as designed; without one, E1 and E3 are reported as measured and E2 as **not measured** with the constraint stated, never as a value derived from a latency model. A modelled latency for an accelerator that was never compiled is an assumption about a compiler, not evidence about this instrument.

# V. Timeline

The project runs six months with monthly milestones (Table 4). The calendar assumes a single researcher with access to a dark site at least twice a month, and applies a twenty percent contingency buffer for weather to months three and four.

| Month | Milestone | Deliverable |
|---|---|---|
| 1 | Mechanical assembly, drive tuning, camera bring-up; error-model characterisation | Working mount; periodic, flexure, and backlash coefficients |
| 2 | Dataset v1 (synthetic plus 500 real frames); backbone training; baseline geometric solver | Trained checkpoints; baseline solver benchmark |
| 3 | INT8 quantization, calibration-set study, E1 CPU integration, closed-loop PID | End-to-end CPU-only pointing at target accuracy |
| 4 | Hailo HEF compilation, operator-coverage audit, E2 integration; cloud function for E3 | Three runnable substrates; operator fallback report |
| 5 | Full experimental campaign: 90 episodes plus controller sub-study; power and cost logging | Complete dataset; raw logs |
| 6 | Analysis, dataset release, manuscript preparation and submission | Public dataset; two manuscripts submitted |
: Six-month schedule for a single investigator; months three and four carry the weather buffer.

The critical path runs through month three. If quantization degrades pointing beyond target, the fallback is a mixed-precision deployment in which the first and last layers stay in FP16. That is a documented deviation, not a silent one, and it is reported alongside the INT8 results.

# VI. Expected Outcomes

The study leaves three contributions and two manuscripts.

The **reference architecture** is a complete, reproducible specification: bill of materials, wiring, software manifest with pinned versions, controller firmware, and calibration procedure. Its value is that it can be rebuilt, which is the standard instrumentation papers should meet and frequently do not.

The **comparative result** is the scientific core. We expect to report that the accelerator delivers a large latency reduction and a small accuracy improvement; that cloud inference competes on latency over a domestic link but not at a field site; and that the cloud is cheaper per thousand inferences at amateur utilisation while the accelerator wins at observatory utilisation. The crossover utilisation is the number we find most useful for the community, because it turns an architectural argument into a purchasing decision.

The **dataset** gathers night-sky frames with independent astrometric solutions, the synthetic training set with exact ground truth, and the raw logs of every episode. It is released with a persistent identifier and a permissive licence, and it is meant to let a future solver be benchmarked against these results without rebuilding the instrument.

Two manuscripts are planned. The first goes to *IEEE Transactions on Instrumentation and Measurement* and reports the instrument, the error model, the quantization study, and the pointing results, framed as a measurement contribution. The second, for *IEEE Internet of Things Journal*, reports the three-substrate comparison, the energy and cost model, and the degraded-mode behaviour, framed as an edge-cloud allocation study for a scientific workload. The split is deliberate: the instrumentation result does not depend on the cloud comparison, and the cloud comparison serves the IoT community better when it is not buried inside an instrument paper.

Because no hardware data exist yet, the analysis pipeline is fixed and exercised in advance. The two-way ANOVA and Tukey HSD implementation in `experiments/analyze_v3.py` runs on the synthetic v3 dataset, with the Hailo-8L level excluded because it has not been measured. The figure below is that dry run: it shows the code recovers the planted effects, and it is not evidence about the instrument.

![Dry run of the pre-registered analysis on synthetic v3 data. The Hailo-8L level is missing because it was never measured, so the figure validates the statistics pipeline and says nothing about the instrument.](../figures/anova_results_v3.pdf){width=100%}

# References

[1] D. Lang, D. W. Hogg, K. Mierle, M. Blanton, and S. Roweis, "Astrometry.net: Blind astrometric calibration of arbitrary astronomical images," *The Astronomical Journal*, vol. 139, no. 5, pp. 1782–1800, 2010, doi: 10.1088/0004-6256/139/5/1782.

[2] P. Bharat Chandra, M. Sarpotdar, B. G. Nair, R. Rai, R. Mohan, J. Mathew, M. Safonova, and J. Murthy, "Low-cost Raspberry Pi star sensor for small satellites," *Journal of Astronomical Telescopes, Instruments, and Systems*, vol. 8, no. 3, art. 036002, 2022, doi: 10.1117/1.JATIS.8.3.036002.

[3] P. Bharat Chandra et al., "Low-cost Raspberry Pi star sensor for small satellites. II: StarberrySense flight and in-orbit performance," *Journal of Astronomical Telescopes, Instruments, and Systems*, vol. 10, no. 2, art. 026002, 2024, doi: 10.1117/1.JATIS.10.2.026002.

[4] K. Phan, W. Mitchell, D. Chaparro, and E. De Alba, "HS-ANET: Star spectral type enhanced astrometric calibration for hyper spectral space imaging," arXiv:2510.25987, 2025.

[5] G. Gavilanez, D. Lopez, and K. Patel, "Tiled plate solving and distortion correction for robust star tracking in WFOV imagery," in *Proc. IEEE Aerospace Conf. (AERO)*, 2026, doi: 10.1109/AERO66936.2026.11519839.

[6] C. U. C. Nguyen and T. A. Lovell, "A practical approach to plate-solving of astronomical images based on least-squares estimation," in *Proc. AIAA Regional Student Conf.*, 2025, doi: 10.2514/6.2025-99706.

[7] H. Zhao, M. F. Lembeck, A. Zhuang, R. Shah, and J. Wei, "Real-time convolutional neural network-based star detection and centroiding method for CubeSat star tracker," arXiv:2404.19108, 2024.

[8] J. Sohn, J. Lee, M. Yen, and D. Gwon, "SIGNN++: Robust graph neural star identification on Earth," arXiv:2610.30186, 2026.

[9] G. Carmeli and B. Ben Moshe, "AI-based real-time star tracker," *Electronics*, vol. 12, no. 9, art. 2084, 2023, doi: 10.3390/electronics12092084.

[10] E. O. Özyurt and A. R. Aslan, "A lost-in-space star identification algorithm based on regularized pattern recognition," *Acta Astronautica*, 2024, doi: 10.1016/j.actaastro.2024.01.037.

[11] Y. Zhao, Y. Wang, and F. He, "A simplified pointing model for alt-az telescopes," *Applied Sciences*, vol. 13, no. 20, art. 11238, 2023, doi: 10.3390/app132011238.

[12] L. Mu, Z. Zhang, and L. Diao, "Regional spherical harmonic model for large telescope pointing error correction," *Journal of Astronomical Telescopes, Instruments, and Systems*, vol. 10, no. 4, art. 044004, 2024, doi: 10.1117/1.JATIS.10.4.044004.

[13] L. Mu, Z. Zhang, and Z. Li, "Weather-aware hybrid pointing model with machine-learning residual correction for the Changchun 1-m telescope," *Research in Astronomy and Astrophysics*, 2026, doi: 10.1088/1674-4527/aeac09.

[14] B. Nyheim, S. Riemer-Sørensen, R. Parra, and C. Cicone, "Machine learning based pointing corrections for radio/sub-millimeter telescopes," *Nordic Machine Intelligence*, vol. 4, 2024, doi: 10.5617/nmi.10923.

[15] S. Thoms and M. Reichert, "Pointing model meets deep learning: A retrospective study on a MeerKAT+ telescope applying deep learning methods for blind pointing corrections," arXiv:2608.09261, 2026.

[16] K. A. A. Chatar, E. Fielding, K. Sano, and K. Kitamura, "Data downlink prioritization using image classification on-board a 6U CubeSat," arXiv:2408.14865, 2024.

[17] S. Yatawatta and I. M. Avruch, "Deep reinforcement learning for smart calibration of radio telescopes," *Monthly Notices of the Royal Astronomical Society*, vol. 505, no. 3, 2021, doi: 10.1093/mnras/stab1401.

[18] J. Zariski, K. M. Kratter, and M. K. Bowman, "Data-driven acquisition offset correction for telescope networks using machine learning and sensitivity analysis," in *Proc. SPIE Software and Cyberinfrastructure for Astronomy*, 2026, doi: 10.1117/12.3104336.

[19] P.-S. Jeong, "Comparative analysis of transformer inference performance on heterogeneous edge AI accelerators," *Journal of the Korean Institute of Communications and Information Sciences*, vol. 51, no. 6, pp. 1299–1308, 2026, doi: 10.7840/kics.2026.51.6.1299.

[20] P.-S. Jeong, "Low-cost edge AI accelerators for real-time object detection: A comparative analysis of inference performance and cost efficiency," *Journal of the Korea Society of Computer and Information*, vol. 31, no. 4, 2026, doi: 10.9708/jksci.2026.31.04.001.

[21] K. Podbucki and B. Szalwach, "Cost-effective edge AI: Hailo-8 powered Raspberry Pi vs. NVIDIA Jetson AGX Orin in airport infrastructure monitoring," *Electronics*, vol. 15, no. 17, art. 3774, 2026, doi: 10.3390/electronics15173774.

[22] P. Wiese, G. İslamoğlu, M. Scherer, L. Macan, et al., "Toward attention-based TinyML: A heterogeneous accelerated architecture and automated deployment flow," arXiv:2408.02473, 2024.

[23] S. Zhuo, H. Chen, R. K. Ramakrishnan, T. Chen, et al., "An empirical study of low precision quantization for TinyML," arXiv:2203.05492, 2022.

[24] S. P. Baller, A. Jindal, M. Chadha, and M. Gerndt, "DeepEdgeBench: Benchmarking deep neural networks on edge devices," arXiv:2108.09457, 2021.

[25] Z. Zhang, Y. Zhao, H. Li, and C. Lin, "DVFO: Learning-based DVFS for energy-efficient edge-cloud collaborative inference," arXiv:2306.01811, 2023.

[26] M. Kim, W. Shu, and M. Amini Salehi, "HE2C: A holistic approach for allocating latency-sensitive AI tasks across edge-cloud," arXiv:2411.19487, 2024.

[27] P. Pokorný, J. Hanuš, and F. Marchis, "Detecting stellar occultations using machine-learning techniques and smart telescopes powered by citizen scientists," in *Proc. EPSC-DPS Joint Meeting*, 2025, doi: 10.5194/epsc-dps2025-982.

[28] P. P. Pedersen, D. Degen, L. Garcia, and U. Schroffenegger, "Astra: An open-source fully autonomous robotic observatory control software," arXiv:2607.12898, 2026.

[29] D. Ferrusca, J. Cuazoson, and J. Contreras, "Embedded system upgrade based on Raspberry Pi computer for a 23/31 GHz dual-channel water vapor radiometer," in *Proc. SPIE Ground-based and Airborne Telescopes IX*, 2020, doi: 10.1117/12.2561733.

[30] H. Kondo, T. Matsumoto, and A. Nishimura, "Development of a new software system for radio telescope using robot operating system," in *Proc. SPIE Software and Cyberinfrastructure for Astronomy*, 2020, doi: 10.1117/12.2562247.

[31] A. Younesi, A. S. Maryan, E. Oustad, and Z. N. Samani, "Splitwise: Collaborative edge-cloud inference for LLMs via Lyapunov-assisted DRL," arXiv:2512.23310, 2025.
