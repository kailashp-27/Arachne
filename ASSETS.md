# Asset and dependency manifest

## Original project assets

All city meshes, buildings, roof posts, awnings, vegetation blocks, shrines, rings, silk ribbons, player/citizen silhouettes, bronze sentinels, icon artwork, interface decorations, and sound/music synthesis code were created for this project. They are generated from primitives and mathematical functions in the included source. No downloaded commercial art, stock music, or externally generated imagery is included.

`assets/icon.svg` is original vector artwork. Gameplay sound effects, wind, and the sixteen-second music loop are synthesized locally into PCM audio at runtime. No external audio recordings or samples are used.

## Fonts

The interface requests installed system fonts (Cambria and Bahnschrift, with Georgia, Segoe UI, and DejaVu fallbacks). No font files are redistributed. Godot's built-in fallback font handles unavailable families and glyphs.

## Godot Engine

Godot Engine **4.7.2 standard** and its Windows x64 export templates are obtained from the official `godotengine/godot-builds` release. Godot is distributed under the MIT license. The exported executable includes engine code. Preserve the Godot notice below and refer to the official third-party notices for included engine dependencies:

- https://godotengine.org/license/
- https://godotengine.org/license/thirdparty/
- https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable

### Godot Engine MIT notice

Copyright (c) 2014-present Godot Engine contributors.

Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
