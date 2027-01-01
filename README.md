<div align="center">
  <h1>🎨 Vignetter for OBS Studio</h1>
  <p>A vignette filter for OBS Studio with four shapes, colour blend modes and 16 presets.</p>
  <p>One Lua file, no installation, no dependencies.</p>

  ![Downloads](https://img.shields.io/github/downloads/The-Geek-Freaks/Vignetter/total)
  ![Version](https://img.shields.io/badge/Version-3.0.0-blue)
  [![Tests](https://github.com/The-Geek-Freaks/Vignetter/actions/workflows/tests.yml/badge.svg)](https://github.com/The-Geek-Freaks/Vignetter/actions/workflows/tests.yml)
  ![OBS](https://img.shields.io/badge/OBS-30.0+-purple.svg)
  ![Windows](https://img.shields.io/badge/Windows-10%2F11-blue)
  ![macOS](https://img.shields.io/badge/macOS-11.0+-silver)
  ![Linux](https://img.shields.io/badge/Linux-Compatible-orange)
  ![License](https://img.shields.io/badge/License-GPLv3-blue.svg)
  [![Discord](https://img.shields.io/discord/397127284114325504?label=Discord&logo=discord)](https://tgf.click/discord)
</div>

<div align="center">
  <img src="docs/banner.png" alt="Vignetter Interface" width="800"/>
</div>

> **Version 3.0.0 fixes the black image on Linux and macOS** ([#1](https://github.com/The-Geek-Freaks/Vignetter/issues/1)). The shader of 2.0 did not compile on OpenGL, so the filter drew nothing. Scenes that use Vignetter 2.0 keep working; see [Upgrading from 2.0](#-upgrading-from-20).

> **AI disclosure** (as required by the [OBS Forum Resource and IP Policy](https://obsproject.com/forum/threads/forum-resource-and-ip-policy.178569/)): this project is built with AI coding assistants operated and directed by the maintainer. Version 3.0.0 is a rewrite, written by Anthropic Claude at the maintainer's request and direction: the Lua code, the effect shader, the tests in `dev/`, the CI and this documentation. It was released on the basis of automated tests alone: the tests described under [Development](#-development) run the filter inside a real OBS Studio on Windows (Direct3D 11), Linux and macOS (OpenGL) on every push, on GitHub's virtual machines with software rendering. Bug reports are welcome on the [issue tracker](https://github.com/The-Geek-Freaks/Vignetter/issues).

## 📑 Table of Contents
- [✨ Features](#-features)
- [💻 Installation](#-installation)
- [🎮 Usage](#-usage)
- [🛠️ Settings](#️-settings)
- [🎨 Presets](#-presets)
- [⬆️ Upgrading from 2.0](#-upgrading-from-20)
- [🔧 Troubleshooting](#-troubleshooting)
- [🧪 Development](#-development)
- [📄 License](#-license)

## ✨ Features

- **Four shapes**: oval, rectangle, diamond and star, each with rotation and aspect ratio; rectangle, diamond and star also with a shape strength.
- **Free position**: move the centre of the vignette anywhere in the image.
- **Dark or coloured**: the classic darkening vignette, or any colour with the blend modes Normal, Multiply, Screen and Overlay.
- **16 presets**: from Cinematic and Sepia to Cyberpunk and Neon Lights. A preset is a starting point: change any slider afterwards and it stays that way.
- **Leaves the middle alone**: inside the inner radius the image is untouched, and transparent areas of a source stay transparent.
- **English and German**: the interface follows the language of OBS.
- **Works with every renderer of OBS**: Direct3D 11 on Windows, OpenGL on Linux and macOS, all three tested automatically.

<div align="center">
  <img src="docs/features-shapes.png" alt="Vignetter Shape Options" width="700"/>
  <p><i>The shapes of Vignetter</i></p>
</div>

## 💻 Installation

1. Download `vignetter.lua` from the [latest release](https://github.com/The-Geek-Freaks/Vignetter/releases/latest).
2. Put it anywhere you like, for example into the OBS scripts folder:
   - Windows: `%APPDATA%\obs-studio\scripts`
   - macOS: `~/Library/Application Support/obs-studio/scripts`
   - Linux: `~/.config/obs-studio/scripts`
3. In OBS Studio open **Tools → Scripts**, click **+** and select `vignetter.lua`.

To update, replace the file and press the reload button in **Tools → Scripts** (or restart OBS).

<div align="center">
  <img src="docs/installation.png" alt="Vignetter installation" width="700"/>
  <p><i>Adding the script in OBS Studio</i></p>
</div>

## 🎮 Usage

1. Right-click a source or scene → **Filters**.
2. Click **+** under *Effect Filters* and choose **Vignetter**.
3. Pick a preset or set the sliders yourself.

<div align="center">
  <img src="docs/usage-add-filter.png" alt="Adding Vignetter as a filter" width="700"/>
  <p><i>Adding Vignetter as a filter</i></p>
</div>

## 🛠️ Settings

| Setting | Range | What it does |
|---|---|---|
| Preset | list | Applies a preset once, when you choose it. The position is kept. |
| Apply preset again | button | Puts the sliders back to the chosen preset. |
| Inner Radius | 0 to 5 | Where the vignette starts. Inside, the image is untouched. |
| Outer Radius | 0 to 5 | Where the vignette reaches full strength. A larger distance to the inner radius gives a softer falloff. |
| Opacity | 0 to 1 | Strength of the vignette. |
| Center X / Y | 0 to 1 | Position of the centre. |
| Shape Type | list | Oval, Rectangle, Diamond, Star. |
| Shape Strength | 0.5 to 2 | Scales rectangle, diamond and star (hidden for the oval, where it has no effect). |
| Rotation | 0 to 360° | Turns the shape. |
| Aspect Ratio | 0.5 to 2 | Above 1 the vignette gets narrower, below 1 wider. |
| Custom Color | tick box | Uses a colour instead of darkening. |
| Vignette Color | colour | The colour of the vignette. |
| Blend Mode | list | Normal, Multiply, Screen, Overlay. |
| Classic darkening (Vignetter 2.0) | tick box | Renders the dark vignette as 2.0 did, see below. |

A radius of 1 reaches the edge of the image at the middle of each side; the corners are at about 1.41.

<div align="center">
  <img src="docs/configuration-interface.png" alt="Vignetter configuration interface" width="700"/>
  <p><i>The filter dialog (screenshot of 2.0; in 3.0 the three colour sliders are a colour button)</i></p>
</div>

## 🎨 Presets

| Dark | Coloured | Creative |
|---|---|---|
| Cinematic Look | Sepia Tone | Glowing Borders |
| Oval Vignette | Dramatic Contrast | Cyberpunk (rectangle) |
| Focus Vignette | Vintage Look | Split-Toning (diamond) |
| | Horror/Mystery (rectangle) | Retro Gaming (star) |
| | Dream Sequence | Duotone (diamond) |
| | Old Film | Neon Lights (rectangle) |
| | Sunset | |

<div align="center">
  <img src="docs/presets-standard.png" alt="Standard vignette presets" width="700"/>
  <img src="docs/presets-creative.png" alt="Creative vignette presets" width="700"/>
</div>

<div align="center">
  <img src="docs/example-cinematic.png" alt="Cinematic vignette" width="420"/>
  <img src="docs/example-horror.png" alt="Horror vignette" width="420"/>
  <img src="docs/example-cyberpunk.png" alt="Cyberpunk vignette" width="420"/>
  <img src="docs/example-retro.png" alt="Retro Gaming vignette" width="420"/>
</div>

## ⬆️ Upgrading from 2.0

Replace the file; your scenes and filter settings are kept. Three things look or behave differently:

- **New dark vignettes no longer change the middle of the image.** Version 2.0 made the middle up to a third brighter, darkened the whole top and bottom rows and made the edges see-through. Filters you adjusted in 2.0 keep that look: **Classic darkening (Vignetter 2.0)** is ticked for them automatically and renders exactly as before. Untick it to get the corrected vignette. Only a 2.0 filter that was left completely at its defaults switches to the corrected rendering by itself.
- **Presets no longer reset your sliders.** Version 2.0 applied the selected preset again every time the filter dialog was opened. Now a preset is applied once, and each preset is complete, so nothing is left over from the one chosen before.
- **The colour is a colour button** instead of three sliders. Colours set in 2.0 are taken over.

The full list is in the [changelog](CHANGELOG.md).

## 🔧 Troubleshooting

- **The filter is not in the list**: add `vignetter.lua` under **Tools → Scripts** first. Filters from scripts only exist while the script is loaded.
- **Black or unchanged image**: open **Tools → Scripts → Script Log**. If Vignetter cannot build its shader it says so there and passes the source through unchanged. Please [report it](https://github.com/The-Geek-Freaks/Vignetter/issues) with the log line, your OBS version and operating system.
- **Help**: [Discord](https://tgf.click/discord) or the [issue tracker](https://github.com/The-Geek-Freaks/Vignetter/issues).

## 🧪 Development

Everything in `dev/` is for development only; users need just `vignetter.lua`.

```bash
# offline tests against a mock of the OBS API (LuaJIT via the Python package lupa)
python dev/run_lua.py dev/tests/test_script.lua

# the filter inside a real, headless OBS Studio on OpenGL (Docker)
docker build -t obs-rig dev/rig
docker run --rm -e RIG_SCRIPTS=vignetter.lua -v "$PWD":/work obs-rig dev/tests/obs_live_check.py

# Windows: compile the shader with the Direct3D compiler, then run inside a portable OBS
python dev/effect_to_hlsl.py vignetter.lua
python dev/rig/run_desktop.py --obs C:\path\to\obs-portable --scripts vignetter.lua dev/tests/obs_live_check.py
```

The live check renders a colour source through the filter and compares pixels with a Python model of the shader, for every shape and blend mode, and it drives the filter dialog (presets, buttons, settings saved by 2.0). [GitHub Actions](https://github.com/The-Geek-Freaks/Vignetter/actions/workflows/tests.yml) runs all of this on Linux, Windows and macOS for every push.

## ☕ Donate

Vignetter is free and open source. If it saves you time, you can support further development:

- [Ko-fi](https://ko-fi.com/thegeekfreaks)
- [PayPal](https://thegeekfreaks.de/spenden-2/)
- [YouTube channel membership](https://www.youtube.com/channel/UCFWYwf9rNEnL3mmNSNXSL3Q/join)

## 📄 License

This project is licensed under the GNU General Public License v3.0 - see the [LICENSE](LICENSE) file for details.

---

<div align="center">
  <p> TheGeekFreaks &copy; 2025-2026</p>
  <p>
    <a href="https://tgf.click/discord">Discord</a> &bull;
    <a href="https://github.com/The-Geek-Freaks">GitHub</a> &bull;
    <a href="https://www.youtube.com/TheGeekFreaks">YouTube</a>
  </p>
</div>
