# Architecture

## Components

```mermaid
flowchart LR
    B[Browser: Blood WASM + JS bridge] --> I[Ingress]
    I -->|/| W[web: static files]
    I -->|/api, /auth| A[api: Blood server]
    A --> P[(PostgreSQL)]
    A --> F[(Upload volume)]
    A --> O[Login providers]
    A --> M[Mail server]
```

One origin serves both the frontend and the API, so no CORS setup is needed.

## Workspace layout

```text
workspace.blood          toolchain: "0.0.28"
packages/
  domain/                types, encounter math, validation (no I/O)
  api-contract/          request and response types, @derive(std.Json)
  server/                HTTP, database, auth, files
  web/                   UI state, views, WASM exports
  srd-import/            command-line importer
web-host/                JavaScript bridge, index.html
migrations/
deploy/                  Dockerfiles and k8s manifests
seed-data/               gitignored
```

`domain` and `api-contract` are compiled into both the server and the browser. The difficulty calculation is written once, so the UI can update it while you edit and the server can compute the stored value.

## Principles

- The server is the source of truth. The browser holds only view state and unsent edits.
- Every row has an owner. Guests are users too, so there is one permission model.
- Outside services (database, clock, files, mail, login providers) are Blood services declared with `needs`, so tests can replace them.
