-- Live runs. A run holds copies of everything it needs, so it has no link to its encounter.
CREATE TABLE run (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NOT NULL REFERENCES app_user (id) ON DELETE CASCADE,
    data JSONB NOT NULL,
    version BIGINT NOT NULL DEFAULT 1,
    started_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    ended_at TIMESTAMPTZ
);
CREATE INDEX run_owner ON run (owner_id, started_at DESC);
