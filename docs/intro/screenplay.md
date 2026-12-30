# Opening animation: screenplay

About 58 seconds, 34 cuts. A 3D film in an anime style, with the game's own children: a
kampung yard late in the afternoon, and children playing the way they really do. No
dialogue beyond the shouts; the story is told by faces, bodies and sound.

The storyboard sheets show **what happens**, not how the film looks. The `look-*.png`
stills show the look.

**The finished film.** To make the video (needs Godot and ffmpeg; a quarter of an hour on an M5
MacBook), or a small, quick one to judge the pace by:

```sh
python3 docs/intro/film/render.py
python3 docs/intro/film/render.py --rough
```

They write `docs/intro/film.mp4` and `docs/intro/rough.mp4`, which are not kept in git. The film is drawn with
Godot's full renderer, which the browser build does not have, so it can only reach the
game as a video.

| File in `film/` | What it holds |
|---|---|
| `act_1.gd` … `act_4.gd` | the scenes: cuts 01–05, 06–17, 18–30, 31–42 |
| `crew.gd` | `CUTS`, the order and length of every cut and where time slows; and what the scenes share |
| `actor.gd`, `puppet.gd`, `hen.gd` | a child, how it is posed over the game's own movements, and a hen |
| `hand.gd`, `face.gd`, `stride.gd` | the shapes of a hand; a face whose eyes, brows and mouth move apart; a way of running for each child |
| `fx.gd` | everything drawn over the film: bursts, streaks, speed lines, painted grounds, the words |
| `set.gd` | the kampung, the light and the ink lines |
| `sounds.py` | the score and every sound, by the second |

To look for anything that jumps between two pictures, run a cut with `FILM_CHECK=1` in
the environment: it draws nothing and names what moved too suddenly.

## The place

Packed dirt between the houses, a circle scratched into it with a stick. Warung Bu
Siti, a bamboo fence, banana and coconut trees, washing on a line, chickens, a kite
in the sky. The sun goes down as the fight goes on.

## Who is in it

Home clothes in the team's colour and **bare feet**: the sandals are in the game. Only Tim Biru throw at
children; Tim Merah dodge, guard and stack, as in the game's rules.

| Side | Who | Looks |
|---|---|---|
| Tim Merah (red tops) | **Jagoan** (the boy we follow) | Pendek hair, a plaster on his cheek |
| | **Si Cepol** (the girl we follow) | top bun, T-shirt and shorts |
| | Jilbab, Lurus, Klimis | the three who go out |
| Tim Biru (blue tops, a bit bigger) | **Ketua** (their leader) | mullet |
| | Cepak, Bob, Kepang, Jambul | his gang |

The names are only for this script.

## Pace and effects

Cuts from 06 on last a round number of drum beats, so they land on the music. Time slows
only three times: Si Cepol's dodge, the hit on Klimis, and the leap. Effects grow with the
story, and never stay over a face, a hand or the sandal.

Sound follows the same rule. A sandal is heard in the air only when it matters, and no two
flights sound alike; before a big hit it goes quiet, and the music stays away until the dust
has settled. Things are heard where they are seen, left or right, near or far. `CUES` in
`sounds.py` has every sound, `AIR` and `MUSIC` how loud the village and the score are.

## Cut by cut

The numbers are names, from the first version; some are gone, and 40–42 come before 37.

| Cuts | Time | What happens | Seen and heard |
|---|---|---|---|
| 01 | 0:00–0:06 | One slow move, from the far end of the yard down to the children's hands. Five small figures round the circle; Jagoan sets the last sandal, they hold their breath, it stands, they begin to smile. A shadow crosses it. | A far rooster, hens, a suling, *tok*; then nothing |
| 04–05 | 0:06–0:09 | We fly in behind a sandal. It bursts the stack and knocks them on their bottoms. | **WUSS!** **PLAK!** Music stops |
| 06–10 | 0:09–0:16 | Two faces turn. Bare feet and long shadows. Tim Biru walk in against the sun; Ketua tosses his sandal, then points it at us. | Drums closing in |
| 11–13 | 0:16–0:19 | Scatter, chickens and all. | **KABUR!** The chase begins |
| 14–15 | 0:19–0:22 | Kepang throws. Si Cepol bends right back and it skims over her nose. | Slow motion: the sandal turning over, a heart |
| 16–17 | 0:22–0:24 | Cepak throws. Jagoan jumps with his knees to his chest and it passes under. | The sandal turning over, lower |
| 18–20 | 0:24–0:29 | **Out 1:** three of Tim Biru pass a sandal round Lurus. She leaps for it, is hit in the air, and spins down. | A held picture, black and white |
| 22–24 | 0:29–0:32 | **Out 2:** Bob has Jilbab by the wrist, both hands, heels in the ground. She twists free, whirls away and ducks one throw; the second gets her. The sandal she carried flies off… | Skidding feet, shouts, *PLAK* |
| 25–29 | 0:32–0:38 | **Out 3:** …and Klimis slides in on his knees with it. One up, two up, the last a finger away. Ketua winds up; we ride his sandal in. | Heartbeat, silence, **PLAK!** in slow motion |
| 30–33 | 0:38–0:42 | Two left, back to back, ringed. Fists up, afraid; then they grin, and drop into a pencak silat stance: an open palm out, a fist at the ribs. Their eyes. Ketua gives the order. | A far suling, single drums |
| 34 | 0:42–0:45 | Jagoan vaults the oil drum and twists; the sandal just misses his cheek. Si Cepol slides under. | Everything comes back |
| 40 | 0:45–0:47 | She slides to the scattered sandals and stacks, one, two, while he shields her with his body. | *Tok*, *tok* |
| 41 | 0:47–0:48 | The three who are out jump up and cheer them on. | **AYO!** |
| 42 | 0:48–0:50 | The last sandal. It stands; a shadow crosses it, and Jagoan turns. | A heart, then *tok* |
| 37–38 | 0:50–0:51 | Ketua takes off. Jagoan takes off. | A heel, a shout, for each |
| 39 | 0:51–0:58 | **The leap.** Ketua twisted back, sandal cocked; Jagoan coming at him with open hands. Everyone in the air behind them, bamboo arching over both sides, palms, kites and washing against a burning sun. The logo drops in above, covering none of them. | Gong; time stops; the tune; cheering, and the rooster again |

The words are painted like the game's boards, not spoken: what is heard are shouts,
shrieks and laughter from a playground, with no words in them.

## In the game

`client/web/film.js` shows the film over the game, which loads behind it, silent and,
once ready, not drawing.

- **First visit.** The film starts by itself, with sound if the browser allows that and
  silent with *Ketuk untuk suara* if not. The first tap turns the sound on. Where nothing
  may start by itself (a phone saving its battery) a card says *Ketuk untuk mulai*.
- **The title.** When the film ends, or at *Lewati*, the last leap goes round and round
  (cut 43, eight seconds, starting where the film stops) until a tap or a key. Then a
  sandal hits the screen and the menu is there.
- **Later visits** start at the title. *Tonton film* in the menu plays the film again.
- **A friend's invitation** (`?room=`) goes straight to the room.

`?film=1` in the address plays the film whatever happened before, `?film=0` shows neither.
That somebody has seen it (finished, skipped or watched ten seconds) is remembered in that
browser's localStorage as `lempar.film`; it is never sent anywhere.

`python3 docs/intro/film/render.py --title` draws the round, and `web.py` makes the copies
players get of both: 1080p in AV1 for big screens that decode it easily, 720p for the rest,
540p for slow connections. A copy of the film that breaks or stalls for six seconds gives
way to the next smaller one, and the last to the title; without its video the title is a
still. The six files in `docs/intro/web` are uploaded by hand to the R2 bucket
`lempar-sandal`, served at `film.leficullen.xyz`, because Cloudflare does not want video
sent through its tunnel. Upload before publishing a page that asks for them: a missing file
is remembered as missing for some minutes. `scripts/film_pictures.gd` paints the sandal and
the *PLAK!*.
