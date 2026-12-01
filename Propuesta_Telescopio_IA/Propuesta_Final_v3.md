---
title: "Precision Pointing at the Edge: Learned Correction of Mechanical Errors in a Low-Cost Astrophotography Mount"
author:
  - "Tuma Zambrano Nashla Carolina, Pontificia Universidad Católica del Ecuador, Sede Manabí, Portoviejo, Ecuador, NTUMA6749@pucesm.edu.ec"
  - "Alex Fernando Ricaurte Segovia, Pontificia Universidad Católica del Ecuador, Sede Manabí, Portoviejo, Ecuador, africaurte@pucesm.edu.ec"
date: "Manuscript submitted November 2026"
---

**Abstract—**An entry-level astrophotography mount is cheap enough to build at home: a mirrorless camera, two steppers, aluminium extrusion, a 3D printer. What such a mount cannot do is point. It executes a slew and hopes, because the error that decides whether the target lands in the frame is mechanical, and nothing in the instrument measures it. The dominant term is not the sky model observatory software corrects. It is the backlash of a low-cost gearbox, which on this build is 15 arcmin: one and a half times the entire ten-arcminute budget. This paper puts an encoder on the output shaft, learns that error from thirty calibration points, and measures what the correction buys. A Raspberry Pi 5 solves the plate on the instrument, two NEMA 23 steppers behind 10:1 planetary boxes drive the axes, and a Sony ZV-E10 II is the sensor. Every one of 270 episodes is read twice, once after the slew and once after the correction, which makes the comparison immune to seeing and sky brightness. Four substrates then move the solver between the Pi 5 CPU, a 13 TOPS Hailo-8L and AWS Lambda, to ask whether inference latency matters at all when the error is mechanical. Four hypotheses follow: at least half the RMS pointing error gone, ten arcminutes or better with the correction on, a fivefold latency cut from the accelerator with no pointing penalty, and a cloud that loses on energy per session and on availability. The manuscript is aimed at instrumentation venues, and it brings a measurement methodology that neither the edge-AI nor the telescope-pointing literature currently supplies.

**Index Terms—**Edge AI, plate solving, embedded systems, Raspberry Pi 5, Hailo-8L, telescope pointing, backlash, residual learning, astrophotography, astronomical instrumentation.

# I. Introduction

Backyard astronomy industrialised itself without any announcement. A camera that once cost a month of salary now sits on a board. Mounts that needed machining arrive as stepper kits and aluminium extrusion, and a software stack that used to demand a workstation runs on one small computer. For a few hundred dollars a motivated amateur can put together an instrument that photographs objects a professional observatory was cataloguing barely a generation back.

The rest is missing. The instrument cannot find its own target, check that it points where it believes, and correct itself with nobody at the eyepiece. Two things stand in the way, and the literature has treated them as one problem when they are two.

The first is perception. Plate solving reads the stars in a frame and infers where the telescope points, at what scale, and with what rotation. Astrometry.net, the classical formulation, went at it blind, hashing quads of detected sources and verifying candidates against every source in the frame [1]. It remains the reference every later solver is measured against, and it explains why perception never reached the instrument: index construction is expensive, and each solve burns seconds of general-purpose CPU after the exposure has already been taken, downloaded to a host, and processed. The loop lives on the laptop, and the mount stays an open-loop machine executing a precomputed slew.

The second is mechanics, and it is the one nobody benchmarks. A commercial GoTo mount holds its pointing to a few arcminutes because its worm drive is machined and preloaded, and because its controller carries a factory pointing model. A mount assembled from a stepper kit and a printed bracket has neither. What it has is play: the gap between the teeth of a cheap reduction, which appears the moment the axis reverses and which no amount of current, microstepping or PID tuning removes. On the instrument described here that play is 15 arcmin, and the target is 10. The error is not a residual to be trimmed at the margin. It is larger than the whole budget.

Meanwhile, another community was driving inference costs down. INT8 quantization, operator fusion, and dedicated neural accelerators pulled convolutional networks off data-centre GPUs and onto devices drawing a few watts [22], [23]. The Hailo-8L is that trend in one product: thirteen TOPS on a module that drops onto a Raspberry Pi as a HAT. In neighbouring domains the benchmarks put it an order of magnitude ahead of CPU inference [19], [20], [21]. Assuming that gain travels into astronomy along with the hardware is easy.

Not automatically, at any rate. Edge-AI benchmarks score detection and classification, where a small shift in intersection-over-union costs nothing. Pointing is a regression with physical consequences that do not forgive: half a degree of error puts the target somewhere other than the field of view, and a single pixel of centroid shift caused by quantization ends up as arcseconds up there. We found no work that reports that propagation.

There is a third assumption worth revisiting. Edge-AI papers dismiss the cloud over latency and connectivity dependence, and in general they are right [25], [26]. But an astronomical observation is not millisecond real-time control. A slew takes seconds, an exposure takes seconds, and a solver that answers in four hundred milliseconds arrives on time. If the cloud is fast enough, and if it turns the accelerator's capital cost into a per-inference line item, the economic case for the Hailo-8L weakens, particularly in an instrument used a few nights a month.

This work attacks all three with a single experiment, and it reverses the usual order of importance. The mechanical error comes first, because it is what the instrument must beat. The substrate comparison comes second, and it is framed as a question about whether inference latency matters at all when the dominant error is a gearbox. Three contributions follow.

1. **A reference architecture** for a pointing instrument that keeps perception, decision and actuation on one single-board computer, and that measures its own mechanical error instead of assuming it away: an absolute magnetic encoder on each output shaft, a plate solver on the Pi, and an explicit degraded mode that needs no connectivity. Detailed enough, we think, that a reader could rebuild the thing from the parts list and a software manifest.
2. **A learned correction of mechanical error with a bounded calibration budget.** Thirty points, one evening, no retraining night to night. We report the learning curve rather than a single number, so a reader can see where it saturates and decide whether their own mount can afford it.
3. **A comparative study of CPU, accelerator and cloud inference on an identical scientific workload**, with the mechanical correction held fixed across all three. Pointing error stands in for proxy accuracy, energy is counted per session rather than per inference, and cost per thousand inferences is quoted at realistic utilisation.

A public dataset of night-sky captures annotated with independent astrometric solutions, plus the raw logs of all 270 episodes, goes out with the paper. It is meant to outlive it: a future solver can be compared against these numbers without rebuilding the instrument.

Section II covers classical plate solving, edge-AI inside astronomy, the pointing-model literature, and the cloud-versus-edge argument as it played out in scientific computing. Section III goes through the build: the architecture, the error budget, the learned correction, the controller, and the three inference configurations. Section IV sets the hypotheses, the experimental matrix, the metrics and the commercial baseline. The timeline and the expected outcomes close the paper in Sections V and VI.

# II. Related Work

## A. Traditional plate solving

The dominant paradigm has been geometric from the start: detect stars, form asterisms, match them against an index computed from a catalogue. Astrometry.net set the template and still defines it [1]. Its robustness explains why it survives; its cost explains why it never moved onto the instrument.

What came later refined the paradigm more than it replaced it. Tiled schemes cut a wide field into overlapping sub-images, controlling distortion at the cost of memory, a trade worth making on wide-field cameras [5]. A least-squares fit shortens the final estimation step and leaves the geometric matching in front of it untouched [6]. The interesting departure feeds the matcher something the classical solver discards: HS-ANET adds each star's spectral type to the verification likelihood and lifts normalised AUC from 0.361 to 0.669 in sparse fields. It even solves frames holding five stars, ground where the baseline gets nothing right [4]. Reading that as a case for spectra would be a mistake, since a colour camera cannot supply them; the point is that the classical solver ignores information it already has, and an augmented approach can put it to use.

Learned solvers came after. Convolutional models detect and centroid stars in one pass, emitting a segmentation map and a distance map that trilateration turns into centroids; the fastest variant completes in under 300 ms on a Coral TPU [7]. Identification has also been tackled with graph neural networks, with SIGNN++ reporting its robustness on real night-sky imagery rather than synthetic fields [8]. Two further results sit close to commercial practice: real-time tracking assisted by learned detection [9], and regularised pattern recognition for lost-in-space identification on spacecraft [10]. One thing holds this body of work together: what it evaluates. Identification rate, centroid accuracy, attitude error. Not one of them reports the quantity that decides whether a telescope finds its target, and that quantity is how far a mount driven by the solver ends up off.

## B. Edge-AI in astronomy

Embedding computation in the instrument is not new in astronomy; using it to perceive would be. Raspberry Pi boards already run radiometer control [29] and host distributed telescope-control middleware [30]; perceiving with them would be the new part. StarberrySense comes closest: a whole star sensor assembled from commercial parts on a Raspberry Pi Zero, characterised on a bench, taken through thermal-vacuum and vibration qualification, and shown to hold up against Astrometry.net [2]. Its second instalment reports in-flight and in-orbit behaviour, rare and valuable evidence that a low-cost sensor survives launch [3]. The authors themselves state that the next version needs more processing capability and better optics. There is the gap in miniature: the concept works, the compute does not reach.

Outside that case, learned methods stay at the edge of the pipeline instead of the middle. A convolutional network hunts stellar occultations in data from a smart-telescope array; the analysis happens after capture, never inside the instrument [27]. Autonomous-observatory software does orchestrate scheduling and hardware, but the heavy computation still runs on servers [28]. A CubeSat has classified on board already, though to decide which images to download: the problem is the link, not where the satellite points [16]. The same shape recurs everywhere: sensing happens on the ground, motion happens at the mount, and in between sits a person or a server.

## C. Pointing models and learned residuals

When instrumentation papers do tackle pointing, modelling is the frame they use. Simplified parametric models for alt-azimuth mounts capture the dominant geometric terms [11]; regional spherical harmonic models absorb mechanical and environmental error jointly [12]; weather-aware hybrids put a learned residual on top of a physical base model and gain accuracy on a one-metre Cassegrain [13]. The same residual idea has served radio and sub-millimetre telescopes: gradient-boosted trees there cut azimuth and elevation RMSE by 4.3 % and 9.5 % respectively, though the authors warn plainly that the experiment was not fully realistic and that deployment needs further validation [14]. On MeerKAT+, deep networks have gone head to head with classical pointing models for blind corrections [15], and calibration hyperparameters have been tuned by reinforcement learning [17]. Acquisition offsets have also been learned across telescope networks [18].

Solid results, all of them, and every one carries the same two premises. The first is a calibration set of hundreds or thousands of points, which is exactly the regime where a flexible model has data to spare. The second is that computation is free. A two-hundred-dollar mount breaks both at once: it can afford one evening of calibration, not a survey, and it has one single-board computer rather than a cluster. Nobody has published whether residual learning still buys anything under those constraints, and the answer does not follow from the observatory results. A model that needs a thousand points to beat a parametric fit has not been shown to work with thirty.

There is a second gap, narrower and more specific. Backlash is named in the mechanical literature on telescope drives and dismissed in the pointing literature as a term to be bounded rather than modelled, because at observatory scale it is small. At hobbyist scale it is the largest term in the budget. A learned model that predicts play, rather than a controller that hides it, is not represented in either body of work.

## D. Cloud versus edge in scientific and adjacent domains

Systems researchers settled this trade-off years ago. DVFO pulls two levers at once, processor frequency and how much of the feature maps travels to the cloud, and gets energy and end-to-end latency down together without surrendering more than one percent of accuracy [25]. HE2C spreads concurrent latency-sensitive tasks over the whole edge-cloud continuum, admits them under control, and balances energy, memory and network delay [26]. Later versions carry the partitioning all the way to large language models on variable bandwidth [31]. The method is settled: fix a latency constraint, model the energy at each end of the link, then solve the assignment.

Carrying that into astronomy breaks at one very concrete point. Every framework above presumes a link that is stable, however variable, and optimises for loads where the cloud performs like the edge. At an observing site there is frequently no link whatever, and the optimisation turns into a question of viability: what does the telescope do when the cloud does not answer? Ours answers in advance, since the cloud is an optional substrate and not a dependency, and the experiment measures the degraded mode rather than declaring it handled.

The unit of measure shifts as well. Energy per inference is the natural figure for a device doing thousands of them an hour, and edge-AI papers are right to use it there. An amateur telescope manages maybe fifty solves in a night. Energy per session is the figure that matters, and so is capital amortised plus a charge per inference at plausible utilisation. Joules per inference, Hailo-8L against Lambda, would settle a question nobody posed.

# III. Methodology

## A. System architecture

Perception, decision and actuation all live on the telescope, so pointing runs as a closed loop with nothing outside the mount. A Raspberry Pi 5 with 8 GB of RAM serves as compute node, picked for its PCIe lane (the accelerator HAT rides there), its pair of four-lane MIPI camera interfaces, and the thermal headroom it keeps under sustained load. The optional 13 TOPS Hailo-8L sits on the PCIe HAT and appears in exactly one of the three conditions.

The drivetrain is where this instrument departs from the usual hobbyist build. Two NEMA 23 steppers, one per axis, each drive through a 10:1 planetary gearbox, and each gearbox is driven by a TB6600 at 1/32 microstepping. The choice is arithmetic rather than taste. A NEMA 17 direct drive gives 0.40 N·m at rated current, against 0.74 N·m of gravitational torque from a camera sitting 100 mm off the altitude axis: a deficit that has to be paid for with a counterweight and a rule about where the centre of mass may sit. The NEMA 23 holds 1.9 N·m, and the gearbox multiplies it by ten at ninety percent efficiency, which puts 17.1 N·m on the output shaft against the same 0.74 N·m load. Twenty-three times the margin, with no counterweight, no balancing ritual, and no constraint on where the camera goes. Resolution improves in the same stroke: 200 full steps × 32 microsteps × 10 reduction is 64 000 steps per output revolution, 0.34 arcmin per step, and step-angle error divided by ten to ±0.54 arcmin.

The gearbox is also the price. A planetary reduction introduces play between its teeth, and the declared figure for the class of box this project can afford is 15 arcmin at the output. That single number is one and a half times the ten-arcminute pointing target, and it is the reason this paper exists rather than being an exercise in rigidity. Two absolute magnetic encoders, AS5600, are mounted on the output shafts, one per axis, behind a TCA9548A multiplexer because both parts answer at the same I²C address. They are not there to close the fine loop: at 12 bits over a full turn one count is 5.27 arcmin, which is coarser than the thing being measured. They are there to see the play, which is what the model learns.

The sensor is a Sony ZV-E10 II with the E PZ 16-50 mm kit lens at 50 mm. That is 26 MP on an APS-C sensor, a 26° × 17° field, and 16.1 arcsec per pixel in the still. The control loop does not use those pixels: the camera's 1080p UVC stream runs at 50 arcsec per pixel, and a centroid good to a tenth of a pixel is 5 arcsec, which is eight percent of the pointing budget. Spending two seconds downloading a 26 MP frame to close a loop whose error is measured in arcminutes would be the expensive way to be no more accurate. The still is for the final image, the stream is for the loop, and one camera does both.

![The reference instrument, exploded. Seven printed parts join 2020 extrusion; both NEMA 23 steppers sit behind their 10:1 gearboxes, one inside the azimuth tower and one on the altitude cheek.](../figures/assembly_exploded.png){width=88%}

Two rates share the control loop. The fast one is 200 Hz of step pulses into the TB6600 drivers, holding the commanded rate and enforcing the soft limits. The slow one closes the astrometric loop: expose, solve, take the residual between commanded and achieved pointing, and update the model along with the setpoint. Inference architecture matters in the slow loop, and the slow loop is what this experiment measures.

| Component | Part | Cost (USD) | Status |
|:----------------|:------------------------------------------|-----------:|:----------------|
| Compute | Raspberry Pi 5, 8 GB | 80 | in possession |
| Actuation | 2 × NEMA 23 JK57HS76-3004X-04, 1.9 N·m | 60 | in possession |
| Actuation | 2 × TB6600, 9–42 V, 1/32 | 20 | in possession |
| Reduction | 2 × planetary gearbox, 10:1, 15 arcmin backlash or less | 130 | to acquire |
| Sensor | Sony ZV-E10 II + E PZ 16-50 mm | — | in possession |
| Feedback | 2 × AS5600 magnetic encoder + TCA9548A multiplexer | 15 | to acquire |
| Mechanics | 2020 extrusion, 4 × 608ZZ, Ø8 shaft, fasteners, PETG | 77 | to acquire |
| Power | 24 V/10 A supply, 24→5 V buck, INA219 monitor | 47 | to acquire |
| Accelerator | Hailo-8L AI HAT (optional) | 70 | optional |
| **Total to acquire** | CPU and cloud conditions | **264** | |
| **Total to acquire** | with the Hailo-8L accelerator | **334** | optional |
| **Instrument total** | including the hardware in possession | **484 / 554** | |
: Bill of materials. Prices are indicative retail at the time of writing. The camera is excluded from the sums: it costs more than the rest of the instrument and is not a component this project buys.

The parts list is short (Table 1). Excluding the Raspberry Pi 5, the motors, the drivers and the encoders already in hand, the instrument runs to about **\$264 in parts**, or **\$334 once the optional Hailo-8L is added**; add the hardware already owned and it comes to \$484, or \$554 with the accelerator. The gearboxes are \$130 of that \$264 and they are the purchase that decides the project: everything else is a mount that moves, and they are what turns it into an instrument whose error can be studied.

## B. The inference model

Two stages make up the solver. Star detection comes first: a quantized convolutional network emits a star probability for every pixel plus a distance transform to the closest centroid, and least squares recovers sub-pixel centroids from those maps, an approach already validated on star trackers [7]. Geometry comes second: the centroids are matched against a catalogue index, then a least-squares fit against the matched pairs refines the attitude. Learnable parameters exist only in the first stage. The second is deterministic and runs the same code in all three conditions, which is what isolates the substrate.

We compare two backbone variants. The primary is MobileNetV3-Small: its depthwise-separable convolutions map cleanly onto both the CPU and the Hailo-8L operator set, and its parameter count leaves headroom for the input resolution the task demands. The alternative is a distilled transformer encoder, included on purpose, because the accelerator literature reports that transformer operators are exactly where vision-oriented NPUs degrade [19]. Should that finding repeat here, it deserves reporting as a result rather than hiding as a confound.

Synthetic star fields supply the training data, rendered from Gaia DR3 positions and magnitudes with point-spread functions matched to the instrument and with real sensor noise and stray light layered on, captured from the ZV-E10 II on the bench. Centroids in the synthetic set are exact by construction. A small batch of real night-sky frames, solved independently, then serves for fine-tuning.

Quantization is static post-training INT8, calibrated on a set drawn from both synthetic and real frames. Standard practice gets departed from here [23]. The objective is not classification accuracy but reprojection residual, so the chosen calibration set is the one that minimises the 95th percentile of angular error after solving, since that is what carries through to pointing. How the resulting degradation gets measured is specified in Section IV.

## C. Mount error model

Whatever the controller corrects is physical, which means the error model sets what the solver has to resolve. Six contributions go into the budget, and their sizes decide the whole design (Table 2).

| Term | Value | Share of the 10 arcmin target |
|:---|---:|---:|
| Gearbox backlash (declared) | 15 arcmin | **150 %** |
| Step-angle error (±5 % ÷ 10) | ±0.54 arcmin | 5.4 % |
| Resolution (1/32 ÷ 10) | 0.34 arcmin/step | 3.4 % |
| Plate-solve centroid | 0.5–2 arcmin | 5–20 % |
| Structural flexure | 0.9 arcmin | 9 % |
| Refraction, after the model | < 0.1 arcmin | 1 % |
: Error budget at the altitude axis. The backlash alone exceeds the target, which is what makes it the object of study rather than one term among several.

*Backlash.* It is a gap, not a stiffness. When the axis reverses, the motor turns and the output does not, until the teeth meet again. It is bounded by measurement in the observatory literature because at that scale it is small and constant; here it is neither. It depends on approach direction, on how long the axis sat still, on temperature through differential expansion, and on where in the revolution the mesh happens to be. That dependence is what makes it learnable and what makes a fixed offset useless.

*Periodic error.* The planetary stage produces it once per revolution of the output. Capture a star field at fixed intervals across one full revolution, fit a Fourier series to the residual, and keep the fundamental plus the first two harmonics.

*Flexure.* It depends on altitude, because the camera load bends the fork differently near the zenith. We characterise it with a pointing run across a grid of altitudes and fit a low-order polynomial in altitude to the residual, with backlash and periodic error already removed.

*Refraction.* It displaces apparent position by up to roughly half a degree near the horizon. We do not learn it: we compute it from local pressure and temperature with a standard atmospheric model and apply it as a feed-forward correction before the loop closes.

*Step-angle error and resolution.* Both are fixed by the drivetrain and both are small once the gearbox is in place: 0.54 and 0.34 arcmin. They bound what any correction can achieve and they are not worth modelling.

*Stiction.* The static friction that has to be broken before motion starts, and the reason small commanded moves sometimes do not happen at all. It shows up as a dead band around the target, which is why the controller's integral term is clamped rather than free.

The encoder makes the first and the last of these observable. A move out and back, read on the output shaft, gives the play directly: the difference between commanded and measured angle, at 5.27 arcmin of resolution over a value of fifteen. Coarse, and sufficient. What the model then learns is not the backlash of a datasheet but the backlash of this box, on this axis, at this temperature, in this direction.

*The learned correction.* The model is small on purpose: a gradient-boosted regressor over five inputs (commanded angle, approach direction, output-shaft reading before the move, altitude, ambient temperature) predicting the play in arcminutes. It is applied before the move, not after. A correction applied afterwards costs a second slew and doubles the settling time; a prediction costs nothing and can be wrong in a way the next episode measures.

Calibration is thirty points, taken in one evening: fifteen per axis, alternating direction, spread across the sky rather than clustered. That is the budget a hobbyist will actually spend, and it is the number the paper defends. Nothing is retrained night to night; the coefficient set is a file.

## D. Control algorithm

Two controllers are compared inside each condition. One is a PID loop on the pointing residual, its integral clamped against windup and against the stiction dead band, its derivative filtered, tuned at commissioning by relay autotuning. The other is a linear model-predictive controller over a ten-step horizon of the slow loop, which uses the Section III.C error model as predictor and the motor rate limits as constraints. Small enough to solve on the Pi 5 CPU in under a millisecond, the MPC formulation leaves the inference comparison undisturbed.

Which controller runs is a blocking factor, not a research question. Should one dominate in all three conditions, it becomes the final configuration and the comparison holds. Should the interaction prove significant (if MPC's tolerance for longer inference latency reorders the substrates, say), that interaction is a finding in its own right and gets reported.

## E. Three inference architectures

Where the quantized model executes is the only thing that separates the three conditions (Table 3). Optics, mechanics, firmware, weights, correction model and control law are shared.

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
: The three substrates differ only in where the quantized model runs. The correction model and the control law are byte-identical across them.

## F. Implementation details

Every version below is pinned, current at the time of writing, and installed either from distribution packages or from PyPI, on 64-bit Raspberry Pi OS running kernel 6.12. The camera is not a CSI device: the ZV-E10 II exposes a UVC stream that **opencv-python 5.0.0.93** reads through the V4L2 backend at 1080p, and stills are pulled over USB PTP with **gphoto2**, triggered once per target rather than once per correction. Inference runs on **ONNX Runtime 1.31.1** with XNNPACK under E1, and the same graph sits on the server for E3; static INT8 quantization uses the ONNX Runtime tooling, `quantize_static` fed by a calibration reader built from the Section III.B frames. **tflite-runtime 2.14.0** was evaluated and dropped, because it has stopped tracking LiteRT releases and nobody maintains its Python 3.13 wheels, which leaves ONNX as the path end to end. The accelerator side uses the **HailoRT 4.18.0** Python API (`hailo_platform`), with models built by the Hailo Dataflow Compiler and the PCIe enumeration and HEF loading pipeline taken from the `hailo-rpi5-examples` repository. Astrometry is handled by **astropy 8.0.2**, using `WCS.pixel_to_world()` for the transform from pixels to sky and `SkyCoord` for matching against the catalogue and computing residuals. The two AS5600 encoders are read with **smbus2 0.6.0** through the TCA9548A, one channel per axis, with the raw 12-bit angle unwrapped in software because the parts report a single turn. Telemetry and remote monitoring go over **paho-mqtt 2.2.0** to a Mosquitto broker on the local machine, which lets the user interface watch the instrument without joining the control loop. Step pulses are generated by **gpiozero 2.0.1.post3** driving the TB6600 step and direction pins, a hard minimum because its 2026 release fixed `LGPIOFactory` chip selection on the Pi 5; the 5 µs minimum pulse width of the driver is respected in the pulse generator's timing loop.

## G. Mechanical design: drivetrain, structure, and power

The mechanical argument is short and it inverts the previous generation of this project. Past 100 mm of span the mount gives up printed structure for 2020 aluminium extrusion: a 200 mm cantilever carrying the 7.36 N optical load sags 0.036 mm, which is 0.9 arcmin of tilt, nine percent of the budget. Print the same span in PETG and the sag reaches 19 arcmin, twice the whole budget. Short, deep brackets stay printed; the fork cheeks, 14 mm thick and 90 mm deep, deflect about 0.05 arcmin. Above the fixed 2020 base sits a printed azimuth tower, 150 mm tall, that houses the first motor and its gearbox and carries the rotating platter on three posts and a thrust ring.

![The altitude axis, looking down the shaft. Two 608 bearings 180 mm apart take the camera's weight as a couple, so the printed cheek sees 4.1 N and the Ø8 shaft is the most over-designed part of the mount.](../figures/alt_axis_detail.png){width=100%}

Supporting the altitude output at both ends is a deliberate choice, and it survives the change of drivetrain. The saddle is bolted to a hub that spans the shaft between two 608 bearings set 180 mm apart in the fork cheeks, so the load arrives as a couple rather than as a cantilever: 4.1 N per bearing against a 2.4 kN static rating, and negligible bending in the shaft. What remains is compliance, not strength, and it is small enough to sit inside the error budget at 0.05 arcmin.

What the drivetrain has to overcome is no longer gravity. With 17.1 N·m on the output shaft against 0.74 N·m of load the margin is twenty-three to one, and even at a safety factor of 1.5 it stays above fifteen. The sliding saddle is kept because centring the load reduces inertia and flexure, not because the motor demands it, and the counterweight that the previous direct-drive design could not do without is gone.

![Torque budget of the altitude axis, logarithmic. The 10:1 gearbox puts 17.1 N·m on the output shaft against 0.74 N·m of gravitational load from an off-centre camera: twenty-three times the margin, with no counterweight.](../figures/torque_comparison.pdf){width=92%}

![Same mount, side on, with the camera off centre on purpose: the configuration the gearbox makes possible.](../figures/assembly_side_view.png){width=100%}

Resolution and accuracy are different things, and the gearbox changes both. One output revolution is 64 000 steps, 0.34 arcmin each, and the motor's ±5 % step-angle error divides by the same factor of ten to ±0.54 arcmin. Together they consume under nine percent of the pointing budget, which means the drivetrain is no longer where accuracy is lost. The TB6600 caps microstepping at 1/32 and that cap costs nothing: with a 10:1 reduction behind it, 1/32 already oversamples the mechanics by an order of magnitude.

Power follows from the current. Two TB6600 at 3.0 A draw 144 W at 24 V, the Pi 5 with the HAT, the display and the buck add 25 W, and the camera on USB-C adds 7.5 W, for 177 W in total. A 24 V/10 A supply carries it with twenty-six percent of margin. The 2S 1100 mAh pack from the parts invoice does not: at 6 A it lasts minutes, and its BMS trips at 13 A on peaks. It stays with the electronics or a short bench test.

# IV. Experimental Design

## A. Hypotheses

The record starts with four hypotheses, and the first two are the ones the paper is about.

**H1.** A learned correction of the mechanical error, fitted on at most thirty calibration points, cuts the RMS pointing error by at least half. This is the claim that decides whether a hobbyist mount can be made to point, and it is tested on paired readings of the same episode so that seeing cannot be credited for the improvement.

**H2.** With the correction on, the RMS pointing error is ten arcminutes or better, across all three sky conditions. Fifteen arcmin of declared backlash has to become ten of total error, which is not a trimming exercise: the model has to remove most of the term, not some of it.

**H3.** The Hailo-8L cuts median solve latency by at least fivefold against the Pi 5 CPU, and does so without degrading pointing. The two halves are tested separately, because a latency win that costs an arcminute is not a win and the literature has not checked.

**H4.** The cloud loses on energy per observing session and on availability. Run fifty solves a session and eight sessions a month, the accelerator's capital cost amortises badly at that utilisation; and a field site without a link loses episodes that the other two substrates do not. Both halves are measured rather than argued.

## B. Variables and experimental matrix

What gets manipulated is the inference substrate, in three levels (E1, E2, E3), crossed with sky brightness in three levels. Thirty episodes belong to each cell, 270 in all. An episode counts as one whole pointing task: slew to a target, drawn without replacement from a list of thirty chosen to span a range of declinations and hour angles; capture, solve, correct, verify against a solve from another solver, and log the result.

The correction is not a third factor, and that is a design decision worth stating. Crossing it would give eighteen cells and 540 episodes to answer a question the same episode answers twice. Every episode is therefore read twice, once after the slew with the correction disabled and once after the same slew with it enabled, in an order randomised within the episode. Pairing is what makes the comparison cheap and what makes it clean: seeing, sky brightness and target choice cancel in the difference, which is precisely the variance that dominates a night-to-night campaign.

Order between episodes within a block is randomised too, so that thermal drift cannot be mistaken for a substrate effect. Every block opens with a fifteen-minute thermal soak. The target list never changes between conditions, which means all three substrates look at the same sky. Two blocking factors get recorded instead of randomised: ambient temperature, and seeing as estimated from the FWHM of the verification solve.

A second factor enters through the controller comparison of Section III.D, at two levels; crossing it completely would double the campaign. Fitting that inside six months forces a reduced design, with ten episodes per substrate and controller and the full thirty reserved for whichever controller wins.

## C. Metrics

We report six primary metrics, each with its measurement procedure (Table 4).

*Pointing error.* The angle between the target that was commanded and the position another solver recovers when verifying. It is quoted as RMS in arcminutes, open loop and closed loop, and every episode is listed. Verification never uses the experimental solver, so a systematic bias in the learned model has nowhere to hide.

*Error reduction.* The paired difference between the two readings of the same episode, as a percentage of the open-loop RMS. This is H1's statistic and it is reported with its confidence interval, not as a bare ratio.

*Calibration cost.* The number of points at which the correction saturates, read off a learning curve from five points to sixty. H1's budget is thirty; the curve says whether thirty is enough or merely what we could afford.

*Latency.* Measured from the close of the exposure until centroids are available, sampled on every inference and given as median plus 95th percentile. Under E3 it also absorbs network transit and cold start. A distribution says more than a mean here, since what a control loop feels is the tail.

*Energy.* An INA219 shunt on the 5 V rail integrates across a whole observing session instead of a single inference, and the result is quoted in watt-hours per session. To separate out the accelerator, we read the HAT's own rail where the board exposes it and fall back to a difference otherwise.

*Cost.* USD per thousand inferences, computed from a stated utilisation model: capital spread over twenty-four months plus each substrate's marginal charge. Cloud figures are taken from the invoices the experimental runs actually generated, never from published list prices.

| Metric | Unit | Procedure | Target |
|---|---|---|---|
| Pointing error, open loop | arcmin RMS | Independent verification solve | Report |
| Pointing error, closed loop | arcmin RMS | Same, after the correction | < 10 |
| Error reduction | % of RMS | Paired difference, 270 episodes | 50 or more |
| Calibration cost | points | Learning curve, 5 to 60 | 30 or fewer |
| Latency p50 / p95 | ms | Exposure end to centroids | Report / < 2000 |
| Energy | Wh/session | INA219 integration | Report |
| Cost | USD/1000 inf | Amortised + marginal | Report |
: Primary metrics and how each one is obtained, with the target that would make the result publishable.

## D. Commercial baseline

A commercial GoTo mount in the 500–800 USD class gets measured on the same targets under the same sky, using its own alignment routine and internal catalogue. Two things come out of that. It pins down the accuracy a consumer already expects, which is the context for judging whether the proposed instrument's error is acceptable and not just measurable. And it supplies an energy and cost reference, because that mount solves the same problem with no general-purpose computer behind it; an architecture that burns an order of magnitude more power to point as well ought to admit it.

The comparison cuts both ways. Unfair, in that the commercial mount's algorithms are proprietary and have had decades of tuning. Fair, in that the two instruments work the same targets under the same sky and are scored by one common verification solve.

## E. Hardware availability constraint

**Hardware availability constraint.** Part of the E2 condition rests on hardware outside the instrument. The Hailo-8L accepts nothing but a Hailo Executable Format (HEF) binary, and only the Hailo Dataflow Compiler produces one. That compiler ships for Linux x86_64 with no arm64 build, which settles the division of labour: the Raspberry Pi 5 runs inference and can never compile. Both backbone variants therefore need x86 access once, ahead of the campaign, a one-time cost per model sitting on the critical path to E2 rather than a per-episode one. We will cover it with [an x86 VM / a remote server / a dedicated workstation]; any of them will do, since the compiler wants CPU and memory and has no use for a GPU. Nothing about the constraint weakens the comparison, though it does bound what can be claimed if it goes unresolved. With an x86 host, all three substrates are measured as designed. Without one, E1 and E3 stand as measured and E2 is reported as **not measured**, with the constraint spelled out — never as a figure extrapolated from a latency model. A modelled latency for an accelerator that was never compiled describes a compiler, not this instrument.

# V. Timeline

Six months, with a milestone every month (Table 5). The calendar assumes one researcher who can reach a dark site at least twice a month, and it holds back a twenty percent contingency against weather in months three and four.

| Month | Milestone | Deliverable |
|---|---|---|
| 1 | Mechanical assembly, gearbox backlash characterisation with the AS5600, drive tuning, camera bring-up | Working mount; backlash, periodic and flexure coefficients |
| 2 | Dataset v1 (synthetic plus 500 real frames); backbone training; baseline geometric solver | Trained checkpoints; baseline solver benchmark |
| 3 | INT8 quantization, calibration-set study, E1 CPU integration, learned correction fitted on 30 points | End-to-end CPU-only pointing at target accuracy |
| 4 | Hailo HEF compilation, operator-coverage audit, E2 integration; cloud function for E3 | Three runnable substrates; operator fallback report |
| 5 | Full experimental campaign: 270 episodes, 540 paired readings, plus the controller sub-study; power and cost logging | Complete dataset; raw logs |
| 6 | Analysis, dataset release, manuscript preparation and submission | Public dataset; two manuscripts submitted |
: Six-month schedule for a single investigator; months three and four carry the weather buffer.

Month one holds the critical path now, and it is a different risk from the one the previous design carried. The gearbox is the unknown: if its measured backlash lands far above the declared 15 arcmin, no model recovers ten arcminutes of pointing and the fallback is a box with a tighter specification, at a price that has to be argued in the paper rather than hidden. That measurement is the first thing the campaign produces, not the last.

Month three holds the second risk. Should quantization push pointing past target, the fallback keeps the first and last layers in FP16 and runs the rest mixed-precision. Any such deviation is documented rather than silent, and it appears next to the INT8 results.

# VI. Expected Outcomes

The study yields three contributions and two manuscripts.

That first contribution, the **reference architecture**, is a specification closed enough to act on: the parts list, the wiring, a pinned software manifest, controller firmware, the encoder mounting, and the calibration procedure. Its worth lies in rebuildability, which is the standard instrumentation papers ought to meet and often miss.

The **learned correction** is the scientific core. Our expectation is that a small model over five inputs, fitted on thirty points, removes most of a fifteen-arcminute backlash and lands the mount inside ten arcminutes; and that the learning curve saturates well before sixty points, which is the result a hobbyist can act on. A negative result here would be just as useful: if thirty points are not enough, the number that is tells the community what a low-cost mount actually costs to calibrate.

The **comparative result** is the second axis. Our expectation is a large latency cut and a small accuracy gain from the accelerator; cloud inference matching it on latency over a domestic link but losing that contest in the field; and the cloud coming out cheaper per thousand inferences at amateur utilisation while the accelerator takes over at observatory utilisation. Crossover utilisation is the number we find most useful for the community, since it turns an architectural argument into a purchasing decision.

The **dataset** brings together night-sky frames carrying independent astrometric solutions, the synthetic training set whose ground truth is exact, and the raw logs from every episode. It goes out with a persistent identifier and a permissive licence, and its purpose is to let a later solver be benchmarked against these numbers without rebuilding anything.

Two manuscripts will come out of this. One goes to *IEEE Transactions on Instrumentation and Measurement* and carries the instrument, the error model, the learned correction and the pointing results, sold as a measurement contribution. The other, aimed at *IEEE Internet of Things Journal*, covers the three-substrate comparison with its energy and cost model and the degraded-mode behaviour, positioned as an edge-cloud allocation study for a scientific workload. Separating them is intentional. Nothing in the instrumentation result needs the cloud comparison, and the cloud comparison reads better to the IoT audience on its own than buried in the middle of an instrument paper.

No hardware data exist yet, so the pipeline is fixed and exercised ahead of time. The paired test and the two-way ANOVA in `experiments/analyze_v3.py` run against the synthetic v3 dataset, with the Hailo-8L level left out of the confirmatory model because nothing was measured for it. What follows is that dry run. It shows the code finding the effects that were planted, and it says nothing at all about the instrument.

![Dry run of the pre-registered analysis on synthetic v3 data. Panel (d) is the paired open-loop against closed-loop comparison that H1 and H2 are read from; the Hailo-8L level is missing because it was never measured. The figure validates the statistics pipeline and says nothing about the instrument.](../figures/anova_results_v3.pdf){width=100%}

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
