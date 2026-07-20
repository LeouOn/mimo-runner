# setup.ps1
# End-to-end Windows setup for running Xiaomi MiMo-V2.5 (311B MoE) locally
# via the peng-mimo engine (a FiveTechSoft fork of JustVugg's colibrì).
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File setup.ps1
#
# What this script does:
#   1. Verifies WSL2 + Ubuntu are installed (installs Ubuntu if missing)
#   2. Checks disk space (needs ~170 GB free for engine + model)
#   3. Copies the Linux-side setup script into WSL home
#   4. Runs the Linux-side setup (clones peng-mimo, builds engine)
#   5. Optionally starts the model download (~152 GB, interactive prompt)
#   6. Tests that the model loads and generates a token
#
# What this script does NOT do:
#   - Modify or fork the peng-mimo engine (cloned unchanged from FiveTechSoft)
#   - Modify or quantize the MiMo-V2.5 model (downloaded pre-converted)
#   - Set up CUDA/ROCm (peng-mimo works CPU-only; GPU is optional via env vars)
#
# Credits:
#   - peng-mimo engine: https://github.com/FiveTechSoft/peng-mimo (Apache 2.0)
#   - colibrì upstream: https://github.com/JustVugg/colibri (Apache 2.0)
#   - MiMo-V2.5 model:  https://huggingface.co/XiaomiMiMo/MiMo-V2.5
#   - Pre-converted int4 container: https://huggingface.co/fivetech/MiMo-V2.5-colibri-peng-int4

[CmdletBinding()]
param(
    [string]$Distro = "Ubuntu-24.04",
    [switch]$SkipModelDownload,
    [switch]$SkipTest
)

$ErrorActionPreference = 'Stop'

function Test-Command { param($n) [bool](Get-Command $n -ErrorAction SilentlyContinue) }

Write-Host "=== mimo-runner setup ===" -ForegroundColor Cyan
Write-Host "WSL distro: $Distro"
Write-Host ""

# 1. Check prerequisites
Write-Host "[1/6] Checking prerequisites..." -ForegroundColor Cyan
if (-not (Test-Command wsl)) {
    Write-Host "WSL2 not installed." -ForegroundColor Red
    Write-Host ""
    Write-Host "Install with:" -ForegroundColor Yellow
    Write-Host "  wsl --install" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Then reboot and re-run this script." -ForegroundColor Yellow
    exit 1
}

# Verify the distro is installed
$distros = (wsl -l -q 2>$null) -replace '\0','' | ForEach-Object { $_.Trim() } | Where-Object { $_ }
if ($distros -notcontains $Distro) {
    Write-Host "Distro '$Distro' not found. Installed distros:" -ForegroundColor Yellow
    $distros | ForEach-Object { Write-Host "  $_" }
    Write-Host ""
    Write-Host "Installing $Distro..." -ForegroundColor Cyan
    wsl --install -d $Distro --no-launch
    Write-Host ""
    Write-Host "IMPORTANT: $Distro installed but not launched." -ForegroundColor Yellow
    Write-Host "You MUST first initialize it manually:" -ForegroundColor Yellow
    Write-Host "  1. Reboot your machine (WSL2 requires it after install)" -ForegroundColor Yellow
    Write-Host "  2. Run: wsl -d $Distro" -ForegroundColor Yellow
    Write-Host "  3. Set up your Linux username and password when prompted" -ForegroundColor Yellow
    Write-Host "  4. Exit back to Windows" -ForegroundColor Yellow
    Write-Host "  5. Re-run this script" -ForegroundColor Yellow
    exit 0
}

# Get the WSL username
$wslUser = (wsl -d $Distro -- whoami 2>$null).Trim()
if (-not $wslUser) {
    throw "Could not determine WSL username for $Distro. Has the distro been initialized?"
}
Write-Host "  WSL user: $wslUser"

# 2. Check disk space
Write-Host "`n[2/6] Disk space check..." -ForegroundColor Cyan
$FreeGB = [math]::Round((Get-PSDrive C).Free / 1GB, 1)
Write-Host "  Free on C: $FreeGB GB"
if ($FreeGB -lt 170) {
    Write-Host "  WARNING: Need ~170 GB free (engine ~10 GB + model ~152 GB + buffer)" -ForegroundColor Yellow
    Write-Host "  Options:" -ForegroundColor Yellow
    Write-Host "    - Free up disk space" -ForegroundColor Yellow
    Write-Host "    - Use an external USB4 NVMe enclosure for the model" -ForegroundColor Yellow
    Write-Host "    - Use the compressed model variant (~109 GB)" -ForegroundColor Yellow
    $continue = Read-Host "Continue anyway? (y/N)"
    if ($continue -ne 'y') { exit 0 }
}

# 3. Copy Linux-side setup script into WSL
Write-Host "`n[3/6] Copying setup script into WSL..." -ForegroundColor Cyan
$WslHome = "\\wsl.localhost\$Distro\home\$wslUser"
if (-not (Test-Path $WslHome)) {
    throw "Cannot access WSL home at $WslHome. Make sure WSL is running: wsl -d $Distro"
}
$WslSetupSrc = Join-Path $PSScriptRoot "wsl\setup-peng.sh"
$WslSetupDst = Join-Path $WslHome "setup-peng.sh"
Copy-Item $WslSetupSrc $WslSetupDst -Force
Write-Host "  Copied: setup-peng.sh -> $WslSetupDst"

# Also copy the daily launcher
$WslRunSrc = Join-Path $PSScriptRoot "wsl\run-mimo.sh"
$WslRunDst = Join-Path $WslHome "run-mimo.sh"
Copy-Item $WslRunSrc $WslRunDst -Force
Write-Host "  Copied: run-mimo.sh -> $WslRunDst"

# 4. Run Linux-side setup
Write-Host "`n[4/6] Running Linux-side setup (clone + build peng-mimo)..." -ForegroundColor Cyan
Write-Host "  This will prompt for sudo password inside WSL."
wsl -d $Distro -- bash -c "chmod +x ~/setup-peng.sh && ~/setup-peng.sh"
if ($LASTEXITCODE -ne 0) {
    throw "Linux-side setup failed (exit code $LASTEXITCODE)"
}

# 5. Model download (optional, interactive)
Write-Host "`n[5/6] Model download" -ForegroundColor Cyan
$ModelDir = "$WslHome\mimo25_i4"
$ModelExists = (wsl -d $Distro -- bash -c "test -d ~/mimo25_i4 && ls -A ~/mimo25_i4 2>/dev/null | head -1").Trim()
if ($ModelExists) {
    Write-Host "  Model already present at ~/mimo25_i4 - skipping download" -ForegroundColor Green
} elseif ($SkipModelDownload) {
    Write-Host "  Skipped (-SkipModelDownload)" -ForegroundColor Yellow
    Write-Host "  Download later with:" -ForegroundColor Yellow
    Write-Host "    wsl -d $Distro -- bash -c 'pip install --user huggingface_hub && hf download fivetech/MiMo-V2.5-colibri-peng-int4 --local-dir ~/mimo25_i4'" -ForegroundColor Yellow
} else {
    Write-Host "  The MiMo-V2.5 colibrì int4 container is ~152 GB." -ForegroundColor Yellow
    Write-Host "  At typical home connection speeds this is a multi-hour or multi-day download." -ForegroundColor Yellow
    $dl = Read-Host "Download now? (y/N)"
    if ($dl -eq 'y') {
        wsl -d $Distro -- bash -c "pip install --user --upgrade huggingface_hub && hf download fivetech/MiMo-V2.5-colibri-peng-int4 --local-dir ~/mimo25_i4"
    } else {
        Write-Host "  Skipping. Download later with:" -ForegroundColor Yellow
        Write-Host "    wsl -d $Distro -- bash -c 'hf download fivetech/MiMo-V2.5-colibri-peng-int4 --local-dir ~/mimo25_i4'" -ForegroundColor Yellow
    }
}

# 6. Test
Write-Host "`n[6/6] Test" -ForegroundColor Cyan
if ($SkipTest) {
    Write-Host "  Skipped (-SkipTest)" -ForegroundColor Yellow
} elseif (-not $ModelExists -and ($SkipModelDownload -or -not (Read-Host "Test now? Requires model to be downloaded. (y/N)").Equals('y'))) {
    Write-Host "  Skipping test (model not yet available)" -ForegroundColor Yellow
} else {
    Write-Host "  Running one-shot test prompt..."
    wsl -d $Distro -- bash -c "cd ~/peng-mimo/c && PROMPT='The capital of France is' NGEN=8 TEMP=0 SNAP=~/mimo25_i4 ./mimo 64 4 8"
}

# Done
Write-Host ""
Write-Host "=== Setup complete ===" -ForegroundColor Green
Write-Host ""
Write-Host "To run MiMo-V2.5 chat interactively:" -ForegroundColor Cyan
Write-Host "  wsl -d $Distro -- bash ~/run-mimo.sh"
Write-Host ""
Write-Host "Documentation: https://github.com/FiveTechSoft/peng-mimo" -ForegroundColor Cyan
Write-Host "Engine credit: FiveTechSoft (peng-mimo), JustVugg (colibrì upstream)" -ForegroundColor Cyan
Write-Host "Model credit:  Xiaomi (MiMo-V2.5)" -ForegroundColor Cyan
