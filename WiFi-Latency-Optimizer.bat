@echo off
setlocal EnableExtensions
set "BAT_FILE=%~f0"
set "PS_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
title Windows Wi-Fi & Hotspot Latency Optimizer

REM Check Administrator privileges; self-elevate cleanly via signed cmd.exe UAC prompt
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting Administrator permission / Yonetici izni isteniyor...
    "%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "try { $q = [char]34; $arg = '/c ' + $q + $q + $env:BAT_FILE + $q + $q; Start-Process -FilePath ($env:SystemRoot + '\System32\cmd.exe') -ArgumentList $arg -Verb RunAs -ErrorAction Stop } catch { Write-Host ('ERROR / HATA: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
    if errorlevel 1 (
        echo.
        echo Administrator permission was denied or failed.
        echo Yonetici izni alinamadi veya iptal edildi.
        echo Tip / Cozum: Right-click the file and choose "Run as administrator" / "Yonetici olarak calistir".
        echo.
        pause
    )
    exit /b
)

chcp 65001 >nul
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "try { $raw = [System.IO.File]::ReadAllText($env:BAT_FILE, [System.Text.Encoding]::UTF8); $m = [char]10 + '# === ' + 'POWERSHELL_START ==='; $i = $raw.IndexOf($m); if ($i -lt 0) { throw 'Embedded script marker not found.' }; [scriptblock]::Create($raw.Substring($i)).Invoke() } catch { Write-Host ('ERROR / HATA: ' + $_.Exception.Message) -ForegroundColor Red; Read-Host 'Press Enter to exit / Kapatmak icin Enter tusuna basin' }"
if errorlevel 1 pause
exit /b

# === POWERSHELL_START ===
$ErrorActionPreference = 'Continue'
try {
    [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
    $OutputEncoding = [System.Text.UTF8Encoding]::new($false)
} catch {}

$Script:Version = "1.0.1"
$Script:BackupPath = Join-Path $env:USERPROFILE "WiFiLatencyOptimizer_Backup.json"
$Script:SubgroupWifi = "19cbb8fa-5279-450e-9fac-8a3d5fedd0c1"
$Script:SettingPowerSave = "12bbebe6-58d6-4636-95bb-3217ef867c1a"
$Script:ManagedKeywords = @(
    '*PacketCoalescing', '*RscIPv4', '*RscIPv6',
    'MIMOPowerSaveMode',
    'RoamAggressiveness', 'RoamingSensitivityLevel', 'RoamPolicy',
    'RoamingPreferredBandType', 'PreferredBand', 'BandPreference',
    'uAPSDSupport', 'UAPSD', 'PowerSaveMode'
)

$Script:Lang = if ($env:WLO_LANG -in @('tr', 'en')) {
    $env:WLO_LANG
} elseif ((Get-UICulture).TwoLetterISOLanguageName -eq 'tr') {
    'tr'
} else {
    'en'
}

function T([string]$tr, [string]$en) {
    if ($Script:Lang -eq 'tr') { return $tr } else { return $en }
}

function Get-ActiveWifiAdapter {
    $adapters = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object {
        $_.Status -eq 'Up' -and (
            $_.PhysicalMediaType -match '802\.11|Wireless' -or
            $_.InterfaceDescription -match 'Wi-Fi|Wireless|WLAN|802\.11|AX\d|BE\d|AC\d' -or
            $_.Name -match '^Wi-Fi|WLAN|Kablosuz'
        )
    }
    if (-not $adapters) {
        $adapters = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object {
            $_.PhysicalMediaType -match '802\.11|Wireless' -or
            $_.InterfaceDescription -match 'Wi-Fi|Wireless|WLAN|802\.11' -or
            $_.Name -match '^Wi-Fi|WLAN|Kablosuz'
        }
    }
    return ($adapters | Select-Object -First 1)
}

function Get-WlanInfo {
    $info = [ordered]@{
        Connected = $false
        SSID      = $null
        Profile   = $null
        Band      = $null
        Channel   = $null
        Radio     = $null
        RxRate    = $null
        TxRate    = $null
        Signal    = $null
        Cost      = $null
    }
    $lines = netsh wlan show interfaces 2>$null
    foreach ($line in $lines) {
        if ($line -match '^\s*(State|Durum)\s*:\s*(.+)$') {
            $val = $Matches[2].Trim()
            if ($val -match 'connected|bağlandı|baglandi') { $info.Connected = $true }
        }
        elseif ($line -match '^\s*SSID\s*:\s*(.+)$') { $info.SSID = $Matches[1].Trim() }
        elseif ($line -match '^\s*(Profile|Profil)\s*:\s*(.+)$') { $info.Profile = $Matches[2].Trim() }
        elseif ($line -match '^\s*(Band|Bant)\s*:\s*(.+)$') { $info.Band = $Matches[2].Trim() }
        elseif ($line -match '^\s*(Channel|Kanal)\s*:\s*(.+)$') { $info.Channel = $Matches[2].Trim() }
        elseif ($line -match '^\s*(Radio type|Radyo türü)\s*:\s*(.+)$') { $info.Radio = $Matches[2].Trim() }
        elseif ($line -match '^\s*(Receive rate|Alma hızı).*:\s*(.+)$') { $info.RxRate = $Matches[2].Trim() }
        elseif ($line -match '^\s*(Transmit rate|İletim hızı).*:\s*(.+)$') { $info.TxRate = $Matches[2].Trim() }
        elseif ($line -match '^\s*(Signal|Sinyal)\s*:\s*(.+)$') { $info.Signal = $Matches[2].Trim() }
    }
    if (-not $info.Profile -and $info.SSID) { $info.Profile = $info.SSID }
    if ($info.Profile) {
        $pLines = netsh wlan show profile name="$($info.Profile)" 2>$null
        foreach ($pl in $pLines) {
            if ($pl -match '^\s*(Cost|Maliyet)\s*:\s*(.+)$') {
                $info.Cost = $Matches[2].Trim()
                break
            }
        }
    }
    return [PSCustomObject]$info
}

function Get-PowerWifiIndexes {
    $ac = $null; $dc = $null
    $q = powercfg /q SCHEME_CURRENT $Script:SubgroupWifi $Script:SettingPowerSave 2>$null
    foreach ($line in $q) {
        if ($line -match 'AC Power Setting Index.*:\s*0x([0-9a-fA-F]+)' -or $line -match 'AC Güç Ayarı Dizini.*:\s*0x([0-9a-fA-F]+)') {
            $ac = [Convert]::ToInt32($Matches[1], 16)
        }
        if ($line -match 'DC Power Setting Index.*:\s*0x([0-9a-fA-F]+)' -or $line -match 'DC Güç Ayarı Dizini.*:\s*0x([0-9a-fA-F]+)') {
            $dc = [Convert]::ToInt32($Matches[1], 16)
        }
    }
    return [PSCustomObject]@{ AC = $ac; DC = $dc }
}

function Find-TargetRegistryValue($prop, [string[]]$displayPatterns, $fallbackRegValue = $null) {
    $validDisp = @($prop.ValidDisplayValues)
    $validReg  = @($prop.ValidRegistryValues)
    if ($validDisp.Count -gt 0 -and $validDisp.Count -eq $validReg.Count) {
        foreach ($pat in $displayPatterns) {
            for ($i = 0; $i -lt $validDisp.Count; $i++) {
                if ($validDisp[$i] -match $pat) {
                    return [PSCustomObject]@{
                        RegistryValue = $validReg[$i]
                        DisplayValue  = $validDisp[$i]
                    }
                }
            }
        }
    }
    if ($null -ne $fallbackRegValue -and ($validReg -contains [string]$fallbackRegValue)) {
        return [PSCustomObject]@{
            RegistryValue = $fallbackRegValue
            DisplayValue  = $fallbackRegValue
        }
    }
    return $null
}

function Show-Header {
    try { Clear-Host } catch {}
    Write-Host "==================================================================" -ForegroundColor Cyan
    Write-Host ("   WINDOWS WI-FI & HOTSPOT LATENCY OPTIMIZER  v{0}  [{1}]" -f $Script:Version, $Script:Lang.ToUpper()) -ForegroundColor Cyan
    Write-Host "==================================================================" -ForegroundColor Cyan

    $adapter = Get-ActiveWifiAdapter
    $wlan = Get-WlanInfo

    if ($adapter) {
        Write-Host ("  {0,-14}: {1} ({2})" -f (T "Wi-Fi Karti" "Wi-Fi Adapter"), $adapter.InterfaceDescription, $adapter.Name) -ForegroundColor White
    } else {
        Write-Host ("  {0,-14}: {1}" -f (T "Wi-Fi Karti" "Wi-Fi Adapter"), (T "Bulunamadi (Ethernet veya kapali olabilir)" "Not found (Ethernet or disabled)")) -ForegroundColor Yellow
    }

    if ($wlan.Connected) {
        $bandColor = if ($wlan.Band -match '2\.4|2,4') { 'Yellow' } else { 'Green' }
        Write-Host ("  {0,-14}: {1}  |  {2}: {3}  |  {4}: {5}" -f (T "Bagli Ag" "Network"), $wlan.SSID, (T "Bant" "Band"), $wlan.Band, (T "Kanal" "Channel"), $wlan.Channel) -ForegroundColor $bandColor
        Write-Host ("  {0,-14}: RX {1} Mbps / TX {2} Mbps  |  {3}: {4}  |  {5}: {6}" -f (T "Hiz / Sinyal" "Link / Signal"), $wlan.RxRate, $wlan.TxRate, (T "Sinyal" "Signal"), $wlan.Signal, (T "Tarifeli" "Metered"), $wlan.Cost) -ForegroundColor Gray
        if ($wlan.Band -match '2\.4|2,4') {
            Write-Host ("  [!] " + (T "Su an 2.4 GHz baglisiniz! En dusuk jitter icin router/hotspot'u 5 GHz (veya 6 GHz) yapin." "Connected on 2.4 GHz! Switch your router/hotspot to 5 GHz (or 6 GHz) for lowest jitter.")) -ForegroundColor Yellow
        }
    } else {
        Write-Host ("  {0,-14}: {1}" -f (T "Bagli Ag" "Network"), (T "Su an aktif bir Wi-Fi agina bagli degil" "Not currently connected to a Wi-Fi network")) -ForegroundColor Yellow
    }

    if (Test-Path $Script:BackupPath) {
        Write-Host ("  {0,-14}: {1} ({2})" -f (T "Yedek Durumu" "Backup"), (T "Mevcut" "Available"), $Script:BackupPath) -ForegroundColor Green
    } else {
        Write-Host ("  {0,-14}: {1}" -f (T "Yedek Durumu" "Backup"), (T "Henuz alinmadi (Uygulama sirasinda otomatik alinir)" "Not created yet (auto-created on first run)")) -ForegroundColor DarkGray
    }
    Write-Host "==================================================================" -ForegroundColor Cyan
    Write-Host ""
}

function Invoke-Optimize {
    Write-Host ""
    Write-Host (">>> " + (T "Dusuk gecikme optimizasyonlari baslatiliyor..." "Starting low-latency optimizations...")) -ForegroundColor Cyan
    $adapter = Get-ActiveWifiAdapter
    $wlan = Get-WlanInfo
    $pwr = Get-PowerWifiIndexes

    # Save initial backup once so repeated runs never overwrite original defaults
    if (-not (Test-Path $Script:BackupPath)) {
        $doReg = Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization" -Name "DODownloadMode" -ErrorAction SilentlyContinue
        $ntReg = Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" -Name "NetworkThrottlingIndex" -ErrorAction SilentlyContinue
        $gmReg = Get-ItemProperty -Path "HKCU:\Software\Microsoft\GameBar" -ErrorAction SilentlyContinue

        $origProps = @{}
        if ($adapter) {
            $allProps = Get-NetAdapterAdvancedProperty -Name $adapter.Name -ErrorAction SilentlyContinue
            foreach ($p in $allProps) {
                if ($p.RegistryKeyword) {
                    $origProps[$p.RegistryKeyword] = [string]($p.RegistryValue -join ',')
                }
            }
        }

        $backup = [ordered]@{
            CreatedAt              = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
            ToolVersion            = $Script:Version
            ComputerName           = $env:COMPUTERNAME
            AdapterName            = if ($adapter) { $adapter.Name } else { $null }
            AdapterDesc            = if ($adapter) { $adapter.InterfaceDescription } else { $null }
            WifiProfile            = $wlan.Profile
            WifiCost               = $wlan.Cost
            PowerWifiAC            = $pwr.AC
            PowerWifiDC            = $pwr.DC
            DODownloadModeExists   = ($null -ne $doReg)
            DODownloadModeValue    = if ($doReg) { $doReg.DODownloadMode } else { $null }
            NetworkThrottlingIndex = if ($ntReg) { $ntReg.NetworkThrottlingIndex } else { 10 }
            AutoGameModeEnabled    = if ($gmReg -and $null -ne $gmReg.AutoGameModeEnabled) { $gmReg.AutoGameModeEnabled } else { $null }
            AdapterAdvancedProps   = $origProps
        }
        $backup | ConvertTo-Json -Depth 5 | Set-Content -Path $Script:BackupPath -Encoding UTF8
        Write-Host ("[" + (T "YEDEK" "BACKUP") + "] " + (T "Orijinal ayarlar kaydedildi: " "Original settings saved to: ") + $Script:BackupPath) -ForegroundColor Green
    } else {
        Write-Host ("[" + (T "YEDEK" "BACKUP") + "] " + (T "Mevcut orijinal yedek korundu." "Existing original backup preserved.")) -ForegroundColor DarkGray
    }

    # 1. Metered Connection
    Write-Host ("`n[1/5] " + (T "Tarifeli Baglanti (Metered Connection) ayarlaniyor..." "Configuring Metered Connection (reduces background bufferbloat)...")) -ForegroundColor White
    if ($wlan.Profile) {
        netsh wlan set profileparameter name="$($wlan.Profile)" cost=Fixed 2>&1 | Out-Null
        Write-Host ("      '$($wlan.Profile)' -> " + (T "Tarifeli (Fixed) yapildi." "Set to Fixed (Metered).")) -ForegroundColor Green
    } else {
        Write-Host ("      " + (T "Aktif Wi-Fi profili bulunamadi, atlandi." "No active Wi-Fi profile detected, skipped.")) -ForegroundColor Yellow
    }

    # 2. Delivery Optimization P2P
    Write-Host ("[2/5] " + (T "Windows Teslim En Iyilestirme (P2P) kapatiliyor..." "Disabling Windows Delivery Optimization P2P...")) -ForegroundColor White
    $doPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization"
    if (-not (Test-Path $doPath)) { New-Item -Path $doPath -Force | Out-Null }
    Set-ItemProperty -Path $doPath -Name "DODownloadMode" -Value 0 -Type DWord
    Write-Host ("      " + (T "DODownloadMode = 0 (P2P paylasimi kapali)." "DODownloadMode = 0 (HTTP only, P2P disabled).")) -ForegroundColor Green

    # 3. Multimedia Network Throttling + Game Mode
    Write-Host ("[3/5] " + (T "Windows Ag Kisitlamasi (NetworkThrottlingIndex) & Oyun Modu..." "Disabling Multimedia NetworkThrottlingIndex & enabling Game Mode...")) -ForegroundColor White
    reg.exe add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" /v NetworkThrottlingIndex /t REG_DWORD /d 0xffffffff /f | Out-Null
    $gbPath = "HKCU:\Software\Microsoft\GameBar"
    if (-not (Test-Path $gbPath)) { New-Item -Path $gbPath -Force | Out-Null }
    Set-ItemProperty -Path $gbPath -Name "AutoGameModeEnabled" -Value 1 -Type DWord -ErrorAction SilentlyContinue
    Set-ItemProperty -Path $gbPath -Name "AllowAutoGameMode" -Value 1 -Type DWord -ErrorAction SilentlyContinue
    Write-Host ("      " + (T "NetworkThrottlingIndex devre disi, Oyun Modu aktif." "NetworkThrottlingIndex disabled, Game Mode enabled.")) -ForegroundColor Green

    # 4. Power Plan Wireless Power Saving (AC & DC)
    Write-Host ("[4/5] " + (T "Guc Plani Kablosuz Bagdastirici (Priz & Pil) -> En Yuksek Performans..." "Setting Wireless Adapter Power Saving (AC & DC) to Max Performance...")) -ForegroundColor White
    powercfg /setacvalueindex SCHEME_CURRENT $Script:SubgroupWifi $Script:SettingPowerSave 0 2>$null
    powercfg /setdcvalueindex SCHEME_CURRENT $Script:SubgroupWifi $Script:SettingPowerSave 0 2>$null
    powercfg /setactive SCHEME_CURRENT 2>$null
    Write-Host ("      " + (T "AC & DC kablosuz guc tasarrufu kapatildi." "AC & DC wireless power saving disabled.")) -ForegroundColor Green

    # 5. Cross-Vendor Wi-Fi NIC Advanced Properties
    Write-Host ("[5/5] " + (T "Wi-Fi Bagdastirici dusuk gecikme ayarlari uygulaniyor..." "Applying low-latency Wi-Fi adapter properties...")) -ForegroundColor White
    if ($adapter) {
        $props = Get-NetAdapterAdvancedProperty -Name $adapter.Name -ErrorAction SilentlyContinue
        $rules = @(
            @{ Label = (T "Paket Birlestirme" "Packet Coalescing");       Keywords = @('*PacketCoalescing');                                         Patterns = @('Devre|Disabl|Off'); Fallback = '0' },
            @{ Label = "RSCv4";                                           Keywords = @('*RscIPv4');                                                  Patterns = @('Devre|Disabl|Off'); Fallback = '0' },
            @{ Label = "RSCv6";                                           Keywords = @('*RscIPv6');                                                  Patterns = @('Devre|Disabl|Off'); Fallback = '0' },
            @{ Label = (T "MIMO Guc Tasarrufu" "MIMO Power Save");        Keywords = @('MIMOPowerSaveMode');                                         Patterns = @('SMPS Yok|No SMPS|Disabl|Devre'); Fallback = $null },
            @{ Label = (T "Gezinme Zorlamasi" "Roaming Aggressiveness");  Keywords = @('RoamAggressiveness','RoamingSensitivityLevel','RoamPolicy'); Patterns = @('1\.\s*En d|1\.\s*Lowest|Lowest|1\.\s*Disabl|Disabl|Devre'); Fallback = $null },
            @{ Label = (T "Yeglenen Bant (5 GHz)" "Preferred Band (5G)");  Keywords = @('RoamingPreferredBandType','PreferredBand','BandPreference'); Patterns = @('5\s*GHz'); Fallback = $null },
            @{ Label = (T "U-APSD / Guc Tasarrufu" "U-APSD / PowerSave"); Keywords = @('uAPSDSupport','UAPSD','PowerSaveMode');                      Patterns = @('Devre|Disabl|Off|CAM'); Fallback = $null }
        )

        $changedCount = 0
        foreach ($rule in $rules) {
            $matchProp = $props | Where-Object { $rule.Keywords -contains $_.RegistryKeyword } | Select-Object -First 1
            if ($matchProp) {
                $target = Find-TargetRegistryValue $matchProp $rule.Patterns $rule.Fallback
                if ($target) {
                    $curVal = [string]($matchProp.RegistryValue -join ',')
                    if ($curVal -ne [string]$target.RegistryValue) {
                        try {
                            Set-NetAdapterAdvancedProperty -Name $adapter.Name -RegistryKeyword $matchProp.RegistryKeyword -RegistryValue $target.RegistryValue -NoRestart -ErrorAction Stop
                            Write-Host ("      [OK] {0} ({1}): {2} -> {3}" -f $rule.Label, $matchProp.RegistryKeyword, $matchProp.DisplayValue, $target.DisplayValue) -ForegroundColor Green
                            $changedCount++
                        } catch {
                            Write-Host ("      [SKIP] {0}: {1}" -f $rule.Label, $_.Exception.Message) -ForegroundColor Yellow
                        }
                    } else {
                        Write-Host ("      [OK] {0}: {1}" -f $rule.Label, $matchProp.DisplayValue) -ForegroundColor DarkGray
                    }
                }
            }
        }

        if ($changedCount -gt 0) {
            Write-Host ("`n      " + (T "Wi-Fi bagdastiricisi yeni ayarlarla yeniden baslatiliyor (2-5 sn)..." "Restarting Wi-Fi adapter to apply driver settings (2-5s)...")) -ForegroundColor Cyan
            Restart-NetAdapter -Name $adapter.Name -ErrorAction SilentlyContinue
            $reconnected = $false
            for ($i = 0; $i -lt 20; $i++) {
                Start-Sleep -Seconds 1
                $st = Get-NetAdapter -Name $adapter.Name -ErrorAction SilentlyContinue
                if ($st -and $st.Status -eq 'Up') {
                    $ip = Get-NetIPAddress -InterfaceAlias $adapter.Name -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -notlike '169.254.*' }
                    if ($ip) {
                        Write-Host ("      " + (T "Yeniden baglandi!" "Reconnected!") + (" IP: {0} | Link: {1}" -f $ip.IPAddress, $st.LinkSpeed)) -ForegroundColor Green
                        $reconnected = $true
                        break
                    }
                }
            }
            if (-not $reconnected) {
                Write-Host ("      " + (T "Wi-Fi yeniden baglanmayi bekliyor, birkac saniye icinde aktif olacaktir." "Wi-Fi is still reconnecting; it should come back online shortly.")) -ForegroundColor Yellow
            }
        } else {
            Write-Host ("      " + (T "Tum desteklenen Wi-Fi surucu ayarlari zaten optimize durumda." "All supported Wi-Fi adapter settings are already optimized.")) -ForegroundColor Green
        }
    } else {
        Write-Host ("      " + (T "Wi-Fi bagdastiricisi bulunamadigi icin surucu ayarlari atlandi." "No Wi-Fi adapter found; driver settings skipped.")) -ForegroundColor Yellow
    }

    Write-Host "`n==================================================================" -ForegroundColor Green
    Write-Host ("  " + (T "TAMAMLANDI! En iyi sonuc icin oneriler:" "DONE! Best-practice tips:")) -ForegroundColor Green
    Write-Host ("  - " + (T "Router veya mobil hotspot'ta 5 GHz (veya 6 GHz) bant ve benzersiz SSID kullanin." "Use 5 GHz (or 6 GHz) band and a unique SSID on your router or mobile hotspot.")) -ForegroundColor White
    Write-Host ("  - " + (T "Oyun veya canli gorusme sirasinda buyuk arka plan indirmelerini kapali tutun." "Pause heavy background downloads/cloud syncs during gaming or real-time calls.")) -ForegroundColor White
    Write-Host ("  - " + (T "Farki olcmek icin menuden [3] Canli Ping & Jitter Testi'ni calistirabilirsiniz." "Run option [3] Live Ping & Jitter Test from the menu to verify latency stability.")) -ForegroundColor White
    Write-Host "==================================================================" -ForegroundColor Green
}

function Invoke-Revert {
    Write-Host ""
    Write-Host (">>> " + (T "Ayarlar eski haline donduruluyor..." "Restoring previous settings...")) -ForegroundColor Yellow
    $adapter = Get-ActiveWifiAdapter
    $wlan = Get-WlanInfo

    if (Test-Path $Script:BackupPath) {
        $bk = Get-Content -Path $Script:BackupPath -Raw -Encoding UTF8 | ConvertFrom-Json

        $profName = if ($bk.WifiProfile) { $bk.WifiProfile } else { $wlan.Profile }
        if ($profName) {
            $origCost = if ($bk.WifiCost -match 'Fixed|Sabit') { 'Fixed' } else { 'Unrestricted' }
            netsh wlan set profileparameter name="$profName" cost=$origCost 2>$null | Out-Null
            Write-Host ("  [OK] '$profName' " + (T "maliyet ayari" "metered cost") + " -> $origCost") -ForegroundColor Green
        }

        $doPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization"
        if ($bk.DODownloadModeExists -and $null -ne $bk.DODownloadModeValue) {
            Set-ItemProperty -Path $doPath -Name "DODownloadMode" -Value ([int]$bk.DODownloadModeValue) -Type DWord -ErrorAction SilentlyContinue
        } elseif (Test-Path $doPath) {
            Remove-ItemProperty -Path $doPath -Name "DODownloadMode" -ErrorAction SilentlyContinue
        }
        Write-Host ("  [OK] " + (T "Teslim En Iyilestirme eski haline getirildi." "Delivery Optimization restored.")) -ForegroundColor Green

        $origNt = if ($null -ne $bk.NetworkThrottlingIndex) { [uint32]$bk.NetworkThrottlingIndex } else { 10 }
        reg.exe add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" /v NetworkThrottlingIndex /t REG_DWORD /d $origNt /f | Out-Null
        Write-Host "  [OK] NetworkThrottlingIndex -> $origNt" -ForegroundColor Green

        if ($null -ne $bk.PowerWifiAC) { powercfg /setacvalueindex SCHEME_CURRENT $Script:SubgroupWifi $Script:SettingPowerSave ([int]$bk.PowerWifiAC) 2>$null }
        if ($null -ne $bk.PowerWifiDC) { powercfg /setdcvalueindex SCHEME_CURRENT $Script:SubgroupWifi $Script:SettingPowerSave ([int]$bk.PowerWifiDC) 2>$null }
        powercfg /setactive SCHEME_CURRENT 2>$null
        Write-Host ("  [OK] " + (T "Guc plani kablosuz ayarlari geri yuklendi." "Power plan wireless settings restored.")) -ForegroundColor Green

        $targetAdapter = if ($bk.AdapterName -and (Get-NetAdapter -Name $bk.AdapterName -ErrorAction SilentlyContinue)) { $bk.AdapterName } elseif ($adapter) { $adapter.Name } else { $null }
        if ($targetAdapter -and $bk.AdapterAdvancedProps) {
            $reverted = 0
            foreach ($k in $Script:ManagedKeywords) {
                $propObj = $bk.AdapterAdvancedProps.PSObject.Properties[$k]
                if ($propObj -and $null -ne $propObj.Value -and $propObj.Value -ne '') {
                    try {
                        Set-NetAdapterAdvancedProperty -Name $targetAdapter -RegistryKeyword $k -RegistryValue $propObj.Value -NoRestart -ErrorAction Stop
                        $reverted++
                    } catch {}
                }
            }
            if ($reverted -gt 0) {
                Restart-NetAdapter -Name $targetAdapter -ErrorAction SilentlyContinue
                Start-Sleep -Seconds 3
            }
            Write-Host ("  [OK] " + (T "Wi-Fi bagdastirici ayarlari ($reverted ozellik) yedekten geri yuklendi." "Wi-Fi adapter settings ($reverted properties) restored from backup.")) -ForegroundColor Green
        }
    } else {
        Write-Host ("  [" + (T "BILGI" "INFO") + "] " + (T "Yedek dosyasi bulunamadi; standart Windows varsayilanlari yukleniyor." "No backup file found; restoring standard Windows defaults.")) -ForegroundColor Yellow
        if ($wlan.Profile) { netsh wlan set profileparameter name="$($wlan.Profile)" cost=Unrestricted 2>$null | Out-Null }
        $doPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization"
        if (Test-Path $doPath) { Remove-ItemProperty -Path $doPath -Name "DODownloadMode" -ErrorAction SilentlyContinue }
        reg.exe add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" /v NetworkThrottlingIndex /t REG_DWORD /d 10 /f | Out-Null
        powercfg /setacvalueindex SCHEME_CURRENT $Script:SubgroupWifi $Script:SettingPowerSave 0 2>$null
        powercfg /setdcvalueindex SCHEME_CURRENT $Script:SubgroupWifi $Script:SettingPowerSave 2 2>$null
        powercfg /setactive SCHEME_CURRENT 2>$null
        if ($adapter) {
            $props = Get-NetAdapterAdvancedProperty -Name $adapter.Name -ErrorAction SilentlyContinue
            $resetCount = 0
            foreach ($p in $props) {
                if ($Script:ManagedKeywords -contains $p.RegistryKeyword) {
                    try {
                        Reset-NetAdapterAdvancedProperty -Name $adapter.Name -DisplayName $p.DisplayName -NoRestart -ErrorAction Stop
                        $resetCount++
                    } catch {}
                }
            }
            if ($resetCount -gt 0) {
                Restart-NetAdapter -Name $adapter.Name -ErrorAction SilentlyContinue
                Start-Sleep -Seconds 3
            }
        }
        Write-Host ("  [OK] " + (T "Standart varsayilanlar geri yuklendi." "Standard defaults restored.")) -ForegroundColor Green
    }
}

function Get-ValidGateway {
    # 1. Prefer the active physical Wi-Fi adapter's IPv4 default gateway (avoids VPN/WARP 0.0.0.0 tunnel routes)
    $wifi = Get-ActiveWifiAdapter
    if ($wifi) {
        $ipCfg = Get-NetIPConfiguration -InterfaceAlias $wifi.Name -ErrorAction SilentlyContinue
        $wifiGw = if ($ipCfg -and $ipCfg.IPv4DefaultGateway) { ($ipCfg.IPv4DefaultGateway | Select-Object -First 1).NextHop } else { $null }
        if ($wifiGw -and $wifiGw -ne '0.0.0.0' -and $wifiGw -ne '::' -and $wifiGw -match '^\d+\.\d+\.\d+\.\d+$') {
            return $wifiGw
        }
    }

    # 2. Fallback: scan all IPv4 default routes excluding unspecified 0.0.0.0 / :: tunnel routes
    $routes = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
        Where-Object { $_.NextHop -and $_.NextHop -ne '0.0.0.0' -and $_.NextHop -ne '::' -and $_.NextHop -match '^\d+\.\d+\.\d+\.\d+$' } |
        Sort-Object RouteMetric, InterfaceMetric

    $best = $routes | Select-Object -First 1
    if ($best) { return $best.NextHop }
    return $null
}

function Invoke-PingTest {
    Write-Host ""
    $gw = Get-ValidGateway
    $hasGw = ($null -ne $gw)
    if (-not $hasGw) {
        Write-Host ("[" + (T "BILGI" "INFO") + "] " + (T "Yerel IPv4 ag gecidi bulunamadi (VPN/tunel aktif olabilir); sadece dis sunucular test edilecek." "No local IPv4 gateway found (VPN/tunnel may be active); testing external targets only.")) -ForegroundColor Yellow
    }

    $custom = Read-Host (T "Ozel hedef IP/alan adi (varsayilan 1.1.1.1 + 8.8.8.8 icin Enter)" "Optional custom IP/host (press Enter for default 1.1.1.1 + 8.8.8.8)")
    $target2 = "1.1.1.1"
    $label2  = "Cloudflare (1.1.1.1)"
    if ($custom -and $custom.Trim().Length -gt 0) {
        $cand = $custom.Trim()
        if ($cand -eq '0.0.0.0' -or $cand -eq '::' -or $cand -eq '::0') {
            Write-Host ("[" + (T "UYARI" "WARN") + "] " + (T "Gecersiz hedef ($cand), varsayilan 8.8.8.8 kullanilacak." "Invalid target ($cand), falling back to 8.8.8.8.")) -ForegroundColor Yellow
            $target3 = "8.8.8.8"
            $label3  = "Google (8.8.8.8)"
        } else {
            $target3 = $cand
            $label3  = $cand
        }
    } else {
        $target3 = "8.8.8.8"
        $label3  = "Google (8.8.8.8)"
    }

    $gwHeader = if ($hasGw) { $gw } else { "N/A (VPN/Tunnel)" }
    Write-Host ("`n>>> " + (T "Canli Ping & Jitter Testi (20 paket)" "Live Ping & Jitter Test (20 packets)") + " | Gateway: $gwHeader") -ForegroundColor Cyan
    Write-Host ("    #  | {0,-14} | {1,-16} | {2}" -f (T "Gateway(Yerel)" "Gateway(Local)"), $target2, $target3) -ForegroundColor DarkGray

    $p1 = New-Object System.Net.NetworkInformation.Ping
    $p2 = New-Object System.Net.NetworkInformation.Ping
    $p3 = New-Object System.Net.NetworkInformation.Ping
    $a1 = @(); $a2 = @(); $a3 = @()
    $l1 = 0; $l2 = 0; $l3 = 0
    $lossTag = T "  KAYIP" "   LOSS"

    for ($i = 1; $i -le 20; $i++) {
        $t1 = $null; $t2 = $null; $t3 = $null
        $tasks = New-Object System.Collections.Generic.List[System.Threading.Tasks.Task]
        if ($hasGw) {
            try { $t1 = $p1.SendPingAsync($gw, 1500); [void]$tasks.Add($t1) } catch { $t1 = $null }
        }
        try { $t2 = $p2.SendPingAsync($target2, 1500); [void]$tasks.Add($t2) } catch { $t2 = $null }
        try { $t3 = $p3.SendPingAsync($target3, 1500); [void]$tasks.Add($t3) } catch { $t3 = $null }

        if ($tasks.Count -gt 0) {
            try { [System.Threading.Tasks.Task]::WaitAll($tasks.ToArray()) } catch {}
        }

        if (-not $hasGw) {
            $r1 = 0; $s1 = "    N/A"
        } elseif ($t1 -and $t1.Status -eq 'RanToCompletion' -and $t1.Result.Status -eq 'Success') {
            $r1 = $t1.Result.RoundtripTime; $a1 += $r1; $s1 = "{0,4} ms" -f $r1
        } else {
            $r1 = -1; $l1++; $s1 = $lossTag
        }

        if ($t2 -and $t2.Status -eq 'RanToCompletion' -and $t2.Result.Status -eq 'Success') {
            $r2 = $t2.Result.RoundtripTime; $a2 += $r2; $s2 = "{0,4} ms" -f $r2
        } else {
            $r2 = -1; $l2++; $s2 = $lossTag
        }

        if ($t3 -and $t3.Status -eq 'RanToCompletion' -and $t3.Result.Status -eq 'Success') {
            $r3 = $t3.Result.RoundtripTime; $a3 += $r3; $s3 = "{0,4} ms" -f $r3
        } else {
            $r3 = -1; $l3++; $s3 = $lossTag
        }

        $color = if (($hasGw -and ($r1 -ge 25 -or $r1 -lt 0)) -or $r2 -ge 85 -or $r3 -ge 85 -or $r2 -lt 0 -or $r3 -lt 0) { 'Yellow' } else { 'Gray' }
        Write-Host ("    {0,2} |    {1,-11} |     {2,-12} | {3}" -f $i, $s1, $s2, $s3) -ForegroundColor $color
        Start-Sleep -Milliseconds 180
    }

    function Format-Stat($name, $arr, $loss) {
        if ($arr.Count -eq 0) {
            Write-Host ("  {0,-24}: 100% {1} ({2}/20)" -f $name, (T "PAKET KAYBI" "PACKET LOSS"), $loss) -ForegroundColor Red
            return
        }
        $min = ($arr | Measure-Object -Minimum).Minimum
        $avg = [math]::Round(($arr | Measure-Object -Average).Average, 1)
        $max = ($arr | Measure-Object -Maximum).Maximum
        $diffs = @(); for ($j = 1; $j -lt $arr.Count; $j++) { $diffs += [math]::Abs($arr[$j] - $arr[$j - 1]) }
        $jit = if ($diffs.Count -gt 0) { [math]::Round(($diffs | Measure-Object -Average).Average, 1) } else { 0 }
        $c = if ($jit -le 8 -and $loss -eq 0) { 'Green' } elseif ($jit -le 15) { 'Yellow' } else { 'Red' }
        Write-Host ("  {0,-24}: Min={1}ms  {2}={3}ms  {4}={5}ms  Jitter={6}ms  {7}={8}/20" -f $name, $min, (T "Ort" "Avg"), $avg, (T "Maks" "Max"), $max, $jit, (T "Kayip" "Loss"), $loss) -ForegroundColor $c
    }

    Write-Host ("`n--- " + (T "OZET" "SUMMARY") + " ---") -ForegroundColor Cyan
    if ($hasGw) { Format-Stat ("Gateway ($gw)") $a1 $l1 }
    Format-Stat $label2 $a2 $l2
    Format-Stat $label3 $a3 $l3
}

# Main Menu Loop
while ($true) {
    try {
        Show-Header
        Write-Host ("  [1] " + (T "Wi-Fi & Hotspot Dusuk Gecikme Optimizasyonlarini Uygula (Yedekli)" "Apply Wi-Fi & Hotspot Low-Latency Optimizations (Auto-Backup)")) -ForegroundColor Green
        Write-Host ("  [2] " + (T "Tum Ayarlari Eski Haline Dondur (Geri Al)" "Revert All Settings to Original Backup / Defaults")) -ForegroundColor Yellow
        Write-Host ("  [3] " + (T "Canli Ping & Jitter Testi Yap (Gateway + 1.1.1.1 + 8.8.8.8)" "Run Live Ping & Jitter Test (Gateway + 1.1.1.1 + 8.8.8.8)")) -ForegroundColor Cyan
        Write-Host ("  [4] " + (T "Dili Degistir (Switch to English)" "Switch Language (Turkce'ye Gec)")) -ForegroundColor Magenta
        Write-Host ("  [0] " + (T "Cikis" "Exit")) -ForegroundColor Gray
        Write-Host ""
        $choice = Read-Host (T "Seciminiz (0-4)" "Select an option (0-4)")

        switch ($choice.Trim()) {
            '1' { Invoke-Optimize; Write-Host ""; Read-Host (T "Devam etmek icin Enter'a basin" "Press Enter to continue") | Out-Null }
            '2' { Invoke-Revert;   Write-Host ""; Read-Host (T "Devam etmek icin Enter'a basin" "Press Enter to continue") | Out-Null }
            '3' { Invoke-PingTest; Write-Host ""; Read-Host (T "Devam etmek icin Enter'a basin" "Press Enter to continue") | Out-Null }
            '4' { $Script:Lang = if ($Script:Lang -eq 'tr') { 'en' } else { 'tr' } }
            '0' { break }
            default { Write-Host (T "Gecersiz secim." "Invalid choice.") -ForegroundColor Red; Start-Sleep -Seconds 1 }
        }
        if ($choice.Trim() -eq '0') { break }
    } catch {
        Write-Host ((T "Beklenmeyen hata: " "Unexpected error: ") + $_.Exception.Message) -ForegroundColor Red
        Read-Host (T "Devam etmek icin Enter'a basin" "Press Enter to continue") | Out-Null
    }
}
