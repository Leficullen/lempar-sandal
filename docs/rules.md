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
   The throw takes a steady hand: only the start of the aim line shows, a soft
   throw falls short and a hard one sails over the stack. About 46% to 66% of
   full strength topples it.
2. **Kejar (chase phase, 90 s).** After the stack falls, attackers rebuild it.
   Defenders fetch the sandal, pass it, and throw it at attackers.
3. Attackers score 1 point when the third sandal is placed. Defenders win the
   round if every attacker is out or the timer expires.
4. Teams swap roles. A match is 6 rounds, and ends sooner once the team behind
   cannot draw level even by scoring in every attack it has left: 2-0 after four
   rounds, or 3-1. The screen says **Tak terkejar!**

A defender picks up a loose sandal by reaching it; no button is needed.
A defender holding the sandal cannot move. Attackers cannot touch the sandal in
the chase phase. Only a sandal **thrown** by a defender and still moving fast can
eliminate; passes, loose sandals and teammates are never affected.

**Pegang (holding).** In the chase a defender without the sandal can grab an
attacker in reach. For up to 2 s the two walk at 40% speed, never more than an
arm apart, and the child held cannot rebuild but can still be hit. A dodge by
either breaks the hold. A child has one grabber at a time and cannot be grabbed
again for 3 s after being let go; the grabber waits 6 s before grabbing again.

Rebuilding: stay within reach of the stack, stand still and hold the interact
button. Each sandal takes 1.6 s in 3v3, 2 s in 5v5 and 2.5 s in 7v7. Placed sandals
stay placed. A sandal being
placed is lost if the builder moves, lets go, dodges or is hit; if the builder is
grabbed, what is done of it stays for whoever carries on. One builder at a time;
other attackers cannot speed it up.

## Tiebreaker

If level after 6 rounds, each team attacks once more. If still level, the lower
total rebuild time across successful rounds wins. If that is equal too
(including no successful rebuild by either), the match is a draw.

## Places

| Place | What is different |
|---|---|
| Kampung | Nothing: the plain rules |
| Sekolah | Six more things to hide behind: three hedges, a water tank and two chairs |
| Nelayan | Every 15 s a wave covers the far side of the field for about 6 s. Whoever walks in it goes at half speed; a dodge leaps over it. The stack stays dry |

## Best of the team

After a match the best child of each team is named, by points:

| Deed | Points |
|---|---|
| **Kena**: an attacker knocked out | 3 |
| **Roboh**: the stack knocked down | 3 |
| **Susun**: a sandal put back | 2 |
| **Umpan**: a pass whose receiver then hits someone | 2 |
| **Hindar**: a throw dodged from close by | 1 |

Level on points, more hits wins, then more sandals put back. A team in which nobody
did anything has no best player. What a bot did while standing in for someone counts
for that child.

## Rivals

In solo play the other team's bots are *Santai*, *Biasa* or *Jago*. They differ in
how straight they throw, how long they wait and how often and how fast they dodge;
nobody runs faster or throws harder. Your own team's bots always play as *Biasa*,
and so do all bots online.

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
