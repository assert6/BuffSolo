# Background music

Both recordings were published by their credited creators under **CC0 1.0
Universal**. The creator credits below are retained for provenance. No purchase,
account, or attribution is required by CC0.

- License summary: <https://creativecommons.org/publicdomain/zero/1.0/>
- Full legal text: <https://creativecommons.org/publicdomain/zero/1.0/legalcode>
- Local copy: [CC0-1.0.txt](CC0-1.0.txt), obtained from
  <https://creativecommons.org/publicdomain/zero/1.0/legalcode.txt>.

## `lobby.mp3`

- Title: **Town Theme RPG**
- Creator: **cynicmusic / The Cynic Project**
- Creator sites: <https://cynicmusic.com/> and <https://pixelsphere.org/>
- Original publication: <https://opengameart.org/content/town-theme-rpg>
- Original download:
  <https://opengameart.org/sites/default/files/TownTheme.mp3>
- License evidence: the creator's publication lists **CC0** and explicitly
  identifies this recording as public domain. The page also discusses other
  recordings; this file is the specific CC0 attachment on that page.
- Character: gentle fantasy town music using harp and recorder, chosen for the
  fresh forest lobby and selection screens.
- File: original MPEG Layer III, stereo, 44,100 Hz, approximately 97.45 seconds;
  1,316,581 bytes.
- Changes: renamed only; audio bytes are unchanged.
- Playback: repeat the full track. The creator does not explicitly promise a
  seamless loop for this recording; transitions between scenes should fade.

## `battle.ogg`

- Title: **Hope (Orchestral battle music)**
- Creator: **MintoDog**
- Original publication:
  <https://opengameart.org/content/hopeorchestral-battle-music>
- Original download:
  <https://opengameart.org/sites/default/files/hope_orchestral_battle_music_bpm165_0.ogg>
- License evidence: the creator's publication lists **CC0**.
- Character: bright orchestral battle music at 165 BPM, chosen for the fresh
  fantasy battle scene.
- File: original Ogg Vorbis, stereo, 44,100 Hz, approximately 69.82 seconds;
  2,192,846 bytes.
- Changes: renamed only; audio bytes are unchanged.
- Playback: the creator explicitly describes this recording as loopable. Repeat
  the complete file without introducing a restart delay or fade on each repeat.

## Technical verification

Downloaded and checked on 2026-11-05. Both original files decode completely with
FFmpeg without errors. `file` and `ffprobe` confirm the formats and durations
listed above. FFmpeg `volumedetect` reports:

| File | Mean level | Peak level |
| --- | ---: | ---: |
| `lobby.mp3` | -15.6 dBFS | -0.1 dBFS |
| `battle.ogg` | -12.5 dBFS | -0.9 dBFS |

These measurements do not replace listening tests. Use the game's music volume
control to keep background music below combat effects; the battle recording is
approximately 3 dB louder on average than the lobby recording. The originals are
kept to avoid another lossy encode. Neither download includes a separate creator
license file; the applicable CC0 legal text is included above.
