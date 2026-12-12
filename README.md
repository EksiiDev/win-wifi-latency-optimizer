<div align="center">

<img src="assets/banner.png" alt="Windows Wi-Fi & Hotspot Latency Optimizer Banner" width="100%" />

# ⚡ Windows Wi-Fi & Hotspot Latency Optimizer

**A single-file, zero-dependency Windows 10/11 utility that eliminates Wi-Fi & mobile hotspot ping spikes, jitter, and background bufferbloat for online gaming, voice/video calls, cloud gaming, and real-time workloads.**

[![Latest Release](https://img.shields.io/github/v/release/EksiiDev/win-wifi-latency-optimizer?style=for-the-badge&color=2ea44f)](https://github.com/EksiiDev/win-wifi-latency-optimizer/releases/latest)
[![CI Status](https://img.shields.io/github/actions/workflow/status/EksiiDev/win-wifi-latency-optimizer/ci.yml?branch=main&style=for-the-badge&label=CI)](https://github.com/EksiiDev/win-wifi-latency-optimizer/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg?style=for-the-badge)](LICENSE)
[![Platform](https://img.shields.io/badge/Windows-10%20%2F%2011-0078D6?style=for-the-badge&logo=windows)](https://github.com/EksiiDev/win-wifi-latency-optimizer/releases/latest)
[![PowerShell](https://img.shields.io/badge/Single%20File-.bat%20%2B%20PowerShell-5391FE?style=for-the-badge)](WiFi-Latency-Optimizer.bat)

**🇬🇧 English** | [🇹🇷 Türkçe](README.tr.md)

[Download Latest `.bat`](https://github.com/EksiiDev/win-wifi-latency-optimizer/releases/latest) · [Report Bug](https://github.com/EksiiDev/win-wifi-latency-optimizer/issues/new?template=bug_report.yml) · [Request Feature](https://github.com/EksiiDev/win-wifi-latency-optimizer/issues/new?template=feature_request.yml)

</div>

---

## 📋 Table of Contents

- [Why Ping Spikes Happen on Wi-Fi & Hotspots](#-why-ping-spikes-happen-on-wi-fi--hotspots)
- [Measured Before / After Results](#-measured-before--after-results)
- [Features & What It Optimizes](#-features--what-it-optimizes)
- [Quick Start](#-quick-start)
- [Live Terminal Demo](#-live-terminal-demo)
- [Supported Wi-Fi Adapters](#-supported-wi-fi-adapters)
- [Safety, Transparency, Backup & Revert](#-safety-transparency-backup--revert)
- [Development & Releases](#-development--releases)
- [License](#-license)

---

## 🔍 Why Ping Spikes Happen on Wi-Fi & Hotspots

Even when your router or 5G/4G phone has a fast, low-latency internet connection, Windows laptops often suffer irregular ping spikes (`30 ms → 150+ ms`), packet pacing jitter, and rubberbanding. In most cases, the bottleneck happens **before packets even leave your local network**:

```mermaid
flowchart LR
    PC["Windows PC<br/>Packet Coalescing + MIMO SMPS<br/>+ Background Roaming Scans<br/>+ Unmetered Update Bursts"]
    -->|"Local Wi-Fi Hop<br/>(2.4 GHz congestion / driver sleep)"| AP["Router or 5G/4G Hotspot<br/>(No SQM Queue Management)"]
    -->|"ISP / Cellular Uplink"| NET["Game Servers / VoIP / Cloud"]
```

1. **Wi-Fi Driver Power-Saving & Packet Batching:** Features like *Packet Coalescing*, *MIMO SMPS*, *RSC*, and *Medium Roaming Aggressiveness* intentionally hold packets or pause radio streams to save milliwatts — causing periodic 15–100 ms local spikes.
2. **Background Bufferbloat:** Windows treats mobile hotspots and Wi-Fi networks as unrestricted broadband by default, allowing Windows Update, Delivery Optimization P2P, and cloud syncs to saturate the uplink mid-session.
3. **2.4 GHz Interference:** Connecting to a 2.4 GHz hotspot/router adds heavy channel contention; switching to **5 GHz (or 6 GHz)** combined with adapter tuning removes the vast majority of local jitter.

---

## 📊 Measured Before / After Results

Real-world measurement captured on a Windows 11 laptop (`Intel Wi-Fi 7 BE200`) connected over a 5G mobile hotspot:

| Metric | Before (Default Windows + 2.4 GHz) | After (5 GHz + `WiFi-Latency-Optimizer.bat`) | Improvement |
| :--- | :---: | :---: | :---: |
| **Wi-Fi Link Rate (RX / TX)** | `65 / 144.4 Mbps` | **`866.7 / 866.7 Mbps`** | **13.3× RX** |
| **Local Gateway Ping (Avg / Max)** | `17.9 ms` / **`99 ms`** | **`4.0 ms`** / **`16 ms`** | **−78% avg / −84% max** |
| **Local Gateway Jitter** | `15.8 ms` | **`2.4 ms`** | **−85% jitter** |
| **Internet `1.1.1.1` (Avg / Max)** | `56.3 ms` / **`155 ms`** | **`28.3 ms`** *(29/30 packets `21–38 ms`)* | **−50% avg latency** |

> Results vary by hardware, RF environment, and ISP, but eliminating local Wi-Fi jitter and background bufferbloat improves responsiveness across all latency-sensitive games and real-time apps.

---

## ✨ Features & What It Optimizes

- **Single Portable File:** Just one `.bat` file — copy it to any Windows 10/11 PC with zero installation or runtime dependencies.
- **Auto Bilingual UI (EN / TR):** Automatically detects Windows display language (Turkish or English) with live `[4]` menu language switching.
- **Auto-Elevation & Safe Launcher:** Automatically requests official Windows UAC elevation via signed `cmd.exe`, works cleanly inside paths with spaces, parentheses, or Unicode characters, and never closes silently on error.
- **Built-in Live Ping & Jitter Benchmark:** Simultaneously pings your local Gateway, Cloudflare (`1.1.1.1`), and Google (`8.8.8.8`) — or any custom server IP/hostname — reporting Min / Avg / Max / Jitter / Packet Loss.

| Layer | Setting Applied | Why It Helps |
| :--- | :--- | :--- |
| **Wi-Fi Profile** | Metered Connection (`cost=Fixed`) | Stops Windows Update & background sync bursts (*bufferbloat*) |
| **Windows Update** | Delivery Optimization (`DODownloadMode = 0`) | Disables P2P update sharing over your connection |
| **Windows Multimedia** | `NetworkThrottlingIndex = 0xffffffff` | Prevents Windows from throttling packets while audio/video plays |
| **Windows Gaming** | Game Mode (`AutoGameModeEnabled = 1`) | Prioritizes active foreground workloads |
| **Power Plan (AC & DC)** | Wireless Power Saving → `Max Performance` | Prevents Wi-Fi throttling on both plugged-in and battery power |
| **Wi-Fi NIC Driver** | `Packet Coalescing` → **Disabled** | Eliminates intentional packet batching delay |
| **Wi-Fi NIC Driver** | `RSCv4 / RSCv6` → **Disabled** | Reduces TCP coalescing micro-stutters on wireless links |
| **Wi-Fi NIC Driver** | `MIMO Power Save` → **No SMPS** | Keeps MIMO spatial streams awake without wake-up spikes |
| **Wi-Fi NIC Driver** | `Roaming Aggressiveness` → **Lowest** | Minimizes periodic off-channel background Wi-Fi scans |
| **Wi-Fi NIC Driver** | `Preferred Band` → **Prefer 5 GHz** | Avoids falling back to congested 2.4 GHz channels |
| **Wi-Fi NIC Driver** | `U-APSD / PowerSaveMode` → **Disabled / CAM** | Disables aggressive wireless radio sleep when supported |

> **What it NEVER touches:** VPNs, DNS settings, proxy/DPI tools, Windows Firewall rules, or unrelated system services.

---

## 🚀 Quick Start

1. **Download** `WiFi-Latency-Optimizer.bat` from the [**Latest Release**](https://github.com/EksiiDev/win-wifi-latency-optimizer/releases/latest).
2. *(Recommended on Windows)* If Windows shows a security warning for downloaded files:
   - Right-click `WiFi-Latency-Optimizer.bat` → **Properties** → check **Unblock** at the bottom → **OK**.
3. Connect to your **5 GHz** (or **6 GHz**) Wi-Fi router or mobile hotspot.
4. **Double-click** `WiFi-Latency-Optimizer.bat` *(or Right-click → **Run as administrator**)* and click **Yes** on the UAC prompt.
5. Choose **`[1]`** to apply optimizations, then choose **`[3]`** to run a live Ping & Jitter verification test.

> 💡 **Mobile Hotspot Tip:** Set your phone's hotspot AP Band to **5 GHz** (or **6 GHz**) and give it a **unique SSID** that doesn't collide with nearby public/dorm networks.

---

## 🖥️ Live Terminal Demo

<div align="center">
  <img src="assets/demo.gif" alt="Windows Wi-Fi & Hotspot Latency Optimizer Live Demo" width="820" />
</div>

### Interactive Menu

```text
==================================================================
   WINDOWS WI-FI & HOTSPOT LATENCY OPTIMIZER  v1.0.0  [EN]
==================================================================
  Wi-Fi Adapter : Intel(R) Wi-Fi 7 BE200 320MHz (Wi-Fi)
  Network       : My5GHotspot  |  Band: 5 GHz  |  Channel: 149
  Link / Signal : RX 866.7 Mbps / TX 866.7 Mbps  |  Metered: Fixed
  Backup        : Available (C:\Users\...\WiFiLatencyOptimizer_Backup.json)
==================================================================

  [1] Apply Wi-Fi & Hotspot Low-Latency Optimizations (Auto-Backup)
  [2] Revert All Settings to Original Backup / Defaults
  [3] Run Live Ping & Jitter Test (Gateway + 1.1.1.1 + 8.8.8.8)
  [4] Switch Language (Turkce'ye Gec)
  [0] Exit
```

---

## 🧩 Supported Wi-Fi Adapters

The script dynamically inspects `Get-NetAdapterAdvancedProperty` and validates each keyword against `ValidDisplayValues` / `ValidRegistryValues` before writing anything:

| Vendor | Examples | Status |
| :--- | :--- | :---: |
| **Intel** | AX200, AX201, AX210, AX211, BE200, AC-9560 | ✅ Full support |
| **Realtek** | RTL8852AE / BE / CE, RTL8822CE, RTL8821CE | ✅ Auto-matched safe subset |
| **MediaTek** | MT7921, MT7922, MT7925 (RZ608 / RZ616) | ✅ Auto-matched safe subset |
| **Qualcomm / Killer** | QCNCM865, FastConnect 6900 / 7800 | ✅ Auto-matched safe subset |

Unsupported properties on a given driver are cleanly skipped — no invalid registry values are ever forced.

> 💬 **Using a Realtek, MediaTek, or Qualcomm adapter?** Share your `Get-NetAdapterAdvancedProperty` output or before/after test results in [**GitHub Discussions**](https://github.com/EksiiDev/win-wifi-latency-optimizer/discussions) so we can expand vendor coverage in `v1.1`!

---

## 🛡️ Safety, Transparency, Backup & Revert

- **100% Plain-Text Open Source:** Zero obfuscation, zero external downloads, zero telemetry. You can read every single line directly in Notepad or on GitHub before running.
- **Integrity & VirusTotal Verification (`v1.0.0`):**
  - Published SHA-256 of `WiFi-Latency-Optimizer.bat`:
    ```text
    8322afcb889fb279214fed6afa7f847521d1ac44f6a5a44718009588f314b269
    ```
  - Verify locally before running:
    ```powershell
    (Get-FileHash .\WiFi-Latency-Optimizer.bat -Algorithm SHA256).Hash
    ```
  - Or inspect the file / hash directly on [**VirusTotal**](https://www.virustotal.com/gui/file/8322afcb889fb279214fed6afa7f847521d1ac44f6a5a44718009588f314b269).
- **Automatic Original Backup:** On the first run of `[1]`, all original settings are saved to `%USERPROFILE%\WiFiLatencyOptimizer_Backup.json`. Subsequent runs preserve that initial backup so it is never overwritten with modified values.
- **1-Click Full Revert:** Selecting **`[2]`** restores every modified Windows & Wi-Fi driver setting from backup (or safely resets only managed keys to Windows defaults if no backup file exists).

---

## 🛠️ Development & Releases

This repository uses **Conventional Commits**, [**git-cliff**](https://github.com/orhun/git-cliff), and **GitHub Actions**:

```powershell
# 1. Enable local Conventional Commits hook
powershell -ExecutionPolicy Bypass -File .\scripts\setup-hooks.ps1

# 2. Run local validation (UTF-8 no-BOM, strict CRLF, PowerShell AST, TR/EN smoke test)
powershell -ExecutionPolicy Bypass -File .\scripts\validate.ps1
```

Pushing a semantic version tag (e.g., `v1.0.0`) automatically runs validation, generates formatted release notes via `git-cliff`, computes SHA-256 checksums, and publishes the `.bat` + `.zip` assets on GitHub Releases. See [CONTRIBUTING.md](CONTRIBUTING.md) for details.

---

## 📄 License

Distributed under the **MIT License**. See [LICENSE](LICENSE) for full terms.

---

<div align="center">

**Did this tool stabilize your ping or eliminate hotspot lag?**
Consider leaving a **⭐ Star** on this repository so others dealing with Wi-Fi / hotspot jitter can find it!

</div>
