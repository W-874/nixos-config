#!/usr/bin/env bash
set -euo pipefail
fail() { echo "$*" >&2; exit 1; }

connect=false
if [[ ${1-} == --connect && $# == 3 && $3 == 22 ]]; then
  connect=true
  set -- "$2"
fi
[[ $# == 0 || ( $# == 1 && $1 =~ ^[a-zA-Z0-9][a-zA-Z0-9-]*$ ) ]] ||
  fail "usage: tailnet-doctor [host]"
# Check DNS even when a control-plane timeout prevents the first login.
dns_result=0
if ! $connect && [[ -x /etc/sparkle-tailnet-dns ]]; then
  /etc/sparkle-tailnet-dns doctor || dns_result=$?
fi
systemctl is-active --quiet tailscaled || fail "tailscaled inactive"
status=$(tailscale status --json 2>/dev/null) || fail "status unavailable"
jq -e '.BackendState == "Running"' <<<"$status" >/dev/null || fail "not logged in or stopped"

if ! $connect; then
  jq -r '"Running: \(.Self.HostName) \(.Self.TailscaleIPs | join(" ")) DNS=\(.Self.DNSName) MagicDNS=\(.CurrentTailnet.MagicDNSEnabled)"' <<<"$status"
  ssh-add -l 2>/dev/null | awk '{print "agent:", $2}' || echo "agent empty or unavailable"
  if prefs=$(tailscale debug prefs 2>/dev/null); then
    jq -e '(.CorpDNS or .RouteAll or .RunSSH or (.AdvertiseRoutes | length > 0) or (.ExitNodeID | length > 0)) | not' <<<"$prefs" >/dev/null ||
      fail "unexpected DNS, routes, exit node or Tailscale SSH"
  else
    echo "preferences unavailable"
  fi
  [[ $# == 1 ]] || exit "$dns_result"
fi

# Use the control-plane DNS label, never a local DNS or Fake-IP fallback.
peer=$(jq -ce --arg name "$1" '
  [.Peer[]? | select(((.DNSName // "") | split(".")[0]) == ($name | ascii_downcase))
    | select((.Tags // []) | index("tag:computer"))]
  | select(length == 1) | .[0]' <<<"$status") || fail "unknown, ambiguous or untagged peer"
jq -e '.Online' <<<"$peer" >/dev/null || fail "peer offline"
dst=$(jq -er 'first(.TailscaleIPs[] | select(contains(":") | not))' <<<"$peer") || fail "no peer IPv4"
route=$(ip -j route get "$dst" ipproto tcp dport 22) || fail "no route"
if ! $connect; then
  jq -r --arg dst "$dst" '"\($dst) via \(.[0].dev) src \(.[0].prefsrc)"' <<<"$route"
fi
jq -e '.[0].dev == "tailscale0"' <<<"$route" >/dev/null || fail "wrong interface (Mihomo?)"
src=$(jq -er '.[0].prefsrc' <<<"$route") || fail "missing source"
jq -e --arg src "$src" '.Self.TailscaleIPs | index($src)' <<<"$status" >/dev/null || fail "wrong source"

if $connect; then
  exec nc -n -s "$src" "$dst" 22
fi
ping=$(tailscale ping --c=3 --timeout=3s "$dst" 2>&1) || true
awk '/ via / { path = /via DERP/ ? "DERP" : "non-DERP (normally direct)" }
     END { print path ? path : "path unknown" }' <<<"$ping"
ssh-keyscan -T 5 -t ed25519,rsa,ecdsa "$dst" 2>/dev/null | grep -E '^[^ ]+ (ssh-|ecdsa-)' >/dev/null ||
  fail "no SSH host key on TCP 22"
echo "SSH responds (identity and login unverified)"
exit "$dns_result"
