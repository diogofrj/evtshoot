#!/usr/bin/env bash
set -euo pipefail

# Builds ctop and termshark from source with the current Go toolchain and
# patched golang.org/x/* (and google.golang.org/protobuf) dependencies.
#
# Why: upstream stopped cutting releases for these tools years ago, so their
# prebuilt GitHub release binaries are compiled with an old Go toolchain and
# pin long-vulnerable transitive deps (stdlib CVEs baked into the binary,
# plus outdated golang.org/x/crypto, x/net, x/sys, x/text). Rebuilding from
# the same release tag with a current toolchain + bumped x/* deps fixes
# those without touching application code. Deeper deps (github.com/docker/docker,
# github.com/opencontainers/runc for ctop; gcla/gowid, spf13/viper etc for
# termshark) are intentionally NOT bumped here — newer majors renamed/moved
# packages ctop's and termshark's own code imports directly, so bumping them
# requires patching vendored application code, not just go.mod. See README
# "Trivy / Grype" section for the resulting accepted-risk CVEs.

get_latest_release() {
  # See build/fetch_binaries.sh's get_latest_release for why this uses the
  # releases/latest redirect instead of the api.github.com JSON endpoint.
  local repo="$1" tag="" attempt
  for attempt in 1 2 3 4 5; do
    tag=$(curl --silent -o /dev/null -w '%{redirect_url}' "https://github.com/${repo}/releases/latest" | sed -E 's#.*/tag/##')
    if [[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+ ]]; then
      echo "$tag"
      return 0
    fi
    echo "get_latest_release(${repo}): unexpected tag '${tag}', retrying (${attempt}/5)..." >&2
    sleep 2
  done
  echo "get_latest_release(${repo}): failed to resolve a valid semver tag after 5 attempts" >&2
  exit 1
}

build_ctop() {
  VERSION=$(get_latest_release bcicen/ctop)
  git clone --depth 1 --branch "$VERSION" https://github.com/bcicen/ctop.git /build/ctop
  cd /build/ctop
  go get golang.org/x/net@latest golang.org/x/crypto@latest golang.org/x/sys@latest \
    golang.org/x/text@latest google.golang.org/protobuf@latest
  go mod tidy
  CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/ctop .
  cd /
  rm -rf /build/ctop
}

build_termshark() {
  VERSION=$(get_latest_release gcla/termshark)
  git clone --depth 1 --branch "$VERSION" https://github.com/gcla/termshark.git /build/termshark
  cd /build/termshark
  go get golang.org/x/net@latest golang.org/x/crypto@latest golang.org/x/sys@latest \
    golang.org/x/text@latest golang.org/x/term@latest
  go mod tidy
  CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/termshark ./cmd/termshark
  cd /
  rm -rf /build/termshark
}

mkdir -p /out
build_ctop
build_termshark
