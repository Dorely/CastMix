# CastMix

CastMix gives you one sound preset for fishing in **WoW Forever**. When you cast, it remembers your current sound settings and applies the preset. Reeling in, moving or canceling restores the settings you had just before that cast.

For example, you can lower music and ambience to hear the splash while keeping Master at a comfortable level. The splash shares the Sound Effects channel with other game sounds.

## Minimap controls

| On the fish icon | Action |
| --- | --- |
| Left-click | Open the casting preset editor. You can also type `/castmix`. |
| Right-click | Enable or disable switching. Disabling during a cast immediately restores your sound. |
| Drag | Move the icon around the minimap. CastMix remembers its position. |

The icon turns gray while switching is disabled or paused. Hover over it to check its status.

## Set up your casting preset

1. Open the editor. It starts with your current sound settings the first time and your saved preset after that.
2. Adjust Master, Sound Effects, Music, Ambience and Dialog. The checkboxes control each channel, background sound and error speech. Editing leaves your actual sound alone.
3. Click **Preview (5s)** to listen. Your previous mix returns after five seconds, or immediately if you stop the preview, edit a control or close the window. Casting ends a preview before applying the saved preset.
4. Click **Save & enable**. Cast once, then move to cancel and check that your sound returns.

**Copy current** replaces the draft with your current settings. During a cast it uses the sound from before that cast. Closing the editor without saving discards your edits. The enable/disable button works immediately.

The preset is account-wide and can unmute sound, so start at comfortable levels. Changes made to WoW's audio during a cast are temporary. Changes between casts are remembered automatically on the next cast.

## Install

1. Close WoW. On GitHub, choose **Code → Download ZIP** and extract the archive.
2. Rename the extracted folder containing `CastMix.toc` to `CastMix` and place it in your Forever client's `_forever_\Interface\AddOns\` folder. Check that the path ends in `AddOns\CastMix\CastMix.toc`.
3. Start WoW and check that CastMix is enabled in the AddOns list.

If you use The Fishing Log, open **Fishing** in `/tfl settings`. Turn off **Louder splash** and **Mute music while you hold a fishing pole**. CastMix pauses when it detects either setting in The Fishing Log 1.4.2. Disable similar sound controls in other fishing addons as well.

## Commands

| Command | Effect |
| --- | --- |
| `/castmix` | Edit the casting preset. |
| `/castmix off` | Disable switching and restore temporary audio. |
| `/castmix on` | Enable the saved preset. |
| `/castmix fishing` | Save current WoW audio as the casting preset and enable it. |
| `/castmix restore` | Retry an outstanding restore. Does nothing if no temporary mix is active. |

## Upgrading from 1.0

Replace the addon folder while WoW is closed. CastMix keeps your existing fishing preset and enabled state. The old regular preset and fixed mode are retired. No second preset is needed.

If audio gets stuck, finish fishing and use `/castmix restore` out of combat. A hard crash can prevent WoW from writing the pre-cast settings to disk. Check your sound sliders after a crash.

## Development

Targets WoW Forever 1.60.1 (interface 16001). Run `lua tests/test.lua` from the repository root using Lua 5.1. The tests simulate WoW events, sound controls, editor interactions and minimap clicks. In-game testing is pending.

## License

[MIT](LICENSE)
