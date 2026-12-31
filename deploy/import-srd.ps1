# Imports the adversary files in seed-data/ into the deployed database. Safe to run again.
# The files hold licensed content: keep them out of the repository and the images.
param([string]$Directory = (Join-Path (Split-Path $PSScriptRoot) 'seed-data'))
$ErrorActionPreference = 'Stop'

$files = @(Get-ChildItem -Path $Directory -Filter *.json -File -ErrorAction SilentlyContinue)
if (-not $files) { throw "no *.json files in $Directory" }
foreach ($file in $files) {
    Write-Host "importing $($file.Name)"
    # cmd redirects the bytes unchanged; a PowerShell pipe would re-encode them.
    & $env:ComSpec /c "kubectl --context docker-desktop -n dem exec -i deployment/api -- /app/srd-import - < `"$($file.FullName)`""
    if ($LASTEXITCODE -ne 0) { throw "import of $($file.Name) failed" }
}
