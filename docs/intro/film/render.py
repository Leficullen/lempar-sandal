"""Makes the video of the opening film's finished shots: draws them with Godot,
all at once, and adds the game's own sounds. Run from anywhere:

    python3 docs/intro/film/render.py [width]

Needs Godot and ffmpeg. Writes docs/intro/shots-1-3.mp4, which is not kept in git."""
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
SOUNDS = ROOT / "client" / "sounds"
FPS = 24
FRAMES = {"1": 77, "2": 72, "3": 82}  # LENGTH in film.gd
TWO = FRAMES["1"] / FPS
THREE = TWO + FRAMES["2"] / FPS
HIT = THREE + 0.72
END = sum(FRAMES.values()) / FPS
# sound, when it starts, how loud, for how long
CUES = [
    ("ambience", 0.0, 0.7, END), ("music_menu", 0.0, 0.42, HIT),
    ("step1", 0.16, 0.5, None), ("step2", 0.42, 0.5, None), ("step3", 0.67, 0.5, None), ("step4", 0.95, 0.6, None),
    ("throw1", 1.09, 0.6, None), ("land1", 1.75, 0.55, None), ("cheer2", 1.78, 0.32, 1.3), ("catch", 2.18, 0.5, None),
    ("place3", TWO + 0.90, 1.0, None), ("cheer1", TWO + 1.52, 0.42, 0.9), ("throw3", TWO + 2.2, 0.7, None),
    ("throw2", THREE, 0.9, None), ("knockdown1", HIT, 1.3, None), ("hit1", HIT, 1.1, None), ("knockdown2", HIT + 0.02, 0.8, None),
    ("land2", HIT + 1.34, 0.7, None), ("land1", HIT + 1.55, 0.6, None), ("land1", HIT + 1.68, 0.5, None),
]
# A hen, made from a warbling tone.
HEN = ("aevalsrc='0.22*(sin(2*PI*(900+500*sin(2*PI*9*t))*t)+0.5*sin(2*PI*(1800+700*sin(2*PI*9*t))*t))*exp(-3*t)*(0.4+0.6*abs(sin(2*PI*7*t)))'"
       f":d=1.1:s=48000,highpass=f=600,aformat=channel_layouts=stereo,adelay={int((HIT + 0.18) * 1000)}:all=1,volume=0.5[hen];")


def draw(folder, width):
    runs = {}
    try:
        for shot in FRAMES:
            log = open(folder / f"{shot}.log", "w")
            runs[shot] = subprocess.Popen(
                ["godot", "--path", str(ROOT / "client"), "-s", "../docs/intro/film/film.gd", "--rendering-method", "forward_plus",
                 "--fixed-fps", str(FPS), "--resolution", "64x64", "--", str(folder), shot, str(width)], stdout=log, stderr=log)
        for shot, run in runs.items():
            run.wait(timeout=240)
            made = len(list(folder.glob(f"{shot}_*.png")))
            text = (folder / f"{shot}.log").read_text()
            if run.returncode or made != FRAMES[shot] or "ERROR" in text:
                sys.exit(f"shot {shot}: {made} of {FRAMES[shot]} frames\n{text[-2000:]}")
    finally:
        for run in runs.values():
            run.kill()


def mix(target):
    inputs, graph = [], HEN
    for i, (name, at, loud, long) in enumerate(CUES):
        inputs += ["-i", str(SOUNDS / f"{name}.wav")]
        cut = f"atrim=0:{long:.3f},afade=t=out:st={long - (0.03 if name == 'music_menu' else 0.3):.3f}:d={0.03 if name == 'music_menu' else 0.3}," if long else ""
        graph += f"[{i}]{cut}aresample=48000,aformat=channel_layouts=stereo,volume={loud},adelay={int(at * 1000)}:all=1[a{i}];"
    graph += "".join(f"[a{i}]" for i in range(len(CUES))) + f"[hen]amix=inputs={len(CUES) + 1}:normalize=0,alimiter=limit=0.9,atrim=0:{END:.3f}[out]"
    subprocess.run(["ffmpeg", "-y", "-v", "error", *inputs, "-filter_complex", graph, "-map", "[out]", str(target)], check=True)


def main():
    width = int(sys.argv[1]) if len(sys.argv) > 1 else 1920
    target = HERE.parent / "shots-1-3.mp4"
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        draw(folder, width)
        mix(folder / "sound.wav")
        n = 0
        for shot in FRAMES:
            for i in range(FRAMES[shot]):
                (folder / f"{shot}_{i:03d}.png").rename(folder / f"all_{n:04d}.png")
                n += 1
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-framerate", str(FPS), "-i", str(folder / "all_%04d.png"), "-i", str(folder / "sound.wav"),
                        "-vf", "scale=out_color_matrix=bt709,format=yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
                        "-c:v", "libx264", "-crf", "17", "-preset", "medium", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", str(target)], check=True)
    print(target)


if __name__ == "__main__":
    main()
