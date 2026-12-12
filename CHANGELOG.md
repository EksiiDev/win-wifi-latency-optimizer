# Changelog

All notable changes to **win-wifi-latency-optimizer** are documented in this file.
This project adheres to [Conventional Commits](https://www.conventionalcommits.org/) and [Semantic Versioning](https://semver.org/).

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
