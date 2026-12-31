# Backend and authentication

## Packages

| Need | Blood package |
|---|---|
| HTTP server and outbound calls | `http` |
| Database, migrations | `sql`, `sql.pg` |
| Password hashing, TLS | `crypto.awslc`, `tls.awslc` |
| File type detection | `std.mime` |

Run `blood pkg search` before writing any helper.

## API

REST with JSON under `/api`: `library/{adversaries,items,npcs}`, `heroes`, `encounters`, `runs`, `campaigns`, `files`. Types come from `api-contract` and `domain`. Updates carry a version number, so two devices cannot silently overwrite each other.

## Guests and accounts

- The first write by a visitor without a session creates a guest user and an `HttpOnly` session cookie.
- On first login or sign-up, the guest's data moves to the account. If the account already has data, both are kept.
- Guests cannot publish. They have storage quotas and are deleted after a long period of inactivity (proposal: 90 days), with a warning in the UI that clearing cookies loses access.

## Login providers

| Provider | Method | Note |
|---|---|---|
| Google | OpenID Connect | |
| Twitch | OpenID Connect | |
| Discord | OAuth 2.0 and user info call | |
| Facebook | OAuth 2.0 and Graph API call | Live mode needs HTTPS, a public privacy policy and possibly app review |
| Email and password | Argon2id | Needs email verification and reset |

- Authorization code flow with `state`, and PKCE where supported.
- Server-side sessions in the database. No JWTs are issued to the browser.
- Accounts are linked only by a logged-in user. Matching email addresses alone never merge accounts.
- Blood has no OAuth package, so this flow is ours to write and test carefully.
- I found no mail package either. Phase 6 includes a small SMTP client, tested against Mailpit in the cluster.

## Permissions

- Roles: `user` and `admin`. Admins manage built-in content and can unpublish.
- Visibility: `private`, `unlisted` (anyone with the link) or `public`.
- Every query filters by owner or visibility in one shared module, with tests for cross-user access.
- Using someone else's published content copies it into your library and records the source.

## Files

- Upload as a raw request body (the `http` package has no multipart support). Raise the default 1 MiB limit per route.
- Allow PNG, JPEG, WebP, MP3 and OGG. Check the content itself, not the file name. No SVG.
- Proposed limits: 5 MiB per image or sound, 20 MiB per map, plus a quota per user.
- Stored on a volume behind a `FileStore` service, so object storage can replace it later.
- Served only after a permission check, with `X-Content-Type-Options: nosniff`.

## Security baseline

CSRF protection on writes, `SameSite` cookies, rate limits on login and guest creation, parameterized SQL through `sql"..."`, and secrets only from Kubernetes Secrets.

## SRD import

`srd-import` reads files from `seed-data/` and creates read-only built-in adversaries. Running it twice updates rather than duplicates. Producing those files from the SRD PDF is a task of its own, and each entry needs checking by eye.
