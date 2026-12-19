#!/bin/sh
set -eu

HERE=$(dirname "$(readlink -f "$0")")

del_rules() {
    for pref in 100 150 200 300 400; do
        ip rule del pref "$pref" 2>/dev/null || true
    done
}

up() {
    nft -f "$HERE/gateway.nft"
    ip route replace blackhole default metric 1000 table 100
    ip route replace default dev wg0 table 100 2>/dev/null || true
    ip route replace default via 198.51.100.1 table 200
    del_rules
    ip rule add pref 100 fwmark 0xca6c lookup main
    ip rule add pref 150 lookup main suppress_prefixlength 0
    ip rule add pref 200 fwmark 0x1 lookup 100
    ip rule add pref 300 from 10.10.10.0/24 lookup 100
    ip rule add pref 400 from 10.10.20.0/24 lookup 200
}

down() {
    del_rules
    ip route flush table 100 2>/dev/null || true
    ip route flush table 200 2>/dev/null || true
    nft destroy table inet wgpolicy
}

case "${1:-}" in
    up) up ;;
    down) down ;;
    *) echo "usage: $0 up|down" >&2; exit 1 ;;
esac
