# syntax=docker/dockerfile:1
# Build from the repository root; deploy/deploy.ps1 does it. Targets: api, web.

FROM dem-toolchain AS sources
COPY workspace.blood package.lock ./
COPY packages/domain/package.blood packages/domain/
COPY packages/api-contract/package.blood packages/api-contract/
COPY packages/server/package.blood packages/server/
COPY packages/web/package.blood packages/web/
COPY packages/srd-import/package.blood packages/srd-import/
RUN blood pkg fetch
COPY packages packages

FROM sources AS api-build
RUN blood build server.main -o /out/server
RUN blood build srd_import.main -o /out/srd-import

FROM sources AS web-build
COPY web-host web-host
RUN sh web-host/build.sh /out/site

FROM debian:trixie-slim AS api
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*
COPY --from=api-build /out/server /out/srd-import /app/
COPY migrations /app/migrations
USER 10001
EXPOSE 8080
ENTRYPOINT ["/app/server"]

FROM nginxinc/nginx-unprivileged:stable-alpine AS web
COPY web-host/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=web-build /out/site /usr/share/nginx/html
EXPOSE 8080
