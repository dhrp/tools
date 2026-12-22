# DHRP/TOOLS

This is a handy set of tools, packaged in a Docker container, mostly for checking
network connections, connecting to a database, making backups and so forth.

Currently contains:

## Database-clients:
* pgsql
* mongo
* redis

## General tools
* dig (kdig) (smaller, newer than perl based version)
* curl
* wget

## File tools
* AWScli
* RClone (rsync for cloud services; S3, MinIO, GCS, ...)

## Other
* Webfsd (simple webserver)
* Vim
* Unzip




## Building & publishing (GitHub Actions)

`.github/workflows/docker.yml` builds both Dockerfile targets for `linux/amd64` and `linux/arm64`:

| Target | Tags                                 |
|--------|--------------------------------------|
| `slim` | `dhrp/tools:slim`                    |
| `full` | `dhrp/tools:latest`, `dhrp/tools:full` |

* Pull requests: build only, nothing is pushed.
* Pushes to `master`, manual runs (*Actions → docker → Run workflow*) and a weekly
  scheduled run (Monday 04:00 UTC, without cache so packages stay fresh): build and push to Docker Hub.

The workflow needs two repository secrets (*Settings → Secrets and variables → Actions*):

* `DOCKERHUB_USERNAME`: the Docker Hub account that can push to `dhrp/tools`.
* `DOCKERHUB_TOKEN`: a Docker Hub personal access token with *Read & Write* scope.

The `Makefile` / `justfile` targets still work for local builds.
