# CastMix

CastMix saves two sound presets for **WoW Forever** and switches between them when you cast Fishing. Make the splash easier to hear by turning down music and ambience while keeping Master low. When you reel in or cancel, CastMix restores your usual mix.

It works on its own or alongside [The Fishing Log](https://www.curseforge.com/wow/addons/the-fishing-log). It uses WoW's sound controls and never edits another addon's settings. The splash shares the Sound Effects channel with other game sounds.

## Install

1. Close WoW. On GitHub, choose **Code → Download ZIP** and extract the archive.
2. Rename the extracted folder containing `CastMix.toc` to `CastMix` and place it in your Forever client's `_forever_\Interface\AddOns\` folder. Check that the path ends in `AddOns\CastMix\CastMix.toc`.
3. Start WoW and check that CastMix is enabled in the AddOns list.

If you use The Fishing Log, open **Fishing** in `/tfl settings`. Turn off **Louder splash** and **Mute music while you hold a fishing pole**. CastMix pauses when it detects either setting in The Fishing Log 1.4.2. Disable similar sound controls in other fishing addons as well.

## Save your presets

Set up both mixes **between casts**. Use WoW's sound options or the sliders on The Fishing Log's board.

1. Set your normal sound, close the options and type `/castmix regular`.
2. Set the sound you want while fishing, close the options and type `/castmix fishing`. Your regular sound returns immediately and automatic switching turns on.
3. Cast Fishing and move to cancel. Check that your normal sound returns. Try a catch next.

Presets are account-wide. They include Master, Sound Effects, Music, Ambience and Dialog volumes and their on/off switches, plus background audio and error speech when available. A saved preset can unmute sound. Start at comfortable levels. Edits made during a cast are temporary.

## Commands

| Command | Effect |
| --- | --- |
| `/castmix` | Show status and saved volume levels. |
| `/castmix regular` | Save the current sound as regular and select fixed return. |
| `/castmix fishing` | Save the current sound as fishing, restore regular and enable switching. |
| `/castmix live` | Return to the sound you had just before each cast. Useful if you adjust volume often. |
| `/castmix fixed` | Return to the saved regular preset after each cast. This is the default. |
| `/castmix off` | Pause switching and restore sound if a cast is active. |
| `/castmix on` | Resume switching with the selected return mode. |
| `/castmix restore` | Apply the pending return mix or the saved regular preset. |

If audio gets stuck, stop fishing and use `/castmix restore` out of combat. After a hard crash, WoW may have saved audio changes before saving the presets. In that case, check the sliders before casting again.

## Development

Targets WoW Forever 1.60.1 (interface 16001). Run `lua tests/test.lua` from the repository root using Lua 5.1. The tests simulate WoW events and sound controls. In-game testing is pending.

## License

[MIT](LICENSE)
