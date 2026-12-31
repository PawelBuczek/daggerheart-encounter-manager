This is a Blood workspace (`workspace.blood` lists member packages).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).

## Before writing Blood

Read [.agents/skills/blood/SKILL.md](.agents/skills/blood/SKILL.md). Blood is pre-alpha and changes without backward compatibility, so trust the skill and `blood guide` over memory of other languages.

## Project rules

- Daggerheart encounter manager: Blood backend, Blood (WASM) frontend, PostgreSQL, deployed to Kubernetes. The plan is in [plan/0_PlanOverview.md](plan/0_PlanOverview.md).
- The code is at phase 0: [spikes/](spikes) is throwaway, see [plan/7_Phase0Results.md](plan/7_Phase0Results.md). Blood `0.0.28` is pinned in `workspace.blood`.
- Blood is not installed on Windows. Run it in the container: `docker compose -f spikes/compose.yaml run --rm toolchain sh -c 'blood check && blood test --all-reaching'`.
- Use `crypto.awslc` and `tls.awslc` in running programs; `*.Unaudited` backends are for tests only.
- Do not commit Daggerheart SRD content (adversary data, rules text). See the licensing section of the plan overview.
