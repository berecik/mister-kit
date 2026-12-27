# Simulator tests of MyCore: make test   (one test: make test T=keyboard). Pictures and logs: sim/out/.
# ROM images are not in the repository: a test that needs one should skip when the file is missing, e.g.
#   ROM = os.path.join(ROOT, "roms", "boot.rom");  pytest.mark.skipif(not os.path.exists(ROM), reason="no ROM")
import struct, wave
from simtest import OUT, run

# fields of the debug strip (see rtl/mycore.sv): {last_code[8], key_count[8], file_sum[16], pressed, file_index[3], A}
def fields(strip):
    return dict(code=strip >> 32, count=(strip >> 24) & 0xFF, sum=(strip >> 8) & 0xFFFF, pressed=(strip >> 7) & 1,
                index=(strip >> 4) & 7, mark=strip & 15)


def test_start():
    r = run(ms=60, name="start")
    assert r.size == (640, 360)
    assert fields(r.strip) == dict(code=0, count=0, sum=0, pressed=0, index=0, mark=0xA)
    assert r.pixel(10, 100) == (0xC0, 0xC0, 0xC0)      # first bar: white
    assert r.pixel(630, 100) == (0, 0xC0, 0xC0)        # last bar: cyan
    assert r.pixel(320, 180) == (0xFF, 0xFF, 0xFF)     # the square in the middle


def test_keyboard():
    r = run(ms=80, keys="5:a,+20:enter", args=["--hold", "10"], name="keyboard")   # the picture is the last whole frame
    f = fields(r.strip)
    assert (f["code"], f["count"], f["pressed"]) == (0x5A, 2, 0)
    assert r.value("keys") == 2


def test_key_held():
    assert fields(run(ms=40, keys="5:down:space", name="key_held").strip)["pressed"] == 1


def test_arrows_move_the_square():
    r = run(ms=80, keys="5:right,+10:right,+10:down", args=["--hold", "5"], name="arrows")
    assert r.pixel(320 + 16, 180 + 8) == (0xFF, 0xFF, 0xFF)
    assert r.pixel(314, 180) != (0xFF, 0xFF, 0xFF)


def test_reset_clears_keys():
    assert fields(run(ms=60, keys="5:a,+20:reset", name="reset").strip)["count"] == 0


def test_load_file(tmp_path):
    f = tmp_path / "data.bin"
    f.write_bytes(bytes(range(256)) * 4)
    r = run(ms=60, keys=f"5:load:{f}", name="load")
    assert (fields(r.strip)["sum"], fields(r.strip)["index"]) == (sum(range(256)) * 4 & 0xFFFF, 1)


def test_boot_rom(tmp_path):
    f = tmp_path / "boot.rom"
    f.write_bytes(b"\x01\x02\x03\xff")
    r = run(ms=60, rom=str(f), name="boot_rom")
    assert (fields(r.strip)["sum"], fields(r.strip)["index"]) == (0x105, 0)


def test_sound_while_a_key_is_held():
    name = f"{OUT}/sound.wav"
    run(ms=60, keys="20:down:a,+20:up:a", name="sound", args=["--wav", name])
    with wave.open(name) as w:
        s = struct.unpack(f"<{w.getnframes()}h", w.readframes(w.getnframes()))
    quiet, loud = s[: 48 * 18], s[48 * 22 : 48 * 38]
    assert not any(quiet) and min(loud) == -0x2000 and max(loud) == 0x2000
    assert 30 <= sum(1 for a, b in zip(loud, loud[1:]) if (a < 0) != (b < 0)) <= 34   # 1 kHz for 16 ms
