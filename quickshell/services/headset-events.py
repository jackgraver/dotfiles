#!/usr/bin/env python3
# Prints "off", "on" or "battery" when the PRO X 2 LIGHTSPEED's dongle reports a change.
# Only ever reads. Exits when the dongle goes or the reader does.
import glob, os, select, sys


def event(d):
    if len(d) < 13 or d[0] != 0x51 or d[3] != 0x03:
        return None
    if d[4] == 0x00 and d[5] == 0x00:
        return "on" if d[6] else "off"
    # Byte 9 is 0 when the headset speaks up itself. Answers to headsetcontrol have it
    # set, and must not count: each check would set off the next.
    if d[4] == 0x10 and d[8] == 0x04 and d[9] == 0x00:
        return "battery"
    return None


def main():
    for path in glob.glob("/sys/class/hidraw/*"):
        with open(path + "/device/uevent") as f:
            if "0000046D:00000AF7" in f.read():
                break
    else:
        sys.exit("no dongle")
    fd = os.open("/dev/" + os.path.basename(path), os.O_RDONLY)
    poll = select.poll()
    poll.register(fd, select.POLLIN)
    poll.register(1, 0)  # only says when the reader has gone
    while True:
        ready = dict(poll.poll())
        if 1 in ready or ready.get(fd, 0) & ~select.POLLIN:
            return
        name = event(os.read(fd, 64))
        if name:
            print(name, flush=True)


if __name__ == "__main__":
    try:
        main()
    except OSError as e:
        sys.exit(str(e))
