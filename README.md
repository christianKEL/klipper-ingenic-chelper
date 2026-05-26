# klipper-ingenic-chelper

Reproducible cross-builds of Klipper's host C extension (`klippy/chelper/c_helper.so`) for Ingenic XBurst2 mipsel SoCs — the chip family in **Creality Nebula Pad**, **K1 / K1 Max / K1C / K1 SE / K2 Plus**, **Halot Mage**, and **Sonic Pad**.

Built on GitHub Actions. Each release is a single `c_helper.so` plus its SHA256 and ELF metadata, scp-droppable into `/usr/data/.../klipper/klippy/chelper/`.

Maintained by the **[E5M-CK](https://github.com/christianKEL/E5M-CK)** project (Ender 5 Max + Nebula Pad + mainline Klipper, GitOps-managed).

---

## Why this exists

Klipper's host (klippy) loads a CFFI shared object (`c_helper.so`) for step compression and motion math. The `.so` must match the host CPU ABI and libc.

Klipper auto-rebuilds it on first start **if gcc is available**. On Creality's Ingenic-based printers running Buildroot 2020.02.1 this is impractical:

- `/overlay` partition is ~290 MB total, often <100 MB free after the printer stack is installed
- gcc + binutils unpacked is ~150 MB
- Installing them on `/overlay` blows up the partition

Cross-building elsewhere works but requires a very specific toolchain — generic Debian `mipsel-linux-gnu-gcc` does NOT produce the right ELF flags (`-mnan=2008 -mfp64 -mabs=2008` must be honored end-to-end). The known-good toolchain is **[Dafang-Hacks/mips-gcc520-glibc222-64bit-r3.2.1](https://github.com/Dafang-Hacks/mips-gcc520-glibc222-64bit-r3.2.1)**.

This repo automates that build.

---

## Trigger a build

**Web UI**: Actions tab → "Build Klipper c_helper.so" → Run workflow → enter a Klipper ref (tag, branch, or commit SHA — defaults to `master`).

**`gh` CLI**:
```bash
gh workflow run build.yml -f klipper_ref=v0.13.0
gh workflow run build.yml -f klipper_ref=master
gh workflow run build.yml -f klipper_ref=4bc56464f9596bbacd31ef38dd360497ce00baf9
```

The resulting binary appears as a GitHub Release tagged `klipper-<short-sha>`.

The default `master` build also runs automatically every Monday at 03:00 UTC.

---

## Use the binary on your printer

```bash
# From your PC — replace 4bc5646 with the desired Klipper short SHA
wget https://github.com/christianKEL/klipper-ingenic-chelper/releases/download/klipper-4bc5646/c_helper.so

scp -O c_helper.so root@<printer-ip>:/usr/data/<your-klipper-path>/klippy/chelper/c_helper.so

ssh root@<printer-ip> '
  touch /usr/data/<your-klipper-path>/klippy/chelper/c_helper.so &&
  /etc/init.d/S55klipper_service restart
'
```

The `touch` is critical: it bumps the mtime past the source `.c` files so klippy considers the `.so` newer and skips its (gcc-requiring) rebuild attempt.

---

## Verify before deploying

Each release includes:

- `c_helper.so` — the binary
- `c_helper.so.sha256` — checksum
- `c_helper.so.elf-info.txt` — full `readelf -h` output

Confirm the ELF flags are exactly `0x70001407` (encodes: `noreorder, pic, cpic, nan2008, o32, mips32r2`). The workflow validates this before publishing, so if a release exists it's already correct — but double-check if you're being careful.

---

## Compatible printers

See [`docs/target-platforms.md`](docs/target-platforms.md). Confirmed working on:

- **Creality Ender 5 Max + Nebula Pad** (the original target — full setup in [E5M-CK](https://github.com/christianKEL/E5M-CK))

Likely compatible (same SoC + Buildroot family, untested — please open an issue with `uname -a` + `readelf -h` of your existing `c_helper.so` to confirm):

- Creality K1, K1 Max, K1C, K1 SE, K2 Plus
- Creality Halot Mage / Mage Pro
- Creality Sonic Pad (host runs on the pad itself, not the attached printer's MCU)

The binary will load on any Linux that is `mipsel32r2 nan2008 o32` with `glibc >= 2.22`. If your printer has different ELF flags or older glibc, this binary will fail to load and you need a different toolchain.

---

## Klipper forks

The workflow clones [Klipper3d/klipper](https://github.com/Klipper3d/klipper). For [DangerKlipper](https://github.com/DangerKlippers/danger-klipper), [Kalico](https://github.com/KalicoCrew/kalico), or any other fork, fork this repo and change the `git clone` URL in `.github/workflows/build.yml`. Everything else (toolchain, flags, validation) is identical.

---

## Reproducibility

The build is fully deterministic:

- Toolchain pinned: Dafang-Hacks gcc 5.2.0 / glibc 2.22 / r3.2.1
- Flags fixed: `-shared -fPIC -O2 -mnan=2008 -mfp64 -mabs=2008`
- Sources: `$(ls *.c)` from the requested Klipper ref's `klippy/chelper/`
- Validation: `readelf -h` must show flags `0x70001407`

A given Klipper SHA + this repo's HEAD always produces the same `.so` bytes. The release notes record the toolchain commit so you can re-build manually if you don't trust GitHub Actions.

---

## License

MIT — see [LICENSE](LICENSE).

---

## Credits

- Klipper: [Klipper3d/klipper](https://github.com/Klipper3d/klipper) by Kevin O'Connor & contributors
- Toolchain: [Dafang-Hacks](https://github.com/Dafang-Hacks/mips-gcc520-glibc222-64bit-r3.2.1)
- Build pipeline: [E5M-CK](https://github.com/christianKEL/E5M-CK)
