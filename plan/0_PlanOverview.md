# Plan overview

A web-based encounter manager for Daggerheart, written in [Blood](https://github.com/anomalyco/blood). It is also a test of the language.

## Files

1. [Architecture](1_Architecture.md)
2. [Data model](2_DataModel.md)
3. [Backend and authentication](3_BackendAndAuth.md)
4. [Frontend](4_Frontend.md)
5. [Deployment](5_Deployment.md)
6. [Roadmap](6_Roadmap.md)

## Decisions

| Topic | Decision |
|---|---|
| Language | Blood `0.0.28`, backend and frontend |
| Frontend | Blood compiled to WASM (`ui.web`), in its own container |
| Database | PostgreSQL |
| Deployment | Local Kubernetes cluster |
| Logged-out users | Data is stored on the server under an anonymous guest cookie |
| First version | Encounter preparation and live tracking |
| Editing a `BaseAdversary` | Encounters follow it, except for fields overridden in the encounter |
| Logins | Google, Discord, Facebook, Twitch, email and password |
| Heroes | Full character sheet |
| Sharing | Private data, plus publishing adversaries and campaigns to others |
| Built-in adversaries | Imported from the Daggerheart SRD 2.0, subject to the licensing limits below |

## Licensing limits on SRD content

This is a reading of the [Darrington Press Community Gaming License 2.0](https://darringtonpress.com/license/), not legal advice.

- Private, non-commercial play with friends or a gaming group does not count as "Sharing" (section 1.8).
- Sharing is allowed only in the listed formats (sections 1.9 and 2.1): print, live streams and video, podcasts, and approved virtual tabletops. Video games and other software are not on the list.
- So a **private local deployment** with imported SRD data is fine. A **public deployment or public repository** that contains SRD content needs written permission from Darrington Press.

What the plan does about it:

- SRD data lives in `seed-data/`, which is gitignored. Only the importer is committed.
- The app runs without any seed data.
- The attribution notice from section 4 is shown on an "About" page whenever SRD data is loaded.
- Before any public deployment: get permission, or ship without SRD data. Public sharing of homebrew built on SRD rules needs the same check.
- "Daggerheart" is a trademark. A public product should not use it in its title.

## Main risks

| Risk | Impact | Response |
|---|---|---|
| `ui.web` is young: no networking, no tested drag-and-drop | The frontend may not be feasible as planned | Spikes in phase 0, before any feature work |
| Blood is pre-alpha with no backward compatibility | Upgrades can break the build | Pin `0.0.28`, upgrade on purpose with `blood rewrite` |
| A runtime trap exits the whole server process | In-flight requests are lost | Kubernetes restarts the pod; validate input; no `[i]` indexing on user data |
| Blood's Windows support is experimental | Local build problems | Build in Linux containers or WSL2 |
| Crypto, TLS and JWT packages are unaudited | Security | AWS-LC backends; no internet exposure before a security review |

## Open points

These do not block phase 0.

- **Fallback if a browser spike fails.** Proposal: stay on Blood for the backend and use TypeScript for the frontend. You chose all-Blood, so this would be your call at that point.
- **Publishing and live linking.** The plan copies another user's published content into your library, so their later edits cannot change your encounters.
- **Real email delivery.** Local testing uses a fake mail server. A real provider is needed only for a public deployment.
