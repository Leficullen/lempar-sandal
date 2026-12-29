"""Makes the video of the opening film: draws every cut with Godot, a few parts
at a time, and lays the sound under it. Run from anywhere:

    python3 docs/intro/film/render.py [--rough] [folder for the pictures]

Needs Godot and ffmpeg. Pictures already in the folder are kept, so a run that
was stopped goes on where it was; delete a cut's pictures to have it drawn
again. Writes docs/intro/film.mp4, or with --rough a small, quick one to judge
the pace by, docs/intro/rough.mp4. Neither is kept in git."""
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


def cuts():
    """The script and the number of pictures of every cut, from CUTS in crew.gd."""
    table = re.findall(r'\["(\d\d)", "(act_\d)", "\w+", ([\d.]+),', (HERE / "crew.gd").read_text())
    return {cut: (act, round(float(long) * FPS)) for cut, act, long in table}


def picture(folder, shot, i):
    return folder / f"{shot}_{i:04d}.jpg"


def draw(folder, how, cut, act, first, last):
    width, every, fineness, _ = how
    wanted = [picture(folder, cut, i) for i in range(first, last, every)]
    if all(one.exists() for one in wanted):
        return
    log = folder / f"{cut}_{first}.log"
    with open(log, "w") as out:
        subprocess.run(["godot", "--path", str(ROOT / "client"), "-s", f"../docs/intro/film/{act}.gd", "--rendering-method", "forward_plus",
                        "--fixed-fps", str(FPS), "--resolution", "64x64", "--", str(folder), cut, str(width), str(every), str(fineness), str(first), str(last)],
                       stdout=out, stderr=out, timeout=900)
    text = log.read_text()
    if "SCRIPT ERROR" in text or not all(one.exists() for one in wanted):
        raise RuntimeError(f"cut {cut}, pictures {first} to {last}:\n{text[-2000:]}")
    print(f"cut {cut}: {first} to {last}", flush=True)


def main():
    args = sys.argv[1:]
    rough = "--rough" in args
    keep = [Path(arg) for arg in args if arg != "--rough"]
    how = (1280, 2, 1.0, 5) if rough else (1920, 1, 2.0, 3)  # width, every nth picture, fineness, how many Godots
    every = how[1]
    all_cuts = cuts()
    with tempfile.TemporaryDirectory() as tmp:
        folder = keep[0] if keep else Path(tmp)
        folder.mkdir(parents=True, exist_ok=True)
        with ThreadPoolExecutor(how[3]) as pool:
            parts = [pool.submit(draw, folder, how, cut, act, first, min(first + PART, long)) for cut, (act, long) in all_cuts.items() for first in range(0, long, PART)]
            for part in parts:
                part.result()
        starts, at = {}, 0
        with open(Path(tmp) / "list.txt", "w") as out:
            for cut, (_, long) in all_cuts.items():
                starts[cut] = at / FPS
                at += long
                out.writelines(f"file '{picture(folder.resolve(), cut, i)}'\nduration {every / FPS:.6f}\n" for i in range(0, long, every))
        sounds.mix(Path(tmp), starts, at / FPS)
        target = HERE.parent / ("rough.mp4" if rough else "film.mp4")
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", f"{tmp}/list.txt", "-i", f"{tmp}/sound.wav",
                        "-vf", "scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p", "-r", str(FPS // every), "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
                        "-c:v", "libx264", "-crf", "21", "-preset", "medium", "-c:a", "aac", "-b:a", "192k", "-t", f"{at / FPS:.3f}", "-movflags", "+faststart", str(target)], check=True)
    print(target)


if __name__ == "__main__":
    main()
