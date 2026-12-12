# Activates local Git hooks (Conventional Commits validator)
git config core.hooksPath .githooks
Write-Host "[OK] Git hooks enabled (core.hooksPath = .githooks)." -ForegroundColor Green
Write-Host "Commits will now be validated against Conventional Commits before push." -ForegroundColor Gray
