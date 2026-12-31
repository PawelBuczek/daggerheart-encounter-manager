# Deployment

## Containers

| Name | Kind | Notes |
|---|---|---|
| `web` | Deployment | Static server with the WASM module and JavaScript; serves `.wasm` as `application/wasm` |
| `api` | Deployment | Blood binary; needs CA certificates to call login providers |
| `postgres` | StatefulSet | With a persistent volume |
| `migrate` | Job | Applies database migrations before the API rolls out |
| `mailpit` | Deployment | Local only, catches outgoing mail |

Images are multi-stage builds. The build stage is Linux with Clang 16+, `wasm-ld` and Blood `0.0.28`, verified by checksum.

## Kubernetes

- Target: Docker Desktop (Kubeadm), with Traefik as the ingress controller, on `http://localhost:8080`.
- Plain manifests with Kustomize overlays (`local` now, others later).
- One `api` replica while uploads are on a single-node volume.
- Readiness and liveness endpoints, resource limits, non-root containers.
- Secrets for database and provider credentials. Only example files are committed.
- Backups: a `pg_dump` CronJob plus a copy of the upload volume.

## Development setup

- Blood is not installed on Windows. It runs in the toolchain container (`deploy/docker/toolchain.Dockerfile`).
- Docker and `kubectl` are present.
- Daily loop: `blood check`, `blood test`, run the API against a local PostgreSQL. Use the cluster for integration.

## Login setup

Each provider needs a developer app with a `localhost` callback URL. You have to create these, because they are tied to your accounts. Facebook may need HTTPS or development mode.

## Before exposing it to the internet

HTTPS, a security review of the login and upload code, a privacy policy, real email delivery, and the SRD licensing decision.
