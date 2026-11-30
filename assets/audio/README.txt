# Custom Audio Drop-In Guide (Plug & Play)

Drop your own `.ogg`, `.mp3`, or `.wav` files into these folders using the exact base filenames below.
SoundManager checks `.ogg` -> `.mp3` -> `.wav` automatically on startup; any missing slot cleanly falls back to the built-in synthesized arcade audio.

## Folder Structure
- `assets/audio/bgm/` (Remember: enable **Loop** in Godot's Import dock -> Reimport!)
  - `menu.ogg`      : Home menu chill background music
  - `combat.ogg`    : Main wave music (120-140 BPM EDM/Arcade with clear bass kicks works best for Level 3 Spectrum Beat Sync!)
  - `boss.ogg`      : Boss wave / final intensity music

- `assets/audio/sfx/` (Disable **Loop** in Import, EXCEPT `laser`)
  - `shoot.wav`       : Normal cannon shot
  - `beat_shot.wav`   : Super beat-synced shot (Level 3)
  - `hit.wav`         : Bullet hitting monster
  - `pop.wav`         : Monster burst / split sound
  - `bounce.wav`      : Monster floor/wall bounce thud
  - `coin.wav`        : Coin pickup
  - `powerup.wav`     : PowerUp gem pickup
  - `shield_break.wav`: Shield shatter
  - `laser.wav`       : Looping laser hum (set **Loop = Enabled** in Import!)
  - `die.wav`         : Player cannon explosion / game over hit

- `assets/audio/ui/`
  - `click.wav`       : UI button tap
  - `victory.wav`     : Stage clear fanfare
  - `gameover.wav`    : Defeat jingle
