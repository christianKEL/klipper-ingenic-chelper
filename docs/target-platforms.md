# Target platforms

This binary targets host systems where:

- CPU is **Ingenic XBurst2 mipsel** (mips32r2)
- FP convention is **nan2008 / abs2008**, FPU 64-bit
- ABI is **o32**
- OS is **Linux with glibc ≥ 2.22**
- ELF signature is: `ELF32 LSB MIPS R3000, flags 0x70001407`

The `klipper-ingenic-chelper` workflow validates the produced binary against this exact fingerprint before publishing a release.

## Confirmed working

| Printer | SoC | Buildroot / glibc | Notes |
|---|---|---|---|
| Creality Ender 5 Max + Nebula Pad | Ingenic XBurst2 (T31?) | Buildroot 2020.02.1 | Original target. See [E5M-CK](https://github.com/christianKEL/E5M-CK). |

## Likely compatible (untested — confirmations welcome via GitHub Issue)

| Printer | Why we think it works |
|---|---|
| Creality K1 | Same Nebula-family pad / SoC family running Klipper host |
| Creality K1 Max | Same as K1, different motion config |
| Creality K1C | Same as K1, slight HW differences |
| Creality K1 SE | Same as K1 |
| Creality K2 Plus | Same SoC family |
| Creality Halot Mage / Mage Pro | Same Ingenic-based control board family |
| Creality Sonic Pad | Same SoC + Buildroot pattern; Klipper host runs on the pad itself |

If you have one of these, drop a comment on an [issue](https://github.com/christianKEL/klipper-ingenic-chelper/issues) with:

```bash
ssh root@<your-pad> '
  uname -a
  readelf -h /path/to/klippy/chelper/c_helper.so 2>/dev/null | head -10
  ldd --version | head -1
'
```

## How to check yours

Before deploying a release binary, run on your printer:

```bash
readelf -h /usr/share/klippy-env/.../c_helper.so | head -10
```

(or wherever your existing `c_helper.so` is). The output should show:

```
  Class:    ELF32
  Data:     2's complement, little endian
  Machine:  MIPS R3000
  Flags:    0x70001407, noreorder, pic, cpic, nan2008, o32, mips32r2
```

If yes — this repo's binaries are for you.

If your flags are different (e.g. `0x70001005`, missing `nan2008`, or showing `mips32` not `mips32r2`), your SoC is a different family and our binaries will fail to load. You'll need a different toolchain.

## Incompatible platforms

- ARM-based pads (Raspberry Pi, OrangePi, BTT CB1/CB2, etc.) — use upstream Klipper's auto-build, gcc is widely available there
- x86 Linux hosts — same
- Other MIPS variants (BCM, Atheros, Loongson) — different ELF flags, different toolchain needed
- glibc < 2.22 — the toolchain's runtime won't load
