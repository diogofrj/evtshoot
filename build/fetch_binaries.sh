#!/usr/bin/env bash
set -euo pipefail

get_latest_release() {
  # Resolves via the releases/latest redirect (github.com) rather than the
  # api.github.com JSON endpoint: the JSON endpoint is unauthenticated and
  # rate/bot-limited, which under repeated CI builds can silently return a
  # bogus/unrelated tag instead of an error. The redirect is far less flaky.
  local repo="$1" tag="" attempt
  for attempt in 1 2 3 4 5; do
    tag=$(curl --silent -o /dev/null -w '%{redirect_url}' "https://github.com/${repo}/releases/latest" | sed -E 's#.*/tag/##')
    if [[ "$tag" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+ ]]; then
      echo "$tag"
      return 0
    fi
    echo "get_latest_release(${repo}): unexpected tag '${tag}', retrying (${attempt}/5)..." >&2
    sleep 2
  done
  echo "get_latest_release(${repo}): failed to resolve a valid semver tag after 5 attempts" >&2
  exit 1
}


ARCH=$(uname -m)
case $ARCH in
    x86_64)
        ARCH=amd64
        ;;
    aarch64)
        ARCH=arm64
        ;;
esac

get_calicoctl() {
  VERSION=$(get_latest_release projectcalico/calico)
  LINK="https://github.com/projectcalico/calico/releases/download/${VERSION}/calicoctl-linux-${ARCH}"
  wget "$LINK" -O /tmp/calicoctl && chmod +x /tmp/calicoctl
}

get_grpcurl() {
  if [ "$ARCH" == "amd64" ]; then
    TERM_ARCH=x86_64
  else
    TERM_ARCH="$ARCH"
  fi
  VERSION=$(get_latest_release fullstorydev/grpcurl | sed -e 's/^v//')
  LINK="https://github.com/fullstorydev/grpcurl/releases/download/v${VERSION}/grpcurl_${VERSION}_linux_${TERM_ARCH}.tar.gz"
  wget "$LINK" -O /tmp/grpcurl.tar.gz  && \
  tar --no-same-owner -zxvf /tmp/grpcurl.tar.gz && \
  mv "grpcurl" /tmp/grpcurl && \
  chmod +x /tmp/grpcurl
  chown root:root /tmp/grpcurl
}

get_fortio() {
  if [ "$ARCH" == "amd64" ]; then
    TERM_ARCH=x86_64
  else
    TERM_ARCH="$ARCH"
  fi
  VERSION=$(get_latest_release fortio/fortio | sed -e 's/^v//')
  LINK="https://github.com/fortio/fortio/releases/download/v${VERSION}/fortio-linux_${ARCH}-${VERSION}.tgz"
  wget "$LINK" -O /tmp/fortio.tgz  && \
  tar -zxvf /tmp/fortio.tgz && \
  mv "usr/bin/fortio" /tmp/fortio && \
  chmod +x /tmp/fortio
}


get_sqlcmd() {
  if [ "$ARCH" == "amd64" ]; then
    SQLCMD_ARCH=amd64
  else
    SQLCMD_ARCH=arm64
  fi
  VERSION=$(get_latest_release microsoft/go-sqlcmd | sed -e 's/^v//')
  LINK="https://github.com/microsoft/go-sqlcmd/releases/download/v${VERSION}/sqlcmd-linux-${SQLCMD_ARCH}.tar.bz2"
  wget "$LINK" -O /tmp/sqlcmd.tar.bz2 && \
  tar -xjf /tmp/sqlcmd.tar.bz2 -C /tmp sqlcmd && \
  chmod +x /tmp/sqlcmd
}

get_trivy() {
  VERSION=$(get_latest_release aquasecurity/trivy | sed -e 's/^v//')
  if [ "$ARCH" == "amd64" ]; then
    TRIVY_ARCH=64bit
  else
    TRIVY_ARCH=ARM64
  fi
  BASE="https://github.com/aquasecurity/trivy/releases/download/v${VERSION}"
  ASSET="trivy_${VERSION}_Linux-${TRIVY_ARCH}.tar.gz"
  wget "${BASE}/${ASSET}" -O "/tmp/${ASSET}"
  wget "${BASE}/trivy_${VERSION}_checksums.txt" -O /tmp/trivy_checksums.txt
  grep " ${ASSET}\$" /tmp/trivy_checksums.txt | (cd /tmp && sha256sum -c -)
  tar -zxvf "/tmp/${ASSET}" -C /tmp trivy && \
  chmod +x /tmp/trivy
}

get_grype() {
  VERSION=$(get_latest_release anchore/grype | sed -e 's/^v//')
  BASE="https://github.com/anchore/grype/releases/download/v${VERSION}"
  ASSET="grype_${VERSION}_linux_${ARCH}.tar.gz"
  wget "${BASE}/${ASSET}" -O "/tmp/${ASSET}"
  wget "${BASE}/grype_${VERSION}_checksums.txt" -O /tmp/grype_checksums.txt
  grep " ${ASSET}\$" /tmp/grype_checksums.txt | (cd /tmp && sha256sum -c -)
  tar -zxvf "/tmp/${ASSET}" -C /tmp grype && \
  chmod +x /tmp/grype
}

get_vault() {
  VERSION=$(curl --silent https://api.releases.hashicorp.com/v1/releases/vault/latest | \
    sed -nE 's/.*"version":"([^"]+)".*/\1/p')
  BASE="https://releases.hashicorp.com/vault/${VERSION}"
  ASSET="vault_${VERSION}_linux_${ARCH}.zip"
  wget "${BASE}/${ASSET}" -O "/tmp/${ASSET}"
  wget "${BASE}/vault_${VERSION}_SHA256SUMS" -O /tmp/vault_SHA256SUMS
  grep " ${ASSET}\$" /tmp/vault_SHA256SUMS | (cd /tmp && sha256sum -c -)
  unzip -o "/tmp/${ASSET}" -d /tmp vault
  chmod +x /tmp/vault
}

get_calicoctl
get_grpcurl
get_fortio
get_sqlcmd
get_trivy
get_grype
get_vault

