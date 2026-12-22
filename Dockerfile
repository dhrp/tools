# syntax=docker/dockerfile:1
# check=skip=SecretsUsedInArgOrEnv

FROM ubuntu:26.04 AS slim

# ENV TZ=Europe/Amsterdam
ENV TZ=Etc/UTC
ENV LANG=C.UTF-8

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y \
    apt-transport-https \
    wget \
    ca-certificates \
    curl \
    gnupg2 \
    lsb-release \
    inetutils-telnet \
    iputils-ping \
    netcat-openbsd \
    vim-tiny \
    iproute2

## New dig (w.o. perl)
RUN DEBIAN_FRONTEND=noninteractive apt-get install -y \
    knot-dnsutils \
    traceroute \
    mtr-tiny \
    net-tools \
    nmap \
    tcpdump \
    whois \
    webfs \
    iftop \
    && ln -s /usr/bin/kdig /usr/bin/dig


# A simple webserver
RUN printf "#!/bin/sh\nwebfsd -F -p 8000 -r /var/local/\n" >> /usr/local/bin/webserver && chmod +x /usr/local/bin/webserver

EXPOSE 8000

## Run
CMD ["sh", "-c", "echo 'starting webserver on port 8000' && webserver"]


FROM slim AS full

# Fail the build if any command in a pipe fails (e.g. curl ... | gpg --dearmor).
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# ENV TZ=Europe/Amsterdam
ENV TZ=Etc/UTC
ENV LANG=C.UTF-8

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y \
    bzip2 \
    screen \
    unzip \
    redis-tools \
    mariadb-client

## Postgres client (latest major from PGDG)
RUN curl -fsSL -o /usr/share/keyrings/postgresql.asc https://www.postgresql.org/media/keys/ACCC4CF8.asc \
    && gpg --dearmor -o /usr/share/keyrings/postgresql.gpg /usr/share/keyrings/postgresql.asc \
    && echo "deb [signed-by=/usr/share/keyrings/postgresql.gpg] https://apt.postgresql.org/pub/repos/apt/ $(lsb_release -cs)-pgdg main" > /etc/apt/sources.list.d/pgdg.list \
    && apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y postgresql-client-19

# Rclone (S3/MinIO/GCS/... client; replaces the archived MinIO `mc`)
# Ubuntu's rclone package is old, so install the official release for the
# target architecture, verified by checksum.
ARG TARGETARCH
ARG RCLONE_VERSION=v1.76.1
RUN case "${TARGETARCH}" in \
        amd64) RCLONE_SHA256=4518e2fe43af85d241153f03e85e0fc16f52d89c07425fc500cfa23b8b59d108 ;; \
        arm64) RCLONE_SHA256=9265560cfed1f2aad3f1db645cc807df1d635e7d0db276343f1f5d3dd94b9163 ;; \
        *) echo "unsupported TARGETARCH: ${TARGETARCH}" && exit 1 ;; \
    esac \
    && curl -fsSL -o /tmp/rclone.deb "https://downloads.rclone.org/${RCLONE_VERSION}/rclone-${RCLONE_VERSION}-linux-${TARGETARCH}.deb" \
    && echo "${RCLONE_SHA256}  /tmp/rclone.deb" | sha256sum -c - \
    && dpkg -i /tmp/rclone.deb \
    && rm /tmp/rclone.deb

# GCloud CLI (+ GKE auth plugin, required since kubectl client-go credential exec
# no longer ships built-in GCP auth as of kubectl v1.26+)
RUN echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | tee /etc/apt/sources.list.d/google-cloud-sdk.list \
    && curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg \
    && apt-get update -y && DEBIAN_FRONTEND=noninteractive apt-get install -y google-cloud-cli google-cloud-cli-gke-gcloud-auth-plugin

ENV USE_GKE_GCLOUD_AUTH_PLUGIN=True

## kubectl (latest stable minor from pkgs.k8s.io)
ARG KUBERNETES_MINOR=v1.38
RUN mkdir -p -m 755 /etc/apt/keyrings \
    && curl -fsSL https://pkgs.k8s.io/core:/stable:/${KUBERNETES_MINOR}/deb/Release.key | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${KUBERNETES_MINOR}/deb/ /" > /etc/apt/sources.list.d/kubernetes.list \
    && apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y kubectl
