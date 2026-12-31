-- Adversaries, items and NPCs. Entries without an owner are built in and read-only.
CREATE TABLE library_entry (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID REFERENCES app_user (id) ON DELETE CASCADE,
    section TEXT NOT NULL CHECK (section IN ('adversaries', 'items', 'npcs')),
    source_key TEXT,
    name TEXT NOT NULL,
    category TEXT NOT NULL,
    tier SMALLINT NOT NULL,
    data JSONB NOT NULL,
    version BIGINT NOT NULL DEFAULT 1,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK ((owner_id IS NULL) = (source_key IS NOT NULL)),
    UNIQUE (section, source_key)
);
CREATE INDEX library_entry_owner ON library_entry (owner_id, section);
