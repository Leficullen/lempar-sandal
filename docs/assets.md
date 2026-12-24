# Third-party assets

Everything listed here is used to build `client/models/anak.glb` with
`scripts/make_character.py`. Licences were read from the files on 24 December
2026.

| Source | What is used | Licence |
|---|---|---|
| [MakeHuman / MPFB 2.0.18](https://static.makehumancommunity.org/mpfb.html) bundled data | Base human mesh, shape targets, `game_engine` skeleton and weights | CC0 |
| [MakeHuman system assets](https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip) | `low-poly` eyes (brown), `short02` hair, `eyebrow001`, `eyelashes01`, `young_asian_male` skin, `male_casualsuit06` outfit | CC0 |
| [Universal Animation Library, Standard](https://quaternius.itch.io/universal-animation-library) by Quaternius | `Idle_Loop`, `Sprint_Loop`, `Fixing_Kneeling` | CC0 |

The MPFB add-on's program code is GPL-3.0-or-later. It is a build tool only and
is not shipped with the game.

## Changes made to the assets

- The face is reshaped and the head enlarged to read as a child.
- The outfit is split into a loose T-shirt and knee-length shorts. Its texture
  is reduced to fold shading so that it can be tinted, and the MakeHuman
  lettering is painted out.
- Skin, hair, eyes and lashes are retinted or trimmed.
- The "17 AGUSTUS" shirt print is ours, set in Blender's built-in font.
- The hold, throw, pickup, hit, sit and cheer animations are ours; they are
  keyed in the script.

The visual reference supplied for the project was used for style direction
only. None of its models, textures or lettering are used.

## Rebuilding the character

Only needed to change the model; the built `.glb` is in the repository.

1. Install Blender 5.3 and, in it, the MPFB extension.
2. Unzip the MakeHuman system assets into MPFB's user data folder, or load them
   with MPFB's "Apply asset pack".
3. Download the free Standard animation library and copy
   `Unreal-Godot/UAL1_Standard.glb` to `assets-src/` (not committed).
4. Run:

```sh
blender -b --addons bl_ext.blender_org.mpfb -P scripts/make_character.py
```

Add `-- --preview DIR` to render still images of the poses.
