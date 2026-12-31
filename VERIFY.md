# Things to verify

Open http://localhost:8080 (run `.\deploy\deploy.ps1` first if it is down).

## By hand

- [ ] **Party:** add two or three heroes, reload, edit one.
- [ ] **Encounter:** add adversaries and loot, save, reload. New encounters take the party's size and tier.
- [ ] **Overrides:** change one stat for an encounter, then edit that adversary in the library. Only the changed stat should stay as you set it.
- [ ] **Delete in use:** delete an adversary that an encounter uses. It leaves the library but stays in the encounter.
- [ ] **Run:** start a run, mark HP and stress, add Fear and conditions, undo, reload, resume.
- [ ] **Lost connection:** stop the API (`kubectl -n dem scale deployment/api --replicas=0`), make a change in a run, start it again (`--replicas=1`), press "Retry saving".
- [ ] **Tablet:** try the Encounters and Run screens on a real tablet or a narrow window.

## Against the SRD

- [ ] Budget: 3 x heroes + 2, the adjustments and the type costs match the book.
- [ ] Minions: the same kind listed twice counts as one group; an incomplete group costs a point.
- [ ] Party tier from level (1, 2-4, 5-7, 8-10). With mixed levels the highest counts.
- [ ] Run rules: Fear stops at 12 and starts at 0, Hope stops at 6, marking the last HP defeats an adversary.

## Decisions to confirm

- [ ] One party (all your heroes), no named parties.
- [ ] NPCs cannot be added to encounters.
- [ ] Loot and encounter notes are not shown in a run.

## Automated checks

```powershell
docker compose -f deploy/compose.yaml run --rm toolchain sh -c 'blood check && blood test --all-reaching && blood lint'
.\deploy\smoke.ps1
```
