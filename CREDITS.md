# Credits and licences

## Sound effects (assets/audio/sfx)
All 75 sound files are original. They are synthesised from scratch by `assets/audio/tools/make_sfx.py`
(numpy and scipy: sine and noise oscillators, envelopes, filters). No recording, sample or third-party audio
file was read, copied, processed or remixed to make them. They are not Balatro's files and contain none of its audio.
A third-party Balatro sound pack sat in the project folder as reference only; it was used to choose rough lengths and
brightness targets, is listed in `.gitignore`, and must be added to the export exclude list when an export preset exists.
Re-create the files with: `cd assets/audio && python3 -I tools/make_sfx.py sfx`.

## Art (assets/art)
Generated with the jam's `jam-image` model for this project, then cut out and arranged by the scripts in `assets/art/tools`.
Licence: as granted by the game jam for its generated images.

## Engine
Godot 4.7 (MIT licence).
