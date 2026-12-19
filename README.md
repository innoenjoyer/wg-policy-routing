# WireGuard + Policy Routing

A Linux gateway that sends client traffic either through a WireGuard tunnel or directly to the uplink, based on the source subnet and on a packet mark. If the tunnel goes down, protected traffic is blocked instead of leaking to the uplink.

The gateway runs on the host. The clients, the VPN exit and the "internet" are network namespaces created by `lab/lab.sh`.

```mermaid
flowchart LR
    vpn["client-vpn<br>10.10.10.10"] --> gw["gateway<br>198.51.100.2"]
    direct["client-direct<br>10.10.20.10"] --> gw
    gw -- wan0 --> isp["isp 198.51.100.1<br>web 203.0.113.20"]
    exit["exit<br>198.51.100.10"] -- wan0 --> isp
    gw -. wg0 .-> exit
```

| Traffic | Rule | Table | Path |
|---|---|---|---|
| WireGuard UDP (fwmark 0xca6c) | 100 | main | uplink |
| connected subnets | 150 | main | direct |
| fwmark 0x1 (client-direct, TCP 8443) | 200 | 100 | wg0 |
| from 10.10.10.0/24 | 300 | 100 | wg0 |
| from 10.10.20.0/24 | 400 | 200 | uplink |

Table 100 has a `blackhole default metric 1000` route, and nftables drops protected traffic that leaves through any interface other than wg0.

## Requirements

```
sudo apt install wireguard-tools nftables iperf3 tcpdump curl python3 make
```

## Usage

```
sudo make install
sudo make up
sudo make status
sudo make test
sudo make bench
sudo make down
```

The web server in the isp namespace returns the source IP it sees: `198.51.100.2` means direct, `198.51.100.10` means through the VPN.

```
sudo ip netns exec client-vpn curl http://203.0.113.20:8080
```
