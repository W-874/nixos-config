#!/usr/bin/env bash
set -eu
export PATH="$PWD:$PATH"
cat >mock <<'MOCK'
#!/usr/bin/env bash
set -eu
case ${0##*/}:$1 in
  systemctl:*) [[ $scenario != inactive ]] ;;
  tailscale:status)
    state=Running online=true tag=computer
    case $scenario in
      logout) state=NeedsLogin ;;
      offline) online=false ;;
      phone) tag=other ;;
    esac
    echo '{"BackendState":"'"$state"'","Self":{"HostName":"a","TailscaleIPs":["100.80.0.1"]},
      "Peer":{"b":{"DNSName":"b.example.","Online":'"$online"',"Tags":["tag:'"$tag"'"],"TailscaleIPs":["100.80.0.2"]}}}'
    ;;
  tailscale:debug) echo '{}' ;;
  tailscale:ping) echo 'pong via DERP(test)'; exit 1 ;;
  nc:-n) [[ $* == "-n -s 100.80.0.1 100.80.0.2 22" ]] && echo stream ;;
  ip:*)
    dev=tailscale0 src=100.80.0.1
    [[ $scenario != tun ]] || dev=mihomo
    [[ $scenario != source ]] || src=192.0.2.1
    echo '[{"dev":"'"$dev"'","prefsrc":"'"$src"'"}]' ;;
  ssh-add:*) echo '256 fingerprint PRIVATE_COMMENT' ;;
  ssh-keyscan:*) [[ $scenario != closed ]] && echo "host ssh-ed25519 response" ;;
  *) exit 2 ;;
esac
MOCK
sed -i "1c#!$BASH" mock
chmod +x mock
for bin in nc systemctl tailscale ip ssh-add ssh-keyscan; do ln -s mock "$bin"; done
export scenario=ok
bash "$1" >local
grep -q fingerprint local
if grep -q PRIVATE_COMMENT local; then exit 1; fi
bash "$1" b >result
grep -q DERP result
grep -q 'SSH responds' result
[[ $(bash "$1" --connect b 22) == stream ]]
for scenario in inactive logout offline phone tun source closed; do
  if bash "$1" b >result 2>&1; then echo "unexpected success: $scenario"; exit 1; fi
  case $scenario in
    inactive) grep -q inactive result ;;
    logout) grep -q 'not logged' result ;;
    offline) grep -q offline result ;;
    phone) grep -q untagged result ;;
    tun) grep -q 'wrong interface' result ;;
    source) grep -q 'wrong source' result ;;
    closed) grep -q 'no SSH' result ;;
  esac
done
