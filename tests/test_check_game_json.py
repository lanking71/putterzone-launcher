"""tools/check_game_json.py 시험. 실행: python tests/test_check_game_json.py"""
import json
import struct
import sys
import tempfile
import unittest
import zlib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import check_game_json as c  # noqa: E402

GOOD = {"id": "bowling", "name": "볼링", "exe": "b.exe", "category": ["sports"], "players": [1, 4],
        "cover": "cover.png", "preview": "preview.png", "version": "1.0.0", "added": "2026-12-15"}


def png(path: Path, w: int, h: int) -> None:
    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))
    raw = b"".join(b"\x00" + b"\x00\x00\x00" * w for _ in range(h))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))


def make(tmp: str, **change) -> str:
    root = Path(tmp)
    data = dict(GOOD)
    data.update(change)
    for k in [k for k, v in change.items() if v is None]:
        data.pop(k)
    (root / "game.json").write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
    (root / "b.exe").write_bytes(b"x")
    png(root / "cover.png", 600, 800)
    png(root / "preview.png", 1920, 1080)
    (root / "voice_start.mp3").write_bytes(b"x")
    return tmp


class Test(unittest.TestCase):
    def run_check(self, **change):
        with tempfile.TemporaryDirectory() as tmp:
            return c.check(make(tmp, **change))

    def test_good(self):
        self.assertEqual(self.run_check(), ([], []))

    def test_missing_fields(self):
        for key in c.REQUIRED:
            errors, _ = self.run_check(**{key: None})
            self.assertTrue(errors, key)

    def test_bad_id_and_players(self):
        self.assertTrue(self.run_check(id="Bowling 1")[0])
        self.assertTrue(self.run_check(players=[3, 1])[0])
        self.assertTrue(self.run_check(players=[0, 2])[0])
        self.assertTrue(self.run_check(players=["1", "4"])[0])

    def test_name_en(self):
        self.assertEqual(self.run_check(name_en="BOWLING"), ([], []))   # 영어 이름은 있어도 되고
        self.assertEqual(self.run_check(name_en=None), ([], []))        # 없어도 돼요
        self.assertTrue(self.run_check(name_en=5)[0])                    # 글자가 아니면 오류

    def test_exe(self):
        self.assertTrue(self.run_check(exe="../x.exe")[0])
        self.assertTrue(self.run_check(exe="none.exe")[0])

    def test_warnings_only(self):
        errors, warnings = self.run_check(version=None, added=None)
        self.assertEqual(errors, [])
        self.assertEqual(len(warnings), 2)

    def test_cover_size_warning(self):
        with tempfile.TemporaryDirectory() as tmp:
            make(tmp)
            png(Path(tmp) / "cover.png", 100, 100)
            errors, warnings = c.check(tmp)
        self.assertEqual(errors, [])
        self.assertTrue(any("600×800" in w for w in warnings))

    def test_no_file_and_broken(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertTrue(c.check(tmp)[0])
            (Path(tmp) / "game.json").write_text("{ 깨짐", encoding="utf-8")
            self.assertTrue(c.check(tmp)[0])


if __name__ == "__main__":
    unittest.main()
