"""Makes the copies of the opening film and of the round behind the title that players
see, from docs/intro/film.mp4 and title.mp4:

    python3 docs/intro/film/web.py [name ...]

They go to docs/intro/web, which is not kept in git: the web page plays them from a
storage bucket. A browser keeps a film for a long time, so a changed film needs a new
VERSION, and with it new names; client/web/film.js asks for them."""
import subprocess
import sys
from pathlib import Path

INTRO = Path(__file__).resolve().parents[1]
VERSION = 1
SOUND = ["-c:a", "aac", "-b:a", "128k", "-ac", "2"]
H264 = ["-c:v", "libx264", "-preset", "slow", "-profile:v", "high", "-g", "120"]
FILMS = {"intro": ("film.mp4", SOUND), "title": ("title.mp4", ["-an"])}
COPIES = {
    # Where AV1 plays: twice the picture of the next one for nearly the same size.
    "1080": ["-c:v", "libsvtav1", "-preset", "6", "-crf", "48", "-g", "120", "-svtav1-params", "tune=0"],
    # Everywhere else. The ceilings keep the busiest cuts from stopping to load.
    "720": ["-vf", "scale=1280:-2:flags=lanczos", *H264, "-crf", "27", "-maxrate", "5M", "-bufsize", "10M"],
    # Slow connections.
    "540": ["-vf", "scale=960:-2:flags=lanczos", *H264, "-crf", "28", "-maxrate", "2800k", "-bufsize", "5600k"],
}


def main():
    folder = INTRO / "web"
    folder.mkdir(exist_ok=True)
    for kind, name in [(kind, name) for kind in FILMS for name in COPIES if not sys.argv[1:] or f"{kind}-{name}" in sys.argv[1:]]:
        film, sound = FILMS[kind]
        target = folder / f"{kind}-v{VERSION}-{name}.mp4"
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(INTRO / film), *COPIES[name], "-pix_fmt", "yuv420p",
                        "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", *sound, "-movflags", "+faststart", str(target)], check=True)
        print(f"{target}  {target.stat().st_size / 1e6:.1f} MB", flush=True)


if __name__ == "__main__":
    main()
