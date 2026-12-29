# Third-party software and rights

The MIT License in [LICENSE](LICENSE) covers **only** this project's own work: the documents, `tools/`, `shaders/WiCModern_*`, `addon/` and `config/`. It does not cover the pictures in `images/`, which show the game's artwork, or anything below. None of the software below is included in this repository; get each item from its author.

| Item | Author | Terms | How it is used |
|---|---|---|---|
| [ReShade](https://github.com/crosire/reshade) and its add-on headers | Patrick Mours (crosire) | BSD-3-Clause; the headers can also be used under MIT | Loads the effects; headers needed to build the add-on |
| [reshade-shaders](https://github.com/crosire/reshade-shaders): `ReShade.fxh`, `ReShadeUI.fxh` | crosire and contributors | See each file (`ReShade.fxh`: CC0-1.0) | Included by the effects |
| [iMMERSE](https://github.com/martymcmodding/iMMERSE) SMAA | Pascal Gilcher | Own licence, **all rights reserved**, not open source | Edge smoothing. `patch_smaa.py` changes two settings in the player's own copy. Do not share the changed file |
| [WIC-Client](https://github.com/Nukem9/WIC-Client) | Nukem9 | LGPL-3.0 | Processor fix |
| [zig](https://ziglang.org) | Zig contributors | MIT, with other licences for bundled parts | Compiler |
| [PresentMon](https://github.com/GameTechDev/PresentMon) | Intel | MIT | Measuring |
| *World in Conflict* | Its rights holders | Commercial game | The player's own copy |

## Methods from published work
- Horizon lighting: Therrien, Levesque, Gilet, "Screen Space Indirect Lighting with Visibility Bitmask", 2023
- Coloured occlusion fit: Jimenez and others, "Practical Realtime Strategies for Accurate Indirect Occlusion", 2016
- Interleaved gradient noise: Jorge Jimenez, 2014

The code was written for this project; the ideas belong to their authors.

## Open points
- `tools/make_shaders.py` contains no lines of the game's shader source. It recognises lines by checksum in the player's own files. The new code it inserts uses some of the game's variable names, because it has to work with them. The resulting `wic70.sdf` contains the game's shaders: **do not share it**.
- Changing the executable and shaders may conflict with the game's licence agreement in some countries. Each player must decide for themselves.
- Screenshots and video show the game's artwork, which belongs to its rights holders.
