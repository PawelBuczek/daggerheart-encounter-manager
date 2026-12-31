# Data model

## Adversaries without inheritance

Blood has structs, enums and traits, but no inheritance. The planned `AbstractAdversary` parent becomes a shared `StatBlock` struct.

```blood
pub struct BaseAdversary { id: std.Uuid, owner: std.Uuid, visibility: Visibility, stats: StatBlock }

pub struct EncounterAdversary {
    id: std.Uuid,
    encounter: std.Uuid,
    base: std.Uuid,
    quantity: u32,
    overrides: StatBlockPatch,
    notes: str,
}
```

`StatBlockPatch` has the same fields as `StatBlock`, each optional. The values used in play are the base stats with the patch applied.

`StatBlock` fields: name, tier (1-4), type (Minion, Social, Support, Horde, Ranged, Skulk, Standard, Leader, Bruiser, Solo), description, motives and tactics, `stat_difficulty`, major and severe thresholds, HP, stress, attack modifier, standard attack (name, range, damage dice, damage type), experiences, and features (name, action/reaction/passive, Fear cost, text).

Consequences of "follow the base":

- Deleting a base adversary that is in use only hides it (soft delete).
- The UI marks overridden fields and offers "reset to base".
- Starting a live run freezes the stats, so editing a base never changes a fight in progress.

## Library storage

Adversaries, items and NPCs share the `library_entry` table: owner (empty for built-ins), section, name, category, tier, version and the typed data as JSON. `visibility` is added with publishing in phase 6.

## Entities

| Entity | Main contents |
|---|---|
| `User` | kind (guest, registered), role (user, admin), display name |
| `Identity` | user, provider, provider user id |
| `PasswordCredential` | user, email, Argon2id hash, verified time |
| `Session` | user, token hash, expiry |
| `BaseAdversary` | owner (empty for built-ins), visibility, source, `StatBlock` |
| `EncounterAdversary` | see above; also a list of items |
| `Hero` | full sheet, see below |
| `Npc` | name, description, motivation, notes, optional stat block, items |
| `Item` | name, kind (weapon, armor, consumable, loot), description, rules text, value |
| `Encounter` | name, description, notes, party size, party tier, difficulty fields, adversaries, loot |
| `EncounterRun` | encounter, started and ended time, Fear, combatants |
| `Combatant` | run, frozen stats or hero link, HP and stress marked, conditions, defeated |
| `Campaign` | name, description, visibility |
| `CampaignNode` | campaign, encounter, x, y |
| `CampaignLink` | from node, to node, direction (one way, both, none), label, description |
| `FileAsset` | owner, kind (image, sound, map), content type, size, checksum |

An encounter can appear on several campaign maps, which is why `CampaignNode` is separate from `Encounter`.

## Hero sheet

Name, portrait, class, subclass, ancestry, community, level, six traits, proficiency, evasion, HP, stress, Hope, armor, damage thresholds, experiences, domain cards, weapons, inventory, gold, conditions and notes. Domain cards and class features are free text at first, without rules automation.

Heroes have their own `hero` table and are private to their owner. A user's heroes are their party.

## Difficulty

Daggerheart already uses "Difficulty" for an adversary's target number, so the code names them apart: `stat_difficulty` on a stat block and `challenge` on an encounter.

Rules from the SRD 2.0, "Building Balanced Encounters":

```text
budget = 3 * PCs + 2, plus adjustments
```

| Adjustment | Points | Applied |
|---|---|---|
| Easier or shorter fight | -1 | chosen by user |
| 2 or more Solos | -2 | automatic |
| +1d4 (or +2) damage for all adversaries | -2 | chosen by user |
| An adversary from a lower tier | +1 | automatic |
| No Bruisers, Hordes, Leaders or Solos | +1 | automatic |
| Harder or longer fight | +2 | chosen by user |

| Adversary type | Cost |
|---|---|
| Minions (per group the size of the party) | 1 |
| Social, Support | 1 |
| Horde, Ranged, Skulk, Standard | 2 |
| Leader | 3 |
| Bruiser | 4 |
| Solo | 5 |

Our choice for an incomplete Minion group: it costs a full point (round up).

The encounter stores the game master's choices: party size and tier, the chosen adjustments and an optional `challenge_override`. `budget`, `spent` and `challenge` (under, balanced or over budget) are calculated from these and the current base adversaries whenever the encounter is read or edited.
