# World in Conflict Modernized

**An unofficial, free, AI-assisted modernization project for the 2007 PC classic.**

*World in Conflict* is still a great strategy game, but it can crash on modern PCs and it shows its age. This project fixes the crashes and improves the lighting, shadows and detail. You do not need to be a programmer: an AI coding agent such as Claude Code reads the instructions here, checks your PC and does the work with you.

It makes a **separate copy** of the game. Your original installation stays as it is.

![A town square before and after](images/town-square.jpg)

## Watch the videos

**▶ [Original vs. Modernized — Full Benchmark Comparison](https://github.com/RetroPCRevival/world-in-conflict-modernized/releases/download/v2.1.0/World_in_Conflict_Original_vs_Modernized_1080p.mp4)**<br>
44 seconds | 1080p60 | 166 MB

**▶ [Behind the Scenes — AI-Assisted Graphics Development](https://github.com/RetroPCRevival/world-in-conflict-modernized/releases/download/v2.1.0/World_in_Conflict_Modernized_1080p60_Reddit.mp4)**<br>
60 seconds | 1080p60 | 209 MB

<sub>The links download the video files. The behind-the-scenes montage was made before the optional screen-space ray tracing was added, so it does not show it.</sub>

---

**[Get the game on GOG](https://www.gog.com/en/game/world_in_conflict_complete_edition)** · **[Quick start](#quick-start)** · **[Undo everything](ROLLBACK.md)** · **[Known limitations](#known-limitations)**

> Independent fan project. Not affiliated with or endorsed by Ubisoft, Massive Entertainment, GOG, Anthropic or any other company. No game files are included; you need your own legal copy.

## Before and after

![A street before and after](images/street.jpg)

![Tanks on a street before and after](images/tanks.jpg)

![The town from the air before and after](images/aerial-town.jpg)

<sub>Original on the left, version 2.0 on the right. Both are from the game's built-in benchmark, so the moment and camera differ slightly.</sub>

## Features

- Softer, more natural light and shade
- Explosions and fire that light up their surroundings
- Shadows that reach much further
- More detail at a distance, fuller trees, clearer textures and smoother edges
- Clearer water, roads, ground and vehicles
- A frame rate limit for this game only, so the PC can stay cooler and quieter

It is still a 2007 game with its original models and textures. The change is visible, but it is not a remake.

## Compatibility fixes

| Problem | Fix |
|---|---|
| Crash about a second after start on processors with more than 18 threads | A community fix by Nukem9, downloaded from its own source |
| Crashes on big maps when the game runs out of memory | The copy may use 4 GB of address space instead of 2 GB |
| Black screen while the music plays | Borderless window |

## It adapts to your PC

The agent looks at your hardware first, then suggests a profile. You decide.

| Profile | For | What you get |
|---|---|---|
| **Classic** | Older or integrated graphics | Compatibility fixes, original look |
| **Enhanced** | Midrange cards, 1080p or 1440p | Better light and detail, lighter settings |
| **Ultra** | Strong cards, up to 4K | The complete version 2.0 |

These suggestions are estimates. See [what has been tested](#what-has-been-tested).

## Quick start

**You need:** 64-bit Windows 10 or 11, your own installed copy of the game, free disk space for a second copy, and an AI coding agent that can run commands on your PC. The agent may need a paid plan; everything else used here is free.

1. **Get the game.** Recommended: the DRM-free [World in Conflict: Complete Edition on GOG](https://www.gog.com/en/game/world_in_conflict_complete_edition), which includes the *Soviet Assault* expansion. Install it. If you can, start it once and close it. If it crashes, skip that: the crash may be one of the problems this project fixes.
2. **Download this project.** Click the green **Code** button above, then **Download ZIP**, and unpack it.
3. **Open Claude Code in the unpacked folder** (see below).
4. **Paste this:**
   ```text
   Read MODERNIZE.md and modernize my installed copy of World in Conflict.
   Show me the plan before you change anything.
   ```
5. **Read the plan**, choose a profile and agree, or ask questions.
6. **Play** from the new desktop shortcut.

## Using Claude Code

1. Install it from the [official Claude Code page](https://code.claude.com/docs/en/overview).
2. In the unpacked folder, right-click an empty spot and choose **Open in Terminal**.
3. Type `claude`, press Enter and paste the text from step 4.

- Claude Code asks before it runs commands. Read each request, and say no if something looks wrong.
- If you do not understand something, write: *"Explain that in simple words."*
- Do not let any agent show your CD key, and do not post it anywhere.
- An AI agent sends what it reads, such as hardware details, file names and log text, to the company that runs it. Check that company's privacy settings if this matters to you.

Other coding agents may work too, but they have not been tested.

## Optional: screen-space ray-traced lighting (2.1)

![Screen-space ray tracing off and on](images/ray-tracing-off-on.jpg)

<sub>Both halves of this picture were taken without the final contrast and edge smoothing, so only the lighting should be compared.</sub>

Version 2.1 can follow rays of light through the visible picture. Where a ray hits something, it brings that light back, so a sunlit street brightens the shaded walls and trees beside it. The change is moderate and shows most in shade. Press **Insert** to compare.

**This is not hardware ray tracing (RTX or DXR).**

| | This project | Hardware ray tracing |
|---|---|---|
| What rays can hit | Only what is visible on screen | The whole scene, also off screen |
| Runs on | Normal shaders in DirectX 10 | Special ray tracing hardware |
| Needs an RTX card | No | A card that supports it |

It was tested in the benchmark only, so the version 2.0 lighting remains the standard. Technical details are in [MODERNIZE.md, step 4C-2](MODERNIZE.md#4c-2-optional-screen-space-ray-traced-lighting-21).

## Undo

Your original game is not changed, so you can always play it from its usual shortcut. In the modernized game, **End** switches the added lighting off and on. To remove some or all of it, follow [ROLLBACK.md](ROLLBACK.md). **Copy your saves first** if you want to keep missions played in the modernized copy.

## What has been tested

All tests used **one** high-end Windows 11 PC at 3840x2160 with the GOG Complete Edition, version 1.0.1.1.

| Setup | Status | Built-in benchmark, limited to 120 FPS |
|---|---|---|
| Ultra | Tested from a fresh installation | 120 FPS average, 3.16 ms graphics time per frame |
| Ultra with screen-space ray tracing | Tested from a fresh installation, benchmark only | 120 FPS average, 3.36 ms graphics time per frame |
| Classic | The compatibility fixes were tested, not the profile as a set | Not measured |
| Enhanced | **Not tested** | Not measured |
| Frame limiter on its own | **Not tested** | Not measured |
| Any other PC, graphics card, resolution or game version | **Not tested** | Not measured |

One run each, not a promise for other PCs. There were short dips: the slowest 1% of frames ran at 82 to 115 FPS, depending on the run. A long campaign session on version 2.0 had no crash, but it was played with an earlier build of the helper add-on.

## Known limitations

- Tested on one PC and one game version only. For Steam, disc and other versions the agent only looks and reports. It changes nothing unless it is first proven that the copy keeps its saves separate from the original.
- Single player only. Do not log in to online services with the modernized copy.
- The lighting only knows what is on screen, so it can change slightly at the edges of the picture.
- Wires and thin branches look a little rougher than with the game's own 4x anti-aliasing.
- No new textures or models.
- AI agents can make mistakes. Read what yours wants to do before you agree.

## What is in this repository

| Item | Purpose |
|---|---|
| [MODERNIZE.md](MODERNIZE.md) | Instructions for the AI agent |
| [ROLLBACK.md](ROLLBACK.md) | How to undo everything |
| [CHANGELOG.md](CHANGELOG.md) | What changed between versions |
| [THIRD_PARTY.md](THIRD_PARTY.md) | Other people's software, licences and credits |
| `tools/` | Small Python scripts that work on your own files |
| `shaders/`, `addon/` | The project's own lighting effects and helper add-on, as source code |
| `config/` | Settings templates |

## How it was made, and what it connects to

The code and documents were written with an AI coding agent, Claude Code. A person who loves the game directed the work, played it and judged the results.

The scripts, effects and add-on in this repository make no internet connections, collect no data and cost nothing. During installation the agent downloads other people's free tools from the official pages listed in [THIRD_PARTY.md](THIRD_PARTY.md), and asks you first. The only things you may have to pay for are the game and your AI agent. The GOG link is a plain link; this project earns nothing from it.

## Licence

The [MIT License](LICENSE) covers only this project's own work. It does not cover the game, the game artwork in the screenshots, or other people's tools. Those tools are not included; the agent gets them from their official pages, under their own licences. *World in Conflict* and its trademarks belong to their owners.
