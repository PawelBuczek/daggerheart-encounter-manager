# Roadmap

Each phase ends with something that runs and is tested.

| Phase | Work | Done when |
|---|---|---|
| 0. Feasibility | Install Blood, create the workspace, run the [frontend spikes](4_Frontend.md#spikes-before-feature-work), check server + PostgreSQL | Spike results are written down and the frontend is confirmed |
| 1. Foundation | Server skeleton, migrations, guest sessions, web shell and bridge, containers, manifests | A guest saves a record in the local cluster and sees it after reload |
| 2. Library | Base adversaries, items, NPCs, search; SRD importer | A custom adversary can be created and found |
| 3. Heroes | Character sheets and party | A party can be entered and edited |
| 4. Encounters | Builder, overrides, loot, notes, challenge calculation | The budget matches hand-worked SRD examples |
| 5. Live run | Tracker for Fear, HP, stress, conditions | A full fight can be run and resumed after a reload |
| 6. Accounts and sharing | Providers, email and password, guest data move, publishing, admin | The same data appears on two devices; cross-user tests pass |
| 7. Campaign map | Nodes, links, drag and drop | A prepared campaign can be laid out and reopened |
| 8. Media | Uploads, portraits, sounds, campaign background maps | An adversary window shows a portrait and plays a roar |
| 9. Hardening | Backups, limits, accessibility, security review | The checklist in [Deployment](5_Deployment.md#before-exposing-it-to-the-internet) is reviewed |

**First usable version: the end of phase 5** (preparation and live tracking, guest only, single device).

Phase 0 comes first because its result can change the frontend work in every later phase.

## Testing

- `domain`: unit and property tests, especially the challenge calculation and override merging.
- `server`: tests with replaced services, plus a few against real PostgreSQL.
- `web`: tests of `on` for state changes; manual checks in the browser.

## Later ideas

Environments, adversary evolutions and pools with tracker support, player view for invited players, Daggerheart dice roller, export and import.
