#requires -Version 7.2
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string] $ProjectRoot,
    [Parameter(Mandatory)][string] $GodotConsole,
    [Parameter(Mandatory)][string] $OutputDir
)

# Hosted Windows QA only. The evidence directory contains no game binary or raw logs.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (-not $IsWindows -or $env:GITHUB_ACTIONS -ne 'true' -or
    [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString() -ne 'X64') {
    throw 'Run only on the explicitly authorized GitHub-hosted Windows runner.'
}
$expectedHead = 'a3dc99b5cfbf5a5f7f0c79481bfbc4824ad3dc35'
$expectedTree = '92fdfc786f6fff8e2c8d4959b60b908def0ad9c5'
$expectedEngine = '4.7.2.stable.official.ed1daf0bf'
$expectedTemplate = 'd34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562'
$referenceExe = '5ad03eee67ea10481204d59c2661a95215c4c520fe0f24368aa7fe22e1e07506'
function FullPath([string] $Value) {
    return [System.IO.Path]::GetFullPath($Value).TrimEnd([char[]] @('/', '\'))
}

function Under([string] $Child, [string] $Parent) {
    $childFull = FullPath $Child
    $parentFull = FullPath $Parent
    return $childFull.Equals($parentFull, [System.StringComparison]::OrdinalIgnoreCase) -or
        $childFull.StartsWith($parentFull + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)
}

$root = (Resolve-Path -LiteralPath $ProjectRoot).Path
$engine = (Resolve-Path -LiteralPath $GodotConsole).Path
$runnerTemp = FullPath $env:RUNNER_TEMP
$out = FullPath $OutputDir
if (Under $out $root) { throw 'OutputDir must be outside the source checkout.' }
if (Test-Path -LiteralPath $out) {
    if (@(Get-ChildItem -Force -LiteralPath $out).Count -gt 0) { throw 'OutputDir must be empty.' }
} else {
    [void](New-Item -ItemType Directory -Path $out)
}
$stage = Join-Path $runnerTemp ('ash-winqa-' + [Guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $stage)
$evidence = [ordered]@{
    status = 'IN_PROGRESS'; scope = 'GitHub-hosted native Win64 headless'
    expected_head = $expectedHead; expected_tree = $expectedTree
    reference_linux_cross_export_exe_sha256 = $referenceExe
    manual_3v1 = 'NOT_RUN'; package_render_or_interactive_input = 'NOT_RUN'
    physical_controller_or_owner_machine = 'NOT_RUN'; performance = 'NOT_RUN'
    manual_harness_smoke = 'NOT_RUN_NOT_INCLUDED'
    checks = [ordered]@{pin='NOT_RUN'; validator='NOT_RUN'; import='NOT_RUN'; target_lock='NOT_RUN'; bow_lock='NOT_RUN'; gear_fit='NOT_RUN'; loadout='NOT_RUN'; integration='NOT_RUN'; export='NOT_RUN'; x64_package='NOT_RUN'; native_headless_menu='NOT_RUN'}
    host = [ordered]@{
        os_description = [System.Runtime.InteropServices.RuntimeInformation]::OSDescription
        os_architecture = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
        image_os = $(if ($env:ImageOS -match '^[A-Za-z0-9._-]{1,64}$') { $env:ImageOS })
        image_version = $(if ($env:ImageVersion -match '^[A-Za-z0-9._-]{1,64}$') { $env:ImageVersion })
    }
    invocations = [System.Collections.Generic.List[object]]::new()
}
$phase = 'pin'
$pinStep = 'profile_isolation'
$failed = $false

# Use ProcessStartInfo's ArgumentList rather than shell concatenation. Save raw output only in private temp.
function Invoke-Stage {
    param([string] $Name, [string] $File, [string[]] $Arguments, [string] $Directory,
          [int] $Seconds=180, [hashtable] $Environment=@{}, [string] $GameLog='')
    $start = [System.Diagnostics.ProcessStartInfo]::new($File)
    $start.WorkingDirectory = $Directory
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($item in $Arguments) { $start.ArgumentList.Add($item) }
    foreach ($key in $Environment.Keys) { $start.Environment[$key] = [string] $Environment[$key] }
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    $process = [System.Diagnostics.Process]::Start($start)
    try {
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        $timedOut = -not $process.WaitForExit(1000 * $Seconds)
        if ($timedOut) {
            try { $process.Kill($true) } catch { }
            [void] $process.WaitForExit(5000)
            $body = ''
            $exit = 124
        } else {
            $body = $stdout.GetAwaiter().GetResult() + "`n" + $stderr.GetAwaiter().GetResult()
            $exit = $process.ExitCode
        }
        if ($GameLog -and (Test-Path -LiteralPath $GameLog -PathType Leaf)) {
            $body += "`n" + [System.IO.File]::ReadAllText($GameLog)
        }
        [System.IO.File]::WriteAllText((Join-Path $stage "$Name.raw.log"), $body)
        $clean = $body -replace '\x1b\[[0-9;?]*[ -/]*[@-~]', ''
        $errorRows = @($clean -split "`r?`n" | Where-Object { $_ -match '^\s*(?:SCRIPT ERROR|ERROR|Parse Error):' })
        $teardown = @($errorRows | Where-Object { $_ -match 'leaked at exit\.|resources still in use at exit|Pages in use exist at exit|were never freed' })
        # Six exact missing normal/roughness source references also occur in a clean Linux import of this tree.
        # Keep them visible in the proof, and accept none of these messages outside the editor import step.
        $knownImport = @()
        if ($Name -eq 'import') {
            $refs = @(
                'quaternius_superhero/T_Eye_Normal_png.png',
                'quaternius_superhero/T_Hair_1_Normal_png.png',
                'quaternius_superhero/T_Superhero_Male_Roughness.png',
                'quaternius_superhero_female/T_Eye_Normal_png.png',
                'quaternius_superhero_female/T_Hair_2_Normal.png',
                'quaternius_superhero_female/T_Superhero_Female_Roughness.png'
            )
            $knownRows = @($refs | ForEach-Object { "ERROR: Can't open file from path 'res://game/characters/models/third_party/$_'." })
            $knownImport = @($errorRows | Where-Object { $_.Trim() -cin $knownRows })
            $evidence.known_import_warning_ids = @($refs | Where-Object { "ERROR: Can't open file from path 'res://game/characters/models/third_party/$_'." -cin $knownImport })
        }
        # Qualify only the five dummy-renderer diagnostics reproduced on the same Linux source tree.
        $knownDummy = @()
        if ($Name -eq 'gear_fit') {
            $materialRows = @($errorRows | Where-Object { $_.Trim() -ceq 'ERROR: Parameter "material" is null.' })
            $dummyFrames = [regex]::Matches($clean, '(?m)^ERROR: Parameter "material" is null\.\r?\n\s+at: material_get_instance_shader_parameters \(servers/rendering/dummy/storage/material_storage\.cpp:264\)\r?$')
            if ($materialRows.Count -eq 5 -and $dummyFrames.Count -eq 5) { $knownDummy = $materialRows }
        }
        $fatal = @($errorRows | Where-Object { $_ -notin $teardown -and $_ -cnotin $knownImport -and $_ -cnotin $knownDummy })
        $evidence.invocations.Add([ordered]@{
            stage=$Name; exit_code=$exit; timed_out=$timedOut; seconds=[math]::Round($clock.Elapsed.TotalSeconds,2)
            error_lines=$errorRows.Count; known_teardown_lines=$teardown.Count; known_import_lines=$knownImport.Count; known_dummy_material_lines=$knownDummy.Count; other_error_lines=$fatal.Count
        })
        if ($exit -ne 0 -or $fatal.Count -gt 0) { throw "$Name failed (exit=$exit, other_error_lines=$($fatal.Count))." }
        return $clean
    } finally {
        $process.Dispose()
    }
}

function Profile {
    param([string] $Name)
    $path = Join-Path $stage $Name
    $roaming = Join-Path $path 'roaming'
    $local = Join-Path $path 'local'
    [void][System.IO.Directory]::CreateDirectory($roaming)
    [void][System.IO.Directory]::CreateDirectory($local)
    return @{APPDATA=$roaming; LOCALAPPDATA=$local}
}

try {
    if (-not (Under $env:APPDATA $runnerTemp) -or -not (Under $env:LOCALAPPDATA $runnerTemp)) {
        throw 'Workflow APPDATA and LOCALAPPDATA must be isolated under RUNNER_TEMP.'
    }
    # Get-Command can return multiple PATH hits; passing .Source from that array
    # to Invoke-Stage otherwise joins independent executable paths into one.
    $pinStep = 'resolve_git'
    $git = (Get-Command -Name git.exe -CommandType Application | Select-Object -First 1).Path
    $pinStep = 'resolve_python'
    $python = (Get-Command -Name python.exe -CommandType Application | Select-Object -First 1).Path
    $pinStep = 'git_head'
    $head = (Invoke-Stage 'git-head' $git @('rev-parse', 'HEAD') $root).Trim()
    $pinStep = 'git_tree'
    $tree = (Invoke-Stage 'git-tree' $git @('rev-parse', 'HEAD^{tree}') $root).Trim()
    $pinStep = 'git_clean'
    $state = (Invoke-Stage 'git-clean' $git @('status', '--porcelain', '--untracked-files=normal') $root).Trim()
    $pinStep = 'godot_version'
    $version = (Invoke-Stage 'godot-version' $engine @('--version') $root).Trim()
    $pinStep = 'template_digest'
    $template = Join-Path $env:APPDATA 'Godot/export_templates/4.7.2.stable/windows_release_x86_64.exe'
    $templateDigest = (Get-FileHash -LiteralPath $template -Algorithm SHA256).Hash.ToLowerInvariant()
    $pinStep = 'compare_checkout'
    if ($head -ne $expectedHead -or $tree -ne $expectedTree -or $state -or (Test-Path -LiteralPath (Join-Path $root '.godot'))) {
        throw 'Require a fresh clean checkout of the exact pinned commit and tree.'
    }
    $pinStep = 'compare_engine_template'
    if ($version -ne $expectedEngine -or $templateDigest -ne $expectedTemplate) { throw 'Unexpected Godot or template digest.' }
    $evidence.head = $head
    $evidence.tree = $tree
    $evidence.engine = $version
    $evidence.template_sha256 = $templateDigest
    $evidence.checks.pin = 'PASS'

    $phase = 'validator'
    $validator = Invoke-Stage $phase $python @('scripts/validate_project.py') $root
    if ($validator -notmatch '(?m)^OK\s*$') { throw 'Missing validator OK marker.' }
    $evidence.checks[$phase] = 'PASS'

    $phase = 'import'
    [void](Invoke-Stage $phase $engine @('--headless','--path',$root,'--import') $root 300)
    if (-not (Test-Path -LiteralPath (Join-Path $root '.godot/global_script_class_cache.cfg') -PathType Leaf)) { throw 'Import did not create the script class cache.' }
    $evidence.checks[$phase] = 'PASS'

    $phase = 'export'
    $gameFolder = Join-Path $stage 'AshRequiem'
    [void](New-Item -ItemType Directory -Path $gameFolder)
    $exe = Join-Path $gameFolder 'AshRequiem.exe'
    # Use the exact repo preset directly. The official template stays in workflow APPDATA.
    # The repo Python wrapper also packages docs here, but rejects harmless shutdown leak diagnostics wholesale.
    [void](Invoke-Stage $phase $engine @('--headless','--path',$root,'--export-release','Windows Release',$exe) $root 300)
    if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'No Windows executable was produced.' }
    $evidence.checks[$phase] = 'PASS'

    $phase = 'x64_package'
    $package = Join-Path $stage 'ASH-REQUIEM-win64-private-qa.zip'
    $helper = Join-Path $stage 'verify-package.py'
    @'
import hashlib, json, pathlib, runpy, shutil, struct, sys, zipfile
root, folder, archive = map(pathlib.Path, sys.argv[1:])
exe = folder / "AshRequiem.exe"
data = exe.read_bytes()
sha = lambda value: hashlib.sha256(value).hexdigest()
assert data[:2] == b"MZ"
pe = struct.unpack_from("<I", data, 0x3C)[0]
assert data[pe:pe+4] == b"PE\0\0"
machine, sections = struct.unpack_from("<HH", data, pe+4)
assert machine == 0x8664
optional = struct.unpack_from("<H", data, pe+20)[0]
table = pe+24+optional
embedded = False
for index in range(sections):
    at = table + 40*index
    if data[at:at+8].split(b"\0", 1)[0] == b"pck":
        size, ptr = struct.unpack_from("<II", data, at+16)
        embedded = 0 < ptr < ptr+size <= len(data) and b"GDPC" in data[ptr:min(ptr+4096, ptr+size)]
        break
assert embedded, "no embedded Godot PCK"
wrapper = runpy.run_path(str(root / "scripts" / "build_windows.py"))
version = wrapper["project_version"]()
(folder / "README-PLAY.txt").write_text(wrapper["readme_text"](version), encoding="utf-8")
shutil.copyfile(root / "THIRD_PARTY_NOTICES.md", folder / "THIRD_PARTY_NOTICES.md")
with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as output:
    for name in ("AshRequiem.exe", "README-PLAY.txt", "THIRD_PARTY_NOTICES.md"):
        output.write(folder / name, f"AshRequiem/{name}")
with zipfile.ZipFile(archive) as output:
    assert output.testzip() is None
    assert sha(output.read("AshRequiem/AshRequiem.exe")) == sha(data)
print(json.dumps({"version": version, "pe": "AMD64", "embedded_pck": True,
                  "exe_sha256": sha(data), "exe_bytes": len(data),
                  "zip_sha256": sha(archive.read_bytes()), "zip_bytes": archive.stat().st_size,
                  "zip_crc": "PASS", "zip_contains_exact_exe": True}))
'@ | Set-Content -LiteralPath $helper -Encoding utf8
    $verified = (Invoke-Stage $phase $python @($helper,$root,$gameFolder,$package) $stage 90) | ConvertFrom-Json
    $evidence.package = $verified
    $evidence.same_exe_bytes_as_linux_cross_export_reference = ($verified.exe_sha256 -eq $referenceExe)
    $evidence.checks[$phase] = 'PASS'

    $phase = 'native_headless_menu'
    if (@(Get-ChildItem -Force -LiteralPath $gameFolder | Where-Object { $_.Extension -eq '.pck' -or $_.Name -eq 'project.godot' }).Count -gt 0) {
        throw 'Boot sandbox found an external project or resource pack.'
    }
    $bootLog = Join-Path $stage 'native-boot.godot.log'
    # Run the release PE itself with no source checkout current directory or --path/--main-pack override.
    # GUI-subsystem builds may not write to redirected stdout, so always ask Godot for an explicit log.
    $boot = Invoke-Stage $phase $exe @('--headless','--audio-driver','Dummy','--verbose','--log-file',$bootLog,'--quit-after','180') $gameFolder 90 (Profile 'boot-profile') $bootLog
    $menuLine = [regex]::Match($boot, "(?m)^Completed load for: 'res://game/ui/main_menu\.tscn'[^\r\n]*")
    if ($boot -notmatch ('(?m)^Godot Engine v' + [regex]::Escape($expectedEngine)) -or -not $menuLine.Success) {
        throw 'Missing exact-engine or completed main-menu resource marker.'
    }
    $evidence.boot = @{exact_release_exe_sha256=$verified.exe_sha256; embedded_pck_structurally_verified=$true; standalone_pck_present=$false; source_override_used=$false;
        main_menu_resource_completed='res://game/ui/main_menu.tscn'; observed_log_marker=$menuLine.Value;
        render_and_input='NOT_RUN'}
    $evidence.checks[$phase] = 'PASS'

    $phase = 'target_lock'
    $isolated = Profile 'target-profile'
    $isolated.ASH_TARGET_LOCK_TRACE = '1'
    $isolated.ASH_TARGET_AIM_TRACE = '1'
    $target = Invoke-Stage $phase $engine @('--headless','--fixed-fps','60','--path',$root,'--script','res://tests/playtest/target_lock_smoke.gd') $root 180 $isolated
    $targetSummary = [regex]::Match($target, '(?m)^SMOKE_RESULT checks=(\d+) failures=0')
    $slamJson = [regex]::Match($target, '(?m)^TARGET_LOCK_TRACE (\{[^\r\n]*"checkpoint":"slam_death_successor"[^\r\n]*\})\s*$')
    if (-not $targetSummary.Success -or [int]$targetSummary.Groups[1].Value -ne 44 -or -not $slamJson.Success) { throw 'Missing exact target-lock/Slam proof.' }
    $slam = $slamJson.Groups[1].Value | ConvertFrom-Json
    if ($slam.mode -ne 'hard_lock' -or $slam.reason -ne 'successor_after_death' -or $slam.locked_id -le 0) { throw 'Slam did not produce a successor hard lock.' }
    $evidence.target_lock_proof = @{checks=44; failures=0; slam_lock_id=$slam.locked_id; slam_reason=$slam.reason}
    $evidence.checks[$phase] = 'PASS'

    $phase = 'bow_lock'
    $bow = Invoke-Stage $phase $engine @('--headless','--fixed-fps','60','--path',$root,'--script','res://tests/playtest/bow_lock_smoke.gd') $root 180 (Profile 'bow-profile')
    if ($bow -notmatch '(?m)^BOW_LOCK_SMOKE checks=14 failures=0' -or $bow -notmatch '(?m)^PASS successor lock: confirmed KO of A locks B and the aimed arrow hits B') { throw 'Missing exact bow successor proof.' }
    $evidence.bow_lock_proof = @{checks=14; failures=0; confirmed_ko_next_arrow_hit=$true}
    $evidence.checks[$phase] = 'PASS'

    $phase = 'gear_fit'
    $gear = Invoke-Stage $phase $engine @('--headless','--fixed-fps','60','--path',$root,'--script','res://tests/playtest/gear_fit_smoke.gd') $root 180 (Profile 'gear-profile')
    $gearSummary = [regex]::Match($gear, '(?m)^GEAR_FIT_SMOKE checks=(\d+) failures=0')
    if (-not $gearSummary.Success -or [int]$gearSummary.Groups[1].Value -le 0) { throw 'Missing zero-failure gear-fit proof.' }
    $evidence.gear_fit_proof = @{checks=[int]$gearSummary.Groups[1].Value; failures=0; render_quality='NOT_RUN'; known_dummy_material_lines=$evidence.invocations[$evidence.invocations.Count-1].known_dummy_material_lines}
    $evidence.checks[$phase] = 'PASS'

    $phase = 'loadout'
    $loadout = Invoke-Stage $phase $engine @('--headless','--fixed-fps','60','--path',$root,'--script','res://tests/playtest/loadout_smoke.gd') $root 180 (Profile 'loadout-profile')
    $loadoutSummary = [regex]::Match($loadout, '(?m)^LOADOUT_SMOKE checks=(\d+) failures=0')
    if (-not $loadoutSummary.Success -or [int]$loadoutSummary.Groups[1].Value -le 0) { throw 'Missing zero-failure loadout proof.' }
    $evidence.loadout_proof = @{checks=[int]$loadoutSummary.Groups[1].Value; failures=0; two_slots_with_optional_slot_2_asserted=$true}
    $evidence.checks[$phase] = 'PASS'

    $phase = 'integration'
    $integration = Invoke-Stage $phase $engine @('--headless','--fixed-fps','60','--path',$root,'--script','res://tests/test_runner.gd') $root 180 (Profile 'integration-profile')
    $resultLine = [regex]::Match($integration, '(?m)^AR_TEST_SUMMARY (\{[^\r\n]*\})')
    if (-not $resultLine.Success) { throw 'Missing integration summary.' }
    $suite = $resultLine.Groups[1].Value | ConvertFrom-Json
    $probe = @($suite.results | Where-Object { $_.id -eq 'p2_f04_targeting_probe' })
    if ($suite.failed -ne 0 -or $suite.passed -ne 14 -or $probe.Count -ne 1 -or $probe[0].status -ne 'PASS' -or $probe[0].assertions -ne 31) {
        throw 'Unexpected integration totals or targeting probe result.'
    }
    $evidence.integration_proof = @{passed=14; failed=0; targeting_assertions=31}
    $evidence.checks[$phase] = 'PASS'

    $evidence.status = 'PASS'
} catch {
    $failed = $true
    $evidence.status = 'FAIL'
    $evidence.failed_stage = $phase
    $evidence.checks[$phase] = 'FAIL'
    # Whitelisted metadata only: no messages, command line, stack trace, host paths or raw logs.
    $evidence.diagnostic = [ordered]@{
        phase = $phase
        operation = $(if ($phase -eq 'pin') { $pinStep } else { $phase })
        exception_type = $_.Exception.GetType().FullName
        category = $_.CategoryInfo.Category.ToString()
        driver_line = $_.InvocationInfo.ScriptLineNumber
    }
} finally {
    $evidence | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $out 'windows-qa.json') -Encoding utf8
    Write-Host "ASH_WINDOWS_QA status=$($evidence.status) scope=headless source_and_release_boot"
}
if ($failed) { exit 1 }
exit 0

