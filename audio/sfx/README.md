# Weapon sound effects (prototype set)

Fifteen first-pass sounds for the game's weapons, built from **CC0** recordings on Freesound (free for commercial use,
no credit required; credit is listed below anyway). Made 2026-12-27 by Claude.

**Status: placeholder quality.** They were rendered from Freesound's 128 kbps preview MP3s, because downloading
originals needs a Freesound login. Before release, download each original (free account) and re-render with
`tools/render.py`. Nobody has listened to them yet: they were checked by waveform only (every file starts on its
attack and decays cleanly), so judge them by ear.

Format: WAV, 44.1 kHz, 16-bit, mono, peaks levelled to -1 dBFS. Because every file is levelled the same, set loudness
per weapon in the game mix; the last column gives suggested starting offsets (dB) relative to the Express Mk1.

## The sounds

| File | For | Built from (Freesound id, pitch in semitones) | How it was made | Mix dB |
|---|---|---|---|---|
| `martini_henry_fire.wav` | martini_henry | [662875](https://freesound.org/s/662875/) | Black-powder musket shot, real recording; stands in for the .577/450 Martini-Henry | -1 |
| `remington_rolling_block_fire.wav` | remington_rolling_block | [234869](https://freesound.org/s/234869/) +1 st | Black-powder musket shot pitched up a semitone to read slightly lighter than the Martini | -2 |
| `muzzle_loader_fire.wav` | muzzle_loader | [593908](https://freesound.org/s/593908/) -1 st | Black-powder musket shot, a little lower | -2 |
| `mob_volley_distant.wav` | rifle-mob volleys | [675624](https://freesound.org/s/675624/) | Several muskets firing in battle, softened for distance: rifle-mob volleys | -6 |
| `lee_enfield_fire.wav` | lee_enfield | [386842](https://freesound.org/s/386842/) | M1 Garand (.30-06) shot standing in for the .303 Lee-Enfield | -2 |
| `lee_enfield_bolt.wav` | lee_enfield | [802673](https://freesound.org/s/802673/) | Mauser 98k bolt cycle standing in for the Lee-Enfield bolt | -10 |
| `express_mk1_fire.wav` | express_mk1 | [385785](https://freesound.org/s/385785/) -2 st, [239138](https://freesound.org/s/239138/) -2 st | M1 Garand shot pitched down 2 semitones with a low .50-cal body layer: a heavier .45 Express | +0 |
| `express_mk3_fire.wav` | express_mk3 | [737570](https://freesound.org/s/737570/) | Suppressed .50 BMG precision rifle (real recording): suppressed muzzle, supersonic crack remains | -8 |
| `express_lmg_burst.wav` | express_lmg | [482122](https://freesound.org/s/482122/) -1 st | Machine-gun burst from public-domain US military footage, a semitone lower | +0 |
| `spats_25a_fire.wav` | spats_25a | [233044](https://freesound.org/s/233044/) -4 st, [233044](https://freesound.org/s/233044/) -9 st | UTS-15 12-gauge shot (straight take) pitched down 4 semitones with a deeper copy for body: a 25 mm shotgun | +1 |
| `dsl14_fire.wav` | (DSL-14, not yet in data/) | [466310](https://freesound.org/s/466310/) -3 st | Real air rifle shot, slowed and lowered (as the uploader suggests) for a big-bore pneumatic | -14 |
| `dsl_cx_fire.wav` | dsl_cx | [384919](https://freesound.org/s/384919/) -2 st | Recorded crossbow release, two semitones lower for a heavy-draw bow (impact cut off) | -12 |
| `enfield_revolver_fire.wav` | enfield_revolver | [346906](https://freesound.org/s/346906/) | .38 revolver shot standing in for the Enfield revolver | -6 |
| `gardner_gun_burst.wav` | (Gardner gun, not yet in data/) | [239596](https://freesound.org/s/239596/) | Gatling gun recorded close (field recording) for a crank-operated gun such as the Gardner | +0 |
| `bullet_flyby_ricochet.wav` | any shot passing close | [886465](https://freesound.org/s/886465/) | Bullet fly-by with ricochet | -4 |

Pitch shifts are tape-style (lower is also slower and longer), which makes a recording read as a larger calibre.

## Gaps and honest caveats

- **No genuine recording exists here for the House weapons**, which are fictional. Each is the nearest real gun,
  processed: the Express Mk1 is an M1 Garand lowered two semitones with a .50-cal body layer; the Spats-25A is a
  12-gauge lowered four semitones.
- **No Martini-Henry or Lee-Enfield recording** with a CC0 licence turned up. Muskets stand in for the black-powder
  rifles, and an M1 Garand for the .303.
- **Two sources are not field recordings:** the fly-by is synthesised, and the crossbow was combined from recorded
  samples by its uploader. The distant volley is an archival 1930s-60s film effect with some tape noise.
- Several Freesound titles were misleading. One "M1 Garand" upload (883066) is really a layered .22 and was not used;
  one "shotgun" file (108794) is a shotgun being opened and was dropped. Read the description, not the title.
- Not yet made: Spats pump action, LMG barrel change, stripper-clip loading, DSL-14 drum change, impacts on mud brick,
  wood and sand. Freesound has CC0 candidates for most of these (`tools/` has the search approach).
- The Free Firearm Sound Library on OpenGameArt (CC0, real recordings, WAV) is a second source still to sort through.

## Sources (all CC0)

| Freesound id | Title | Uploader | Kind | Licence |
|---|---|---|---|---|
| [233044](https://freesound.org/s/233044/) | UTS-15 Shotgun with pump action 4takes.wav | klangfabrik | recording (UTS-15 12-gauge, straight take used) | CC0 |
| [234869](https://freesound.org/s/234869/) | Musket Shot.wav | mlsulli | field recording (musket at a performance) | CC0 |
| [239138](https://freesound.org/s/239138/) | 50 Cal MG | qubodup | from public-domain US military footage | CC0 |
| [239596](https://freesound.org/s/239596/) | Gatling Gun Close.wav | mikewest | field recording (Gatling gun, close) | CC0 |
| [346906](https://freesound.org/s/346906/) | Revolver calibre 38 - vários disparos_02 | reishugo | field recording (.38 revolvers) | CC0 |
| [384919](https://freesound.org/s/384919/) | Crossbow Firing and Hitting Target | Ali_6868 | recorded crossbow, combined by uploader | CC0 |
| [385785](https://freesound.org/s/385785/) | Rifle Shot (M1 Garand) | Rijam | recording (M1 Garand) | CC0 |
| [386842](https://freesound.org/s/386842/) | M1 Garand Rifle | nioczkus | recording (M1 Garand) | CC0 |
| [466310](https://freesound.org/s/466310/) | Air Rifle | Fission9 | field recording (air rifle), edited by uploader | CC0 |
| [482122](https://freesound.org/s/482122/) | Clean Machine Gun Burst | qubodup | from public-domain US military footage | CC0 |
| [593908](https://freesound.org/s/593908/) | Musket 2 Shots.mp3 | Kmarz1 | field recording, lightly edited | CC0 |
| [662875](https://freesound.org/s/662875/) | Musket shots.mp3 | alppdcjr12 | field recording (reenactment musket) | CC0 |
| [675624](https://freesound.org/s/675624/) | S21-05 Muskets firing in battle.wav | craigsmith | archival Hollywood optical effect, 1930s-60s (noisy) | CC0 |
| [737570](https://freesound.org/s/737570/) | MacMillan Tac-50A1-R2 Suppressed | areniporgen | field recording (MacMillan Tac-50 suppressed, .50 BMG) | CC0 |
| [802673](https://freesound.org/s/802673/) | Mauser 98k - bolt-action mechanism sound | Walking.With.Microphones | field recording (Mauser 98k bolt, ORTF) | CC0 |
| [886465](https://freesound.org/s/886465/) | BLLTBy_Bullet Fly By with Ricochet x 4 | harrisonlace | designed (synthesised fly-bys) | CC0 |

## Rebuilding

```bash
cd audio/sfx/tools
./fetch_previews.sh            # or put downloaded originals in previews/ named <id>.mp3 or .wav
python3 render.py previews out # needs ffmpeg
```
