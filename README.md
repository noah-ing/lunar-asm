# Lunar

You’re 120 miles above the Moon, falling at 3,600 mph. You get one decision every ten seconds. How much fuel do you burn?

A little lunar lander for Mac, written in x86-64 and ARM64 assembly. There’s a flight panel and an old-school terminal version. Both use the same physics.

![Lunar flight panel at 80 seconds into a descent](docs/panel.png)

## Take a shot

[Download the Mac build](dist/LM69-MAC.zip?raw=1), unzip it, and open `Lunar.app`. The build is ad hoc signed and hasn’t been notarized. If macOS blocks it, you can build it locally with Apple’s Command Line Tools.

```sh
git clone https://github.com/noah-ing/lunar-asm.git
cd lunar-asm
make play
```

Type `0` to coast or `8` through `200` to burn that many pounds of fuel per second. Hit **Return**. A perfect landing is **1 mph or less**.

If you’re climbing, you’ve probably overdone it. **U** undoes a burn, even after you’ve made a crater. **R** starts over and **Q** quits.

## Terminal

```sh
make
./build/LM69-TTY
```

`make test` replays eight flights. Both Mac versions have been tested under emulation. A live Mac run is still on the list.

Based on [LUNAR for Zig](https://github.com/kristopherjohnson/lunar-zig), a port of Jim Storer’s 1969 game. [Build notes](NOTES.md) · [CC0](LICENSE)
