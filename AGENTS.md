This is a Blood workspace (`workspace.blood` lists member packages).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).

## Before writing Blood

Read [.agents/skills/blood/SKILL.md](.agents/skills/blood/SKILL.md). Blood is pre-alpha and changes without backward compatibility, so trust the skill and `blood guide` over memory of other languages.

## Project rules

- Daggerheart encounter manager: Blood backend, Blood (WASM) frontend, PostgreSQL, deployed to Kubernetes. The plan is in [plan/0_PlanOverview.md](plan/0_PlanOverview.md).
- The code is at phase 5 (guest sessions, the encounter builder and live run, the party of heroes, and the adversary, item and NPC library): see [README.md](README.md) and [plan/6_Roadmap.md](plan/6_Roadmap.md). Blood `0.0.28` is pinned in `workspace.blood`.
- Blood is not installed on Windows. Run it in the container: `docker compose -f deploy/compose.yaml run --rm toolchain sh -c 'blood check && blood test --all-reaching'`.
- Deploy and verify with `deploy/deploy.ps1`, then `deploy/smoke.ps1`.
- Use `crypto.awslc` and `tls.awslc` in running programs; `*.Unaudited` backends are for tests only.
- Do not commit Daggerheart SRD content (adversary data, rules text). See the licensing section of the plan overview.
