# P0-F03 reference environment

- **Reference verdict:** PASS
- **Delivery candidate:** `e05f88e3109dad4f336265f31a44c5e2134dc742`
- **Windows checkout:** `97ad25d4c49fd7e2e764859a5c9361874924b4af`, identical Git tree `b2ebd4799baad9e13cabca856e61eb79f1045438`
- **Operator:** Repository owner
- **Physical runs:** 2026-12-02 ICT at 17:36 (B) and 17:38 (A rerun)

| Field | Observed value |
| --- | --- |
| Host | Dell Precision 5570, 12th Gen Intel Core i7-12700H, 32 GiB RAM |
| Windows | Windows 11 Enterprise 26H2 x64, 10.0.26300.9911 |
| Renderer | Forward+ on NVIDIA RTX A1000 Laptop GPU, driver 32.0.15.9672, Vulkan 1.4.329 |
| Display | 1920×1080 native and active, 60 Hz, 100% scaling |
| Window and viewport | 1280×720 during probe and fresh idle bootstrap measurement |
| Physical keyboard | Royal Kludge RK-H81 over USB in both sessions, 81-key physical layout, Windows en-US input method `0409:00000409` |
| Engine and templates | `4.7.2.stable.official.ed1daf0bf`. Both engine executables matched the SHA-512-verified distribution. The official template archive verified against the release manifest and 35/35 installed files matched its contents. |
| Timing | 60 FPS cap and 60 Hz physics |

Verified the OS, CPU, RAM, GPU and input method with Windows CIM, the Windows build registry values, and the Windows language list. Confirmed the renderer, window, viewport and timing values with the official debug executable and its runtime monitors. The owner identified the physical keyboard and connection. The original display and scaling capture is in the [owner's reference report](https://github.com/rua-den/ash-requiem/pull/2#issuecomment-7341301708). [Official checksums](https://github.com/godotengine/godot/releases/download/4.7.2-stable/SHA512-SUMS.txt)

## Idle bootstrap baseline

Ran the temporary external reference script with the official console executable, `--path <candidate>`, `--rendering-driver vulkan`, `--audio-driver Dummy` and `--script <reference-harness>`. The harness instantiated the configured bootstrap, warmed up for 3 seconds and sampled Godot `TIME_PROCESS`, `TIME_PHYSICS_PROCESS` and `TIME_FPS` once per second.

| Metric | Result |
| --- | --- |
| Actual sample window | 30.008 seconds, 30 samples, 0 focus losses |
| FPS | 60.000 mean |
| Process time | 2.8813 ms mean, 4.9780 ms sampled peak |
| Physics time | 0.1091 ms mean, 0.4660 ms sampled peak |
| Validation | PASS, exit 0. Debug, root scene, cadence and actual dimensions verified. |

These metrics establish the idle reference for later measurement. The full physical input evidence is in the [operational smoke report](operational-smoke-report.md).
