"""현장 설치용 묶음(폴더 하나)을 한 번에 만들어요.

    python tools/make_bundle.py                 # 시험 → 런처 exe → 게임 복사 → 검사 → zip
    python tools/make_bundle.py --skip-tests    # 시험 건너뛰기 (급할 때)
    python tools/make_bundle.py --skip-launcher # 런처 exe 는 다시 안 만듦 (게임만 바뀌었을 때)
    python tools/make_bundle.py --no-zip        # zip 안 만듦
    python tools/make_bundle.py --lenient       # 경고(카드 그림 크기 등)는 봐줌 (오류는 안 됨)
    python tools/make_bundle.py --dest D:/putting_games --releases "D:/*_release"

하는 일
 1. 자동 시험 (런처 Godot 시험 + game.json 검사 시험)
 2. D:/*_release 폴더 중 game.json 이 있는 것을 **자동으로** 찾아요 (게임 이름을 여기 적지 않아요).
    game.json 이 없는 *_release 폴더는 "건너뜀"이라고 알려 줘요.
 3. 찾은 게임을 모두 check_game_json.py --strict 로 검사. 하나라도 틀리면 **아무것도 바꾸지 않고** 멈춰요.
 4. 런처를 내보내 <dest>/퍼트존퍼팅천국.exe
 5. 게임을 <dest>/games/<id>/ 로 복사. 이미 있는 settings\\ 는 덮어쓰지 않고, 새로 복사하지도 않아요.
    (이 PC 의 설정이 현장으로 가지 않게요.) 예전 zip, 임시 파일, console exe 는 빼요.
 6. 설치방법.txt 를 <dest> 에 넣어요.
 7. 현장 복사용 <dest>_YYYYMMDD.zip (settings 는 안 들어감)

공용 매트 맞춤 파일 settings\\mat_shared.cfg (게임들이 C 로 맞춘 값을 같이 쓰는 파일)는 **절대** 덮어쓰거나 지우지 않아요.
 - 묶음 폴더 바로 아래 settings\\ 는 만들기 내내 건드리지 않아요 (복사도, 지우기도, zip 도).
 - 게임 폴더 안이든 어디든 mat_shared.cfg(.bak/.tmp 포함)는 복사·zip 에 넣지 않고, 지우지도 않아요.
 - 끝날 때 만들기 전과 똑같은지 다시 확인하고, 달라졌으면 멈춰요.

끝나면 0, 문제가 있으면 1.
"""
import argparse
import datetime
import fnmatch
import glob
import json
import os
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import check_game_json  # noqa: E402

EXE_NAME = "퍼트존퍼팅천국.exe"
BAD = ("SCRIPT ERROR", "Parse Error")
# 묶음에 넣지 않는 것 (파일 이름 모양)
SKIP_FILES = ["*.zip", "*.console.exe", "*.tmp", "*.temp", "*.log", "*.bak", "*.pdb", "*.import",
              "Thumbs.db", "desktop.ini", ".DS_Store", "~*", "*.pyc"]
SKIP_DIRS = ["__pycache__", ".git", "export", "backup", "broken"]
TOP_LEVEL_SKIP_DIRS = ["settings"]   # 게임 폴더 바로 아래의 settings 는 따로 다뤄요
# 여러 게임이 같이 쓰는 매트 맞춤 파일(C 값). 현장 PC 의 값이라 묶음이 덮어쓰거나 지우면 안 돼요.
SHARED_MAT_FILE = "mat_shared.cfg"
SKIP_FILES.append(SHARED_MAT_FILE + "*")   # .bak / .tmp 도 (복사·zip 에서 빼요)


def say(text: str = "") -> None:
    print(text, flush=True)


def find_godot() -> str:
    env = os.environ.get("GODOT", "")
    if env and os.path.isfile(env):
        return env
    for pattern in ("D:/Godot*/*console.exe", "C:/Godot*/*console.exe", "D:/Godot*console.exe", "C:/Godot*console.exe"):
        found = sorted(glob.glob(pattern))
        if found:
            return found[-1]
    return shutil.which("godot") or ""


def is_shared_mat(name: str) -> bool:
    """mat_shared.cfg 와 그 .bak / .tmp 인지"""
    return name.startswith(SHARED_MAT_FILE)


def shared_snapshot(dest: Path) -> dict:
    """dest 아래(어디든)에 있는 mat_shared.cfg* 의 크기·수정 시각·내용 지문. 만들기 전후 비교용."""
    found = {}
    if dest.is_dir():
        for dirpath, _dirs, files in os.walk(dest):
            for name in files:
                if is_shared_mat(name):
                    p = Path(dirpath) / name
                    st = p.stat()
                    found[str(p.relative_to(dest))] = (st.st_size, st.st_mtime_ns, p.read_bytes())
    return found


def shared_changed(before: dict, dest: Path) -> list:
    """만들기 전에 있던 mat_shared.cfg* 중 사라졌거나 바뀐 것 (없으면 빈 목록)"""
    after = shared_snapshot(dest)
    return sorted(rel for rel, value in before.items() if after.get(rel) != value)


def skipped(name: str, is_dir: bool) -> bool:
    patterns = SKIP_DIRS if is_dir else SKIP_FILES
    return any(fnmatch.fnmatch(name, p) for p in patterns)


def run_godot(godot: str, args: list, timeout: int = 600) -> tuple:
    done = subprocess.run([godot, "--headless", "--path", str(ROOT)] + args, capture_output=True,
                          timeout=timeout, encoding="utf-8", errors="replace")
    return done.returncode, done.stdout + done.stderr


# ---------------- 1. 시험 ----------------

def run_tests(godot: str) -> bool:
    say("1) 자동 시험 ...")
    run_godot(godot, ["--import"], 300)
    ok = True
    for test in sorted((ROOT / "tests").glob("test_*.gd")):
        code, out = run_godot(godot, ["-s", "res://tests/" + test.name], 300)
        good = code == 0 and not any(w in out for w in BAD)
        say("   %s %s" % ("통과" if good else "실패", test.name))
        if not good:
            ok = False
            say("\n".join("      " + l for l in out.strip().splitlines()[-10:]))
    for test in sorted((ROOT / "tests").glob("test_*.py")):
        done = subprocess.run([sys.executable, str(test)], capture_output=True, encoding="utf-8", errors="replace")
        say("   %s %s" % ("통과" if done.returncode == 0 else "실패", test.name))
        if done.returncode != 0:
            ok = False
            say("\n".join("      " + l for l in (done.stdout + done.stderr).strip().splitlines()[-10:]))
    return ok


# ---------------- 2~3. 게임 찾기와 검사 ----------------

def discover(pattern: str) -> tuple:
    """(게임 목록 [(id, 폴더)], 건너뛴 폴더 목록, 오류 목록)"""
    games, skipped_dirs, errors = [], [], []
    for folder in sorted(glob.glob(pattern)):
        path = Path(folder)
        if not path.is_dir():
            continue
        if not (path / "game.json").is_file():
            skipped_dirs.append(str(path))
            continue
        try:
            gid = str(json.loads((path / "game.json").read_text(encoding="utf-8-sig")).get("id", ""))
        except (json.JSONDecodeError, AttributeError) as e:
            errors.append(f"{path}: game.json 을 못 읽어요 ({e})")
            continue
        games.append((gid, path))
    seen = {}
    for gid, path in games:
        if gid in seen:
            errors.append(f"id '{gid}' 가 두 폴더에 있어요: {seen[gid]} 와 {path}")
        seen[gid] = path
    return games, skipped_dirs, errors


def apply_exclude(games: list, extra: list) -> tuple:
    """제외 목록(tools/bundle_exclude.json + --exclude)에 있는 id 를 빼요. (남은 게임, 뺀 id 목록)"""
    ids = set(extra)
    f = Path(__file__).with_name("bundle_exclude.json")
    if f.is_file():
        ids |= {str(i) for i in json.loads(f.read_text(encoding="utf-8-sig")).get("exclude", [])}
    return [g for g in games if g[0] not in ids], sorted(ids)


def remove_excluded(dest: Path, excluded: list) -> None:
    """묶음 games\\ 안에 남아 있는 제외된 게임 폴더를 지워요."""
    for gid in excluded:
        d = dest / "games" / gid
        if d.is_dir() and d.parent.name == "games":
            shutil.rmtree(d)
            say("   %s: 묶음에서 지웠어요" % gid)


def check_all(games: list, lenient: bool) -> bool:
    ok = True
    for gid, path in games:
        errors, warnings = check_game_json.check(str(path))
        bad = errors or (warnings and not lenient)
        say("   %s %s (%s)" % ("틀림" if bad else "통과", gid, path))
        for e in errors:
            say("      오류: " + e)
        for w in warnings:
            say("      경고: " + w)
        ok = ok and not bad
    return ok


# ---------------- 4~6. 만들기 ----------------

def export_launcher(godot: str, dest: Path) -> bool:
    say("4) 런처 exe 내보내기 ...")
    out_dir = ROOT / "export"
    out_dir.mkdir(exist_ok=True)
    target = out_dir / EXE_NAME
    if target.exists():
        target.unlink()
    run_godot(godot, ["--import"], 300)
    code, out = run_godot(godot, ["--export-release", "Windows Desktop", str(target)], 900)
    if code != 0 or not target.is_file():
        say("   런처 내보내기 실패 (Godot 내보내기 틀 4.7.2 가 깔려 있나요?)")
        say("\n".join("      " + l for l in out.strip().splitlines()[-10:]))
        return False
    dest.mkdir(parents=True, exist_ok=True)
    shutil.copy2(target, dest / EXE_NAME)
    # 예전 이름으로 만든 런처 exe 가 남아 있으면 헷갈리니 지워요 (settings 는 그대로)
    for old in dest.glob("*.exe"):
        if old.name != EXE_NAME:
            old.unlink()
            say("   예전 런처 exe 를 지웠어요: %s" % old.name)
    say("   만들었어요: %s (%.0f MB)" % (dest / EXE_NAME, target.stat().st_size / 1e6))
    return True


def mirror_game(src: Path, dst: Path) -> tuple:
    """src → dst 로 맞춰요. settings 는 건드리지 않아요. (복사한 수, 지운 수)"""
    copied = removed = 0
    wanted = set()
    for dirpath, dirnames, filenames in os.walk(src):
        rel_dir = Path(dirpath).relative_to(src)
        dirnames[:] = [d for d in dirnames if not skipped(d, True)
                       and not (rel_dir == Path(".") and d in TOP_LEVEL_SKIP_DIRS)]
        for name in filenames:
            if skipped(name, False):
                continue
            rel = rel_dir / name
            wanted.add(rel)
            s, d = src / rel, dst / rel
            if not d.exists() or d.stat().st_size != s.stat().st_size or int(d.stat().st_mtime) != int(s.stat().st_mtime):
                d.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(s, d)
                copied += 1
    # 예전에 복사된 것 중 이제 없는(또는 빼기로 한) 파일을 지워요. settings 는 그대로 둬요.
    if dst.is_dir():
        for dirpath, dirnames, filenames in os.walk(dst):
            rel_dir = Path(dirpath).relative_to(dst)
            if rel_dir == Path("."):
                dirnames[:] = [d for d in dirnames if d not in TOP_LEVEL_SKIP_DIRS]
            for name in filenames:
                rel = rel_dir / name
                if is_shared_mat(name):
                    continue   # 공용 매트 맞춤 파일은 어디에 있든 지우지 않아요
                if rel not in wanted:
                    (dst / rel).unlink()
                    removed += 1
    return copied, removed


def copy_games(games: list, dest: Path) -> bool:
    say("5) 게임 복사 ...")
    games_dir = dest / "games"
    games_dir.mkdir(parents=True, exist_ok=True)
    for gid, src in games:
        dst = games_dir / gid
        copied, removed = mirror_game(src, dst)
        say("   %s: 복사 %d개, 지움 %d개 (settings 는 그대로)" % (gid, copied, removed))
    known = {gid for gid, _ in games}
    extra = [p.name for p in games_dir.iterdir() if p.is_dir() and p.name not in known]
    for name in extra:
        say("   알림: games\\%s 는 이번 목록에 없어요 (그대로 둬요)" % name)
    return True


def write_guide(dest: Path, games: list) -> None:
    text = (ROOT / "docs" / "설치방법.txt").read_text(encoding="utf-8")
    text += "\n\n[이 묶음]\n   만든 날: %s\n   게임: %s\n" % (
        datetime.date.today().isoformat(), ", ".join(gid for gid, _ in games) or "(없음)")
    (dest / "설치방법.txt").write_text(text, encoding="utf-8-sig")  # 메모장에서 한글이 안 깨지게
    say("6) 설치방법.txt 를 넣었어요")


def make_zip(dest: Path) -> Path:
    stamp = datetime.date.today().strftime("%Y%m%d")
    out = dest.parent / f"{dest.name}_{stamp}.zip"
    tmp = out.with_suffix(".zip.tmp")
    say("7) zip 만드는 중 (몇 분 걸릴 수 있어요) ...")
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for dirpath, dirnames, filenames in os.walk(dest):
            rel_dir = Path(dirpath).relative_to(dest)
            # 어느 깊이든 settings 폴더는 현장 설정이라 넣지 않아요
            dirnames[:] = [d for d in dirnames if d != "settings" and not skipped(d, True)]
            for name in filenames:
                if skipped(name, False):
                    continue
                z.write(Path(dirpath) / name, (Path(dest.name) / rel_dir / name).as_posix())
    if out.exists():
        out.unlink()
    tmp.rename(out)
    say("   만들었어요: %s (%.0f MB)" % (out, out.stat().st_size / 1e6))
    return out


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(errors="replace")
    ap = argparse.ArgumentParser(description="현장 설치용 묶음 만들기")
    ap.add_argument("--dest", default="D:/putting_games")
    ap.add_argument("--releases", default="D:/*_release", help="게임 폴더를 찾을 모양 (game.json 있는 것만)")
    ap.add_argument("--skip-tests", action="store_true")
    ap.add_argument("--skip-launcher", action="store_true")
    ap.add_argument("--no-zip", action="store_true")
    ap.add_argument("--exclude", action="append", default=[], help="묶음에서 뺄 게임 id (여러 번 가능). tools/bundle_exclude.json 도 읽어요")
    ap.add_argument("--lenient", action="store_true", help="경고는 봐줘요")
    args = ap.parse_args()
    dest = Path(args.dest)

    godot = find_godot()
    if not godot and not (args.skip_tests and args.skip_launcher):
        say("Godot 를 못 찾았어요. 환경 변수 GODOT 에 Godot_..._console.exe 경로를 넣어 주세요.")
        return 1
    if not args.skip_tests and not run_tests(godot):
        say("\n시험이 실패해서 멈췄어요. (급하면 --skip-tests)")
        return 1

    say("2) 게임 찾기: %s" % args.releases)
    games, skipped_dirs, errors = discover(args.releases)
    for p in skipped_dirs:
        say("   건너뜀 (game.json 없음): %s" % p)
    for e in errors:
        say("   오류: " + e)
    games, excluded = apply_exclude(games, args.exclude)
    if excluded:
        say("   묶음에서 뺌: %s" % ", ".join(excluded))
    say("   찾은 게임 %d개: %s" % (len(games), ", ".join(g for g, _ in games)))
    if errors or not games:
        say("\n게임 목록에 문제가 있어서 멈췄어요. 아무것도 바꾸지 않았어요.")
        return 1
    say("3) game.json 검사 (--strict%s)" % (", 경고는 봐줌" if args.lenient else ""))
    if not check_all(games, args.lenient):
        say("\n검사에 실패해서 멈췄어요. 아무것도 바꾸지 않았어요. 게임 저장소에서 /export 를 다시 해 보세요.")
        return 1

    shared_before = shared_snapshot(dest)   # 끝에서 공용 매트 맞춤 파일이 그대로인지 확인해요
    if args.skip_launcher:
        say("4) 런처 exe: 건너뜀 (--skip-launcher)")
        if not (dest / EXE_NAME).is_file():
            say("   그런데 %s 가 없어요." % (dest / EXE_NAME))
            return 1
    elif not export_launcher(godot, dest):
        return 1
    copy_games(games, dest)
    remove_excluded(dest, excluded)
    write_guide(dest, games)
    if not args.no_zip:
        make_zip(dest)
    broken = shared_changed(shared_before, dest)
    if broken:
        say("\n이상해요! 공용 매트 맞춤 파일이 바뀌거나 사라졌어요: %s" % ", ".join(broken))
        say("D:\\putting_games\\settings 를 확인해 주세요. (이 묶음을 현장에 복사하지 마세요)")
        return 1
    say("\n끝! %s 를 USB 로 복사하면 돼요. (또는 위의 zip)" % dest)
    return 0


if __name__ == "__main__":
    sys.exit(main())
