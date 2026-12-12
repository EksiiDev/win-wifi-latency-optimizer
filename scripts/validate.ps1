param(
    [string]$BatPath = (Join-Path (Split-Path $PSScriptRoot -Parent) "WiFi-Latency-Optimizer.bat")
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $BatPath)) {
    throw "Target .bat file not found: $BatPath"
}

Write-Host "=== [1/4] Checking Encoding (UTF-8 without BOM) & Windows CRLF ===" -ForegroundColor Cyan
$bytes = [System.IO.File]::ReadAllBytes($BatPath)
if ($bytes.Length -lt 100) {
    throw "File is unexpectedly small ($($bytes.Length) bytes)."
}
if ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
    throw "UTF-8 BOM detected! Windows cmd.exe requires .bat files without a BOM."
}
$first4 = [System.Text.Encoding]::ASCII.GetString($bytes, 0, 4)
if ($first4 -ne '@ech') {
    throw "Expected file to start with '@ech', found '$first4'."
}
$cr = ($bytes | Where-Object { $_ -eq 13 }).Count
$lf = ($bytes | Where-Object { $_ -eq 10 }).Count
if ($cr -eq 0 -or $cr -ne $lf) {
    throw "Line ending mismatch! Windows .bat requires strict CRLF (CR=$cr, LF=$lf)."
}
Write-Host "  [PASS] No UTF-8 BOM, strict CRLF verified (CR=$cr, LF=$lf)." -ForegroundColor Green

Write-Host "=== [2/4] Checking Embedded PowerShell Extraction & AST ===" -ForegroundColor Cyan
$raw = [System.IO.File]::ReadAllText($BatPath, [System.Text.Encoding]::UTF8)
$marker = [char]10 + '# === ' + 'POWERSHELL_START ==='
$idx = $raw.IndexOf($marker)
if ($idx -lt 0) {
    throw "Embedded PowerShell marker not found."
}
$psCode = $raw.Substring($idx)
$tokens = $null
$errors = $null
[void][System.Management.Automation.Language.Parser]::ParseInput($psCode, [ref]$tokens, [ref]$errors)
if ($errors.Count -gt 0) {
    foreach ($e in $errors) {
        Write-Host "  [FAIL] Line $($e.Extent.StartLineNumber): $($e.Message)" -ForegroundColor Red
    }
    throw "PowerShell AST parsing failed with $($errors.Count) error(s)."
}
Write-Host "  [PASS] PowerShell AST parsed cleanly with 0 syntax errors." -ForegroundColor Green

Write-Host "=== [3/4] Checking Generalized Scope (No Game-Specific Hardcoding) ===" -ForegroundColor Cyan
$forbidden = @('Valorant', 'League of Legends', 'Riot', '104.160.143.212', 'Roblox', 'EpicWebHelper')
foreach ($word in $forbidden) {
    if ($raw -match [regex]::Escape($word)) {
        throw "Found unexpected game-specific string '$word' in generalized script!"
    }
}
Write-Host "  [PASS] Script is 100% game-agnostic." -ForegroundColor Green

Write-Host "=== [3b/4] Checking Safe Gateway Detection (No 0.0.0.0 Crash) ===" -ForegroundColor Cyan
$menuIdx = $psCode.IndexOf('# Main Menu Loop')
if ($menuIdx -lt 0) { throw "Main Menu Loop marker not found." }
Invoke-Expression ($psCode.Substring(0, $menuIdx))
$detectedGw = Get-ValidGateway
if ($detectedGw -eq '0.0.0.0' -or $detectedGw -eq '::' -or $detectedGw -eq '::0') {
    throw "Get-ValidGateway returned unspecified address: $detectedGw"
}
Write-Host "  [PASS] Get-ValidGateway returned safe value: $(if ($detectedGw) { $detectedGw } else { '<null>' })" -ForegroundColor Green

Write-Host "=== [4/4] Running End-to-End cmd.exe Smoke Test (Turkish Path + Spaces + Parens, TR & EN) ===" -ForegroundColor Cyan
$testDir = Join-Path $env:TEMP ("İndirilenler Masaüstü (CI Test " + (Get-Random) + ")")
New-Item -ItemType Directory -Path $testDir -Force | Out-Null
try {
    $dst = Join-Path $testDir "WiFi-Latency-Optimizer.bat"
    Copy-Item -LiteralPath $BatPath -Destination $dst -Force
    $lines = [System.IO.File]::ReadAllLines($dst, [System.Text.Encoding]::UTF8)
    $launcherLine = $lines | Where-Object { $_ -like '*POWERSHELL_START*' } | Select-Object -First 1
    if (-not $launcherLine) { throw "Launcher line not found in .bat." }

    foreach ($lang in @('en', 'tr')) {
        $simBat = Join-Path $testDir "sim_$lang.bat"
        $simContent = @(
            "@echo off"
            "setlocal EnableExtensions"
            "set `"BAT_FILE=$dst`""
            "set `"PS_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe`""
            "set `"WLO_LANG=$lang`""
            "chcp 65001 >nul"
            $launcherLine
        ) -join "`r`n"
        [System.IO.File]::WriteAllText($simBat, $simContent + "`r`n", [System.Text.UTF8Encoding]::new($false))

        $q = [char]34
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = "$env:SystemRoot\System32\cmd.exe"
        $psi.Arguments = '/c ' + $q + $q + $simBat + $q + $q
        $psi.UseShellExecute = $false
        $psi.RedirectStandardInput = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8

        $proc = [System.Diagnostics.Process]::Start($psi)
        $proc.StandardInput.WriteLine("0")
        $proc.StandardInput.Close()
        $stdout = $proc.StandardOutput.ReadToEnd()
        $stderr = $proc.StandardError.ReadToEnd()
        $proc.WaitForExit()

        if ($proc.ExitCode -ne 0) {
            throw "Smoke test ($lang) exited with code $($proc.ExitCode). STDERR: $stderr"
        }
        if ($stderr.Trim().Length -gt 0) {
            throw "Smoke test ($lang) produced STDERR: $stderr"
        }
        $expectedHeader = if ($lang -eq 'tr') { 'Wi-Fi & Hotspot Dusuk Gecikme' } else { 'Apply Wi-Fi & Hotspot Low-Latency' }
        if ($stdout -notmatch [regex]::Escape($expectedHeader)) {
            throw "Smoke test ($lang) did not render expected menu text '$expectedHeader'."
        }
        Write-Host "  [PASS] Menu smoke test ($($lang.ToUpper())) passed cleanly (ExitCode=0)." -ForegroundColor Green
    }
} finally {
    Remove-Item -LiteralPath $testDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "`nALL VALIDATION CHECKS PASSED!" -ForegroundColor Green
