# Daggerheart encounter manager

A web-based encounter manager written in [Blood](https://github.com/anomalyco/blood). The plan is in [plan/](plan/0_PlanOverview.md). So far a guest can create, edit and reopen encounters (name and notes).

## Layout

| Path | Contents |
|---|---|
| `packages/domain` | Validation shared by server and browser |
| `packages/api-contract` | Request and response types |
| `packages/server` | HTTP API, guest sessions, migration runner |
| `packages/web` | UI, compiled to WASM |
| `web-host/` | JavaScript bridge, page, nginx config |
| `migrations/` | SQL, named `NNNN_description.sql`; never edit one that has been applied |
| `deploy/` | Images, Kubernetes manifests, scripts |

When adding a migration, also raise `SCHEMA_VERSION` in `packages/server/app.blood`.

## Requirements

Docker Desktop with Kubernetes enabled (Kubeadm). Nothing else is installed on Windows.

## Check and test

```powershell
docker compose -f deploy/compose.yaml run --rm toolchain sh -c 'blood check && blood test --all-reaching && blood lint'
```

## Run in the local cluster

```powershell
.\deploy\deploy.ps1   # build, migrate, deploy: http://localhost:8080
.\deploy\smoke.ps1    # end-to-end checks; creates two throwaway guests
```

The first build downloads packages and takes a few minutes. The script creates the database password in the `dem-db` Secret.

```powershell
kubectl -n dem logs deployment/api    # server log
kubectl delete namespace dem          # remove everything, including the database
```

The local setup uses plain HTTP and is not meant to be reachable from the internet; see [Deployment](plan/5_Deployment.md#before-exposing-it-to-the-internet).
