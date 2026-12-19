#!/bin/sh

T=203.0.113.20
PCAP=/tmp/wg-test.pcap
rc=0

probe() {
    ip netns exec "$1" curl -s -m 3 "http://$T:$2" || echo blocked
}

check() {
    if [ "$2" = "$3" ]; then
        echo "PASS $1"
    else
        echo "FAIL $1: expected $3, got $2"
        rc=1
    fi
}

capture() {
    rm -f "$PCAP"
    tcpdump -Z root -ni "$1" -U -w "$PCAP" "$2" 2>/dev/null &
    cap=$!
    sleep 1
}

captured() {
    sleep 1
    kill "$cap" 2>/dev/null || { echo error; return; }
    wait "$cap"
    tcpdump -r "$PCAP" "$1" 2>/dev/null | wc -l | tr -d ' '
}

echo '== tunnel up'
check client-vpn "$(probe client-vpn 8080)" 198.51.100.10
check client-direct "$(probe client-direct 8080)" 198.51.100.2
check client-direct:8443 "$(probe client-direct 8443)" 198.51.100.10

echo '== wg0 down'
systemctl stop wg-quick@wg0
capture any "tcp and dst host $T"
check client-vpn "$(probe client-vpn 8080)" blocked
check client-direct:8443 "$(probe client-direct 8443)" blocked
check leaked-packets "$(captured outbound)" 0
check client-direct "$(probe client-direct 8080)" 198.51.100.2

echo '== wg0 down, blackhole removed'
ip route del blackhole default table 100
capture any "tcp and dst host $T"
check client-vpn "$(probe client-vpn 8080)" blocked
check client-direct:8443 "$(probe client-direct 8443)" blocked
check leaked-packets "$(captured outbound)" 0
ip route replace blackhole default metric 1000 table 100

echo '== exit unreachable'
systemctl start wg-quick@wg0
ip link set wan-exit down
capture wan0 "tcp and host $T"
check client-vpn "$(probe client-vpn 8080)" blocked
check client-direct:8443 "$(probe client-direct 8443)" blocked
check leaked-packets "$(captured tcp)" 0
ip link set wan-exit up

echo '== recovered'
check client-vpn "$(probe client-vpn 8080)" 198.51.100.10

exit "$rc"
