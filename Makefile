PREFIX = /opt/wg-policy

.PHONY: install up down status test bench

install:
	install -d $(PREFIX)
	cp -r gateway lab $(PREFIX)/
	install -m 644 systemd/*.service /etc/systemd/system/
	install -m 644 gateway/sysctl.conf /etc/sysctl.d/90-wg-policy.conf
	sysctl -q -p /etc/sysctl.d/90-wg-policy.conf
	./keys.sh
	systemctl daemon-reload
	systemctl enable wg-lab.service wg-policy.service wg-quick@wg0.service

up:
	systemctl start wg-lab.service wg-policy.service wg-quick@wg0.service

down:
	systemctl stop wg-quick@wg0.service wg-policy.service wg-lab.service

status:
	wg show
	ip rule show
	ip route show table 100
	ip route show table 200
	nft list table inet wgpolicy

test:
	tests/test.sh

bench:
	tests/bench.sh
