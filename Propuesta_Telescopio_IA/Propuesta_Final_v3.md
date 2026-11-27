---
title: "Edge-AI on Low-Cost Embedded Hardware for Autonomous Celestial Object Pointing: A Comparative Study of CPU, Accelerator, and Cloud Inference"
author:
  - "Tuma Zambrano Nashla Carolina, Pontificia Universidad Católica del Ecuador, Sede Manabí, Portoviejo, Ecuador, NTUMA6749@pucesm.edu.ec"
  - "Alex Fernando Ricaurte Segovia, Pontificia Universidad Católica del Ecuador, Sede Manabí, Portoviejo, Ecuador, africaurte@pucesm.edu.ec"
date: "Manuscript submitted November 2026"
---

**Abstract—**A robotic amateur telescope costs a few hundred dollars already. Autonomy is the part nobody includes: plate solving still happens on a laptop or in the cloud, and the mount by itself perceives nothing. This paper specifies a reference architecture and then measures it. The Raspberry Pi 5 solves the plate without leaving the instrument and closes the loop on two NEMA 17 steppers governed by TMC2209 carriers at 1/256 microstepping. Three inference substrates are compared on that base, with the same optics and the same mechanics: the Pi 5 CPU, a 13 TOPS Hailo-8L, and an AWS Lambda function. The solver arrives quantized to INT8, derived from MobileNetV3-Small and a distilled transformer, and the question put to it is not classification accuracy but performance in the sky. Four numbers summarise it: pointing error in arcminutes, latency at p50 and p95, the cost of a thousand inferences (USD), and the energy one observing session draws (Wh). The campaign runs 90 episodes, three conditions with thirty repetitions each, benchmarked against a commercial GoTo mount. We expect to deliver a reference design anyone can reproduce, an open dataset of night-sky captures annotated with ground-truth astrometry, and the first direct comparative evidence on when an accelerator earns its cost in a scientific instrument. The manuscript is aimed at instrumentation venues, and it brings the measurement methodology that astronomy is still missing from the edge-AI side.

**Index Terms—**Edge AI, plate solving, embedded systems, Raspberry Pi 5, Hailo-8L, telescope pointing, quantization, cloud inference, astronomical instrumentation.

# I. Introduction

Backyard astronomy industrialised itself without any announcement. A camera that once cost a month of salary now sits on a board. Mounts that needed machining arrive as stepper kits and aluminium extrusion, and a software stack that used to demand a workstation runs on one small computer. For a few hundred dollars a motivated amateur can put together an instrument that photographs objects a professional observatory was cataloguing barely a generation back.

The rest is missing. The instrument cannot find its own target, check that it points where it believes, and correct itself with nobody at the eyepiece. That autonomy rests on plate solving: read the stars in a frame and from them infer where the telescope is pointing, at what scale, and with what rotation. Astrometry.net, the classical formulation, went at it blind, hashing quads of detected sources and verifying candidates against every source in the frame [1]. It remains the reference every later solver is measured against, and it also explains why perception never reached the instrument. Index construction is expensive, and each solve burns seconds of general-purpose CPU after the exposure has already been taken, downloaded to a host, and processed. The perception loop lives on the laptop, and the mount stays an open-loop machine executing a precomputed slew.

Meanwhile, another community was driving inference costs down. INT8 quantization, operator fusion, and dedicated neural accelerators pulled convolutional networks off data-centre GPUs and onto devices drawing a few watts [22], [23]. The Hailo-8L is that trend in one product: thirteen TOPS on a module that drops onto a Raspberry Pi as a HAT, sold explicitly for vision work on single-board machines. In neighbouring domains the benchmarks put it an order of magnitude ahead of CPU inference [19], [20], [21]. Assuming that gain travels into astronomy along with the hardware is easy.

Not automatically, at any rate. Edge-AI benchmarks score detection and classification, where a small shift in intersection-over-union costs nothing. Pointing is a regression with physical consequences that do not forgive: half a degree of error puts the target somewhere other than the field of view, and a single pixel of centroid shift caused by quantization ends up as arcminutes up there. We found no work that reports that propagation. One literature says what a model predicts; the other says what an instrument does. A cheap autonomous telescope sits in the space between them.

A second assumption deserves revisiting. Edge-AI papers dismiss the cloud over latency and connectivity dependence, and in general they are right [25], [26]. But an astronomical observation is not millisecond real-time control. A slew takes seconds, an exposure takes seconds, and a solver that answers in four hundred milliseconds arrives on time. If the cloud is fast enough, and if it turns the accelerator's capital cost into a per-inference line item, the economic case for the Hailo-8L weakens, particularly in an instrument used a few nights a month. Nobody has posed that question in the instrumentation literature, and the answer does not follow from either side.

This work attacks both gaps with a single experiment. The reference instrument below costs a few hundred dollars: a Raspberry Pi 5, a Camera Module 3, and two NEMA 17 steppers on TMC2209 carriers, with a Hailo-8L HAT as the optional extra. Three substrates move the quantized solver between CPU, accelerator and cloud while everything else stays bolted down. Four measurements follow it into each condition, and the order here is deliberate: energy per observing session, the latency distribution, pointing error in arcminutes, and cost per thousand inferences. Since the optics, the mechanics and the weights never change, whatever separates the three conditions belongs to the substrate. There are three contributions.

1. **A reference architecture** for a pointing instrument that keeps perception, decision and actuation on one single-board computer, plus an explicit degraded mode that does not need connectivity. Detailed enough, we think, that a reader could rebuild the thing from the parts list and a software manifest.
2. **A comparative study** of CPU, accelerator and cloud inference on an identical scientific workload. Pointing error stands in for proxy accuracy, energy is counted per session rather than per inference, and cost per thousand inferences is quoted at realistic utilisation. As far as we know, no one has put the three substrates side by side for astronomical pointing before.
3. **A public dataset** of night-sky captures taken with the reference instrument, annotated with astrometric solutions from an independent solver, plus the raw timing, power, and error logs of all ninety episodes. The dataset is meant to outlive the paper: a future solver can be compared against it without rebuilding the instrument.

Section II covers classical plate solving, edge-AI inside astronomy, and the cloud-versus-edge argument as it played out in scientific computing. Section III goes through the build: the architecture, then the solver and how it is quantized, the mount error model, the controller, and the three inference configurations. Section IV sets the hypotheses, the experimental matrix, the metrics and the commercial baseline. The timeline and the expected outcomes close the paper in Sections V and VI.

# II. Related Work

## A. Traditional plate solving

The dominant paradigm has been geometric from the start: detect stars, form asterisms, match them against an index computed from a catalogue. Astrometry.net set the template and still defines it [1]. Its robustness explains why it survives; its cost explains why it never moved onto the instrument.

What came later refined the paradigm more than it replaced it. Tiled schemes cut a wide field into overlapping sub-images, controlling distortion at the cost of memory, a trade worth making on wide-field cameras [5]. A least-squares fit shortens the final estimation step and leaves the geometric matching in front of it untouched [6]. The interesting departure feeds the matcher something the classical solver discards: HS-ANET adds each star's spectral type to the verification likelihood and lifts normalised AUC from 0.361 to 0.669 in sparse fields. It even solves frames holding five stars, ground where the baseline gets nothing right [4]. Reading that as a case for spectra would be a mistake, since a colour camera cannot supply them; the point is that the classical solver ignores information it already has, and an augmented approach can put it to use.

Learned solvers came after. Convolutional models detect and centroid stars in one pass, emitting a segmentation map and a distance map that trilateration turns into centroids; the fastest variant completes in under 300 ms on a Coral TPU [7]. Identification has also been tackled with graph neural networks, with SIGNN++ reporting its robustness on real night-sky imagery rather than synthetic fields [8]. Two further results sit close to commercial practice: real-time tracking assisted by learned detection [9], and regularised pattern recognition for lost-in-space identification on spacecraft [10]. One thing holds this body of work together: what it evaluates. Identification rate, centroid accuracy, attitude error. Not one of them reports the quantity that decides whether a telescope finds its target, and that quantity is how far a mount driven by the solver ends up off.

## B. Edge-AI in astronomy

Embedding computation in the instrument is not new in astronomy; using it to perceive would be. Raspberry Pi boards already run radiometer control [29] and host distributed telescope-control middleware [30]; perceiving with them would be the new part. StarberrySense comes closest: a whole star sensor assembled from commercial parts on a Raspberry Pi Zero, characterised on a bench, taken through thermal-vacuum and vibration qualification, and shown to hold up against Astrometry.net [2]. Its second instalment reports in-flight and in-orbit behaviour, rare and valuable evidence that a low-cost sensor survives launch [3]. The authors themselves state that the next version needs more processing capability and better optics. There is the gap in miniature: the concept works, the compute does not reach.

Outside that case, learned methods stay at the edge of the pipeline instead of the middle. A convolutional network hunts stellar occultations in data from a smart-telescope array; the analysis happens after capture, never inside the instrument [27]. Autonomous-observatory software does orchestrate scheduling and hardware, but the heavy computation still runs on servers [28]. A CubeSat has classified on board already, though to decide which images to download: the problem is the link, not where the satellite points [16]. The same shape recurs everywhere: sensing happens on the ground, motion happens at the mount, and in between sits a person or a server.

When instrumentation papers do tackle pointing, modelling is the frame they use. Simplified parametric models for alt-azimuth mounts capture the dominant geometric terms [11]; regional spherical harmonic models absorb mechanical and environmental error jointly [12]; weather-aware hybrids put a learned residual on top of a physical base model and gain accuracy on a one-metre Cassegrain [13]. The same residual idea has served radio and sub-millimetre telescopes: gradient-boosted trees there cut azimuth and elevation RMSE by 4.3 % and 9.5 % respectively, though the authors warn plainly that the experiment was not fully realistic and that deployment needs further validation [14]. On MeerKAT+, deep networks have gone head to head with classical pointing models for blind corrections [15], and calibration hyperparameters have been tuned by reinforcement learning [17]. Acquisition offsets have also been learned across telescope networks [18].

Solid results, all of them, and both carry a limitation worth naming. Every one was validated at an installation with hundreds or thousands of calibration points, which is exactly the regime where a flexible model has data to spare. Computation, meanwhile, is treated as free. A two-hundred-dollar mount with a single-board computer breaks both premises at once, and nobody has published whether residual learning still buys anything at that scale.

## C. Cloud versus edge in scientific and adjacent domains

Systems researchers settled this trade-off years ago. DVFO pulls two levers at once, processor frequency and how much of the feature maps travels to the cloud, and gets energy and end-to-end latency down together without surrendering more than one percent of accuracy [25]. HE2C spreads concurrent latency-sensitive tasks over the whole edge-cloud continuum, admits them under control, and balances energy, memory and network delay [26]. Later versions carry the partitioning all the way to large language models on variable bandwidth [31]. The method is settled: fix a latency constraint, model the energy at each end of the link, then solve the assignment.

Carrying that into astronomy breaks at one very concrete point. Every framework above presumes a link that is stable, however variable, and optimises for loads where the cloud performs like the edge. At an observing site there is frequently no link whatever, and the optimisation turns into a question of viability: what does the telescope do when the cloud does not answer? Ours answers in advance, since the cloud is an optional substrate and not a dependency, and the experiment measures the degraded mode rather than declaring it handled.

The unit of measure shifts as well. Energy per inference is the natural figure for a device doing thousands of them an hour, and edge-AI papers are right to use it there. An amateur telescope manages maybe fifty solves in a night. Energy per session is the figure that matters, and so is capital amortised plus a charge per inference at plausible utilisation. Joules per inference, Hailo-8L against Lambda, would settle a question nobody posed.

# III. Methodology

## A. System architecture

Perception, decision and actuation all live on the telescope, so pointing runs as a closed loop with nothing outside the mount. A Raspberry Pi 5 with 8 GB of RAM serves as compute node, picked for its PCIe lane (the accelerator HAT rides there), its pair of four-lane MIPI camera interfaces, and the thermal headroom it keeps under sustained load. A Raspberry Pi Camera Module 3 on a CSI ribbon is the sensor, chosen for a back-illuminated chip and native libcamera support. Two NEMA 17 steppers, one per axis, do the actuation, each driven by a TMC2209 carrier configured over UART at 1/256 microstepping. The optional 13 TOPS Hailo-8L sits on the PCIe HAT and appears in exactly one of the three conditions.

The optical train stays deliberately modest: a 50 mm guidescope, 200 mm of focal length. Given the Camera Module 3's 1.55 µm pixels and 2×2 binning, the plate scale comes out near 6.9 arcsec per pixel. Coarse by professional standards, and exactly right for the claim being made: resolve pointing to a fraction of a pixel and the answer is tens of arcseconds, which is the regime a low-cost mount actually works in.

![The reference instrument, exploded. Every long member is 2020 extrusion and the printed parts only join them, so the camera and Pi 5 tray ride on the tube while both NEMA 17 steppers sit on the altitude plate.](../figures/assembly_exploded.png){width=88%}

Two rates share the control loop. The fast one is 200 Hz of pulse trains into the TMC2209 drivers, reading step counts (there is no encoder), holding the commanded rate and paying back backlash. The slow one closes the astrometric loop: expose, solve, take the residual between commanded and achieved pointing, and update the model along with the setpoint. Inference architecture matters in the slow loop, and the slow loop is what this experiment measures.

| Component | Part | Cost (USD) | Status |
|:----------------|:------------------------------------------|----------:|:----------------|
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

The parts list is short (Table 1). Excluding the Raspberry Pi 5 and the two NEMA 17 motors already in hand, the instrument runs to about **\$173 in parts**, or **\$243 once the optional Hailo-8L accelerator is added**; add the hardware already owned and it comes to \$283, or \$353 with the accelerator. The two axes run identical motors, which buys something practical: one driver configuration covers azimuth and altitude. Azimuth turns about the vertical and carries no gravitational load, and altitude is balanced about its own axis, so gravity exerts no torque on that side either.

Prices above are indicative retail at the time of writing and leave out the host used to train the models.

## B. The inference model

Two stages make up the solver. Star detection comes first: a quantized convolutional network emits a star probability for every pixel plus a distance transform to the closest centroid, and least squares recovers sub-pixel centroids from those maps, an approach already validated on star trackers [7]. Geometry comes second: the centroids are matched against a catalogue index, then a least-squares fit against the matched pairs refines the attitude. Learnable parameters exist only in the first stage. The second is deterministic and runs the same code in all three conditions, which is what isolates the substrate.

We compare two backbone variants. The primary is MobileNetV3-Small: its depthwise-separable convolutions map cleanly onto both the CPU and the Hailo-8L operator set, and its parameter count leaves headroom for the input resolution the task demands. The alternative is a distilled transformer encoder, included on purpose, because the accelerator literature reports that transformer operators are exactly where vision-oriented NPUs degrade [19]. Should that finding repeat here, it deserves reporting as a result rather than hiding as a confound.

Synthetic star fields supply the training data, rendered from Gaia DR3 positions and magnitudes with point-spread functions matched to the instrument and with real sensor noise and stray light layered on, captured from the Camera Module 3 on the bench. Centroids in the synthetic set are exact by construction. A small batch of real night-sky frames, solved independently, then serves for fine-tuning.

Quantization is static post-training INT8, calibrated on a set drawn from both synthetic and real frames. Standard practice gets departed from here [23]. The objective is not classification accuracy but reprojection residual, so the chosen calibration set is the one that minimises the 95th percentile of angular error after solving, since that is what carries through to pointing. How the resulting degradation gets measured is specified in Section IV.

## C. Mount error model

Whatever the controller corrects is physical, which means the error model sets what the solver has to resolve. Four contributions go into it.

*Periodic error.* Worm and belt reductions both produce it, once per revolution of the final drive. Capture a star field at fixed intervals across one full revolution, fit a Fourier series to the residual, and keep the fundamental plus the first two harmonics.

*Flexure.* It depends on altitude, because the optical tube and camera load the mount differently near the zenith. We characterise it with a pointing run across a grid of altitudes and fit a low-order polynomial in altitude to the residual, with periodic error already removed.

*Refraction.* It displaces apparent position by up to roughly half a degree near the horizon. We do not learn it: we compute it from local pressure and temperature with a standard atmospheric model and apply it as a feed-forward correction before the loop closes.

*Backlash and stiction.* Stepper drives carry both, and neither is linear. The fix is to approach from one side: a commanded move always arrives at the target from the same direction, which leaves a hysteresis residual that we bound by measurement instead of modelling.

One hour of calibration per instrument produces the composite fit, which then lives on as a small coefficient set. Nothing is retrained night to night. Whether that holds up, and how many calibration points it really takes, is what Section IV measures.

## D. Control algorithm

Two controllers are compared inside each condition. One is a PID loop on the pointing residual, its integral clamped against windup, its derivative filtered, tuned at commissioning by relay autotuning. The other is a linear model-predictive controller over a ten-step horizon of the slow loop, which uses the Section III.C error model as predictor and the motor rate limits as constraints. Small enough to solve on the Pi 5 CPU in under a millisecond, the MPC formulation leaves the inference comparison undisturbed.

Which controller runs is a blocking factor, not a research question. Should one dominate in all three conditions, it becomes the final configuration and the comparison holds. Should the interaction prove significant (if MPC's tolerance for longer inference latency reorders the substrates, say), that interaction is a finding in its own right and gets reported.

## E. Three inference architectures

Where the quantized model executes is the only thing that separates the three conditions (Table 2). Optics, mechanics, firmware, weights and control law are shared.

**E1, CPU.** The four Cortex-A76 cores of the Pi 5, at 2.4 GHz, run the inference through ONNX Runtime and the XNNPACK provider. This is the yardstick everything else is measured against: no accelerator, no network, nothing added to the budget. It is also the instrument an amateur assembles at home.

**E2, accelerator.** The quantized graph goes through the Hailo compiler into a HEF and runs on the Hailo-8L via the HailoRT Python API. Nothing is emulated: each backbone is recompiled and the operator coverage checked before the campaign starts. When the compiler has to hand a layer back to the CPU, that gets written down, since that is precisely where the accelerator's advantage leaks away.

**E3, cloud.** The frame goes out to an AWS Lambda function running the identical ONNX graph, and centroids come back. Serialisation, uplink, cold start and downlink all count toward latency. Two network profiles get measured: domestic fibre with ordinary round-trip times, and a mobile hotspot standing in for a field site. Cold starts stay in the numbers instead of being suppressed, since a telescope that solves a few times a minute is exactly the pattern that provokes them.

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

Every version below is pinned, current at the time of writing, and installed either from distribution packages or from PyPI, on 64-bit Raspberry Pi OS running kernel 6.12. Frames come from **picamera2 0.3.39**: a still stream at 2304×1296 in `BGR888` created by `create_still_configuration()` and read back with `capture_array()`. Inference runs on **ONNX Runtime 1.31.1** with XNNPACK under E1, and the same graph sits on the server for E3; static INT8 quantization uses the ONNX Runtime tooling, `quantize_static` fed by a calibration reader built from the Section III.B frames. **tflite-runtime 2.14.0** was evaluated and dropped, because it has stopped tracking LiteRT releases and nobody maintains its Python 3.13 wheels, which leaves ONNX as the path end to end. The accelerator side uses the **HailoRT 4.18.0** Python API (`hailo_platform`), with models built by the Hailo Dataflow Compiler and the PCIe enumeration and HEF loading pipeline taken from the `hailo-rpi5-examples` repository. Astrometry is handled by **astropy 8.0.2**, using `WCS.pixel_to_world()` for the transform from pixels to sky and `SkyCoord` for matching against the catalogue and computing residuals. Preprocessing and centroid refinement rely on **opencv-python 5.0.0.93** and **numpy 2.5.4**. Telemetry and remote monitoring go over **paho-mqtt 2.2.0** to a Mosquitto broker on the local machine, which lets the user interface watch the instrument without joining the control loop. Stepper pulses are generated by **gpiozero 2.0.1.post3**, a hard minimum because its 2026 release fixed `LGPIOFactory` chip selection on the Pi 5.

## G. Mechanical design: frame, counterweight, and drivetrain

Past 100 mm of span the mount gives up printed structure for 2020 aluminium extrusion. A cantilever of that extrusion, 200 mm long and carrying the 24.5 N optical load, sags 0.12 mm: 3.1 arcmin of tilt, or 31 % of the ten-arcminute budget. Print the same span in PETG and the sag reaches 2.45 mm, worth 63 arcmin, six times the whole budget. Short, deep brackets stay printed; a 30 × 30 mm PETG flight of 50 mm adds 0.8 arcmin. Above the fixed 2020 base sits a printed azimuth tower, 46 mm tall, and a rotating 2020 arm off it carries the altitude assembly. That assembly rests on a quartet of 45 mm standoffs mounting both motors to one plate. A split PETG saddle, closed with two M6 bolts, holds the tube; the Pi 5 and the camera tray are bolted to the tube. No fork is involved: the altitude bearing wall and the saddle are two features of a single part, which keeps the load path short.

Supporting the altitude output at both ends is a deliberate choice. A printed hub takes the drive from the motor through the 608 in the bearing wall, and the saddle base plate adds a second 608 on that same hub, 24 mm further out. Rather than hang from a 65 mm printed cantilever, the tube's weight now lands on a steel bearing. The moment drops from 1.66 to 1.10 N·m. Stress in the Ø7.95 stem falls from 34 to 22 MPa, and deflection from 5.6 mm to 0.10 mm. Compliance, not strength, is what remains. Two bearings with 17 mm of PETG between them still form a spring, and a ground Ø8 steel stem is the next change on the list.

![The altitude axis at the bearing wall. The bearing-wall 608 and the saddle-plate 608 sit 24 mm apart with the tube 45 mm further out, so the moment arrives as a couple and the printed stem sees compliance rather than a cantilever load.](../figures/alt_axis_detail.png){width=100%}

![Same mount, side on, with the tube balanced: the configuration that keeps direct drive viable.](../figures/assembly_side_view.png){width=100%}

What the altitude axis has to overcome is gravity, not friction. Put the tube centroid 200 mm off the axis and the gravitational torque is $m \cdot g \cdot r = 2.5 \times 9.81 \times 0.20 = 4.91$ N·m. Against that, a single 17HS4401 gives 0.40 N·m at its rated 1.7 A, and no more than 0.28 N·m at the 1.2 A the driver is set to: a deficit of 17.4×. Balance the tube and the centroid comes back onto the axis, the lever arm vanishes, and what is left to overcome is inertia plus bearing friction, roughly 0.045 N·m out of the 0.28 N·m on offer, a margin of 6.3×. Hence a rule stated without ambiguity: the tube centroid has to stay within ±8 mm of the altitude axis, and a ~150 g counterweight on the camera end buys back about 15 mm of offset when the eyepiece shifts the load rearward. Azimuth being vertical, gravity exerts no torque about that axis and the same motor keeps better than 10× margin. That counterweight is not decoration; the direct-drive architecture depends on it.

![Torque budget of the altitude axis, logarithmic. With a 20 cm lever the tube demands 4.91 N·m; balanced it needs 0.045 N·m, against the 0.28 N·m a NEMA 17 holds at 1.2 A.](../figures/torque_comparison.pdf){width=92%}

A TMC2209 sits on each axis, at 1/256 microstepping. The A4988 was the baseline, and the TMC2209 wins on a 16× finer subdivision (1/256 against 1/16) that moves per-step resolution from 6.75 to 0.42 arcmin, comfortably inside the 10 arcmin target. Two drivers cost \$5 more. Step size is set over UART: in standalone mode the MS1/MS2 pins of the TMC2209 pick a node address instead of a step size and stop at 1/16. Run current and the interpolation flag travel on that same one-wire bus, which makes 0.42 arcmin a configured quantity rather than a datasheet hope.

Accuracy and resolution are different things. Microstepping cannot fix where the full steps land, so the motor's ±5 % step-angle error stays at ±5.4 arcmin at any subdivision. By 1/256 the budget is dominated by mechanical terms: bearing backlash, the printed joint, and whatever residual the plate solve leaves behind. Only one change left in the design buys accuracy, a 5:1 GT2 belt that divides step-angle error by five to ±1.08 arcmin; paired with the TMC2209 it yields 0.27 arcmin per step and ±1.08 arcmin of systematic error. The belt remains a documented upgrade for the student build and not an experimental variable, which keeps the three inference conditions on a single drivetrain. Drivers arrive at Vref 0.85 V (0.60 A RMS) and go to 1.70 V only if the altitude axis drops steps; the torque numbers above presume the 1.2 A RMS that the higher setting delivers.

# IV. Experimental Design

## A. Hypotheses

The record starts with three hypotheses, tested in order. The first drives nearly every accelerator purchase: **H1**, the Hailo-8L cuts median solve latency by at least 10× against the Pi 5 CPU. Should H1 fail, the argument for an accelerator here collapses no matter what the TOPS rating says, and a negative result of that kind is worth publishing.

**H2** concerns what actually matters. We hold that the Hailo-8L reduces pointing error by less than the latency reduction suggests, because error is dominated by optics, mechanics, and centroid quantization rather than inference throughput. This is the hypothesis we consider most likely and the worst represented in the literature.

**H3** is economic. Run fifty solves a session and eight sessions a month, and over two years the cloud should come out cheaper per thousand inferences than the accelerator. That inverts the usual edge-first assumption, it is the claim most likely to be challenged, and the accounting is therefore specified down to the last line.

## B. Variables and experimental matrix

What gets manipulated is the inference substrate, in three levels (E1, E2, E3). Thirty episodes belong to each level, ninety in all. An episode counts as one whole pointing task: slew to a target, drawn without replacement from a list of thirty chosen to span a range of declinations and hour angles; then capture, solve, correct, verify against a solve from another solver, and log the result.

Order within a block is randomised, so that thermal drift and seeing cannot be mistaken for a substrate effect. Every block opens with a fifteen-minute thermal soak. The target list never changes between conditions, which means all three substrates look at the same sky. Two blocking factors get recorded instead of randomised: ambient temperature, and seeing as estimated from the FWHM of the verification solve.

A second factor enters through the controller comparison of Section III.D, at two levels; crossing it completely would mean 180 episodes. Fitting that inside six months forces a reduced design, with ten episodes per substrate and controller and the full thirty reserved for whichever controller wins.

## C. Metrics

We report four primary metrics, each with its measurement procedure (Table 3).

*Pointing error.* The angle between the target that was commanded and the position another solver recovers when verifying. It is quoted as RMS in arcminutes across the thirty episodes of a condition, and every episode is listed. Verification never uses the experimental solver, so a systematic bias in the learned model has nowhere to hide.

*Latency.* Measured from the close of the exposure until centroids are available, sampled on every inference and given as median plus 95th percentile. Under E3 it also absorbs network transit and cold start. A distribution says more than a mean here, since what a control loop feels is the tail.

*Energy.* An INA219 shunt on the 5 V rail integrates across a whole observing session instead of a single inference, and the result is quoted in watt-hours per session. To separate out the accelerator, we read the HAT's own rail where the board exposes it and fall back to a difference otherwise.

*Cost.* USD per thousand inferences, computed from a stated utilisation model: capital spread over twenty-four months plus each substrate's marginal charge. Cloud figures are taken from the invoices the experimental runs actually generated, never from published list prices.

| Metric | Unit | Procedure | Target |
|---|---|---|---|
| Pointing error | arcmin RMS | Independent verification solve | < 5 |
| Latency p50 | ms | Exposure end to centroids | Report |
| Latency p95 | ms | Same, tail | < 2000 |
| Energy | Wh/session | INA219 integration | Report |
| Cost | USD/1000 inf | Amortised + marginal | Report |
: Primary metrics and how each one is obtained, with the target that would make the result publishable.

## D. Commercial baseline

A commercial GoTo mount in the 500–800 USD class gets measured on the same targets under the same sky, using its own alignment routine and internal catalogue. Two things come out of that. It pins down the accuracy a consumer already expects, which is the context for judging whether the proposed instrument's error is acceptable and not just measurable. And it supplies an energy and cost reference, because that mount solves the same problem with no general-purpose computer behind it; an architecture that burns an order of magnitude more power to point as well ought to admit it.

The comparison cuts both ways. Unfair, in that the commercial mount's algorithms are proprietary and have had decades of tuning. Fair, in that the two instruments work the same targets under the same sky and are scored by one common verification solve.

## E. Hardware availability constraint

**Hardware availability constraint.** Part of the E2 condition rests on hardware outside the instrument. The Hailo-8L accepts nothing but a Hailo Executable Format (HEF) binary, and only the Hailo Dataflow Compiler produces one. That compiler ships for Linux x86_64 with no arm64 build, which settles the division of labour: the Raspberry Pi 5 runs inference and can never compile. Both backbone variants therefore need x86 access once, ahead of the campaign, a one-time cost per model sitting on the critical path to E2 rather than a per-episode one. We will cover it with [an x86 VM / a remote server / a dedicated workstation]; any of them will do, since the compiler wants CPU and memory and has no use for a GPU. Nothing about the constraint weakens the comparison, though it does bound what can be claimed if it goes unresolved. With an x86 host, all three substrates are measured as designed. Without one, E1 and E3 stand as measured and E2 is reported as **not measured**, with the constraint spelled out — never as a figure extrapolated from a latency model. A modelled latency for an accelerator that was never compiled describes a compiler, not this instrument.

# V. Timeline

Six months, with a milestone every month (Table 4). The calendar assumes one researcher who can reach a dark site at least twice a month, and it holds back a twenty percent contingency against weather in months three and four.

| Month | Milestone | Deliverable |
|---|---|---|
| 1 | Mechanical assembly, drive tuning, camera bring-up; error-model characterisation | Working mount; periodic, flexure, and backlash coefficients |
| 2 | Dataset v1 (synthetic plus 500 real frames); backbone training; baseline geometric solver | Trained checkpoints; baseline solver benchmark |
| 3 | INT8 quantization, calibration-set study, E1 CPU integration, closed-loop PID | End-to-end CPU-only pointing at target accuracy |
| 4 | Hailo HEF compilation, operator-coverage audit, E2 integration; cloud function for E3 | Three runnable substrates; operator fallback report |
| 5 | Full experimental campaign: 90 episodes plus controller sub-study; power and cost logging | Complete dataset; raw logs |
| 6 | Analysis, dataset release, manuscript preparation and submission | Public dataset; two manuscripts submitted |
: Six-month schedule for a single investigator; months three and four carry the weather buffer.

Month three holds the critical path. Should quantization push pointing past target, the fallback keeps the first and last layers in FP16 and runs the rest mixed-precision. Any such deviation is documented rather than silent, and it appears next to the INT8 results.

# VI. Expected Outcomes

The study yields three contributions and two manuscripts.

That first contribution, the **reference architecture**, is a specification closed enough to act on: the parts list, the wiring, a pinned software manifest, controller firmware, and the calibration procedure. Its worth lies in rebuildability, which is the standard instrumentation papers ought to meet and often miss.

The **comparative result** is the scientific core. Our expectation is a large latency cut and a small accuracy gain from the accelerator; cloud inference matching it on latency over a domestic link but losing that contest in the field; and the cloud coming out cheaper per thousand inferences at amateur utilisation while the accelerator takes over at observatory utilisation. Crossover utilisation is the number we find most useful for the community, since it turns an architectural argument into a purchasing decision.

The **dataset** brings together night-sky frames carrying independent astrometric solutions, the synthetic training set whose ground truth is exact, and the raw logs from every episode. It goes out with a persistent identifier and a permissive licence, and its purpose is to let a later solver be benchmarked against these numbers without rebuilding anything.

Two manuscripts will come out of this. One goes to *IEEE Transactions on Instrumentation and Measurement* and carries the instrument, the error model, the quantization study and the pointing results, sold as a measurement contribution. The other, aimed at *IEEE Internet of Things Journal*, covers the three-substrate comparison with its energy and cost model and the degraded-mode behaviour, positioned as an edge-cloud allocation study for a scientific workload. Separating them is intentional. Nothing in the instrumentation result needs the cloud comparison, and the cloud comparison reads better to the IoT audience on its own than buried in the middle of an instrument paper.

No hardware data exist yet, so the pipeline is fixed and exercised ahead of time. The two-way ANOVA and Tukey HSD code in `experiments/analyze_v3.py` runs against the synthetic v3 dataset with the Hailo-8L level left out, since nothing was measured for it. What follows is that dry run. It shows the code finding the effects that were planted, and it says nothing at all about the instrument.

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
