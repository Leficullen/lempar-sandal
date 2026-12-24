# Lempar Sandal: rules used by this game

## Sources and variants

Lempar Sandal rules differ by neighbourhood. These are informal or secondary
sources, not an official rulebook.

| Source | What it describes |
|---|---|
| [Player blog, 2016](http://trijanuari33.blogspot.com/2016/04/permainan-sederhana-lempar-sandal.html) | Two teams, three sandals stacked plus one to throw, three throws per player, the stacking team scores by rebuilding before all are hit. No fake throws; no throwing at the stack while it is rebuilt. |
| [Koropak, 2022](https://koropak.co.id/18198/lempar-sandal-permainan-sederhana-banyak-manfaat) | Betawi version: one guard rebuilds the stack while the others hide. The thrown sandal must drag along the ground. |
| [Good News From Indonesia, 2024](https://www.goodnewsfromindonesia.id/2024/08/27/boy-boyan-permainan-tradisional-indonesia-yang-berasal-dari-jawa-barat) | Boy-boyan, a West Java relative with a ball and roof tiles. Thrown from 6-10 m; hit players are out. |

**Taken from these references:** two teams, the three-sandal stack, a separate
throwing sandal, three attempts per attacker, rebuild-before-everyone-is-hit,
and a throwing distance in the 6-10 m range (ours is 10 m).

**Digital adaptations (ours):** round timer, hold-to-rebuild one sandal at a
time, passing, dodge, the holder standing still, the low arc that then skids,
tiebreaker, and bot players.

## Round

1. **Lempar (throw phase).** Attackers stand behind the throwing line. One
   attacker at a time has three attempts, in slot order. An attempt not thrown
   within 10 s is lost. If every attempt misses, the round ends with no point.
2. **Kejar (chase phase, 90 s).** After the stack falls, attackers rebuild it.
   Defenders fetch the sandal, pass it, and throw it at attackers.
3. Attackers score 1 point when the third sandal is placed. Defenders win the
   round if every attacker is out or the timer expires.
4. Teams swap roles. A match is 6 rounds.

A defender picks up a loose sandal by reaching it; no button is needed.
A defender holding the sandal cannot move. Attackers cannot touch the sandal in
the chase phase. Only a sandal **thrown** by a defender and still moving fast can
eliminate; passes, loose sandals and teammates are never affected.

Rebuilding: stay within reach of the stack, stand still and hold the interact
button. Each sandal takes 1.6 s in 3v3, 2 s in 5v5 and 2.5 s in 7v7. Placed sandals
stay placed. A sandal being
placed is lost if the builder moves, lets go, dodges or is hit. One builder at a
time; other attackers cannot speed it up.

## Tiebreaker

If level after 6 rounds, each team attacks once more. If still level, the lower
total rebuild time across successful rounds wins. If that is equal too
(including no successful rebuild by either), the match is a draw.

## Deterministic resolution

The simulation runs at 60 ticks per second. Within one tick the order is: inputs,
movement, sandal flight and hits, pickups, rebuilding, round end.

| Case | Result |
|---|---|
| Builder is hit on the tick the rebuild would finish | Hit counts; rebuild does not finish. |
| Another attacker is hit on the tick the builder finishes | Attackers win. |
| Rebuild finishes on the tick the timer reaches zero | Attackers win. |
| Timer reaches zero with the sandal in the air | Round ends; a later hit does not count. |
| Two attackers try to build | The one already building keeps it; otherwise lowest slot. |
| Two defenders reach for the sandal | Nearest wins; equal distance goes to lowest slot. |
| Sandal leaves the field | Placed 1 m inside the nearest edge. |
| Sandal lands inside an obstacle | Pushed to the obstacle's edge. |
| Sandal untouched for 15 s | Moved to the recovery spot beside the stack. |
| Player leaves or disconnects | A bot takes over the same character, keeping position and any held sandal. A half-placed sandal is lost. |

## Prototype values

All tunable numbers live in `server/game/config.go`. They are starting points for
playtesting, not measured or traditional values.
