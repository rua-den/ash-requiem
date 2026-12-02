$ErrorActionPreference = "Stop"

$root = (git rev-parse --show-toplevel).Trim()
if (-not $root) {
    throw "Not inside a Git repository."
}
Set-Location $root

git config core.hooksPath .githooks

$python = Get-Command python -ErrorAction SilentlyContinue
if ($python) {
    & $python.Source scripts/validate_project.py --all
} else {
    $py = Get-Command py -ErrorAction SilentlyContinue
    if (-not $py) {
        throw "Python 3 is required for governance hooks. Install Python or expose python/py on PATH."
    }
    & $py.Source -3 scripts/validate_project.py --all
}

if ($LASTEXITCODE -ne 0) {
    throw "Governance validation failed; hooks were configured but the repository must be fixed."
}

Write-Host "Installed ASH REQUIEM hooks via core.hooksPath=.githooks"
Write-Host "pre-commit: governance/status/provenance"
Write-Host "commit-msg: feature-scoped conventional message"
Write-Host "pre-push: full available checks"
