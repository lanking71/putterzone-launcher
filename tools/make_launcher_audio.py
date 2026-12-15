"""런처 소리를 ElevenLabs 로 만들고, 숫자로 재서 가장 좋은 후보를 알아서 골라요.

    python tools/make_launcher_audio.py generate           # 소리마다 후보 3개 만들기 (크레딧을 써요. 이미 있으면 건너뜀)
    python tools/make_launcher_audio.py pick               # 후보를 재서 하나 고르고 assets/sfx/ 로 다듬어 저장
    python tools/make_launcher_audio.py all                # generate + pick
    python tools/make_launcher_audio.py generate --only tap,tab    # 일부만
    python tools/make_launcher_audio.py generate --force   # 다시 만들기

API 키는 프로젝트 폴더 .env 의 ELEVENLABS_API_KEY 한 줄로만 읽어요 (화면에 찍지 않고, git 에 안 올라가요).
후보는 audio_candidates/ (git 에 안 올림), 고른 소리는 assets/sfx/<이름>.mp3, 점수는 tools/audio_scores.json.

소리 목록 (이름: 용도)
  tap      카드 누름        tab    분류 탭 바꾸기     page    쪽 넘기기
  fanfare  게임 시작 팡파레  welcome 런처로 돌아왔을 때 "어서 와요!" (목소리)
  music    은은한 배경 음악 (끊김 없이 반복되게 이어 붙여요)
고르는 기준(점수가 낮을수록 좋아요): 길이가 목표와 가까움, 소리가 바로 시작함(앞 무음 짧음),
  깨지지(클리핑) 않음, 소리 크기가 알맞음, 끝이 뚝 끊기지 않음. 음악은 처음과 끝의 크기가 비슷할수록 좋음.
ffmpeg 와 numpy 가 필요해요.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
CAND = ROOT / "audio_candidates"
OUT = ROOT / "assets" / "sfx"
SCORES = ROOT / "tools" / "audio_scores.json"
RATE = 44100
OUTPUT_FORMAT = "mp3_44100_128"
INFLUENCE = [0.35, 0.55, 0.75]
# 목소리: 밝은 누나(Haeun), 씩씩한 아이(Sena), 진행자(Daniel). 후보 3개는 이 세 목소리로 만들어요.
VOICES = ["nMMuB1GJKX8pVED6FALk", "vJ170fCwESgE1tjW39So", "onwK4e9ZLuTAKqWW03F9"]

# 이름: (종류, 설명 또는 멘트, 목표 길이(초), 목표 소리 크기(RMS dBFS), 마지막 크기 맞추기(LUFS 비슷한 값))
ITEMS = {
    "tap": ("sfx", "short soft glossy UI tap with a tiny sparkle, game card select, clean, crisp, no music", 0.6, -22.0),
    "tab": ("sfx", "gentle soft pop whoosh for switching tabs in a kids game menu, short and light, no music", 0.5, -23.0),
    "page": ("sfx", "quick smooth swish of a card sliding sideways, soft whoosh with a subtle sparkle tail, no music", 0.8, -22.0),
    "fanfare": ("sfx", "short cheerful triumphant game start fanfare, bright brass and glittering sparkle, energetic, ends cleanly", 2.2, -18.0),
    "welcome": ("voice", "어서 와요!", 1.1, -20.0),
    "music": ("music", "calm dreamy ambient arcade lobby background loop, soft warm pads and light gentle marimba, slow, no drums, seamless loop", 22.0, -30.0),
}


def read_key() -> str:
    env = ROOT / ".env"
    if env.is_file():
        for raw in env.read_text(encoding="utf-8-sig").splitlines():
            line = raw.strip()
            if line.startswith("export "):
                line = line[7:].strip()
            name, sep, value = line.partition("=")
            if sep and name.strip() == "ELEVENLABS_API_KEY":
                return value.strip().strip('"').strip("'")
    return ""


def request(url: str, body: dict, key: str, what: str) -> bytes:
    data = json.dumps(body).encode("utf-8")
    req = urllib.request.Request(url, data=data, method="POST", headers={
        "xi-api-key": key, "Content-Type": "application/json", "Accept": "audio/mpeg"})
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=120) as res:
                return res.read()
        except urllib.error.HTTPError as err:
            text = err.read().decode("utf-8", "replace").replace(key, "***")
            if err.code == 429 and attempt < 3:
                time.sleep(3 * (attempt + 1))
                continue
            raise RuntimeError("%s 실패 (HTTP %d): %s" % (what, err.code, text[:300]))
        except (urllib.error.URLError, TimeoutError) as err:
            if attempt < 3:
                time.sleep(2)
                continue
            raise RuntimeError("%s: 인터넷 연결 실패 (%s)" % (what, err))
    raise RuntimeError(what + ": 알 수 없는 문제")


def generate(only: list, force: bool) -> None:
    key = read_key()
    if not key:
        sys.exit("키가 없어요. 프로젝트 폴더 .env 에 ELEVENLABS_API_KEY=... 한 줄을 넣어 주세요.")
    CAND.mkdir(exist_ok=True)
    for name, (kind, text, seconds, _) in ITEMS.items():
        if only and name not in only:
            continue
        for i, letter in enumerate("abc"):
            path = CAND / f"{name}_{letter}.mp3"
            if path.exists() and not force:
                print("건너뜀(이미 있음):", path.name)
                continue
            print("만드는 중:", path.name, flush=True)
            if kind == "voice":
                audio = request("https://api.elevenlabs.io/v1/text-to-speech/%s?output_format=%s" % (VOICES[i], OUTPUT_FORMAT),
                                {"text": text, "model_id": "eleven_multilingual_v2"}, key, "음성")
            else:
                body = {"text": text, "duration_seconds": seconds, "prompt_influence": INFLUENCE[i]}
                if kind == "music":
                    body.update({"loop": True, "model_id": "eleven_text_to_sound_v2"})
                try:
                    audio = request("https://api.elevenlabs.io/v1/sound-generation?output_format=" + OUTPUT_FORMAT, body, key, "효과음")
                except RuntimeError as e:
                    if kind == "music" and "HTTP 422" in str(e):   # loop 를 못 받으면 빼고 다시
                        body.pop("loop", None)
                        body.pop("model_id", None)
                        audio = request("https://api.elevenlabs.io/v1/sound-generation?output_format=" + OUTPUT_FORMAT, body, key, "효과음")
                    else:
                        raise
            path.write_bytes(audio)


# ---------------------------------------------------------------- 재기

def decode(path: Path) -> np.ndarray:
    """mp3 → 모노 float (-1~1), 44.1kHz"""
    done = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"],
                          capture_output=True)
    if done.returncode != 0:
        raise RuntimeError("ffmpeg 로 못 읽었어요: %s" % path.name)
    return np.frombuffer(done.stdout, dtype=np.float32).copy()


def db(x: float) -> float:
    return 20.0 * np.log10(max(float(x), 1e-6))


def analyze(x: np.ndarray, kind: str, target_sec: float, target_rms: float) -> dict:
    n = len(x)
    dur = n / RATE
    peak = db(np.max(np.abs(x))) if n else -120.0
    win = int(RATE * 0.01)
    env = np.sqrt(np.convolve(x * x, np.ones(win) / win, mode="same")) if n else np.zeros(1)
    loud = env > 10 ** (-40 / 20)
    first = int(np.argmax(loud)) / RATE if loud.any() else dur
    last = (n - int(np.argmax(loud[::-1]))) / RATE if loud.any() else 0.0
    active = x[int(first * RATE):int(last * RATE)] if last > first else x
    rms = db(np.sqrt(np.mean(active * active))) if len(active) else -120.0
    clip = float(np.mean(np.abs(x) > 0.999)) if n else 1.0
    tail = db(np.sqrt(np.mean(x[-int(RATE * 0.05):] ** 2))) if n > RATE * 0.05 else 0.0
    head1 = db(np.sqrt(np.mean(x[:RATE] ** 2))) if n > RATE else rms
    tail1 = db(np.sqrt(np.mean(x[-RATE:] ** 2))) if n > RATE else rms
    return {"duration": round(dur, 2), "peak_db": round(peak, 1), "rms_db": round(rms, 1),
            "lead_sec": round(first, 3), "clip": round(clip, 5), "tail_db": round(tail, 1),
            "loop_gap_db": round(abs(head1 - tail1), 1)}


def score(m: dict, kind: str, target_sec: float, target_rms: float) -> float:
    s = 0.0
    if kind == "music":
        s += abs(m["duration"] - target_sec) / target_sec * 5
    else:
        s += abs(m["duration"] - target_sec) / target_sec * 10     # 길이가 목표와 가까울수록
    s += max(0.0, m["lead_sec"] - 0.03) * 60                       # 앞이 비면 반응이 굼떠 보여요
    s += m["clip"] * 4000                                          # 깨짐
    s += max(0.0, m["peak_db"] + 1.0) * 3                          # 너무 큰 꼭대기
    s += abs(m["rms_db"] - target_rms) * 0.6                       # 알맞은 크기
    if kind != "music":
        s += max(0.0, m["tail_db"] + 40.0) * 0.4                   # 끝이 뚝 끊기면 딱 소리가 나요
    else:
        s += m["loop_gap_db"] * 1.5                                # 처음과 끝 크기가 비슷해야 이어 붙이기 좋아요
    return round(s, 2)


def finish(name: str, kind: str, x: np.ndarray, target_rms: float) -> Path:
    """고른 소리를 다듬어요: 앞 무음 자르기, 소리 크기 맞추기, 끝 부드럽게, 음악은 끊김 없이 이어 붙이기."""
    win = int(RATE * 0.005)
    env = np.abs(x)
    idx = np.argmax(env > 10 ** (-45 / 20))
    x = x[max(0, idx - int(RATE * 0.005)):]
    if kind == "music":
        overlap = int(RATE * 2.0)
        if len(x) > overlap * 3:
            head, tail = x[:overlap], x[-overlap:]
            fade = np.linspace(0, 1, overlap, dtype=np.float32)
            body = x[:-overlap].copy()
            body[:overlap] = head * fade + tail * (1 - fade)   # 끝 → 처음으로 부드럽게 겹쳐서 반복해도 안 끊겨요
            x = body
    else:
        f = min(int(RATE * 0.03), len(x) // 4)
        x[-f:] *= np.linspace(1, 0, f, dtype=np.float32)       # 끝을 30ms 로 줄여서 딱 소리 없애기
    active = x[np.abs(x) > 10 ** (-40 / 20)]
    cur = db(np.sqrt(np.mean(active * active))) if len(active) else target_rms
    gain = 10 ** ((target_rms - cur) / 20)
    peak = np.max(np.abs(x)) * gain
    if peak > 0.89:
        gain *= 0.89 / peak                                     # 꼭대기가 -1dB 넘지 않게
    x = np.clip(x * gain, -1.0, 1.0)
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / f"{name}.mp3"
    pcm = (x * 32767).astype("<i2").tobytes()
    done = subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-",
                           "-b:a", "128k", str(out)], input=pcm, capture_output=True)
    if done.returncode != 0:
        raise RuntimeError(done.stderr.decode("utf-8", "replace")[:300])
    return out


def pick(only: list) -> None:
    result = json.loads(SCORES.read_text(encoding="utf-8")) if SCORES.is_file() else {}
    for name, (kind, _, seconds, target_rms) in ITEMS.items():
        if only and name not in only:
            continue
        rows = []
        for letter in "abc":
            path = CAND / f"{name}_{letter}.mp3"
            if not path.is_file():
                continue
            x = decode(path)
            m = analyze(x, kind, seconds, target_rms)
            m["score"] = score(m, kind, seconds, target_rms)
            m["candidate"] = letter
            rows.append((m, x))
        if not rows:
            print("후보가 없어요:", name)
            continue
        rows.sort(key=lambda r: r[0]["score"])
        best, x = rows[0]
        out = finish(name, kind, x, target_rms)
        result[name] = {"picked": best["candidate"], "candidates": [r[0] for r in rows]}
        print("%-8s 고른 것: %s  (점수 %s)  후보 점수: %s" % (
            name, best["candidate"], best["score"], ", ".join("%s=%s" % (r[0]["candidate"], r[0]["score"]) for r in rows)))
    SCORES.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")


def main() -> None:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(errors="replace")
    ap = argparse.ArgumentParser(description="런처 소리 만들기·고르기")
    ap.add_argument("command", choices=["generate", "pick", "all"])
    ap.add_argument("--only", default="")
    ap.add_argument("--force", action="store_true")
    args = ap.parse_args()
    only = [s for s in args.only.split(",") if s]
    if not shutil.which("ffmpeg"):
        sys.exit("ffmpeg 를 못 찾았어요. (PATH 에 ffmpeg 폴더를 넣어 주세요)")
    if args.command in ("generate", "all"):
        generate(only, args.force)
    if args.command in ("pick", "all"):
        pick(only)


if __name__ == "__main__":
    main()
