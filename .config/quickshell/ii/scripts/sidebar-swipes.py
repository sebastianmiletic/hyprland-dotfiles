"""Report corner opening and outward closing swipes with two fingers."""
import fcntl
import os
import struct
import time
from pathlib import Path

EVENT = struct.Struct('@llHHi')
SLOT, X, Y, TRACK = 47, 53, 54, 57

class Swipe:
    def __init__(self):
        self.start = None
        self.done = False

    def update(self, points, now):
        if not points:
            self.start = None
            self.done = False
        if len(points) > 2 or (self.start and len(points) < 2):
            self.done = True
        if self.done or len(points) != 2:
            return
        x = sum(p[0] for p in points) / 2
        y = sum(p[1] for p in points) / 2
        if not self.start:
            self.start = x, y, now
            return
        sx, sy, t = self.start
        dx, dy = x - sx, y - sy
        if now - t > .85 or abs(dy) > .55:
            self.done = True
            return
        if abs(dx) < .06 or abs(dx) < .75 * abs(dy):
            return
        rightward = dx > 0
        # Mirror the starting position for leftward gestures.
        start = sx if rightward else 1 - sx
        if sy <= .35 and start <= .30 and abs(dy) <= .22:
            self.done = True
            return 'left' if rightward else 'right'
        # Near the sides, allow a short flick even with little travel left.
        distance = .06 if start <= .30 or start >= .70 else .10
        if abs(dx) >= distance and dy <= .22:
            self.done = True
            return 'close-right' if rightward else 'close-left'

def listen(path):
    fd = os.open(path, os.O_RDONLY)
    try:
        ranges = {}
        for axis in (X,Y):
            _, low, high, *_ = struct.unpack('6i', fcntl.ioctl(fd, 0x80184540 + axis, bytes(24)))
            ranges[axis] = low, high - low
        current, slots, active = 0, {}, set()
        gesture = Swipe()
        while data := os.read(fd, EVENT.size * 64):
            for sec, us, kind, code, value in EVENT.iter_unpack(data):
                if kind == 3:
                    if code == SLOT:
                        current = value
                    elif code == TRACK:
                        if value < 0:
                            active.discard(current)
                        else:
                            active.add(current)
                    elif code in ranges:
                        low, length = ranges[code]
                        slots.setdefault(current, {})[code] = (value - low) / length
                elif kind == 0 and code == 0:
                    pts = [(slots[i][X],slots[i][Y]) for i in active if len(slots.get(i,{})) == 2]
                    result = gesture.update(pts, sec + us / 1e6)
                    if result:
                        print(result, flush=True)
    finally:
        os.close(fd)

if __name__ == '__main__':
    while True:
        try:
            for path in Path('/sys/class/input').glob('event*'):
                if (path/'device/name').read_text().strip() == 'Apple MTP multi-touch':
                    listen('/dev/input/' + path.name)
        except OSError:
            pass
        time.sleep(2)
