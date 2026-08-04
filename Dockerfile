FROM debian:stable-slim as fetcher
COPY build/fetch_binaries.sh /tmp/fetch_binaries.sh

RUN apt-get update && apt-get install -y \
  bzip2 \
  curl \
  unzip \
  wget

RUN /tmp/fetch_binaries.sh

# ctop and termshark upstream have no recent releases, so their prebuilt
# GitHub release binaries carry old-Go-toolchain stdlib CVEs plus outdated
# golang.org/x/* deps. Rebuild them from the same release tag with a current
# Go toolchain and patched golang.org/x/* deps instead of using the prebuilt
# binary. See build/build_go_tools.sh for details and the accepted-risk deps
# that are intentionally NOT bumped (would require patching vendored code).
FROM golang:1.25-alpine AS gobuilder
RUN apk add --no-cache git curl bash
COPY build/build_go_tools.sh /tmp/build_go_tools.sh
RUN /tmp/build_go_tools.sh

FROM alpine:3.22.0

RUN set -ex \
    && echo "http://dl-cdn.alpinelinux.org/alpine/edge/main" >> /etc/apk/repositories \
    && echo "http://dl-cdn.alpinelinux.org/alpine/edge/testing" >> /etc/apk/repositories \
    && echo "http://dl-cdn.alpinelinux.org/alpine/edge/community" >> /etc/apk/repositories \
    && apk update \
    && apk upgrade \
    && apk add --no-cache \
    apache2-utils \
    bash \
    bind-tools \
    bird \
    bridge-utils \
    busybox-extras \
    conntrack-tools \
    curl \
    dhcping \
    drill \
    ethtool \
    file\
    fping \
    iftop \
    iperf \
    iperf3 \
    iproute2 \
    ipset \
    iptables \
    iptraf-ng \
    iputils \
    ipvsadm \
    httpie \
    jq \
    libc6-compat \
    liboping \
    ltrace \
    mtr \
    net-snmp-tools \
    netcat-openbsd \
    nftables \
    ngrep \
    nmap \
    nmap-nping \
    nmap-scripts \
    openssl \
    postgresql-client \
    py3-pip \
    py3-setuptools \
    redis \
    scapy \
    socat \
    speedtest-cli \
    openssh \
    oh-my-zsh \
    strace \
    tcpdump \
    tcptraceroute \
    trippy \
    tshark \
    util-linux \
    vim \
    git \
    zsh \
    websocat \
    swaks \
    perl-crypt-ssleay \
    perl-net-ssleay \
    kcat

# Installing ctop - top-like container monitor (built from source, see gobuilder stage)
COPY --from=gobuilder /out/ctop /usr/local/bin/ctop

# Installing calicoctl
COPY --from=fetcher /tmp/calicoctl /usr/local/bin/calicoctl

# Installing termshark (built from source, see gobuilder stage)
COPY --from=gobuilder /out/termshark /usr/local/bin/termshark

# Installing grpcurl
COPY --from=fetcher /tmp/grpcurl /usr/local/bin/grpcurl

# Installing fortio
COPY --from=fetcher /tmp/fortio /usr/local/bin/fortio

# Installing sqlcmd (go-sqlcmd) - SQL Server / Azure SQL / RDS SQL Server troubleshooting
COPY --from=fetcher /tmp/sqlcmd /usr/local/bin/sqlcmd

# Installing trivy - container/filesystem vulnerability scanner
COPY --from=fetcher /tmp/trivy /usr/local/bin/trivy

# Installing grype - container/filesystem vulnerability scanner
COPY --from=fetcher /tmp/grype /usr/local/bin/grype

# Installing vault - HashiCorp Vault CLI
COPY --from=fetcher /tmp/vault /usr/local/bin/vault

# Setting User and Home
USER root
WORKDIR /root
ENV HOSTNAME evtshoot

# ZSH Themes
RUN curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh | sh
RUN git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions
RUN git clone --depth=1 https://github.com/romkatv/powerlevel10k.git ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k
COPY zshrc .zshrc
COPY motd motd

# Fix permissions for OpenShift and tshark
RUN chmod -R g=u /root
RUN chown root:root /usr/bin/dumpcap

# Running ZSH
CMD ["zsh"]
