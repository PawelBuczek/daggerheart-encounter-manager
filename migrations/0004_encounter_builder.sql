-- The encounter builder. `name` and `notes` stay as columns; the rest of
-- `domain.EncounterData` is in `plan`, where every field has a default.
ALTER TABLE encounter ADD COLUMN plan JSONB NOT NULL DEFAULT '{}';

-- A deleted adversary that an encounter still uses is only hidden.
ALTER TABLE library_entry ADD COLUMN hidden BOOLEAN NOT NULL DEFAULT false;
