# gerber-parser

A parser for Gerber RS-274X and Excellon drill files used in PCB manufacturing. It interprets layer commands, builds copper geometry, and exports it as a set of polygons. Boolean operations on contours are handled by [Clipper](http://www.angusj.com/delphi/clipper.php) (C++); the Lua layer runs on the [LLAE](https://github.com/andryblack/llae) platform.

## Features

### Gerber (`gerber.parser`)

- Extended commands: `%FS%`, `%MO%`, `%OF%`, `%MI%`, `%LP%`, `%TF%`, `%AM%`, `%ADD%`
- Standard apertures: circle (C), rectangle (R), regular polygon (P), obround (O)
- Macro apertures (`%AM%`)
- G-codes: linear and circular interpolation (G01–G03), G36/G37 regions, mirroring, unit selection
- D-codes: move (D02), draw (D01), flash (D03)
- Layer polarity: `%LPD%` / `%LPC%` (union / difference)
- Export result as polygons scaled to millimeters

### Drill (`gerber.drill`)

- Excellon header: `%` … `%`, tool definitions `TxxC…`
- INCH/METRIC formats, LZ and trailing zeros
- Absolute coordinates (G90), tool selection, drilling (G05)
- M-codes M48, M95, M30, M71, M72

### Geometry (`gerber.geom.geometry`)

- Union, difference, and offset (buffer) of polygons via `clipperlib`
- Contour construction from lines and arcs
- Coordinate export/import and transformations

## Requirements

**Runtime**

- [LLAE](https://github.com/andryblack/llae) (`llae`)
- A C++ compiler (to build the native `clipperlib` module)

**Development** (build and tests only)

- `premake-ecc` — project generation
- `luaunit` — test runner

## Building

The project uses the LLAE build system. Once LLAE is set up in the project directory:

```bash
llae install          # download and build dependencies (first run)
llae init
premake5 --file=build/premake5.lua gmake
make -C build               # build the module and executable
```

The executable is placed in `bin/gerber-parser`. Module Lua scripts are installed to `build/scripts/gerber/`.

## Tests

```bash
llae run test --verbose
```

Without `--verbose`, output is redirected to `build/test.log.txt`.

`tests/data/` contains real layer files (`.GTL`, `.GBL`, `.GTO`) and drill files (`.DRL`). Unit tests cover individual commands and full file parsing.

## Usage

### Parsing a Gerber file

```lua
local fs = require 'llae.fs'
local Parser = require 'gerber.parser'

local parser = Parser.new()
local data = tostring(fs.load_file('board.GTL'))

local pos = 1
while true do
    local npos = data:find('\n', pos, true)
    if not npos then
        parser:parse(data:sub(pos))
        break
    end
    parser:parse(data:sub(pos, npos - 1))
    pos = npos + 1
end

local canvas = parser:finish()

-- Polygons in millimeters: {{x, y}, ...}, ...
local polygons = parser:polygons(1.0)
```

Call `parse` line by line as Gerber expects (each line ends with `*`). Call `finish()` after all lines have been parsed.

### Parsing a drill file

```lua
local fs = require 'llae.fs'
local Drill = require 'gerber.drill'

local drill = Drill.new()
local data = tostring(fs.load_file('board.DRL'))

local pos = 1
while true do
    local npos = data:find('\n', pos, true)
    if not npos then
        drill:parse(data:sub(pos))
        break
    end
    drill:parse(data:sub(pos, npos - 1))
    pos = npos + 1
end

drill:finish()

-- Hole coordinates: drill.points is an array of {x, y, tool={d=…}}
for _, hole in ipairs(drill.points) do
    print(hole.x, hole.y, hole.tool.d)
end
```

### Working with geometry

```lua
local Geometry = require 'gerber.geom.geometry'

-- canvas is a Geometry object returned by parser:finish()
local polys = canvas:export(0.001)   -- export scale
local stats = { polygons = #polys }

-- Additional operations
canvas:buffer(0.1)                     -- expand/shrink by 0.1 mm
canvas:difference(other_geometry)
canvas:union(other_geometry)
```

## Project structure

```
gerber-parser/
├── llae-project.lua      # LLAE project configuration
├── llae-module.lua       # module definition and clipperlib build
├── scripts/gerber/       # Lua parsers and geometry
│   ├── parser.lua        # Gerber parser
│   ├── drill.lua         # Excellon parser
│   ├── aperture.lua      # apertures and macros
│   ├── region.lua        # G36/G37 regions
│   └── geom/             # contours, bounds, boolean ops
├── src/                  # C++ wrapper around Clipper (clipperlib)
└── tests/                # luaunit tests and sample data
```

## API overview

| Module | Key methods |
|--------|-------------|
| `gerber.parser` | `new()`, `parse(line)`, `finish()`, `polygons(scale)`, `invert(bounds)`, `rm_circle(x,y,diam)` |
| `gerber.drill` | `new()`, `parse(line)`, `finish()` — fields `points`, `_tools` |
| `gerber.geom.geometry` | `union`, `difference`, `buffer`, `export`, `import`, `translate` |
| `clipperlib` | `Path`, `Clipper`, `ClipperOffset` — low-level boolean operations |

## License

MIT — see [LICENSE](LICENSE). Clipper Library in `src/clipperlib/` is licensed under the Boost Software License 1.0.
