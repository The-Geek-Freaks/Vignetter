# Changelog

All notable changes to Vignetter are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [3.0.0] - 2026-12-31

The script was rewritten. The filter id and all setting names are unchanged, so scenes that use Vignetter 2.0 keep working.

### Fixed
- **Black image on Linux and macOS** ([#1](https://github.com/The-Geek-Freaks/Vignetter/issues/1)): the shader of 2.0 did not compile on OpenGL (`Error compiling shader` in the OBS log), so the filter drew nothing. The shader now uses only what Direct3D 11, OpenGL and Metal accept. Thanks to @simotek, @JustPtrck, @JayHoltslander, @djaesthetic and @lynx1983 for reporting and digging into it.
- **Presets reset the sliders every time the filter dialog was opened.** OBS calls the preset callback whenever it builds the dialog, not only when a preset is picked. A preset is now applied once, when the selection changes.
- **Presets left settings of the previous preset behind** (for example the rotation of Split-Toning after switching to Cinematic). Every preset now sets the complete look; only the position of the vignette is kept.
- **The dark vignette changed the whole image**: it made the middle up to a third brighter, darkened the top and bottom rows and made the edges of the source see-through. It now darkens only outside the inner radius and keeps the transparency of the source. Filters that were adjusted in 2.0 keep their look: *Classic darkening (Vignetter 2.0)* is ticked for them automatically and can be unticked.
- **Coloured vignettes painted over transparent areas** of a source (for example a keyed webcam). They now follow the transparency of the source.
- A source without a size (for example a capture that has not started) is passed through instead of being given a 200x200 placeholder size.
- If the shader cannot be built, the source is passed through unchanged and the reason is written to the script log, instead of the source disappearing.
- The interface was German for every language except English. It is now English unless OBS runs in German.

### Added
- Colour button instead of three colour sliders. Colours set with 2.0 are converted.
- *Apply preset again* button and a *Custom* entry at the top of the preset list.
- Tooltips for the sliders.
- *Classic darkening (Vignetter 2.0)* tick box for the previous rendering of the dark vignette.
- Tests in `dev/`: offline tests against a mock of the OBS API, and a live check that runs the filter inside a real OBS Studio (Linux/OpenGL in a container, Windows/Direct3D 11 with a portable OBS, macOS/OpenGL) and compares rendered pixels with a model of the shader. GitHub Actions runs them for every push.
- `LICENSE` file (GPL-3.0, as stated in the README since the first release) and this changelog.

### Changed
- The shape strength slider is hidden for the oval, where it never had an effect.
- The rotation is computed once per frame instead of for every pixel.

### Removed
- Code for a preview texture that OBS never called.

## [2.0] - 2025-03-11

- Shapes (oval, rectangle, diamond, star), rotation, aspect ratio, custom colour with blend modes, 16 presets, English and German interface.
