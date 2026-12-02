# P0-F03 Reference Environment Record

- **Feature:** P0-F03
- **Candidate:** `756927ef897b6d27a2c10b4c7638fa0fe8266950`
- **Status:** PENDING_WINDOWS_CAPTURE
- **Tester:** @milo / owner-provided Windows tester

This file must contain actual observed values. Do not infer them from hosted CI or invent hardware details.

## Required record

| Field | Actual value |
|---|---|
| Session date/time | PENDING |
| Windows edition/version/build | PENDING |
| OS architecture | PENDING |
| CPU model | PENDING |
| Installed RAM | PENDING |
| GPU used by Forward+ | PENDING |
| GPU driver | PENDING |
| Godot rendering driver | PENDING |
| Display native resolution | PENDING |
| Display refresh rate | PENDING |
| Display scaling | PENDING |
| Probe window/viewport | 1280×720 required; actual confirmation PENDING |
| Godot `--version` | PENDING |
| Export-template verification | PENDING |
| FPS cap | 60 required; actual confirmation PENDING |
| Physics rate | 60 Hz required; actual confirmation PENDING |
| Physical keyboard make/model or integrated-keyboard description | PENDING |
| Keyboard layout/connection | PENDING |
| Candidate/fix commit tested | PENDING |

Recommended Windows inventory commands:

```powershell
Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber,OSArchitecture
Get-CimInstance Win32_Processor | Select-Object Name
Get-CimInstance Win32_ComputerSystem | Select-Object TotalPhysicalMemory
Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion
& $env:GODOT_BIN --version
```

Record only the fields needed for reproducibility; do not record serial numbers, user account names or other personal identifiers.

## Initial P0 measurement method

For the reference baseline only, record the 1280×720 Forward+ debug build at 60 FPS cap / 60 Hz physics and a 30-second idle bootstrap observation using Godot profiler/monitor frame and physics time. This is a method record, not a P0 performance threshold or representative-combat claim.

**Reference-environment verdict:** PENDING_WINDOWS_CAPTURE
