# LM-69 / Descent Computer

This is a complete assembly port of [LUNAR for Zig](https://github.com/kristopherjohnson/lunar-zig/tree/69f6f59a48bb63960b9d4bbbf66dfe89704d0f98). The reference credits Jim Storer's 1969 text game. The cloned reference commit was `69f6f59a48bb63960b9d4bbbf66dfe89704d0f98`. The reference project is dedicated to the public domain under CC0 1.0. The included license applies to the port and original drawings as well.

## Building on macOS

From this directory, use Apple's Command Line Tools. All build output goes into a new `build` directory.

```sh
make
make test
make play
```

The Makefile invokes Clang as an assembler for the two CPU targets. It joins them with lipo and uses ad hoc signing. The game sources are assembly, including the window, input, rendering, text interface and physics. The system supplies AppKit, Core Graphics, the Objective-C runtime and libSystem. There is no bundled game engine or Zig runtime.

To check the packaged game without rebuilding, run these commands from the repository root on your Mac.

```sh
mkdir -p build/package
ditto -x -k dist/LM69-MAC.zip build/package
sh test/replay.sh build/package/LM69/LM69-TTY
file build/package/LM69/Lunar.app/Contents/MacOS/Lunar build/package/LM69/LM69-TTY
codesign --verify --strict --all-architectures build/package/LM69/Lunar.app
codesign --verify --strict --all-architectures build/package/LM69/LM69-TTY
```

On an Apple Silicon Mac, the default launch uses ARM64. If Rosetta is already installed, `arch -x86_64 build/package/LM69/LM69-TTY` selects the Intel code. On Intel, x86-64 is the native version.

## Source map

| Files in code | Responsibility |
| --- | --- |
| flight_*.S | Gravity, variable mass, engine cutoff, reversal, contact and grading |
| tty_*.S and tty.inc | Original prompt, validation, formatted telemetry, echo and replay |
| keys_*.S and keys.inc | Decimal input, ring of 256 snapshots, reset and undo |
| shell_*.S and shell_*.inc | AppKit lifecycle, window, menus, keyboard and mouse events |
| display_*.S | Instrument values and decoding the vector records |
| pen_*.S and pen_names.inc | Core Graphics primitives and AppKit text |
| panel.inc, terrain.inc, module.inc | Instrument layout, landscape and lander geometry |

Intel uses SSE2 and Apple Silicon uses NEON. Two parallel double-precision lanes evaluate the fifth-order series for speed and altitude. The original reversal calculation includes a 0.05-second look-ahead, which can carry a turn a fraction beyond ten seconds. The port retains that behavior and caps the burn at fuel exhaustion. A bounded bisection handles degenerate contact estimates. Time rounding for the fuel cutoff affects only the display.

The graphical panel uses a fourth-root altitude scale and advances on command. The terminal edition keeps the historical prompts, with explicit rejection of non-finite or overlong input. A flight is held in memory only. Neither edition saves a record between launches.

## Release checks

The supplied macOS executables were cross-assembled on Linux with the Clang assembler and linker supplied by Zig 0.17.1, using system library declarations for macOS. The packaged binaries have ad hoc signatures. The SHA-256 code pages, app metadata and icon resource hashes were checked independently. There is no Developer ID certificate, CMS identity signature or Apple notarization.

- Both packaged Mach-O architectures ran eight flight recordings under Unicorn with simulated operating-system calls. Their terminal output matched the expected bytes. The first four recordings are upstream's perfect, good, success and failure tests. The additional four cover craft damage, limited oxygen, cutoff rounding and a near-boundary change in direction.
- A native Linux x86-64 build of the same assembly was compared with a compiled copy of the original Zig source across 5,000 seeded flights. The full output matched byte for byte.
- The flight engines matched bit for bit across 50,000 sampled input states. A separate input test compared 21,301 keystrokes, including undo after touchdown and history wraparound.
- With AppKit and Quartz calls intercepted, both Mac architectures emitted identical drawing commands across 15 sampled panel states. The tests exercised clicks, input, restart and replay.
- Live macOS launch, system fonts, window focus, Gatekeeper and the local Apple build commands remain unverified. The preview was rendered from the captured drawing commands with substitute fonts.

To obtain the exact upstream reference separately, run

```sh
git clone https://github.com/kristopherjohnson/lunar-zig.git lunar-reference
git -C lunar-reference checkout --detach 69f6f59a48bb63960b9d4bbbf66dfe89704d0f98
```
