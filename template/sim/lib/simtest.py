# simtest.py: helper for the simulator tests (pytest). Shared by all cores (change it in mister-kit).
#   r = run(ms=60, keys="20:a", name="key")   ->  r.out (text), r.png (path), r.crc, r.size, r.strip, r.pixel(x, y)
# The simulator runs in the project folder, as Quartus does, so $readmemh("rtl/x.hex") finds the same files.
import os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "sim", "out")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import strip as _strip  # noqa: E402


class Result:
    def __init__(self, out, png):
        self.out, self.png = out, png
        m = re.search(r"frames (\d+)  picture (\d+)x(\d+)  crc ([0-9A-F]{8})", out)
        self.frames = int(m.group(1)) if m else 0
        self.size = (int(m.group(2)), int(m.group(3))) if m else (0, 0)
        self.crc = m.group(4) if m else ""
        self._pixels = None

    @property
    def pixels(self):
        if self._pixels is None:
            self._pixels = _strip.read_png(self.png)
        return self._pixels

    def pixel(self, x, y):
        w, h, rows = self.pixels
        return tuple(rows[y][x * 3 : x * 3 + 3])

    @property
    def strip(self):
        """The debug strip as a number (None when it is not in the picture)."""
        return _strip.read_strip(self.pixels)

    def value(self, label):
        """A hex number that follows a label in the report line, e.g. value("file sum")."""
        m = re.search(re.escape(label) + r"\s+([0-9A-Fa-f]+)", self.out)
        return int(m.group(1), 16) if m else None


def run(ms=100, keys="", rom=None, name="test", env=None, args=(), binary="sim/obj_dir/sim", timeout=600):
    os.makedirs(OUT, exist_ok=True)
    png = os.path.join(OUT, name + ".png")
    cmd = [os.path.join(ROOT, binary), "--ms", str(ms), "--png", png]
    if keys:
        cmd += ["--keys", keys]
    if rom:
        cmd += ["--rom", rom]
    cmd += list(args)
    p = subprocess.run(cmd, cwd=ROOT, env={**os.environ, **{k: str(v) for k, v in (env or {}).items()}},
                       capture_output=True, text=True, timeout=timeout)
    with open(os.path.join(OUT, name + ".log"), "w") as f:
        f.write(" ".join(cmd) + "\n" + p.stdout + p.stderr)
    assert p.returncode == 0, f"simulator failed ({p.returncode}):\n{p.stdout}{p.stderr}"
    return Result(p.stdout, png)
