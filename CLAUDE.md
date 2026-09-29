# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

`evtshoot` is a Docker/Kubernetes network + database troubleshooting swiss-army container. It's a fork of [nicolaka/netshoot](https://github.com/nicolaka/netshoot) (Apache-2.0), rebranded and extended by dfsrj with database/messaging clients (kcat, redis-cli, psql, sqlcmd) for debugging Kafka, Redis, PostgreSQL, and SQL Server/Azure SQL/RDS from the same container used for k8s/Docker network troubleshooting.

There is no application source code here — the entire repo builds a single Docker image. Changes are almost always: adding/removing a tool from the `Dockerfile`, updating the fetch-binaries build stage, or touching the release/publish tooling.

## Build & release commands

```bash
make build-x86              # local build, linux/amd64
make build-arm64             # local build, linux/arm64
make build-all                # buildx multi-arch build, push=false (verify multi-platform builds)
make push-dockerhub          # buildx multi-arch build + push to Docker Hub (dfsrj/evtshoot)
make push-acr-sinqia         # push to sinqia.azurecr.io/infra/container/evtshoot (needs `az acr login --name sinqia` first)
make push-acr-crtooling      # push to crtoolingdhp.azurecr.io/infra/container/evtshoot (needs `az acr login --name crtoolingdhp` first)
make push-all-registries     # multi-arch build + push to all 3 registries at once
```

Manual verification after a build:
```bash
docker run --rm dfsrj/evtshoot:test sh -c "redis-cli --version && psql --version && sqlcmd -? && kcat -V"
```

Multi-arch pushes require a `docker-container` buildx builder (the default `docker` driver builder can't push multi-platform manifests directly):
```bash
docker buildx create --name evtshoot-builder --driver docker-container --use
```

`release.sh` automates version bumps: updates `VERSION` in the Makefile, commits, tags (`vX.Y.Z`), and pushes — which triggers the CI release workflow. Use `--dry-run` to preview.

## CI/CD

- `.github/workflows/test-pr-buildx.yml`: on every PR to `master`, does a multi-arch buildx build with `push=false` — sanity check only, no publish.
- `.github/workflows/release-buildx.yml`: on `v*` tag push, builds multi-arch and pushes to Docker Hub (`dfsrj/evtshoot`) and GHCR (`ghcr.io/dfsrj/evtshoot`) using `DOCKER_USER`/`DOCKER_PASSWORD` and `GHCR_USER`/`GHCR_TOKEN` repo secrets.
- **ACR pushes (sinqia.azurecr.io, crtoolingdhp.azurecr.io) are NOT automated in CI yet** — done manually via `az acr login` + the `make push-acr-*` targets, since there's no service principal/runner wired up. This is intentional for now; automating it is deferred until the repo moves to the Evertec org with a dedicated runner.

## Image architecture (Dockerfile)

Two-stage build:
1. **`fetcher` stage** (`debian:stable-slim`): runs `build/fetch_binaries.sh`, which downloads prebuilt binaries from GitHub releases for tools with no suitable Alpine package (ctop, calicoctl, termshark, grpcurl, fortio, sqlcmd/go-sqlcmd). Each tool has a `get_<name>()` function following the same pattern: resolve latest release via GitHub API, download the correct arch asset, extract to `/tmp/<name>`. When adding a new fetched binary, add a new `get_*` function here and call it at the bottom of the script, then `COPY --from=fetcher /tmp/<name> /usr/local/bin/<name>` in the final stage.
2. **Final stage** (`alpine:3.22.0` + edge repos enabled): installs everything else via `apk add`, sets up oh-my-zsh/powerlevel10k, copies `zshrc`/`motd`.

Most tools should be added as Alpine packages in the single `apk add` block if a package exists; only fall back to the fetcher pattern (or building from source) when Alpine doesn't ship it.

## README maintenance

`README.md` is Portuguese-only (the English version was intentionally removed — don't recreate a separate `README-pt-br.md`/`README.md` split). It contains a categorized Markdown table of every included tool (Banco de Dados/Mensageria, Rede/DNS, Rede/HTTP, Rede/Performance, Rede/Configuração, Rede/Diagnóstico, Kubernetes/Container, Utilitários, Shell). **Whenever a tool is added to or removed from the Dockerfile, update this table too** — it has drifted out of sync with the actual package list before.

Note: the `kubectl-netshoot` plugin referenced in the README is a real third-party project (github.com/nilic/kubectl-netshoot) — it is NOT part of this rebrand and its name/URL/command (`kubectl netshoot ...`) must stay as `netshoot`, not be renamed to `evtshoot`.

## Registries / naming

- Docker Hub: `dfsrj/evtshoot`
- GHCR: `ghcr.io/dfsrj/evtshoot`
- ACR SINQIA: `sinqia.azurecr.io/infra/container/evtshoot`
- ACR crtoolingdhp: `crtoolingdhp.azurecr.io/infra/container/evtshoot`

All on Azure subscription DHP for the ACRs.

## Git remotes

`origin` (`diogofrj/evtshoot`) is the working repo; `upstream` (`nicolaka/netshoot`) is the original project this was forked from — kept for pulling upstream updates, not for pushing.

The default SSH identity on this machine resolves to a different GitHub account (`diogo-fernandes_sinqia`) than the one with push access to `origin` (`diogofrj`). If `git push` over SSH fails with a permission error, push over HTTPS instead (`gh` is authenticated as `diogofrj` and sets up the credential helper): temporarily `git remote set-url origin https://github.com/diogofrj/evtshoot.git`, push, then restore the SSH URL.
