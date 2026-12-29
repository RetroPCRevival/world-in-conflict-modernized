# Changelog

## 2.1 – December 2026 (optional)
- Screen-space ray-traced lighting, `WiCModern_RTGI.fx`: rays with a real hit test, one bounce, Insert switches it on and off. Not hardware ray tracing. Tested in the benchmark only; 2.0 stays the standard
- Public files installed from the instructions into a fresh copy and run in the benchmark, with every stage confirmed
- Fixed: shader IDs were different on every installation, so contrast, firelight and edge smoothing (`Final=`) did not run on new installations. IDs now depend only on the shader's instructions. The add-on and the `config/` files must be updated together
- The log now says when each stage has really run
- Corrected the graphics times, which had been measured without the `Final=` stage
- MIT License for the project's own files, and `THIRD_PARTY.md`
- `make_shaders.py` and `patch_smaa.py` no longer quote lines of other people's source code. They find the lines in the player's own files; the result is identical
- Safer instructions: other game versions are only assessed, nothing existing is overwritten, and rollback restores earlier registry values and removes only what this project created
- Enhanced now has its own options command: tree factor 2.0, 8x filtering
- Correction: six of the game's shaders are changed, not seven. One is packed unchanged

## 2.0 – December 2026
- Own lighting effects (ambient shading, one bounce of light, skylight in shade, light from fire), placed before smoke, water and the interface
- Six of the game's shaders edited by script: shadows, terrain, units, one building shader, roads, water
- 42 hidden detail values raised at start, each only if the expected old value is found
- Own add-on: frame limiter, effect placement, anisotropic filtering
- SMAA edge smoothing before the interface
- Played through a long campaign session on the test PC without a crash
- Public release renames the add-on, shaders and settings section. The logic is the same

## 1.0 – December 2026
- Separate copy with its own saves
- Fix for the start crash on processors with more than 18 threads
- 4 GB address space
- DirectX 10 with general-purpose ReShade effects (later replaced)
