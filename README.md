# Daggerheart encounter manager

A web-based encounter manager written in [Blood](https://github.com/anomalyco/blood). The plan is in [plan/](plan/0_PlanOverview.md). So far a guest can build encounters (adversaries with per-encounter changes, loot, notes and a battle point budget), run them live, keep a party of hero sheets, and keep a library of adversaries, items and NPCs.

## Layout

| Path | Contents |
|---|---|
| `packages/domain` | Encounter, hero, stat block, item and NPC types; budget, overrides and validation shared by server and browser |
| `packages/api-contract` | Request and response types |
| `packages/server` | HTTP API, guest sessions, migration runner |
| `packages/srd-import` | Command that loads built-in adversaries |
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
.\deploy\import-srd.ps1   # optional: load built-in adversaries from seed-data/
```

The first build downloads packages and takes a few minutes. The script creates the database password in the `dem-db` Secret.

```powershell
kubectl -n dem logs deployment/api    # server log
kubectl delete namespace dem          # remove everything, including the database
```

## Built-in adversaries

The app runs without them. To add them, put `*.json` files in `seed-data/` and run `.\deploy\import-srd.ps1`. SRD content is licensed, so that folder is gitignored and left out of the images; see [the licensing limits](plan/0_PlanOverview.md#licensing-limits-on-srd-content). While any built-in entry exists, the About page shows the SRD attribution.

This invented creature shows the format:

```json
{
  "adversaries": [
    {
      "name": "Lantern Moth", "tier": 1, "kind": "Skulk",
      "description": "A dog-sized moth with a glowing abdomen.", "motives": "Lure, drain light, flee",
      "stat_difficulty": 11, "major_threshold": 5, "severe_threshold": 9, "hp": 4, "stress": 2,
      "attack_modifier": 1, "attack_name": "Proboscis", "attack_range": "Melee",
      "damage": "1d8+1", "damage_type": "Magic",
      "experiences": [{ "name": "Night flight", "bonus": 2 }],
      "features": [{ "name": "Glare", "kind": "Action", "fear_cost": 1, "text": "Those nearby are dazzled." }]
    }
  ]
}
```

- `kind`: `Bruiser`, `Horde`, `Leader`, `Minion`, `Ranged`, `Skulk`, `Social`, `Solo`, `Standard` or `Support`.
- `attack_range`: `Melee`, `VeryClose`, `Close`, `Far` or `VeryFar`. `damage_type`: `Physical` or `Magic`. Feature `kind`: `Action`, `Reaction` or `Passive`.
- Leave out thresholds an adversary does not have.
- Entries are matched by name, ignoring case: importing again updates them. Removing one from a file does not delete it.
- A file with an unknown key or an invalid value is refused as a whole.

The local setup uses plain HTTP and is not meant to be reachable from the internet; see [Deployment](plan/5_Deployment.md#before-exposing-it-to-the-internet).
