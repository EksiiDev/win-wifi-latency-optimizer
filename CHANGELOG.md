# Changelog

All notable changes to **win-wifi-latency-optimizer** are documented in this file.
This project adheres to [Conventional Commits](https://www.conventionalcommits.org/) and [Semantic Versioning](https://semver.org/).

## [1.0.1] - 2026-12-13

### 🐛 Bug Fixes
- **(ping)** Filter out unspecified `0.0.0.0` / `::` VPN, WARP, WireGuard, and PPPoE tunnel routes during default gateway detection
- **(ping)** Prefer the active physical Wi-Fi adapter's IPv4 default gateway and fall back cleanly to external targets (`1.1.1.1` / `8.8.8.8`) when no local gateway IP is available
- **(ping)** Guard custom ping targets and individual `SendPingAsync` calls against invalid addresses so option `[3]` never throws

## [1.0.0] - 2026-12-12

### ✨ Features
- Add single-file portable Windows 10/11 Wi-Fi & Hotspot latency optimizer (`WiFi-Latency-Optimizer.bat`)
- Auto-detect Windows UI language (`TR` / `EN`) with live in-menu language toggle
- Cross-vendor Wi-Fi adapter optimization (Intel, Realtek, MediaTek, Qualcomm) with dynamic registry value validation
- Automatic original-settings JSON backup (`%USERPROFILE%\WiFiLatencyOptimizer_Backup.json`) and 1-click safe revert
- Built-in simultaneous 20-packet Ping & Jitter benchmark (Gateway + Cloudflare `1.1.1.1` + Google `8.8.8.8` + optional custom target)

### ⚙️ CI & Build
- Add `.gitattributes` enforcing strict Windows `CRLF` on `.bat` / `.ps1` files
- Add `cliff.toml` (`orhun/git-cliff`), local `.githooks/commit-msg` validator, and GitHub Actions CI + Release workflows

### 📚 Documentation
- Add bilingual `README.md` (English) and `README.tr.md` (Turkish), MIT `LICENSE`, `CONTRIBUTING.md`, and GitHub Issue/PR templates
