"""Makes the video of the opening film: draws every shot with Godot, a few parts
at a time, and lays the sound under it. Run from anywhere:

    python3 docs/intro/film/render.py [folder for the pictures] [width]

Needs Godot and ffmpeg. Pictures already in the folder are kept, so a run that
was stopped goes on where it was; delete a shot's pictures to have it drawn
again. Writes docs/intro/film.mp4, which is not kept in git."""
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import sounds

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
FPS = 60
PART = 100  # pictures drawn by one Godot
AT_ONCE = 3
SCRIPT = {**{str(n): "act_1" for n in range(1, 4)}, **{str(n): "act_2" for n in range(4, 10)},
          **{str(n): "act_3" for n in range(10, 15)}, "15": "act_4", "16": "act_4"}  # 16 is the leap and the name


def lengths():
    """How many pictures each shot has, from LENGTH in crew.gd."""
    table = re.search(r"const LENGTH := \{(.*?)\}", (HERE / "crew.gd").read_text(), re.S).group(1)
    return {shot: round(float(long) * FPS) for shot, long in re.findall(r'"(\d+)": ([\d.]+)', table)}


def picture(folder, shot, i):
    return folder / f"{shot}_{i:04d}.jpg"


def draw(folder, width, shot, first, last):
    if all(picture(folder, shot, i).exists() for i in range(first, last)):
        return
    log = folder / f"{shot}_{first}.log"
    with open(log, "w") as out:
        subprocess.run(["godot", "--path", str(ROOT / "client"), "-s", f"../docs/intro/film/{SCRIPT[shot]}.gd", "--rendering-method", "forward_plus",
                        "--fixed-fps", str(FPS), "--resolution", "64x64", "--", str(folder), shot, str(width), "1", "2.0", str(first), str(last)],
                       stdout=out, stderr=out, timeout=900)
    text = log.read_text()
    if "SCRIPT ERROR" in text or not all(picture(folder, shot, i).exists() for i in range(first, last)):
        raise RuntimeError(f"shot {shot}, pictures {first} to {last}:\n{text[-2000:]}")
    print(f"shot {shot}: {first} to {last}", flush=True)


def main():
    keep = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    width = int(sys.argv[2]) if len(sys.argv) > 2 else 1920
    long = lengths()
    with tempfile.TemporaryDirectory() as tmp:
        folder = keep or Path(tmp)
        folder.mkdir(parents=True, exist_ok=True)
        with ThreadPoolExecutor(AT_ONCE) as pool:
            parts = [pool.submit(draw, folder, width, shot, first, min(first + PART, long[shot])) for shot in SCRIPT for first in range(0, long[shot], PART)]
            for part in parts:
                part.result()
        starts, at = {}, 0
        with open(Path(tmp) / "list.txt", "w") as out:
            for shot in SCRIPT:
                starts[shot] = at / FPS
                at += long[shot]
                out.writelines(f"file '{picture(folder.resolve(), shot, i)}'\nduration {1 / FPS:.6f}\n" for i in range(long[shot]))
        sounds.mix(Path(tmp), starts, at / FPS)
        target = HERE.parent / "film.mp4"
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", f"{tmp}/list.txt", "-i", f"{tmp}/sound.wav",
                        "-vf", "scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p", "-r", str(FPS), "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
                        "-c:v", "libx264", "-crf", "21", "-preset", "medium", "-c:a", "aac", "-b:a", "192k", "-t", f"{at / FPS:.3f}", "-movflags", "+faststart", str(target)], check=True)
    print(target)


if __name__ == "__main__":
    main()
