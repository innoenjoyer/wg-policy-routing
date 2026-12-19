#!/bin/sh
set -eu

lan() {
    ip netns add "$1"
    ip link add "$2" type veth peer name eth0 netns "$1"
    ip addr add "$3.1/24" dev "$2"
    ip link set "$2" up
    ip -n "$1" link set lo up
    ip -n "$1" addr add "$3.10/24" dev eth0
    ip -n "$1" link set eth0 up
    ip -n "$1" route add default via "$3.1"
}

wan() {
    ip netns add "$1"
    ip link add "wan-$1" type veth peer name eth0 netns "$1"
    ip link set "wan-$1" master wan0 up
    ip -n "$1" link set lo up
    ip -n "$1" addr add "198.51.100.$2/24" dev eth0
    ip -n "$1" link set eth0 up
}

up() {
    ip link add wan0 type bridge
    ip addr add 198.51.100.2/24 dev wan0
    ip link set wan0 up
    lan client-vpn lan-vpn 10.10.10
    lan client-direct lan-direct 10.10.20
    wan isp 1
    ip -n isp addr add 203.0.113.20/32 dev lo
    ip netns exec isp iperf3 -s -D
    wan exit 10
    ip -n exit route add default via 198.51.100.1
    ip netns exec exit sysctl -qw net.ipv4.ip_forward=1
    ip netns exec exit wg-quick up /etc/wireguard/wgexit.conf
}

down() {
    for ns in client-vpn client-direct isp exit; do
        ip netns pids "$ns" 2>/dev/null | xargs -r kill
        ip netns del "$ns" 2>/dev/null || true
    done
    ip link del wan0 2>/dev/null || true
}

case "${1:-}" in
    up) down; up ;;
    down) down ;;
    *) echo "usage: $0 up|down" >&2; exit 1 ;;
esac
