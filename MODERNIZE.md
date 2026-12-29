# MODERNIZE.md – instructions for an AI coding agent

You are helping a player modernize **their own legal, installed** copy of *World in Conflict* (2007). Follow the phases in order. Use the solutions below; do not research or reinvent them. The player may have no technical experience: use plain words.

## Rules

1. Never change the original installation, its saves, its shortcuts, drivers, BIOS or system-wide settings. Work only in a separate copy.
2. After Phase 1, show a short plan (what, where, how to undo, downloads needed) and **wait for approval**.
3. Never display, copy or store the CD key. Do not dump the game's registry key. Do not bypass any copy protection.
4. Download only from the official pages listed here. Name the source and ask before running or installing a downloaded program or DLL.
5. Verify the old value before writing a new one. If something does not match, skip it and say so.
6. Do not assume the test PC's hardware. Call the optional 2.1 lighting "screen-space ray tracing", never "RTX" or "hardware ray tracing". The standard lighting (`WiCModern_Light`) is horizon-based and is not to be called ray tracing.
7. No online play with the modified copy, and no Massgate login.
8. Run no more than three benchmarks in total.
9. Never overwrite an existing game copy, Documents or save folder, or shortcut. Check first. If the name is taken, even by an earlier run of this project, leave it alone and agree on a new, unused name with the player; use that name in every later step.

**Reference:** GOG Complete Edition, game version 1.0.1.1, `wic.exe` SHA-256 `41017f352cabd5fb3dc2b4457727c6e32678fdbdd89e881b11a8868edba18ebc`, 10,906,680 bytes, 32-bit. Tested on one high-end Windows 11 PC (24-thread processor, high-end NVIDIA card, 3840x2160). This is the **tested build** below.

| Your `wic.exe` | What you may do |
|---|---|
| Same SHA-256 | Everything |
| Any other build | **Stop after Phase 1.** Report what you found and change nothing: no copy, no patch, no options. The scripts can separate the copy's saves from the original's only on the tested build. Go on only if independent save isolation has first been verified for that build: the copy demonstrably reads and writes its own Documents folder, and the original one stays unchanged. Even then use only Phase 2, the memory flag and, with matching symptoms, the CPU fix. **Not** the `Tune` values, shader IDs or `wic70.sdf` |
| Copy-protected or refuses to run when changed | **Stop after Phase 1.** Change neither the executable nor the options file; the options belong to the original installation |

## Phase 1 – Look, change nothing

Report in one short table:

- Windows version and 64-bit or not; processor, **logical processor count**; installed and free RAM
- Graphics card, video memory, driver, DirectX feature level (10.0 or higher is needed for Enhanced and Ultra)
- Screen resolution and refresh rate; free disk space (a full copy of the game folder is needed)
- Game folder, distribution (GOG, Steam, disc), SHA-256 and version of `wic.exe`
- Existing changes: `dbghelp_old.dll`, `wic_cl_hook.dll`, `dxgi.dll`, `d3d9.dll`, `wic70.sdf`, a compatibility entry for the executable
- Documents folder (it may be redirected to a cloud folder) and `World in Conflict` inside it, with `Game Options.txt` and `Savegames`

Useful commands: `Get-CimInstance Win32_Processor`, `Get-CimInstance Win32_VideoController`, `Get-CimInstance Win32_OperatingSystem` (one class per call), `dxdiag /t <file>`, `Get-FileHash`, `[Environment]::GetFolderPath('MyDocuments')`. `Win32_VideoController.AdapterRAM` is wrong above 4 GB; use dxdiag or the vendor's tool. Delete the dxdiag file afterwards; it contains the computer name.

If the game crashes already, decide which case it is:

| Symptom | Cause | Fix |
|---|---|---|
| Crash about 1 second after start, exception `c0000005` at `0x0055b9bf` | Too many worker threads | 3A |
| Crash after some minutes or on a big map, `wic.exe+0x72dd4d` | The game ran out of its 2 GB address space. Installed RAM does not matter | 3B |
| Black screen, music plays | Exclusive fullscreen | 3C |

These are separate problems. Then show the plan and ask which profile the player wants (Phase 4).

## Phase 2 – Preserve

1. Record SHA-256 of every file in the original game folder.
2. If `Documents\World in Conflict` exists, copy it to a new, dated backup folder. It may be missing if the game has never started; that is not an error.
3. Copy the game folder to a new place chosen with the player, for example `<drive>\Games\World in Conflict Modernized`. Call it COPY. The folder must not exist yet (rule 9).
4. In COPY rename `unins000.exe` to `unins000.exe.disabled`: it could remove the real installation.
5. Keep a log, `modernize-log.md`, in a new folder outside COPY: what, why, evidence, how to undo. List every file, folder, shortcut and registry value this project **created**, and the previous content of everything it **replaced**. [ROLLBACK.md](ROLLBACK.md) works from this list.

## Phase 3 – Make it stable

### 3A. Processor fix (only with more than 18 logical processors)
The engine has 16 worker slots but starts (logical processors − 2) workers. On 24 threads that is 22, and it overwrites its own memory. The fix limits the count to the 16 slots.

Use the "gt16" package by Nukem9: source [Nukem9/WIC-Client](https://github.com/Nukem9/WIC-Client), linked from the [GOG forum thread about crashes at startup](https://gog.com/forum/world_in_conflict_complete_edition/crashing_at_startup_without_error) (file `wicdbg_gt16_core.zip`). Not redistributed here. Back up COPY's `dbghelp.dll`, then place three files beside the executable. Do not use `wic_ds_hook.dll`. Tested SHA-256:

```
234500f22a5f62991b3c848d9697c1043cc3e750a479585964ff4386ee01facc  dbghelp.dll
8f20f178991501542d542c8d613b036a15cd55370697aa82c0f7800ff4fbcc4e  dbghelp_old.dll
b4d0995b11d036b4e2d25c90b7da2809189d1c655e93cd563f13c261bc3d8ccd  wic_cl_hook.dll
```

The hook loads only if the program's path contains `wic`. That project is also about online play through a replacement service, which this guide neither uses nor has tested. This is the reason for rule 7. With 18 or fewer logical processors, skip this step.

### 3B. 4 GB address space and own Documents folder
First check that `Documents\WiC Modernized` does not exist. If it does, choose another name of 17 plain characters or fewer (rule 9).
```
python tools/make_exe.py "<COPY>\wic.exe" "<COPY>\wic_modern.exe" "WiC Modernized"
```
This writes a new executable: Large Address Aware flag set (`0x20` in the PE characteristics) and, on the tested build, the folder name at file offset `0x900d88` replaced. Never leave out the last argument: without it the copy would use the original saves. On any other build the script refuses it: stop there. Then rename the other game executables in COPY (`wic.exe`, `wic_online.exe`, `wic_ds.exe`) to `.disabled`, because they would use the original saves.

4 GB is reached only on 64-bit Windows. It is a limit, not a cure for everything. Background: [Microsoft, 4-gigabyte tuning](https://learn.microsoft.com/en-us/windows/win32/memory/4-gigabyte-tuning). Test result: a map that had crashed before peaked at 2,159 MB, above the old 2,048 MB limit, and closed normally.

Start `wic_modern.exe` once and close it, and confirm that `Documents\WiC Modernized` was created. Then copy `Game Options.txt`, `Player Profile.txt` and `Savegames` into it from the original folder, if they exist there. This replaces only files the copy has just created. Check that the original folder is unchanged. Only one instance of the game can run at a time.

### 3C. Windows settings
- Black screen: Alt+Enter, or `myFullscreenFlag 0` (borderless window) in `Game Options.txt`. The tested setup uses `0`.
- Optional; used on the test PC, for this one executable and this user only (its separate effect was not measured). It records the previous state first. Put the printed line in the log; rollback needs it:
```powershell
$k='HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
$n='<COPY>\wic_modern.exe'
$keyExisted=Test-Path $k
$old=if($keyExisted){(Get-Item $k).GetValue($n,$null)}
"Registry before: keyExisted=$keyExisted; previousValue=$(if($null -eq $old){'NONE'}else{$old})"
if(-not $keyExisted){New-Item $k|Out-Null}
New-ItemProperty $k -Name $n -Value 'DISABLEDWM HIGHDPIAWARE' -Force|Out-Null
```

### 3D. Shortcut
Create a new desktop shortcut, **World in Conflict Modernized** (if a shortcut with this name exists, use another name): target `<COPY>\wic_modern.exe`, start in `<COPY>`, arguments `-dx10` for Enhanced and Ultra, none for Classic. `-console` is optional (developer console). The store launcher still starts the old game.

**Check before Phase 4:** the copy starts, the menu appears, and `Documents\WiC Modernized` is used.

## Phase 4 – Choose the graphics

| | CLASSIC | ENHANCED | ULTRA |
|---|---|---|---|
| Aim | Stable, original look | Better light and detail, lighter load | Complete v2.0 set |
| Renderer | DirectX 9 | DirectX 10 (`-dx10`) | DirectX 10 (`-dx10`) |
| Steps | Phase 3 only | 4A–4E | 4A–4E |
| Settings file | none | `config/ReShade-enhanced.ini` | `config/ReShade-ultra.ini` |
| Lighting quality | – | `SLICES 2`, `STEPS 8` | `SLICES 4`, `STEPS 12` |
| `mySpeedTreeLodFactor` | keep | 2.0 | 3.0 |
| `myAnisotropicFiltering` | 8 or 16 | 8 | 16 |
| `myFSAA` | up to 4 | **0** | **0** |
| Suggested for (**estimate**) | Integrated or old graphics | Midrange cards at 1080p or 1440p | Strong cards; 4K needs a high-end card |
| Status | Compatibility fixes tested | Same parts as Ultra, **not tested as a set** | Tested on one PC |

Suggest one, explain it in a sentence, and let the player decide. If unsure, start with Enhanced.

### 4A. Options
For Enhanced and Ultra. Edit only the copy's options file.

Enhanced:
```
python tools/set_options.py "<Documents>\WiC Modernized\Game Options.txt" myFSAA=0 myVSyncFlag=0 myPostFXFlag=1 myPostFXSoftShadowsFlag=1 mySpeedTreeLodFactor=2.000000 myAnisotropicFiltering=8 myWidth=<w> myHeight=<h> myFullscreenFlag=0
```
Ultra:
```
python tools/set_options.py "<Documents>\WiC Modernized\Game Options.txt" myFSAA=0 myVSyncFlag=0 myPostFXFlag=1 myPostFXSoftShadowsFlag=1 mySpeedTreeLodFactor=3.000000 myAnisotropicFiltering=16 myWidth=<w> myHeight=<h> myFullscreenFlag=0
```
- `myFSAA 0` is **required**: with the game's anti-aliasing on, the depth picture is black and the lighting does nothing.
- `myPostFXSoftShadowsFlag 1` is **required**: the effects are placed right after that pass.
- The tested setup also had every normal quality option at its highest value. `myWaterReflectionSize 4096` does not work; the game returns to 1024.

### 4B. ReShade, only in the copy
Get **ReShade 6.9.1 with full add-on support** from [reshade.me](https://reshade.me). Do not run the installer. Open it as an archive (Python `zipfile` or 7-Zip works) and place `ReShade32.dll` in COPY as `dxgi.dll`. Tested `dxgi.dll` SHA-256: `7010ea5137dc50973e03d355d201d02562a3ce07b9b09fa2a495203eb4f426a8`.

Make `<COPY>\modern-shaders\Shaders` and `\Textures`, then fill them:

| From | What |
|---|---|
| `shaders/` in this repository | all `WiCModern_*` files |
| [crosire/reshade-shaders](https://github.com/crosire/reshade-shaders) (slim branch) | `ReShade.fxh`, `ReShadeUI.fxh` |
| [martymcmodding/iMMERSE](https://github.com/martymcmodding/iMMERSE) | `MartysMods_SMAA.fx`, the folder `MartysMods`, and its textures. Read its licence; do not share its files |

Then run `python tools/patch_smaa.py "<COPY>\modern-shaders\Shaders\MartysMods_SMAA.fx"`.

For Enhanced, change `#define SLICES 4` to `2` and `#define STEPS 12` to `8` in the copy of `WiCModern_Light.fx`. Copy the chosen settings file to `<COPY>\ReShade.ini` and `config/ReShade-modern-preset.ini` beside it.

### 4C. The add-on (frame limiter, effect order, filtering, detail values)
Only source code is supplied. Build it with the portable compiler from [ziglang.org](https://ziglang.org) (tested: 0.17.1; no installation needed). Put the header files from the `include` folder of [crosire/reshade](https://github.com/crosire/reshade), tag 6.9.1, into `addon/reshade-sdk/`. In Git Bash:
```
ZIG=<zig folder>/zig.exe ZIG_LIB=<zig folder>/lib/include sh addon/build.sh
```
Copy `wicmodern.addon32` into COPY. It must be a 32-bit file. It writes no files in normal use and uses no network.

`Tune` in `ReShade.ini` holds 42 entries, `address:type:expected:new`. The add-on writes a value in memory only if the expected one is there. Look at the **first** `engine values set` line in `ReShade.log`: 42 set, 0 refused. Later lines say "refused" because the values are already set.

Once a map is running, `ReShade.log` must also show both `World stage running, 1 effects` and `Final stage running, 3 effects`. If one is missing, that part of the picture is **not** active, even if everything else looks normal.

### 4C-2. Optional: screen-space ray-traced lighting (2.1)
Do 4B and 4C first. Then:
1. Copy `shaders/WiCModern_RTGI.fx` to the same `Shaders` folder as `WiCModern_Light.fx`.
2. Back up `<COPY>\ReShade.ini` and `<COPY>\ReShade-modern-preset.ini`.
3. Copy `config/ReShade-ultra-raytraced.ini` to `<COPY>\ReShade.ini` and `config/ReShade-modern-preset-raytraced.ini` to `<COPY>\ReShade-modern-preset.ini`.
4. Start the game. `ReShade.log` must show `World technique WiCModern_RTGI ready`. (`NOT FOUND` a few seconds earlier is normal while it compiles.)
5. **Insert** switches between ray-traced and standard 2.0 lighting. **End** switches all effects.

To remove it, put the two backed-up files back.

| | |
|---|---|
| File, technique | `WiCModern_RTGI.fx`, `WiCModern_RTGI`. `WiCModern_RTKey` only keeps the Insert key working |
| Method | 6 cosine-distributed rays per half-resolution pixel, each marched in up to 24 steps through the depth buffer to its **first hit**, refined by 5 bisection steps. The lit colour at the hit is the returned light; the share of rays that escape gives the ambient shading |
| Noise | 4 depth- and normal-aware filter passes. No history from earlier frames, so no ghost trails |
| Settings | At the top of the file: `RTGAIN` strength (5), `RAYLEN` ray length (150 game units), `RAYS` (6), `RAYSTEPS` (24) |
| Not hardware ray tracing | It uses normal pixel shaders under DirectX 10, no RTX or DXR. One bounce only. Light from things off screen or hidden is missing |
| Tested | One high-end PC, 3840x2160, built-in benchmark only: average graphics time per frame 3.36 ms against 3.16 ms for Ultra without it, still 120 FPS on average at the cap (one run each). No long play session yet. For weaker cards, `RAYS` 3 and `RAYSTEPS` 16 is an untested estimate |

### 4D. The game's own shaders (tested build only)
```
python tools/make_shaders.py "<COPY>" "<new empty work folder>"
```
It extracts seven shaders from the player's own archives, changes six of them and packs `wic70.sdf`. The lines to change are recognised by checksum; if one is not found, the script stops and writes no archive. Do not work around that: leave out 4D. Copy that file into COPY; the highest number wins. To rebuild it later, move the old `wic70.sdf` away first.

| Shader | Change |
|---|---|
| `postfx_softshadows.sur` | Shadows fade out by 1,400 units instead of 400; fine sun shadows from depth |
| `map_renderer.sur`, `roads.sur` | Stronger surface relief |
| `normalmap_units.sur`, `normalmap_ob_spec_mask_h2n_rad.sur` | Deeper relief; clearer highlights on vehicles |
| `normalmap_ob_spec_mask_h2n.sur` | Packed unchanged: the tested build has no line to change here |
| `wicwater.sur` | Finer ripples, clearer reflection |

Known traps, already handled by the scripts: `.sur` files need Windows line endings (otherwise a crash at `0x006ce850`), and the archive needs a file index **and** a folder table (otherwise it is ignored).

### 4E. Rendering order – do not change
1. The game draws solid objects.
2. The soft-shadow pass (`ShadowIds`, or a marker constant in the edited shader).
3. `World=`: `WiCModern_Light` (ambient shading, bounce light, skylight).
4. The game draws water, smoke, fire and other transparent things (`TransIds`).
5. `Final=`, triggered by `FinalIds`: `WiCModern_Finish` (firelight, contrast), then SMAA.
6. The game draws the interface.
7. The frame limiter waits.

**Why:** effects run at the end of the frame darkened the interface and drew outlines of hidden objects through smoke. That is ugly and an unfair advantage. The order above solved both. The shader IDs belong to the tested build. Each ID is the CRC-32 of the shader's instructions only (the `SHDR` part), because the rest of a compiled shader contains filler bytes that differ on every PC. IDs from other tools, which use the whole file, do not work here.

Other problems already solved: dark lines round every edge (the SMAA patch), sunlit sand mistaken for fire (the detector ignores bright ground), black shade (skylight is added).

## Phase 5 – Performance

1. Offer **60, 90 or 120 FPS**, or higher if the player wants. Suggest one the PC can hold: a steady 60 is better than an uneven 90. Do not go above the screen's refresh rate without a reason.
2. Set `FPSLimit=` in `[WICMODERN]`. The game's own `myMaxFPS` did not hold: 165 FPS at a limit of 120. Leave global driver settings alone.
3. For Classic, use `myMaxFPS` first. If a real limiter is needed, `config/ReShade-limiter-only.ini` with the add-on is meant for DirectX 10 (**not tested**); for that also set `myFSAA 0`.
4. Benchmark, at most three runs. Arguments (leave out `-dx10` for Classic): `-dx10 -nointro -benchmark benchmark -benchmarkautoexit`. Record frame times with [PresentMon](https://github.com/GameTechDev/PresentMon); ignore loading.
5. If it is too slow, lower in this order: `SLICES 2`/`STEPS 8`; tree factor 2.0, then 1.2; `Tune=` empty; `World=` empty; resolution.

Reference, Ultra at 3840x2160 on the high-end test PC, one run each, not a promise: capped at 120 → average 120, about 1.4 GB address space. The 1% low varied between 82 and 115 from run to run, with single slow frames of up to about 40 ms; the first run after installation also compiles shaders. Uncapped, one run → average 210.

## Phase 6 – Check

Every profile:

- [ ] The copy starts from its shortcut and closes normally
- [ ] A campaign mission loads, and a save can be made and loaded
- [ ] Peak address space of the process stays below about 3.5 GB
- [ ] SHA-256 of the original game folder is unchanged
- [ ] Ask the player to play for 30 minutes or more. A benchmark does not prove long-term stability

Enhanced and Ultra only. Classic uses DirectX 9 without ReShade, so it has no `ReShade.log`, no added effects and no shader checks:

- [ ] `ReShade.log` shows no error for `WiCModern_*` or `MartysMods_SMAA`; first engine-value line is 42 set (warnings that DirectX 12 is unsupported are normal)
- [ ] After loading a map, `ReShade.log` shows `World stage running, 1 effects` and `Final stage running, 3 effects`
- [ ] End switches the lighting off and on: a visible difference
- [ ] Interface, smoke, water and dark areas look right in full-size screenshots; no outlines through smoke

| Problem | Try |
|---|---|
| Crash after 1 second | 3A; are the three DLLs beside the executable, and does its path contain `wic`? |
| Crash right after adding `wic70.sdf` | Remove it |
| Black picture or shadows after removing `wic70.sdf` | Set `ShadowIds=442dba34,2d33c27f,90c7030a` |
| No lighting (Enhanced, Ultra) | `-dx10`, `myFSAA 0`, soft shadows on, press End |
| `World` or `Final stage running` is missing in the log (Enhanced, Ultra) | Add-on and `ReShade.ini` must come from the same version of this repository; same `wic.exe` as the tested build; `-dx10`; a map must be loaded |
| Too strong or too dark | Ctrl+Home, then the effect's sliders |

Finish with a short summary in plain words: what was done, what was skipped and why, which numbers were measured and which are estimates, how to start the game, and how to undo it ([ROLLBACK.md](ROLLBACK.md)).

## What cannot be reproduced from this repository alone

- The game, ReShade, iMMERSE, the processor fix, the compiler and the ReShade headers must come from their own sources. If a link or version is gone, stop and tell the player.
- `Tune` addresses, shader IDs and the folder-name position are only for the tested build.
- The public files were installed from these instructions into a fresh copy with an empty shader cache. Ultra and Ultra with ray tracing each ran the built-in benchmark once without a crash, and the log confirmed that every stage ran. An earlier version of the add-on did not run the `Final=` stage on new installations; do not use it. Enhanced and the limiter-only file use the same shader IDs but were not run. The long campaign session was played with an earlier build of the add-on, before the shader ID fix, and without 2.1 ray tracing.
- Limits: screen-space light changes when objects leave the screen; wires and thin branches are rougher than with the original 4x MSAA; mainly one map was examined closely; no new textures.

## Credits

ReShade (crosire), iMMERSE SMAA (Pascal Gilcher), WIC-Client (Nukem9), PresentMon (GameTechDev), zig (Zig Software Foundation). Lighting method: "Screen Space Indirect Lighting with Visibility Bitmask", Therrien, Levesque and Gilet, 2023. *World in Conflict* and its trademarks belong to their owners.
