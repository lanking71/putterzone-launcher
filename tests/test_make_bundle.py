"""tools/make_bundle.py 가 공용 매트 맞춤 파일(settings\\mat_shared.cfg)을 건드리지 않는지 시험해요.
실행: python tests/test_make_bundle.py
"""
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import make_bundle as mb  # noqa: E402

SHARED = "[mat]\nversion=1\nsaved_by=\"현장\"\n"


def write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


class Test(unittest.TestCase):
    def make_site(self, tmp: str):
        """현장에 깔려 있는 묶음: 공용 파일은 묶음 바로 아래 settings 와, 게임 폴더 안에도 둬요."""
        root = Path(tmp)
        dest = root / "putting_games"
        write(dest / "settings" / "mat_shared.cfg", SHARED)
        write(dest / "settings" / "mat_shared.cfg.bak", "옛날 값")
        write(dest / "settings" / "launcher.cfg", "현장 런처 설정")
        write(dest / "games" / "g1" / "g1.exe", "예전 exe")
        write(dest / "games" / "g1" / "mat_shared.cfg", SHARED)           # 게임 폴더에 있어도 지우지 않아요
        write(dest / "games" / "g1" / "settings" / "mat.cfg", "게임 설정")
        src = root / "g1_release"
        write(src / "g1.exe", "새 exe")
        write(src / "game.json", "{}")
        write(src / "mat_shared.cfg", "이 PC 의 값 (현장으로 가면 안 돼요)")
        write(src / "settings" / "mat.cfg", "이 PC 의 게임 설정")
        return dest, src

    def test_mirror_keeps_shared_files(self):
        with tempfile.TemporaryDirectory() as tmp:
            dest, src = self.make_site(tmp)
            before = mb.shared_snapshot(dest)
            self.assertEqual(len(before), 3)
            mb.mirror_game(src, dest / "games" / "g1")
            self.assertEqual((dest / "games" / "g1" / "g1.exe").read_text(encoding="utf-8"), "새 exe")  # 게임은 새로 복사
            self.assertEqual(mb.shared_changed(before, dest), [])
            self.assertEqual((dest / "games" / "g1" / "mat_shared.cfg").read_text(encoding="utf-8"), SHARED)
            self.assertEqual((dest / "games" / "g1" / "settings" / "mat.cfg").read_text(encoding="utf-8"), "게임 설정")

    def test_source_shared_file_is_not_copied(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            src = root / "g_release"
            write(src / "g.exe", "x")
            write(src / "mat_shared.cfg", "이 PC 의 값")
            write(src / "mat_shared.cfg.bak", "이 PC 의 값")
            fresh = root / "bundle" / "games" / "g"
            mb.mirror_game(src, fresh)
            self.assertTrue((fresh / "g.exe").is_file())
            self.assertFalse((fresh / "mat_shared.cfg").exists())
            self.assertFalse((fresh / "mat_shared.cfg.bak").exists())

    def test_zip_has_no_shared_file(self):
        with tempfile.TemporaryDirectory() as tmp:
            dest, _src = self.make_site(tmp)
            out = mb.make_zip(dest)
            names = zipfile.ZipFile(out).namelist()
            self.assertTrue(any(n.endswith("g1.exe") for n in names))
            self.assertFalse([n for n in names if "mat_shared" in n or "/settings/" in n], names)
            # zip 을 만들어도 현장 파일은 그대로예요
            self.assertEqual((dest / "settings" / "mat_shared.cfg").read_text(encoding="utf-8"), SHARED)

    def test_changed_or_deleted_is_detected(self):
        with tempfile.TemporaryDirectory() as tmp:
            dest, _src = self.make_site(tmp)
            before = mb.shared_snapshot(dest)
            self.assertEqual(mb.shared_changed(before, dest), [])
            write(dest / "settings" / "mat_shared.cfg", "덮어썼어요")
            self.assertEqual(mb.shared_changed(before, dest), [str(Path("settings") / "mat_shared.cfg")])
            (dest / "settings" / "mat_shared.cfg.bak").unlink()
            self.assertEqual(len(mb.shared_changed(before, dest)), 2)

    def test_no_dest_yet(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(mb.shared_snapshot(Path(tmp) / "nope"), {})


if __name__ == "__main__":
    unittest.main()
