# Opening animation: screenplay

About 46 seconds. A 3D film in an anime style, with the game's own children: a
kampung yard late in the afternoon, and children playing the way they really do. No
dialogue beyond the shouts; the story is told by faces, bodies and sound.

The storyboard sheets show **what happens**, not how the film looks. The `look-*.png`
stills show the look.

**The whole film is animated**, from the circle in the dirt to the name. To make the
video (needs Godot and ffmpeg; about twenty minutes on an M5 MacBook):

```sh
python3 docs/intro/film/render.py
```

It writes `docs/intro/film.mp4`, which is not kept in git. The film is drawn with
Godot's full renderer, which the browser build does not have, so it can only reach the
game as a video.

| File in `film/` | What it holds |
|---|---|
| `act_1.gd` … `act_4.gd` | the shots: 1–3, 4–9, 10–14, 15–17 (16 and 17 are one, called `16`) |
| `crew.gd` | how long each shot is, and what the shots share: running, throwing, dust, camera |
| `actor.gd`, `puppet.gd`, `hen.gd` | a child, how it is posed over the game's own movements, and a hen |
| `set.gd` | the kampung, the light and the ink lines |
| `sounds.py` | the score and every sound, by the second |

To look for anything that jumps between two pictures, run a shot with `FILM_CHECK=1` in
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

## Shot by shot

| # | Time | Camera | What happens | Sound |
|---|---|---|---|---|
| 1 | 0:00–0:03 | Wide, slow push in | Golden afternoon. Tim Merah squat (*jongkok*) round the circle. Lurus runs in and kicks off her last sandal, which sails over Si Cepol's head; everyone giggles. | Chickens, giggles, a suling |
| 2 | 0:03–0:06 | Close on the stack | Jagoan props the third sandal, tongue out with care. Si Cepol holds her breath. They cheer, then look up. | A soft *tok* |
| 3 | 0:06–0:10 | Side, slow motion | A sandal flies in and bursts the stack, and Tim Merah land on their bottoms. A chicken takes off. **BRAK!** | Music stops, crash, squawk |
| 4 | 0:10–0:11 | Two faces, very close | Jagoan and Si Cepol turn to see who threw. | A held breath |
| 5 | 0:11–0:13 | From the ground | Dusty bare feet and long shadows. | Slow drum |
| 6 | 0:13–0:16 | Low, tilting up | Tim Biru. Ketua tosses a sandal, one pokes out a tongue, the rest grin. | Drum grows |
| 7 | 0:16–0:19 | Wide | Scatter! Arms flailing, looking back over shoulders, chickens everywhere. | Kendang bursts, *KABUR!* |
| 8 | 0:19–0:21 | Side, slow motion | Si Cepol bends right back and a sandal skims over her nose. | *SYUUT!* |
| 9 | 0:21–0:23 | Low | Jagoan jumps with his knees to his chest, the sandal passes under, and he pokes out his tongue. | *Wek! Nggak kena!* |
| 10 | 0:23–0:26 | Wide, fast pan | Ketua passes to Jambul, who winds up on one leg and throws. Jagoan sprints for the stack under it. | Fast music |
| 11 | 0:26–0:28 | Medium | **Out 1:** Lurus sucks in her tummy and stands on tiptoe, but not enough. | *PLAK*, slide whistle |
| 12 | 0:28–0:30 | Medium, by the warung | **Out 2:** Jilbab is held by the shirt, which stretches and stretches, then the sandal comes. | *LEPASIN!* |
| 13 | 0:30–0:33 | Low by the stack | **Out 3:** Klimis slides in on his knees, gets two up, and is hit reaching for the third. | Skid, *tok, tok*, *PLAK* |
| 14 | 0:33–0:36 | Circling | Jagoan and Si Cepol back to back, ringed. A look, a nod. | Heartbeat |
| 15 | 0:36–0:38 | Tracking | They burst out: he vaults an oil drum with his arms up to guard, she slides under a throw. | Everything comes back |
| 16 | 0:38–0:42 | From the dirt, against the sun | **The leap.** All of Tim Merah run and jump in. Jagoan flies with his forearms crossed to take the hit, Ketua leaps to meet him. Time slows. | A long shout, rising |
| 17 | 0:42–0:46 | Pull back, freeze | The camera pulls back and the logo drops in above the children, covering none of them. | A gong and the last bar of the tune |

The shouted words (*KABUR!*, *Wek! Nggak kena!*, *LEPASIN!*) are not spoken in the film:
the game has no recorded voices, only children cheering and yelling.

Before shot 1, a still card says *Ketuk untuk mulai*: browsers play no sound
until the player taps. Any tap during the film skips to the menu.
