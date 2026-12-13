#!/bin/bash
# Runs on the Mac: capture show outputs from every lab device into /tmp/labdoc/out
C=~/.config/GNS3/2.2/gns3_server.conf
U=$(awk -F" = " '/^user/{print $2}' $C); P=$(awk -F" = " '/^password/{print $2}' $C)
ID=22164c23-b725-44d8-92b0-a89af3e054b0
OUT=/tmp/labdoc/out; mkdir -p $OUT
curl -s -u "$U:$P" http://localhost:3080/v2/projects/$ID/nodes \
 | python3 -c 'import json,sys;[print(n["name"],n["console"]) for n in json.load(sys.stdin) if n["console"]]' > /tmp/labdoc/ports.txt
port() { awk -v n="$1" '$1==n{print $2}' /tmp/labdoc/ports.txt; }
run() { local dev=$1; shift; python3 /tmp/labdoc/con.py "$(port $dev)" "$@" > "$OUT/$dev.txt" 2>&1; echo "$dev done"; }

IOSCORE=("terminal length 0" "show running-config" "show ip interface brief" "show vlan-switch brief" "show ip ospf neighbor" "show ip route" "show ip ospf interface brief")
IOSDIST=("terminal length 0" "show running-config" "show ip interface brief" "show vlan-switch brief" "show standby brief" "show spanning-tree brief" "show spanning-tree blockedports" "show interfaces trunk" "show ip ospf neighbor" "show ip route")
IOSACC=("terminal length 0" "show running-config" "show vlan-switch brief" "show interfaces trunk" "show spanning-tree brief" "show spanning-tree blockedports")

for d in C-SW1 C-SW2; do run $d "${IOSCORE[@]}" & done
for d in D-SW1 D-SW2; do run $d "${IOSDIST[@]}" & done
for d in A-SW1 A-SW2; do run $d "${IOSACC[@]}" & done
run ASA "enable" "" "terminal pager 0" "show version" "show running-config" "show interface ip brief" "show nameif" "show route" "show ospf neighbor" "show nat detail" "show xlate" "show access-list" "show conn" &
wait
mv $OUT/ASA.txt $OUT/ASA-initial.txt

for h in PC1 PC2 Lap1-Guest Lap2-Emp Lap3-Emp Lap4-Guest Phone1 Phone2 PC0-WLC; do
  run $h "show ip" "ping 192.168.40.3 -c 2" "ping 192.168.100.1 -c 2" "ping 203.0.113.100 -c 3" "ping 172.16.10.10 -c 3" "trace 203.0.113.100 -m 8" &
done
wait
for h in PC-Outside Web-DMZ; do
  run $h "show ip" "ping 203.0.113.1 -c 2" "ping 172.16.10.1 -c 2" "ping 192.168.40.10 -c 2" "ping 172.16.10.10 -c 2" "ping 203.0.113.100 -c 2" &
done
wait
# ASA translations / connections after the pings
run ASA "terminal pager 0" "show xlate" "show conn" "show nat detail" "show access-list" && mv $OUT/ASA.txt $OUT/ASA-after-pings.txt
echo ALL_DONE
