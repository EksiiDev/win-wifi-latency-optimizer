# Contributing to `win-wifi-latency-optimizer`

Thanks for helping improve this project!

## Commit Message Standard (Conventional Commits)

This repository uses [Conventional Commits](https://www.conventionalcommits.org/) so [`git-cliff`](https://github.com/orhun/git-cliff) can automatically generate clean changelogs and GitHub Releases.

Enable the local commit validator hook once after cloning:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\setup-hooks.ps1
```

### Commit Format

```text
<type>(optional scope): <short imperative summary>
```

| Type | When to use |
| :--- | :--- |
| `feat` | New user-facing feature |
| `fix` | Bug fix |
| `perf` | Latency / performance improvement |
| `docs` | Documentation (`README.md`, `README.tr.md`, comments) |
| `refactor` | Code restructure with no behavior change |
| `ci` | GitHub Actions, `cliff.toml`, or hook changes |
| `chore` | Maintenance tasks |

Examples:
- `feat(wifi): add 6 GHz preferred band auto-selection`
- `fix(launcher): preserve quotes in paths containing parentheses`
- `docs: update Realtek adapter compatibility notes`

## Line Endings & Validation

Windows `.bat` files **must** use **CRLF (`\r\n`)** line endings and **UTF-8 without BOM** (`.gitattributes` enforces this automatically).

Before opening a Pull Request, run the full local validation suite:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\validate.ps1
```

## Cutting a New Release

1. Update `$Script:Version` inside `WiFi-Latency-Optimizer.bat` and commit with `chore(release): bump version to X.Y.Z`.
2. Tag and push:
   ```bash
   git tag -a vX.Y.Z -m "Release vX.Y.Z"
   git push origin main --tags
   ```
3. GitHub Actions (`release.yml`) will validate the `.bat`, generate release notes via `git-cliff`, compute SHA-256 checksums, and publish the GitHub Release automatically.
