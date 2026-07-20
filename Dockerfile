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

# ENV TZ=Europe/Amsterdam
ENV TZ=Etc/UTC
ENV LANG=C.UTF-8

RUN DEBIAN_FRONTEND=noninteractive apt-get install -y \
    bzip2 \
    screen \
    unzip \
    redis-tools \
    mariadb-client

## Postgres client
RUN curl --fail -o /usr/share/keyrings/postgresql.asc https://www.postgresql.org/media/keys/ACCC4CF8.asc \
    && gpg --dearmor -o /usr/share/keyrings/postgresql.gpg /usr/share/keyrings/postgresql.asc \
    && sh -c 'echo "deb [signed-by=/usr/share/keyrings/postgresql.gpg] http://apt.postgresql.org/pub/repos/apt/ `lsb_release -cs`-pgdg main" >> /etc/apt/sources.list.d/pgdg.list' \
    && apt-get update && apt-get install -y postgresql-client-18

# Minio S3 Client
RUN wget --quiet -O /usr/local/sbin/mc https://dl.min.io/client/mc/release/linux-amd64/mc && chmod +x /usr/local/sbin/mc

# GCloud CLI (+ GKE auth plugin, required since kubectl client-go credential exec
# no longer ships built-in GCP auth as of kubectl v1.26+)
RUN echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | tee -a /etc/apt/sources.list.d/google-cloud-sdk.list \
    && curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg \
    && apt-get update -y && apt-get install google-cloud-cli google-cloud-cli-gke-gcloud-auth-plugin -y

ENV USE_GKE_GCLOUD_AUTH_PLUGIN=True


# Rclone
# RUN curl https://rclone.org/install.sh | sudo bash

RUN echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.36/deb/ /' | tee /etc/apt/sources.list.d/kubernetes.list \
    && curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.36/deb/Release.key | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg \
    && apt-get install -y kubectl