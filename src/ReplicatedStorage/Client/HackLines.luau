--!strict






local HackLines = {}

export type Facts = { Done: number?, Total: number?, Misses: number?, Left: number? }
type Burst = { string }
type Deck = { Burst }
type Kind = { Start: Deck, Idle: Deck, [string]: Deck }
export type Talker = { Mode: string, Kind: string, Host: string, Best: number, Net: { [string]: string }, Left: { [Deck]: Deck }, Last: { [Deck]: Burst } }

HackLines.Columns = 44
HackLines.Narrow = 24
HackLines.Session = 60
HackLines.Stamp = 15


HackLines.Jobs = {
	Match = { "match", "match the pieces" }, Route = { "connect", "join left to right" }, Recall = { "repeat", "repeat the pattern" },
	Tune = { "tune", "line up the waves" }, Wire = { "wireup", "plug in the wires" }, Dial = { "crack", "find the spot, press set" },
	Wheels = { "lineup", "stop each dot at the top" },
} :: { [string]: { string } }












local SESSION: { [string]: { [string]: Deck } } = {
	ATM = {
		Start = {
			{ "~ usb 1-1: Detected FT232R", "$ ./{job} /dev/ttyUSB0  # {hint}", "[+] Opening /dev/ttyUSB0 at 115200: Done", "[*] Received 0x18 bytes from {host}:", "00000000: {dump}", "00000008: {dump}", "00000010: {dump}", "[*] Reading {load}" },
			{ "Last login: {date} on tty{n}", "$ ./{job} {ip}  # {hint}", "[+] Opening connection to {ip} on port 22: Done", "PORT    STATE SERVICE", "22/tcp  open  ssh", "111/tcp open  rpcbind", "MAC Address: {mac} (Unknown)", "[*] Reading {load}" },
		},
		Won = {
			{ "svc@{host}:~$ sudo -l", "User svc may run the following commands on {host}:", "    (ALL) NOPASSWD: ALL", "=+ ACCESS GRANTED", "svc@{host}:~$ sudo -i", "root@{host}:~# whoami", "root", "root@{host}:~# cash --all",
				"tray 1 {load}  40 notes", "tray 2 {load}  40 notes", "[+] cash out", "root@{host}:~# " },
			{ "svc@{host}:~$ sudo -i", "=+ ACCESS GRANTED", "root@{host}:~# id", "uid=0(root) gid=0(root) groups=0(root)", "root@{host}:~# cash --count", " 20 notes  ok", " 40 notes  ok", " 60 notes  ok",
				" 80 notes  ok", "shutter {load}", "[+] cash out", "root@{host}:~# " },
			{ "svc@{host}:~$ cash --all", "-bash: /opt/tray/cash: Permission denied", "=+ ACCESS GRANTED", "svc@{host}:~$ sudo !!", "sudo cash --all", "rollers {load}", " 40 notes  ok", " 80 notes  ok",
				"[+] cash out", "svc@{host}:~$ " },
		},
		Lost = {
			{ "svc@{ip}: Permission denied (publickey).", "=- ACCESS DENIED", "Broadcast message from root@{host} (tty1)", "  ({date} {year}):", "The system will power off now!", "[-] ALARM sent", "Connection closed by {ip} port 22", "$ " },
			{ "svc is not in the sudoers file.", "=- ACCESS DENIED", "This incident has been reported to the administrator.", "[-] ALARM sent", "Connection to {ip} closed.", "$ " },
		},
		Stopped = {
			{ "^C", "=! STOPPED", "[!] {job}: interrupted", "Connection to {ip} closed.", "$ " },
			{ "^C", "=! STOPPED", "~ usb 1-1: USB disconnect, device number {dev}", "~ ftdi_sio 1-1:1.0: device disconnected", "$ " },
		},
		Late = {
			{ "client_loop: send disconnect: Broken pipe", "=- TOO LATE", "ssh: connect to host {host} port 22: Connection refused", "$ " },
			{ "Connection to {ip} closed.", "=- TOO LATE", "timeout: sending signal TERM to command './{job}'", "Terminated", "$ " },
		},
	},
	Safe = {
		Start = {
			{ "~ usb 1-2: Product: USB PnP Sound Device", "$ ./{job} hw:1,0  # {hint}", "Recording WAVE 'a.wav' : Signed 16 bit Little Endian,", "  Rate 48000 Hz, Stereo", "[*] {host}: steel  {nn} mm", "[+] lock found", "[*] Listening {load}" },
			{ "Last login: {date} on tty{n}", "$ ./{job} default  # {hint}", "Input File     : 'default' (alsa)", "Channels       : 2", "Sample Rate    : 48000", "Precision      : 16-bit", "Sample Encoding: 16-bit Signed Integer PCM", "[*] Listening {load}" },
		},
		Won = {
			{ "In:0.00% 00:00:{sec}.{nn} [00:00:00.00] Out:{nnn}k Clip:0", "[+] last one clear", "=+ SAFE OPEN", "[*] bolts  {load}", "[*] handle {load}", "[+] door open", "$ rm a.wav", "$ " },
			{ "[+] all clear", "=+ SAFE OPEN", "[*] bolts {load}", "[+] handle free", "[+] door open", "$ md5sum a.wav", "{hex32}  a.wav", "$ " },
		},
		Lost = {
			{ "[-] handle jammed", "=- LOCKED OUT", "[-] ALARM sent", "arecord: pcm_read:2221: read error: No such device", "$ " },
			{ "[-] bolts dropped back", "=- LOCKED OUT", "[-] ALARM sent", "~ usb 1-2: USB disconnect, device number {dev}", "$ " },
		},
		Stopped = {
			{ "^C", "=! STOPPED", "[!] {job}: interrupted, mic lifted off", "$ " },
			{ "^C", "=! STOPPED", "~ usb 1-2: USB disconnect, device number {dev}", "$ " },
		},
		Late = {
			{ "arecord: pcm_read:2221: read error: No such device", "=- TOO LATE", "{host} is shut again.", "$ " },
			{ "[-] {host} locked itself", "=- TOO LATE", "timeout: sending signal TERM to command './{job}'", "Terminated", "$ " },
		},
	},
}

local START: { [string]: Deck } = {
	ATM = {
		{ "$ dmesg -tw", "usb 1-1: new full-speed USB device number {dev}", "  using xhci_hcd", "usb 1-1: Detected FT232R", "usb 1-1: FTDI USB Serial Device converter", "  now attached to ttyUSB0", "^C",
			"$ picocom /dev/ttyUSB0", "picocom v3.1", "port is        : /dev/ttyUSB0", "flowcontrol    : none", "baudrate is    : 9600", "Terminal ready", "{host} login: " },
		{ "$ lsusb", "Bus 001 Device 00{dev}: ID 0403:6001 Future", "  Technology Devices International, Ltd", "  FT232 Serial (UART) IC", "Bus 001 Device 001: ID 1d6b:0002 Linux", "  Foundation 2.0 root hub",
			"$ stty -F /dev/ttyUSB0", "speed 9600 baud; line = 0;", "-brkint -imaxbel", "$ screen /dev/ttyUSB0", "{host} login: " },
		{ "$ nmap -F {ip}", "Starting Nmap 7.95 at {utc} UTC", "Nmap scan report for {ip}", "Host is up (0.00{nn}s latency).", "Not shown: 98 closed tcp ports", "  (conn-refused)", "PORT    STATE SERVICE",
			"22/tcp  open  ssh", "111/tcp open  rpcbind", "Nmap done: 1 IP address (1 host up)", "  scanned in 0.{nn} seconds", "$ ssh svc@{ip}", "svc@{host}:~$ id -Gn", "svc dialout" },
	},
	Safe = {
		{ "$ arecord -l", "**** List of CAPTURE Hardware Devices ****", "card 1: Mic [USB Mic], device 0:", "  USB Audio [USB Audio]", "  Subdevices: 1/1", "  Subdevice #0: subdevice #0",
			"$ arecord -f dat a.wav", "Recording WAVE 'a.wav' : Signed 16 bit", "  Little Endian, Rate 48000 Hz, Stereo" },
		{ "$ dmesg -tw", "usb 1-2: new full-speed USB device number {dev}", "  using xhci_hcd", "usb 1-2: Product: USB PnP Sound Device", "usbcore: registered new interface driver", "  snd-usb-audio", "^C",
			"$ amixer -c 1 sget Mic", "Simple mixer control 'Mic',0", "  Capabilities: cvolume cvolume-joined", "  cswitch cswitch-joined", "  Capture channels: Mono", "  Limits: Capture 0 - 35", "  Mono: Capture 28 [80%] [18.00dB] [on]" },
		{ "$ rec a.wav", "Input File     : 'default' (alsa)", "Channels       : 2", "Sample Rate    : 48000", "Precision      : 16-bit", "In:0.00% 00:00:0{n}.{nn} [00:00:00.00] Out:{nnn}k", "  [  -===|===-  ] Clip:0" },
	},
}
local LOW: Deck = {
	{ "[!] {left}% of the time left" }, { "[!] window closing  {left}%" }, { "[!] {left}% then it locks" }, { "[!] being watched  {left}% left" },
}
local WON: { [string]: Deck } = {
	ATM = {
		{ "svc@{host}:~$ sudo -l", "User svc may run the following commands on", "  {host}:", "    (ALL) NOPASSWD: ALL", "svc@{host}:~$ sudo -i", "root@{host}:~# id", "uid=0(root) gid=0(root) groups=0(root)",
			"root@{host}:~# cash -a", "tray 1 {load}", "tray 2 {load}", "[+] cash out" },
		{ "svc@{host}:~$ sudo -i", "root@{host}:~# whoami", "root", "root@{host}:~# ps -C cash", "    PID TTY          TIME CMD", "   {pid} ttyS0    00:00:00 cash", "root@{host}:~# cash -a", "tray 1 {load}", "[+] cash out" },
		{ "svc@{host}:~$ sudo -i", "root@{host}:~# journalctl -fo cat", "Started cash.service - Cash trays.", "tray 1: shutter open", "tray 1: 40 notes", "tray 2: shutter open", "tray 2: 40 notes", "[+] cash out" },
	},
	Safe = {
		{ "[+] last bolt back", "bolts {load}", "[+] door open", "^C", "Aborted.", "$ soxi -d a.wav", "00:00:{sec}.{nn}", "$ rm a.wav" },
		{ "[+] handle free", "door  {load}", "[+] door open", "$ md5sum a.wav", "{hex32}  a.wav", "$ rm a.wav" },
	},
}
local LOST: { [string]: Deck } = {
	ATM = {
		{ "svc@{ip}: Permission denied", "  (publickey).", "[-] ALARM sent", "Broadcast message from root@{host}", "  (tty1) ({date} {year}):", "The system will power off now!", "Connection closed by {ip} port 22" },
		{ "[-] ALARM sent", "usb 1-1: USB disconnect, device number {dev}", "ftdi_sio 1-1:1.0: device disconnected", "FATAL: read zero bytes from port", "[-] {host} locked itself" },
	},
	Safe = {
		{ "[-] bolts dropped back", "[-] ALARM sent", "arecord: pcm_read:2221: read error:", "  No such device", "[-] nothing left to hear" },
		{ "[-] handle jammed", "[-] ALARM sent", "usb 1-2: USB disconnect, device number {dev}", "$ arecord -l", "arecord: device_list:274: no soundcards", "  found" },
	},
}
local STOPPED: { [string]: Deck } = {
	ATM = { { "^C", "[!] interrupted", "Connection to {ip} closed.", "$ " }, { "^C", "Thanks for using picocom", "[!] adapter pulled out", "usb 1-1: USB disconnect, device number {dev}", "$ " } },
	Safe = { { "^C", "Aborted.", "[!] mic lifted off", "$ " }, { "^C", "[!] interrupted", "usb 1-2: USB disconnect, device number {dev}", "$ " } },
}
local LATE: { [string]: Deck } = {
	ATM = {
		{ "[-] too late, {host} locked", "ssh: connect to host {ip} port 22:", "  Connection timed out", "$ " },
		{ "timeout: sending signal TERM to command", "  './{job}'", "Terminated", "[-] too late, {host} locked", "$ " },
	},
	Safe = {
		{ "[-] too late, {host} locked", "arecord: pcm_read:2221: read error:", "  No such device", "$ " },
		{ "timeout: sending signal TERM to command", "  './{job}'", "Terminated", "[-] too late, {host} locked", "$ " },
	},
}


local ANY: Deck = {
	{ "$ cat /proc/loadavg", "0.{nn} 0.{nn} 0.{nn} 1/{nnn} {pid}" }, { "$ uptime -p", "up 1{n} hours, {sec} minutes" }, { "$ acpi", "Battery 0: Discharging, {nn}%,", "  0{n}:{sec}:{sec} remaining" },
	{ "$ ps", "    PID TTY          TIME CMD", "    {nnn} pts/0    00:00:00 bash", "   {pid} pts/0    00:00:00 ps" }, { "$ tty", "/dev/pts/{n}" }, { "$ date +%T", "{time}" },
}
local TAKEN: { [string]: Deck } = {
	ATM = {
		{ "$ xxd -c 8 -l 32 a.bin", "00000000: {dump}", "00000008: {dump}", "00000010: {dump}", "00000018: {dump}" }, { "$ xxd -s -16 -c 8 a.bin", "00000ff0: {dump}", "00000ff8: {dump}" },
		{ "$ md5sum a.bin", "{hex32}  a.bin" }, { "$ cksum a.bin", "{crc} 4096 a.bin" }, { "$ crc32 a.bin", "{hex8}" }, { "$ file a.bin", "a.bin: data" },
		{ "$ dd if=a.bin of=b.bin", "8+0 records in", "8+0 records out", "4096 bytes (4.1 kB, 4.0 KiB) copied,", "  {copied}" },
	},
	Safe = {
		{ "$ md5sum a.wav", "{hex32}  a.wav" }, { "$ soxi -d a.wav", "00:00:{sec}.{nn}" }, { "$ soxi -b a.wav", "16" }, { "$ sox a.wav b.wav norm" },
		{ "$ sox a.wav -n stats", "DC offset   0.0000{nn}", "Min level  -0.0{nnn}{nn}", "Max level   0.0{nnn}{nn}", "Pk lev dB     -2{n}.{nn}", "RMS lev dB    -4{n}.{nn}" },
		{ "$ aplay a.wav", "Playing WAVE 'a.wav' : Signed 16 bit", "  Little Endian, Rate 48000 Hz, Stereo" },
	},
}



local KINDS: { [string]: Kind } = {

	Match = {
		Start = {
			{ "$ sigrok-cli --scan", "The following devices were found:", "fx2lafw - sigrok FX2 LA (8ch) with 8", "  channels: D0 D1 D2 D3 D4 D5 D6 D7", "[*] {total} parts to match" },
			{ "$ cmp a.bin b.bin", "a.bin b.bin differ: byte {nn}, line 1", "$ xxd -c 8 -l 16 a.bin", "00000000: {dump}", "00000008: {dump}", "[*] {total} parts to match" },
		},
		Idle = {
			{ "$ cmp -l a.bin b.bin", "  1{n} {oct} {oct}", "  4{n} {oct} {oct}", " 2{nn} {oct} {oct}" }, { "$ diff -q a.bin b.bin", "Files a.bin and b.bin differ" }, { "$ wc -c a.bin", "4096 a.bin" },
			{ "$ strings -n 6 a.bin", "BOOT {n}.{n}", "keypad ok", "tray idle" }, { "$ sigrok-cli -i a.sr", "libsigrok 0.5.2", "Acquisition with 3/8 channels at 1 MHz", "D0:{bits} {bits}", "D1:{bits} {bits}", "D2:{bits} {bits}" },
			{ "$ xxd -p -l 16 b.bin", "{hex32}" }, { "[*] {done}/{total} parts matched" }, { "$ grep -c tray a.bin", "{n}" },
		},
		good = {
			{ "[+] part {done}/{total} ok  crc {hex8}", "{bar} {done}/{total}" }, { "{addr}: {dump}", "[+] {done} of {total} match" }, { "[+] {done}/{total} written  {nnn} bytes", "{bar} {done}/{total}" },
			{ "1+0 records in", "1+0 records out", "[+] part {done}/{total} saved" }, { "b.bin: OK", "[+] {done} of {total} fit" },
		},
		bad = {
			{ "a.bin b.bin differ: byte {nn}, line 1", "[-] wrong part, miss {misses}" }, { "b.bin: FAILED", "md5sum: WARNING: 1 computed checksum", "  did NOT match", "[!] miss {misses}" },
			{ "cmp: EOF on 'b.bin' after byte {nn}, line 1", "[!] part thrown out" }, { "[-] {hex4} isn't {hex4}", "[!] miss {misses}" },
		},
	},

	Route = {
		Start = {
			{ "$ ping {host}", "PING {host} ({ip})", "  56(84) bytes of data.", "From {me} icmp_seq=1", "  Destination Host Unreachable", "[*] no way across yet" },
			{ "$ traceroute {host}", "traceroute to {host} ({ip}),", "  30 hops max, 60 byte packets", " 1  * * *", " 2  * * *", "[*] no way across yet" },
		},
		Idle = {
			{ "$ ip neigh", "{ip} dev eth0 FAILED", "{gw} dev eth0 lladdr", "  02:{hex2}:{hex2}:{hex2}:{hex2}:{hex2} REACHABLE" }, { "$ ip route", "default via {gw} dev eth0", "{net}/24 dev eth0 proto kernel", "  scope link src {me}" },
			{ "$ arping -c1 {host}", "ARPING {ip}", "  from {me} eth0", "Sent 1 probes (1 broadcast(s))", "Received 0 response(s)" }, { "$ hostname -I", "{me}" }, { "$ mii-tool eth{n}", "eth{n}: no link" },
			{ "$ sudo tcpdump -n arp", "listening on eth0, link-type EN10MB", "  (Ethernet), snapshot length 262144", "  bytes", "{time}.{us} ARP, Request who-has", "  {ip} tell {me},", "  length 28" },
			{ "From {me} icmp_seq={nn}", "  Destination Host Unreachable" }, { "{time}.{us} ARP, Request who-has", "  {ip} tell {me},", "  length 28" }, { "[*] {done} links up" },
		},
		good = {
			{ "br0: port {n}(eth{n}) entered learning state" }, { "br0: port {n}(eth{n}) entered blocking state" }, { "br0: port {n}(eth{n}) entered disabled state" }, { "eth{n}: Link is Down" },
			{ "$ ip link set eth{n} up" }, { "$ brctl addif br0 eth{n}" }, { "$ brctl delif br0 eth{n}" }, { "eth{n}: renamed from eth{nn}" }, { "[*] cable moved" },
		},
		more = {
			{ "eth{n}: Link is Up - 100Mbps/Full", "[+] {done} links up" }, { "[+] {done} links in a row" }, { "[+] line grows to {done}" }, { "[+] {done} up  0.{nnn} ms" }, { "[+] gets as far as {done}" },
		},
	},

	Recall = {
		Start = {
			{ "$ sudo evtest", "No device specified, trying to scan all of", "  /dev/input/event*", "Available devices:", "/dev/input/event0:      Keypad", "Select the device event number [0-0]: 0", "[*] watch the keypad" },
			{ "$ i2cget -y 1 0x20", "0x{hex2}", "$ gpiodetect", "gpiochip0 [pinctrl] (54 lines)", "[*] watch the keypad" },
		},
		Idle = {
			{ "Event: time {epoch}.{us},", "  -------------- SYN_REPORT", "  ------------" }, { "$ i2cget -y 1 0x2{n}", "0x{hex2}" }, { "$ gpiodetect", "gpiochip0 [pinctrl] (54 lines)" },
			{ "$ lsmod | grep matrix", "matrix_keypad          16384  0" }, { "input: matrix-keypad as", "  /devices/platform/keypad/input/input{n}" }, { "$ ls /dev/input", "event0  mice" },
			{ "$ i2cget -y 1 0x20 {n}", "0x{hex2}" }, { "[*] waiting for a key" }, { "$ ls /dev/i2c*", "/dev/i2c-1" },
		},
		good = {
			{ "[+] key {done}/{total} ok" }, { "Event: time {epoch}.{us},", "[+] {done} of {total}" }, { "0x{hex2}", "[+] {done}/{total} matches" }, { "[+] {done}/{total} accepted" }, { "[+] key {done} of {total}  {nn} ms" },
		},
		round = {
			{ "[+] round {done}/{total} done", "{bar} {done}/{total}", "[*] longer one next" }, { "[+] order accepted", "[*] {done} of {total}, next one" }, { "[+] {done} of {total} rounds", "[*] watch the keypad" },
		},
		bad = {
			{ "[-] wrong key", "[*] again from key 1" }, { "[-] order refused", "[!] miss {misses}" }, { "Error: Read failed", "[-] wrong key", "[*] playing it again" }, { "[-] key thrown out", "[!] back to key 1" },
		},
	},

	Tune = {
		Start = {
			{ "$ rtl_test", "Found 1 device(s):", "  0:  Realtek, RTL2838UHIDIR, SN: 0000000{n}", "Using device 0: Generic RTL2832U OEM", "Found Rafael Micro R820T tuner", "Sampling at 2048000 S/s.", "[*] {total} waves to line up" },
			{ "$ rtl_fm -f 433.9M -", "Found 1 device(s):", "  0:  Realtek, RTL2838UHIDIR, SN: 0000000{n}", "Found Rafael Micro R820T tuner", "Tuner gain set to automatic.", "Tuned to 434152000 Hz.", "Sampling at 1008000 S/s.", "Output at 24000 Hz.",
				"[*] 0/{total} waves locked" },
		},
		Idle = {
			{ "lost at least {nnn} bytes" }, { "[R82XX] PLL not locked!" }, { "Allocating 15 zero-copy buffers" }, { "Buffer size: {n}.{nn}ms" }, { "Exact sample rate is: 1008000.009613 Hz" }, { "[*] {done}/{total} waves locked" },
			{ "real sample rate: 2048111 current PPM:", "  54 cumulative PPM: 54" }, { "real sample rate: 2048092 current PPM:", "  45 cumulative PPM: 45" }, { "Oversampling input by: 42x." }, { "Oversampling output by: 1x." },
			{ "$ lsusb -d 0bda:", "Bus 001 Device 00{n}: ID 0bda:2838 Realtek", "  Semiconductor Corp. RTL2838 DVB-T" },
		},
		good = {
			{ "Tuned to 43{n}{nnn}000 Hz." }, { "Tuner gain set to {nn}.{n}0 dB." }, { "Tuner error set to {nn} ppm." }, { "Sampling at {n}0{nn}000 S/s." }, { "Output at {nn}000 Hz." }, { "[*] wave moved  {n} us" }, { "[*] dial turned" },
		},
		round = {
			{ "[+] wave {done}/{total} locked", "{bar} {done}/{total}", "[*] next one, new shape" }, { "[+] waves sit together", "[+] {done} of {total} locked", "[*] looking for the next" },
		},
	},

	Wire = {
		Start = {
			{ "$ gpiodetect", "gpiochip0 [pinctrl] (54 lines)", "gpiochip1 [ftdi-cbus] (4 lines)", "[*] {total} wires loose" },
			{ "$ cat /dev/ttyUSB0", "cat: /dev/ttyUSB0: Input/output error", "[*] {total} wires loose" },
		},
		Idle = {
			{ "$ gpioget gpiochip1 0", "0" }, { "$ gpioget gpiochip1 {n}", "gpioget: error reading GPIO values: Invalid", "  argument" }, { "event:  RISING EDGE offset: 2 timestamp:", "  [    {pid}.{us}{nnn}]" }, { "P1: {n}.{nn} V DC" },
			{ "ttyUSB0: {n} input overrun(s)" }, { "$ dmesg -t | grep FT23", "usb 1-1: Detected FT232R" }, { "$ fuser /dev/ttyUSB0", "/dev/ttyUSB0:         {pid}" }, { "[*] {done}/{total} wires in" }, { "$ i2cget -y 1 0x48", "0x{hex2}" },
			{ "$ ls -l /dev/ttyUSB0", "crw-rw---- 1 root dialout 188, 0", "  {stamp} /dev/ttyUSB0" }, { "event: FALLING EDGE offset: 3 timestamp:", "  [    {pid}.{us}{nnn}]" },
		},
		good = {
			{ "P1: {n}.{nn} V DC", "[+] wire {done}/{total} in", "{bar} {done}/{total}" }, { "[+] {done} of {total} live" }, { "[+] {done}/{total} joined  {n}.{n} V" }, { "[+] pin high, {done}/{total}" },
			{ "event:  RISING EDGE offset: {n} timestamp:", "  [    {pid}.{us}{nnn}]", "[+] wire {done} of {total} holds" },
		},
		bad = {
			{ "usb usb1-port1: over-current condition", "[-] wire thrown off" }, { "P1: 0.0{n} V DC", "[-] wrong post", "[!] miss {misses}" }, { "cat: /dev/ttyUSB0: Input/output error", "[!] miss {misses}, time cut" }, { "[-] post refused it", "[!] miss {misses}" },
		},
	},

	Dial = {
		Start = {
			{ "$ aubioonset a.wav", "0.{us}", "1.{us}", "2.{us}", "[*] {total} bolts to find" },
			{ "$ sox a.wav -n stats", "DC offset   0.0000{nn}", "Pk lev dB     -2{n}.{nn}", "RMS lev dB    -4{n}.{nn}", "[*] {total} bolts to find" },
		},
		Idle = {
			{ "In:0.00% 00:00:{sec}.{nn} [00:00:00.00]", "  [  -===|===-  ] Clip:0" }, { "$ soxi -D a.wav", "{sec}.{us}" }, { "[*] {done}/{total} bolts back" }, { "$ soxi -r a.wav", "48000" }, { "[*] waiting on the dial" },
			{ "$ aubioonset b.wav", "0.{us}", "1.{us}", "3.{us}" }, { "$ arecord -L | head -2", "null", "    Discard all samples (playback) or", "  generate zero samples (capture)" }, { "$ soxi -c a.wav", "2" },
		},
		good = {
			{ "{n}.{us}" }, { "In:0.00% 00:00:{sec}.{nn} [00:00:00.00]" }, { "[*] {nnn} samples kept" }, { "[*] frame {hex4}" }, { "[*] dial moving" }, { "rec WARN alsa: over-run" }, { "[*] {nnn}K in a.wav" },
		},
		round = {
			{ "[+] bolt {done}/{total} back", "{bar} {done}/{total}" }, { "[+] {done} of {total} bolts back", "[*] next one" }, { "{n}.{us}", "[+] {done}/{total} back", "[*] listen for the next" },
		},
		bad = {
			{ "[-] bolt didn't move", "[!] miss {misses}" }, { "[-] nothing there", "[!] miss {misses}, time cut" }, { "[-] wrong spot", "[*] dial still turns" }, { "[-] handle stuck, freed", "[!] miss {misses}" },
		},
	},

	Wheels = {
		Start = {
			{ "$ i2cget -y 1 0x36", "0x{hex2}", "[*] {total} wheels turning" },
			{ "$ aubio tempo a.wav", "{nnn}.{nn} bpm", "[*] {total} wheels turning" },
		},
		Idle = {
			{ "$ i2cget -y 1 0x36 {n}", "0x{hex2}" }, { "$ aubio beat a.wav", "0.{us}", "1.{us}", "2.{us}" }, { "[*] {done}/{total} wheels stopped" }, { "[*] wheel turning" }, { "$ ls /dev/i2c*", "/dev/i2c-1" },
			{ "In:0.00% 00:00:{sec}.{nn} [00:00:00.00]", "  [  -===|===-  ] Clip:0" }, { "$ lsmod | grep i2c_dev", "i2c_dev                16384  0" }, { "Event: time {epoch}.{us},", "  -------------- SYN_REPORT", "  ------------" },
			{ "$ soxi -D a.wav", "{sec}.{us}" },
		},
		round = {
			{ "0x{hex2}", "[+] wheel {done}/{total} stopped" }, { "[+] lined up {done}/{total}", "[*] next wheel" }, { "[+] {done} of {total} in line" }, { "{n}.{us}", "[+] wheel {done}/{total} held" },
			{ "[+] pin through {done}/{total}", "{bar} {done}/{total}" },
		},
		bad = {
			{ "[-] hit steel", "[!] miss {misses}, wheel runs on" }, { "[-] missed the gate", "[*] pin pulled back" }, { "[-] wheel slipped", "[!] miss {misses}" }, { "Error: Read failed", "[-] {nn} mm short" },
		},
	},
}
for name, kind in KINDS do
	local taken = TAKEN[if name == "Dial" or name == "Wheels" then "Safe" else "ATM"]
	table.move(ANY, 1, #ANY, #kind.Idle + 1, kind.Idle)
	table.move(taken, 1, #taken, #kind.Idle + 1, kind.Idle)
end
HackLines.Kinds = KINDS

local function Hex(digits: number): string
	local text = ""
	for _ = 1, digits do text ..= string.format("%x", math.random(0, 15)) end
	return text
end
local MADE_UP: { [string]: () -> string } = {
	hex2 = function() return Hex(2) end,
	hex4 = function() return Hex(4) end,
	hex8 = function() return Hex(8) end,
	n = function() return tostring(math.random(9)) end,
	nn = function() return tostring(math.random(10, 99)) end,
	nnn = function() return tostring(math.random(100, 999)) end,
	date = function() return os.date("%a %b %d %H:%M:%S") end,
	hex32 = function() return Hex(32) end,
	pid = function() return tostring(math.random(1000, 9999)) end,
	us = function() return string.format("%06d", math.random(0, 999999)) end,
	sec = function() return tostring(math.random(10, 59)) end,
	oct = function() return string.format("%o", math.random(64, 255)) end,
	crc = function() return tostring(math.random(1000000000, 2147483647)) end,
	bits = function()
		local text = ""
		for _ = 1, 8 do text ..= tostring(math.random(0, 1)) end
		return text
	end,
	copied = function()
		local took = math.random(100, 990)
		return string.format("0.000%d s, %.1f MB/s", took, 4096 / took)
	end,
	year = function() return os.date("%Y") end,
	stamp = function() return os.date("%b %d %H:%M") end,
	utc = function() return os.date("!%Y-%m-%d %H:%M") end,
	time = function() return os.date("%H:%M:%S") end,
	epoch = function() return tostring(os.time()) end,
	addr = function() return string.format("00000%s%s", Hex(2), if math.random(2) == 1 then "0" else "8") end,
	dump = function()
		local bytes, letters = "", ""
		for i = 1, 8 do
			local byte = math.random(0, 255)
			if byte == 32 or byte == 123 or byte == 125 then byte = 0 end
			bytes ..= string.format("%02x", byte) .. (if i % 2 == 0 and i < 8 then " " else "")
			letters ..= if byte > 32 and byte < 127 then string.char(byte) else "."
		end
		return bytes .. "  " .. letters
	end,
}
HackLines.MadeUp = MADE_UP
HackLines.Facts = { done = "Done", total = "Total", misses = "Misses", left = "Left", bar = "Done" }

local BAR = 10
local function Bar(share: number): string
	local full = math.round(math.clamp(share, 0, 1) * BAR)
	return "[" .. string.rep("#", full) .. string.rep("-", BAR - full) .. "]"
end

local PROMPT = "rook@pocket:~$ "
HackLines.Prompt = PROMPT
function HackLines.Fill(line: string, facts: Facts, talker: Talker): string
	local job = HackLines.Jobs[talker.Kind]
	local text = string.gsub(line, "{(%w+)}", function(name): string
		if name == "load" then return "{load}" end
		if name == "host" then return talker.Host elseif name == "job" then return job[1] elseif name == "hint" then return job[2] end
		if name == "bar" then return Bar((facts.Done or 0) / math.max(facts.Total or 1, 1)) end
		if talker.Net[name] then return talker.Net[name] end
		local make = MADE_UP[name]
		return if make then make() else tostring((facts :: any)[HackLines.Facts[name]] or 0)
	end)
	return (string.gsub(text, "^%$ ", PROMPT))
end


function HackLines.Read(games: any, state: any, t: number, result: string?): Facts
	local p = state.Puzzle
	local facts: Facts = { Misses = state.Misses, Left = math.floor(games.Left(state, t) * 100 + 0.5) }
	if p.Kind == "Match" then facts.Done, facts.Total = state.At - 1, #p.Signal
	elseif p.Kind == "Route" then facts.Done = #games.Flow(p, state.Tiles)
	elseif p.Kind == "Recall" then
		if result == "good" then facts.Done, facts.Total = state.At, state.Long
		else facts.Done, facts.Total = state.Long - p.First, #p.Pads - p.First + 1 end
	elseif p.Kind == "Tune" then facts.Done, facts.Total = state.Round - 1, #p.Goals
	elseif p.Kind == "Wire" then facts.Done, facts.Total = state.Done, #p.Wants
	elseif p.Kind == "Dial" then facts.Done, facts.Total = state.Done, #p.Numbers
	else facts.Done, facts.Total = state.At - 1, #p.Wheels end
	return facts
end



function HackLines.Deck(mode: string, kind: string, what: string): Deck?
	local ours = string.match(what, "^Session(%a+)$")
	if ours then return SESSION[mode][ours] end
	local by = if what == "Start" then START elseif what == "Won" then WON elseif what == "Lost" then LOST elseif what == "Stopped" then STOPPED elseif what == "Late" then LATE else nil
	if by then return by[mode] end
	if what == "Low" then return LOW end
	return KINDS[kind][if what == "Game" then "Start" else what]
end


local NETS = { "192.0.2.", "198.51.100.", "203.0.113." }
function HackLines.New(mode: string, kind: string): Talker
	local net = NETS[math.random(#NETS)]
	return { Mode = mode, Kind = kind, Host = string.format("%s-%04d", string.lower(mode), math.random(9999)), Best = 0,
		Net = { ip = net .. math.random(10, 49), me = net .. math.random(50, 99), gw = net .. "1", net = net .. "0", dev = tostring(math.random(3, 9)),
			mac = string.upper(string.format("02:%s:%s:%s:%s:%s", Hex(2), Hex(2), Hex(2), Hex(2), Hex(2))) },
		Left = {}, Last = {} }
end


local function Deal(talker: Talker, deck: Deck): Burst
	local left = talker.Left[deck]
	if not left or #left == 0 then
		left = table.clone(deck)
		talker.Left[deck] = left
	end
	local at = math.random(#left)
	if left[at] == talker.Last[deck] and #left > 1 then at = at % #left + 1 end
	local burst = table.remove(left, at) :: Burst
	talker.Last[deck] = burst
	return burst
end


function HackLines.Further(talker: Talker, facts: Facts): boolean
	return KINDS[talker.Kind].more ~= nil and (facts.Done or 0) > talker.Best
end

function HackLines.Say(talker: Talker, what: string, facts: Facts): { string }
	if what == "good" and HackLines.Further(talker, facts) then what = "more" end
	if what == "Game" or what == "more" then talker.Best = facts.Done or 0 end
	local deck = HackLines.Deck(talker.Mode, talker.Kind, what)
	local lines = {}
	for i, line in if deck then Deal(talker, deck) else {} do lines[i] = HackLines.Fill(line, facts, talker) end
	return lines
end




function HackLines.Typed(line: string): number?
	return (select(2, string.find(line, "^[%w@%-]*:?~[%$#] ")))
end

function HackLines.Banner(line: string): string?
	return string.match(line, "^=[%+%-!] (.*)$")
end

local TONES = { ["+"] = "Ok", ["-"] = "Fail", ["!"] = "Warn" }
function HackLines.Tone(line: string): string
	return TONES[string.match(line, "^[%[=]([%+%-!])[%] ]") or ""] or "Plain"
end


function HackLines.Load(line: string, share: number): string
	return (string.gsub(line, "{load}", function() return string.format("%s %3d%%", Bar(share), math.floor(share * 100 + 0.5)) end))
end



function HackLines.Fit(line: string, columns: number, at: number?): string
	if string.sub(line, 1, 2) == "~ " then
		line = string.sub(line, 3)
		if columns >= HackLines.Columns then return string.format("[%12.6f] ", at or os.clock()) .. line end
	end
	if #line > columns or (columns < HackLines.Columns and string.sub(line, 1, #PROMPT) == PROMPT) then line = string.gsub(line, "^[%w@%-]+:(~[%$#] )", "%1") end
	while #line > columns do
		local short = string.match(line, "^(.*%S)%s%s+%S")
		if not short then break end
		line = short
	end
	return line
end


function HackLines.Fold(line: string, columns: number): { string }
	local rows = {}
	while #line > columns do
		local cut = columns
		for at = columns + 1, columns // 2, -1 do
			if string.sub(line, at, at) == " " then
				cut = at - 1
				break
			end
		end
		table.insert(rows, string.sub(line, 1, cut))
		line = "  " .. (string.gsub(string.sub(line, cut + 1), "^ +", ""))
	end
	table.insert(rows, line)
	return rows
end



HackLines.Ink = "cfd2cd"
local GREEN, YELLOW, RED, BLUE, CYAN, WHITE, GREY = "8ae234", "fce94f", "ef4b4b", "729fcf", "34e2e2", "ffffff", "888a85"
local MARKS = { ["[+]"] = GREEN, ["[*]"] = BLUE, ["[-]"] = RED, ["[!]"] = YELLOW }
local WORDS: { [string]: string } = {}
for ink, words in {
	[GREEN] = "ok OK Done Up REACHABLE yes open opened up live accepted held back free root clear", [RED] = "FAILED Unreachable Down closed no dead down shut refused denied killed lost jammed ALARM timeout failed bad tripped dropped",
	[YELLOW] = "retry miss late interrupted", [GREY] = "PID CPU MEM CMD USER TTY PORT STATE SERVICE TIME SPEED RATE ID MIC GAIN NOISE BAND LEVEL GATE SEG SUM DRIFT NODE VOLTS CH POST BOLT PULL WHEEL USED FREE -",
} do
	for word in string.gmatch(words, "%S+") do WORDS[word] = ink end
end
local ESCAPES = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }
local function Paint(text: string, ink: string?): string
	local safe = string.gsub(text, "[&<>\"']", ESCAPES)
	return if ink and text ~= "" then `<font color="#{ink}">{safe}</font>` else safe
end
local function PaintWord(word: string): string
	local full, rest = string.match(word, "^%[(#*)(%-*)%]$")
	if full and rest and #word > 3 then return "[" .. Paint(full, GREEN) .. Paint(rest, GREY) .. "]" end
	return Paint(word, MARKS[word] or WORDS[string.match(word, "^(.-)[,%.:]?$") :: string] or (if string.find(word, "^0x%x") or string.find(word, "^%a+%-%d%d%d%d") or string.find(word, "^%d+%.%d+%.%d+%.%d+") then CYAN elseif string.find(word, "^|.*|$") then GREY else nil))
end


function HackLines.Colour(row: string): string
	local typed = HackLines.Typed(row)
	if typed then
		local who = string.match(row, "^([%w@%-]+):") or ""
		local command, note = string.match(string.sub(row, typed + 1), "^([^#]*)(.*)$")
		return Paint(who, GREEN) .. (if who ~= "" then ":" else "") .. Paint("~", BLUE) .. Paint(string.sub(row, typed - 1, typed), WHITE)
			.. Paint(command :: string, WHITE) .. Paint(note :: string, YELLOW)
	end
	local out = ""
	local stamp, said = string.match(row, "^(%[ *%d+%.%d+%] )(.*)$")
	if stamp then out, row = Paint(stamp, GREEN), said :: string end
	local from, rest = string.match(row, "^([%l_]+ %l*%d%-[%w:%.]*:)( .*)$")
	if not from then from, rest = string.match(row, "^(%l+%d:)( .*)$") end
	if from then out, row = out .. Paint(from, YELLOW), rest :: string end
	local offset, bytes = string.match(row, "^(%x%x%x%x%x%x%x%x:)( %x%x%x%x .*)$")
	if offset then out, row = Paint(offset, BLUE), bytes :: string end
	return out .. (string.gsub(row, "%S+", PaintWord))
end

return HackLines
