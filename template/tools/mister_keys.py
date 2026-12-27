#!/usr/bin/env python3
# mister_keys.py: types keys on the MiSTer through a virtual keyboard (uinput). Shared by all cores.
# From this computer: tools/mister.sh keys "text or {names}".   (change it in mister-kit and run mister-sync)
# Run on the MiSTer:  python3 mister_keys.py "text or {names}"
#   {f1}..{f12} {enter} {esc} {tab} {up} {down} {left} {right} {bksp} {wait} (1 s)
#   {alt+b} {ctrl+f} {shift+rshift}: keys held together.   Plain characters are typed as on a US keyboard.
import fcntl, os, struct, sys, time

K = dict(esc=1, bksp=14, tab=15, enter=28, ctrl=29, shift=42, rshift=54, alt=56, space=57, caps=58,
         f1=59, f2=60, f3=61, f4=62, f5=63, f6=64, f7=65, f8=66, f9=67, f10=68, f11=87, f12=88, home=102, pgup=104, end=107, pgdn=109, insert=110, up=103, left=105, right=106, down=108, delete=111)
for i, c in enumerate("1234567890-="): K[c] = 2 + i
for i, c in enumerate("qwertyuiop[]"): K[c] = 16 + i
for i, c in enumerate("asdfghjkl;'`"): K[c] = 30 + i
for i, c in enumerate("\\zxcvbnm,./"): K[c] = 43 + i
K[" "] = 57
SHIFTED = dict(zip('!@#$%^&*()_+{}:"~|<>?', "1234567890-=[];'`\\,./"))

fd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
fcntl.ioctl(fd, 0x40045564, 1)  # UI_SET_EVBIT, EV_KEY
for code in range(1, 120):
    fcntl.ioctl(fd, 0x40045565, code)  # UI_SET_KEYBIT
os.write(fd, struct.pack("80sHHHHi", b"mister-test-keyboard", 3, 1, 1, 1, 0) + bytes(4 * 64 * 4))
fcntl.ioctl(fd, 0x5501)  # UI_DEV_CREATE
time.sleep(1.5)


def ev(t, c, v):
    os.write(fd, struct.pack("llHHi", 0, 0, t, c, v))


def chord(codes, hold=0.12):
    for c in codes:
        ev(1, c, 1); ev(0, 0, 0); time.sleep(0.03)
    time.sleep(hold)
    for c in reversed(codes):
        ev(1, c, 0); ev(0, 0, 0); time.sleep(0.03)
    time.sleep(0.12)


s = sys.argv[1]
i = 0
while i < len(s):
    if s[i] == "{":
        j = s.index("}", i)
        name = s[i + 1 : j]
        i = j + 1
        if name == "wait":
            time.sleep(1)
        else:
            chord([K[n] for n in name.split("+")], 0.5 if "+" in name else 0.12)
        continue
    c = s[i]
    i += 1
    if c in SHIFTED:
        chord([K["shift"], K[SHIFTED[c]]])
    elif c.isupper():
        chord([K["shift"], K[c.lower()]])
    else:
        chord([K[c]])
time.sleep(0.3)
fcntl.ioctl(fd, 0x5502)  # UI_DEV_DESTROY
