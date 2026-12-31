# VI · Windows export integrity (Linux build host)

Exact runtime `6ae6809c612f46ec0fea3e6884b0e10d4691a782`, tree `c524c11236c949ebeeb991b26f11ee1a7755cf2f`. Godot 4.8 stable official `6b1d9928d`. The [export log](export.log) records creation of the EXE and distribution archive on Linux; the OC verified ZIP CRC, contained PE32+ x64 executable and hashes.

| Artifact | Exported size | Verified SHA-256 |
| --- | ---: | --- |
| `AshRequiem-0.8.9-win64.zip` | 262.4 MB | `469f0c0afaa5dff7712f54072b0a8cdabd0f365a320842b0f295ce875bfb2719` |
| `AshRequiem.exe` | 348.4 MB | `4ff8363dee2fcd9798f512a4d502ab66e0fbb11f0e228c87b8f73a22e67f841e` |

**Export/integrity PASS on Linux. Windows execution NOT_RUN**; physical controller, device performance and human play are not claimed. Binaries are not committed. First-visible observer revision differs from this runtime only in test harness and README, with no production diff.
