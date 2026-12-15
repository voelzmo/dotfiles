#!/usr/bin/env bash
# Run by sudo when the container starts (postStartCommand in devcontainer.json). Allows outbound traffic only to the
# hosts in /etc/claude-sandbox/allowed-domains on port 443, and to the gateway port on host.docker.internal, the Mac.
# Their addresses are pinned in /etc/hosts, then DNS is blocked: queries for made-up names could carry data out, too.
# Re-running it gives the same result. It fails if the checks at the end don't pass, and claude-sandbox then stops.

set -euo pipefail

conf=/etc/claude-sandbox
gateway_port="$(<"${conf}/gateway-port")"
mapfile -t domains < <(grep -vE '^[[:space:]]*(#|$)' "${conf}/allowed-domains")

# reset, so that DNS works for the lookups below
iptables -P OUTPUT ACCEPT
iptables -F OUTPUT
ipset destroy allowed 2>/dev/null || true
ipset create allowed hash:ip

pinned=""
for d in "${domains[@]}"; do
  ips="$(dig +short A "${d}" | grep -E '^[0-9.]+$' || true)"
  if [[ -z "${ips}" ]]; then
    echo "init-firewall: can't resolve ${d}, it stays blocked" >&2
    continue
  fi
  for ip in ${ips}; do
    ipset add -exist allowed "${ip}"
    pinned+="${ip} ${d}"$'\n'
  done
done
if [[ -n "${gateway_port}" ]]; then
  # colima, Docker Desktop and OrbStack resolve this name to the Mac, or a runtime puts it into /etc/hosts
  gateway_ip="$(getent ahostsv4 host.docker.internal | awk 'NR == 1 { print $1 }')"
  if [[ -z "${gateway_ip}" ]]; then
    echo "init-firewall: FAILED: can't resolve host.docker.internal for the gateway" >&2
    exit 1
  fi
  pinned+="${gateway_ip} host.docker.internal"$'\n'
fi
# /etc/hosts is bind-mounted by docker: rewrite it in place, keep its own entries
hosts="$(sed '/^# claude-sandbox begin/,/^# claude-sandbox end/d' /etc/hosts)"
printf '%s\n# claude-sandbox begin\n%s# claude-sandbox end\n' "${hosts}" "${pinned}" > /etc/hosts

iptables -A OUTPUT -p udp --dport 53 -j REJECT
iptables -A OUTPUT -p tcp --dport 53 -j REJECT
iptables -A OUTPUT -o lo -j ACCEPT
iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
if [[ -n "${gateway_port}" ]]; then
  iptables -A OUTPUT -d "${gateway_ip}" -p tcp --dport "${gateway_port}" -j ACCEPT
fi
iptables -A OUTPUT -p tcp --dport 443 -m set --match-set allowed dst -j ACCEPT
# reject instead of drop: blocked requests fail right away instead of running into timeouts
iptables -A OUTPUT -p tcp -j REJECT --reject-with tcp-reset
iptables -A OUTPUT -j REJECT --reject-with icmp-admin-prohibited
iptables -P OUTPUT DROP
if ip6tables -L OUTPUT >/dev/null 2>&1; then
  ip6tables -F OUTPUT
  ip6tables -A OUTPUT -o lo -j ACCEPT
  ip6tables -P OUTPUT DROP
fi

fail() { echo "init-firewall: FAILED: $*" >&2; exit 1; }
curl -s --max-time 5 -o /dev/null https://example.com && fail "example.com is reachable"
curl -s --max-time 5 -o /dev/null https://1.1.1.1 && fail "1.1.1.1 is reachable"
dig +short +time=2 +tries=1 example.com >/dev/null 2>&1 && fail "DNS isn't blocked"
curl -s --max-time 10 -o /dev/null https://proxy.golang.org || fail "proxy.golang.org isn't reachable"
if [[ -n "${gateway_port}" ]]; then
  curl -s --max-time 5 -o /dev/null "http://host.docker.internal:${gateway_port}/" ||
    fail "the gateway on host.docker.internal:${gateway_port} isn't reachable"
fi
echo "init-firewall: active, $(ipset list allowed | grep -cE '^[0-9]') addresses allowed"
