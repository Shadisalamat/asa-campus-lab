#!/usr/bin/env python3
"""Send commands to a GNS3 telnet console and print the output.
usage: con.py PORT 'cmd1' 'cmd2' ...   (special cmd: '@sleep N')"""
import sys, socket, time

IAC = 255

def strip_telnet(data: bytes) -> bytes:
    out = bytearray(); i = 0
    while i < len(data):
        b = data[i]
        if b == IAC and i + 1 < len(data):
            c = data[i + 1]
            if c in (251, 252, 253, 254) and i + 2 < len(data):
                i += 3; continue
            if c == 250:
                j = data.find(bytes([IAC, 240]), i)
                i = (j + 2) if j != -1 else len(data); continue
            i += 2; continue
        out.append(b); i += 1
    return bytes(out)

def read_for(s, secs):
    s.settimeout(0.5); buf = b''; end = time.time() + secs; idle = 0
    while time.time() < end:
        try:
            d = s.recv(65536)
            if not d: break
            buf += d; idle = 0
            if b'--More--' in d or b'<--- More --->' in d:
                s.sendall(b' ')
        except socket.timeout:
            idle += 0.5
            if buf and idle >= 2.5: break
    return strip_telnet(buf).decode('utf-8', 'replace')

port = int(sys.argv[1])
s = socket.create_connection(('localhost', port), timeout=10)
read_for(s, 2)
s.sendall(b'\r\n'); print(read_for(s, 3), end='')
for cmd in sys.argv[2:]:
    if cmd.startswith('@sleep'):
        time.sleep(float(cmd.split()[1])); continue
    s.sendall(cmd.encode() + b'\r\n')
    wait = 15 if cmd.startswith(('show run', 'show ip ospf', 'ping', 'trace')) else 6
    print(read_for(s, wait), end='')
s.close()
