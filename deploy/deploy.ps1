# Builds the images and deploys to Docker Desktop's Kubernetes. Safe to run again.
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot)

function Invoke-Checked([string]$Command) {
    & ([scriptblock]::Create($Command))
    if ($LASTEXITCODE -ne 0) { throw "failed: $Command" }
}

$context = 'docker-desktop'
$kubectl = "kubectl --context $context"

Invoke-Checked 'docker build -t dem-toolchain -f deploy/docker/toolchain.Dockerfile deploy/docker'
Invoke-Checked 'docker build --target api -t dem-api:local -f deploy/docker/app.Dockerfile .'
Invoke-Checked 'docker build --target web -t dem-web:local -f deploy/docker/app.Dockerfile .'

Invoke-Checked "$kubectl apply -f deploy/k8s/base/namespace.yaml"
# The database keeps its first password, so an existing Secret is never replaced.
if (-not (& kubectl --context $context -n dem get secret dem-db --ignore-not-found -o name)) {
    $bytes = New-Object byte[] 24
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $password = -join ($bytes | ForEach-Object { $_.ToString('x2') })
    Invoke-Checked "$kubectl -n dem create secret generic dem-db --from-literal=POSTGRES_PASSWORD=$password --from-literal='DATABASE_URL=postgres://dem:$password@postgres:5432/dem?sslmode=disable'"
}

Invoke-Checked "$kubectl -n dem delete job migrate --ignore-not-found"
Invoke-Checked "$kubectl apply -k deploy/k8s/local"
# The image tags do not change, so restart to pick up new builds.
Invoke-Checked "$kubectl -n dem rollout restart deployment/api deployment/web"
Invoke-Checked "$kubectl -n dem wait --for=condition=complete job/migrate --timeout=180s"
foreach ($workload in 'statefulset/postgres', 'deployment/traefik', 'deployment/web', 'deployment/api') {
    Invoke-Checked "$kubectl -n dem rollout status $workload --timeout=180s"
}
Write-Host 'Ready: http://localhost:8080'
