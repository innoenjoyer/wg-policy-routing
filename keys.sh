#!/bin/sh
set -eu
umask 077
cd /etc/wireguard

[ -f gw.key ] || wg genkey > gw.key
[ -f exit.key ] || wg genkey > exit.key
[ -f psk ] || wg genpsk > psk

cat > wg0.conf <<EOF
[Interface]
Address = 10.200.0.2/24
PrivateKey = $(cat gw.key)
FwMark = 0xca6c
Table = off
PostUp = ip route replace default dev %i table 100

[Peer]
PublicKey = $(wg pubkey < exit.key)
PresharedKey = $(cat psk)
Endpoint = 198.51.100.10:51820
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
EOF

cat > wgexit.conf <<EOF
[Interface]
Address = 10.200.0.1/24
ListenPort = 51820
PrivateKey = $(cat exit.key)
PostUp = nft -f /opt/wg-policy/lab/exit.nft

[Peer]
PublicKey = $(wg pubkey < gw.key)
PresharedKey = $(cat psk)
AllowedIPs = 10.200.0.2/32, 10.10.10.0/24, 10.10.20.0/24
EOF
