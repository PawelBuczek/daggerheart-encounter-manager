FROM debian:trixie-slim

ARG BLOOD_VERSION=0.0.28
ARG BLOOD_SHA256=6722f48ec0407017595c0539682077132385607710f1657e3766884a6483365b

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git clang lld libc6-dev nodejs postgresql-client \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL -o /tmp/blood.tar.gz \
        "https://github.com/anomalyco/blood/releases/download/v${BLOOD_VERSION}/blood-${BLOOD_VERSION}-linux-x86_64.tar.gz" \
    && echo "${BLOOD_SHA256}  /tmp/blood.tar.gz" | sha256sum -c - \
    && mkdir -p /opt/blood \
    && tar -xzf /tmp/blood.tar.gz -C /opt/blood \
    && rm /tmp/blood.tar.gz

ENV PATH=/opt/blood:$PATH
WORKDIR /work
