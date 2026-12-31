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

## Phase 1 notes

Done on 31 December 2026. A guest saves an encounter (name and notes) in Docker Desktop's Kubernetes and sees it after reload.

- Ingress is Traefik, because ingress-nginx is retired.
- The guest creation limit is global (60 a minute), not per client address. Revisit before any internet exposure.
- Guests are not yet deleted after inactivity. Notes are a single-line field. There are no deep links or back-button handling.
- Not tried: a real tablet, iOS Safari, Firefox, a screen reader.
- Blood has no file embedding, so migrations are read from `migrations/` at run time.
- `ui` text placed directly in a scroll container was clipped instead of wrapped on narrow screens.
- `sql.migrate` runs each migration in a transaction, so a failed one can be fixed and applied again.

Phase 0 comes first because its result can change the frontend work in every later phase.

## Phase 2 notes

Done on 31 December 2026. A guest creates an adversary, item or NPC and finds it by name; adversaries also filter by tier and type.

- The importer is ready, but no SRD data exists yet. Transcribing it from the PDF and checking it is still to be done; see [SRD import](3_BackendAndAuth.md#srd-import).
- Deleting removes the entry. Once encounters use adversaries (phase 4), deleting one in use must hide it instead.
- Text fields are still single-line, including descriptions and feature text.
- A search returns at most 200 entries and does not page.
- `ui.web` draws each text node on one line and `v.grid` collapsed to nothing, so the web package wraps text itself and lays out buttons in rows.
- Not tried: a real tablet, iOS Safari, Firefox, a screen reader.

## Phase 3 notes

Done on 31 December 2026. A guest enters heroes, edits them and finds them again after a reload. The guest's heroes are their party; there are no separate named parties.

- Class features, domain cards, inventory, gold and conditions are free text, without rules automation. Inventory does not link to library items.
- The sheet holds the number of HP and stress slots. Marking them belongs to the live run (phase 5).
- Portraits come with uploads in phase 8.
- Once live runs use heroes (phase 5), deleting one in use must hide it instead.
- Text fields are still single-line.

## Phase 4 notes

Done on 31 December 2026. A guest builds an encounter from library adversaries, changes their stats for that encounter only, adds loot and notes, and sees the battle point budget update while editing.

- The budget examples in [budget_tests.blood](../packages/domain/budget_tests.blood) were worked by hand from the rules as recorded in [Data model](2_DataModel.md#difficulty). They have not been compared again with the SRD pages.
- The budget, spent points and challenge are calculated on every read, not stored, so editing a base adversary needs no recalculation.
- The party's tier follows its highest level.
- A deleted adversary that an encounter uses is hidden. Removing it from the encounter later does not purge it, and it still counts toward the library limit.
- Deleted items leave encounters.
- NPCs cannot be added to an encounter.
- A long encounter is one long page, and text fields are still single-line.

## Phase 5 notes

Done on 31 December 2026. A guest starts a run from a saved encounter, tracks Fear, HP, stress, armor, Hope, conditions, spotlight and defeat, and resumes it after a reload. This is the first usable version.

- A run copies the stat blocks and the party when it starts, so later edits and deletions do not change it. Heroes and encounters therefore need no soft delete for runs.
- Every change is saved at once. A failed save keeps the change on screen with a retry button; it is lost if the page is closed first.
- Undo goes back up to 50 changes and is forgotten on reload.
- Items carried by adversaries, loot and encounter notes are not copied into the run.
- Attack and features show only for the combatant with the spotlight.
- A run holds at most 100 combatants, and a user at most 50 runs.
- Not tried: a full-length fight at a table, a real tablet, or a narrow screen.

## Testing

- `domain`: unit and property tests, especially the challenge calculation and override merging.
- `server`: tests with replaced services, plus a few against real PostgreSQL.
- `web`: tests of `on` for state changes; manual checks in the browser.

## Later ideas

Environments, adversary evolutions and pools with tracker support, player view for invited players, Daggerheart dice roller, export and import.
