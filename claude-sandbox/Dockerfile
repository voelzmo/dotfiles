# Image for claude-sandbox, see README. Rebuild with 'claude-sandbox --rebuild' to update Claude Code.
FROM node:lts-bookworm-slim AS node

# Go lives in /usr/local/go, GOPATH is /go. GOTOOLCHAIN=auto (the default) fetches the version a go.mod asks for
# from proxy.golang.org, so this tag doesn't need to track Gardener's Go version.
FROM golang:bookworm

COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

RUN apt-get update \
 && apt-get install -y --no-install-recommends dnsutils ipset iptables jq less make ripgrep sudo unzip \
 && rm -rf /var/lib/apt/lists/*

ARG CLAUDE_CODE_VERSION=latest
RUN npm install -g @anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}
# the global npm directory is root's: update by rebuilding the image instead
ENV DISABLE_AUTOUPDATER=1
# telemetry endpoints accept uploads from anyone, so they aren't allowed by the firewall
ENV CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1

# the firewall's config. Root's, like the script: the user can re-run the script, but not change what it allows.
COPY allowed-domains /etc/claude-sandbox/allowed-domains
# both set by claude-sandbox from ANTHROPIC_BASE_URL: the port of a gateway on the Mac, or the hosts of the API
ARG GATEWAY_PORT=""
ARG EXTRA_DOMAINS=""
RUN echo "${GATEWAY_PORT}" > /etc/claude-sandbox/gateway-port \
 && for d in ${EXTRA_DOMAINS}; do echo "$d" >> /etc/claude-sandbox/allowed-domains; done
COPY --chmod=0755 init-firewall.sh /usr/local/bin/init-firewall.sh
COPY --chmod=0440 sudoers-firewall /etc/sudoers.d/firewall

# the directories of the named volumes: a fresh volume takes over their owner
RUN useradd -m -s /bin/bash dev \
 && mkdir -p /home/dev/.claude /home/dev/.cache \
 && chown -R dev:dev /home/dev /go
USER dev
