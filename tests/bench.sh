#!/bin/sh
set -eu

T=203.0.113.20

uname -r
wg --version
iperf3 --version | head -n 1

for ns in client-direct client-vpn; do
    for i in 1 2 3; do
        ip netns exec "$ns" iperf3 -c "$T" -t 10 -J |
            python3 -c 'import json, sys; print(round(json.load(sys.stdin)["end"]["sum_received"]["bits_per_second"] / 1e6))'
    done | xargs echo "$ns Mbit/s:"
    ip netns exec "$ns" ping -q -c 20 -i 0.2 "$T" | tail -n 1 | sed "s/^/$ns /"
done
