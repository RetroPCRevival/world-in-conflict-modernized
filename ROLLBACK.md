# Undo

The original game is never changed, so you can always play it from its usual shortcut.

**For an AI agent:** show the exact list of files, folders and the one registry value first, and wait for the player's approval. Work from the installation log (`modernize-log.md`): remove **only** what this project created, and put back what it replaced. Anything that existed before, or that the log does not mention, stays. If the log is missing, ask the player about each item. Delete nothing that is not on the approved list. Never touch the original installation or `Documents\World in Conflict`.

## Only the graphics (keep the stable copy and its saves)
1. Close the game.
2. In the **copy**, move these to a backup folder: `dxgi.dll`, `ReShade.ini`, `ReShade-modern-preset.ini`, `wicmodern.addon32`, `wic70.sdf`, `modern-shaders\`.
3. Restore `Game Options.txt` from `Game Options.txt.backup` in the copy's Documents folder. This also returns other options to that moment.
4. If the log says one of these files was in the copy before, put that earlier file back.
5. Remove `-dx10` from the copy's shortcut.

For a quick look, press **End** in the game: it switches the added lighting off and on. Shader edits and detail values stay on.

## One part at a time
| Remove | Effect |
|---|---|
| `wic70.sdf` | The game's own shaders return. Also set `ShadowIds=442dba34,2d33c27f,90c7030a` in `ReShade.ini` |
| `Tune=` (leave empty) in `ReShade.ini` | Original detail distances |
| `World=` (leave empty) | No added ambient shading and bounce light |
| `FPSLimit=0` | No frame limit |

## Everything
1. **Saves:** missions played in the modern copy are in its own folder, `Documents\WiC Modernized\Savegames`. Copy them somewhere safe first. (If other names were chosen at installation, use the names in the log.)
2. Delete the copied game folder, `Documents\WiC Modernized` and the new desktop shortcut, each only if the log says this project created it.
3. Registry, only if the log says step 3C was used. The value is named after the copy's `wic_modern.exe`, in `HKEY_CURRENT_USER\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers`:
   - The log shows a previous value: write exactly that value back.
   - The log says `NONE`: delete this one value.
   - The log says `keyExisted=False`: also delete the `Layers` key, but only if it is now empty.
   - Never touch other values there.
4. Compare the original game folder with the checksums made at the start.

Do **not** run `unins000.exe` inside the copy: it could remove the real installation. Rename it when the copy is made.
