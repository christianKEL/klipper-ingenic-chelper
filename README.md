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

---

## Noob mode — step-by-step walkthrough

You don't need to understand cross-compilation, GitHub Actions, or even what a `.so` file is to use this. Follow these steps.

### Step 0 — Are you in the right place?

Open this checklist:

- [ ] My printer has a **Creality Nebula Pad** (or K1 / K1 Max / Halot Mage / similar Ingenic-based pad)
- [ ] I want to run a **specific version of Klipper** that isn't the one Creality shipped
- [ ] When I try to start Klipper after replacing the source code, **it fails** with something about `c_helper.so` or `chelper` or `gcc not found`
- [ ] I can **SSH into my printer** (`ssh root@<my-printer-ip>` works)

If you checked all four → keep reading. If not, this tool probably isn't what you need.

### Step 1 — Find out which Klipper version you want

You need to know the exact Klipper version (a tag like `v0.13.0`, or a branch like `master`, or a commit SHA like `4bc56464`). Usually:

- **Latest stable**: use `v0.13.0` (or whichever is the latest tag at <https://github.com/Klipper3d/klipper/tags>)
- **Latest development**: use `master`
- **Specific bug fix you need**: use the commit SHA from <https://github.com/Klipper3d/klipper/commits/master>

Write it down.

### Step 2 — Check there's already a release for it

Open <https://github.com/christianKEL/klipper-ingenic-chelper/releases>.

Look for a release tag matching `klipper-<first-8-chars-of-sha>` or for one whose title contains the tag you want (e.g. `Klipper v0.13.0`).

**If it exists** → jump to Step 4.

**If it doesn't exist** → Step 3 (trigger a build).

### Step 3 — Trigger a build (only if Step 2 didn't find a release)

You have two options.

**Option 3a — via your web browser (easiest)**:

1. Open <https://github.com/christianKEL/klipper-ingenic-chelper/actions>
2. Click on **"Build Klipper c_helper.so"** in the left sidebar
3. Click the **"Run workflow"** dropdown button on the right
4. In the `klipper_ref` field, type the version you wrote down at Step 1 (e.g. `v0.13.0` or `master` or `4bc56464`)
5. Click the green **"Run workflow"** button
6. Wait ~3-5 minutes. The page shows a running orange spinner; it turns into a green ✓ when done.
7. Refresh the Releases page. Your new release is there.

**Option 3b — via terminal with `gh` (if you have it installed)**:

```bash
gh workflow run build.yml \
    --repo christianKEL/klipper-ingenic-chelper \
    -f klipper_ref=v0.13.0
```

Wait a few minutes, then check `gh run list --repo christianKEL/klipper-ingenic-chelper --limit 1`.

### Step 4 — Find your printer's IP address and Klipper path

- **IP address**: usually shown in your printer's Network/WiFi screen. We'll call it `<PRINTER_IP>` below.
- **Klipper path**: most installations live at `/usr/data/klipper/` or `/usr/data/<something>/klipper/`. Check on the printer:
  ```bash
  ssh root@<PRINTER_IP> 'find /usr/data -maxdepth 3 -name "klippy" -type d 2>/dev/null'
  ```
  The output is something like `/usr/data/klipper/klippy` or `/usr/data/e5m-ck/klipper/klippy`. The `c_helper.so` lives in the `chelper` subfolder of that — e.g. `/usr/data/klipper/klippy/chelper/c_helper.so`. We'll call this `<CHELPER_PATH>`.

### Step 5 — Back up your current `c_helper.so` (just in case)

```bash
ssh root@<PRINTER_IP> 'cp <CHELPER_PATH> <CHELPER_PATH>.backup-$(date +%Y%m%d-%H%M)'
```

If anything goes wrong, you can restore from this backup.

### Step 6 — Download the new `c_helper.so`

On your PC (Windows PowerShell, Mac/Linux terminal, doesn't matter):

```bash
wget https://github.com/christianKEL/klipper-ingenic-chelper/releases/download/klipper-<SHORT_SHA>/c_helper.so
```

Replace `<SHORT_SHA>` with whatever the release tag uses (e.g. `klipper-4bc56464` → use `4bc56464`).

If you don't have `wget`, just click the file in the Releases page and your browser downloads it. Then `cd` to wherever your browser saved it (usually `Downloads/`).

### Step 7 — Copy it to the printer

```bash
scp -O c_helper.so root@<PRINTER_IP>:<CHELPER_PATH>
```

The `-O` flag uses the older SCP protocol — Creality pads need it because their BusyBox SSH doesn't include the newer SFTP server.

### Step 8 — Tell Klipper to use the new file

```bash
ssh root@<PRINTER_IP> 'touch <CHELPER_PATH> && /etc/init.d/S55klipper_service restart'
```

The `touch` makes Klipper think the file is brand new (so it doesn't try to re-compile it with a gcc that isn't installed). The `restart` reloads Klipper with the new binary.

If your printer's Klipper service has a different name (some setups use `klipper`, `klippy`, or systemd), substitute as appropriate. On Buildroot Creality pads it's almost always `/etc/init.d/S55klipper_service`.

### Step 9 — Check it worked

```bash
ssh root@<PRINTER_IP> 'sleep 10 && curl http://localhost:7125/printer/info'
```

You should see something like:
```json
{"result":{"state":"ready","state_message":"Printer is ready", ...}}
```

If `state` is `"ready"`, **you're done**. Go print something. 🎉

### Step 10 — If something broke, roll back

```bash
ssh root@<PRINTER_IP> '
  cp <CHELPER_PATH>.backup-* <CHELPER_PATH> &&
  touch <CHELPER_PATH> &&
  /etc/init.d/S55klipper_service restart
'
```

This restores the backup from Step 5 and restarts Klipper.

---

## Common errors and fixes

**`Permission denied (publickey,password)` when SSH-ing**
→ You haven't set up SSH access to the printer yet. Most Creality pads accept `root` / empty password initially. See your printer's docs.

**`scp: ... no such file or directory` for the target path**
→ The `<CHELPER_PATH>` doesn't exist on your printer. Re-run the `find` from Step 4 to locate the real path.

**Klipper goes to `state: error` after restart**
→ The binary doesn't match your printer's ABI. Roll back (Step 10) and double-check your printer is actually Ingenic mipsel by running `readelf -h <CHELPER_PATH>` — if Flags aren't `0x70001407`, this repo's binaries are not for your printer. See [`docs/target-platforms.md`](docs/target-platforms.md).

**`fatal: unable to access 'https://github.com/...'` from your printer**
→ Your printer doesn't have internet. That's OK — you only `wget` on your PC, then `scp` it to the printer. The printer doesn't need to reach GitHub directly.

**Workflow run shows `failed` on the Actions page**
→ Click into the run, look at the failed step's logs. Most common cause: the Klipper ref you typed doesn't exist (typo, or that commit isn't on a public branch). Try `master` to verify the pipeline itself works.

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

**GPL-3.0** — same license as upstream Klipper. See [LICENSE](LICENSE).

The artifacts produced by this workflow (`c_helper.so`) are derivative works of Klipper source code, which is GPLv3. This repo's own scripts/workflows are also released under GPLv3 for license consistency.

---

## Credits

- Klipper: [Klipper3d/klipper](https://github.com/Klipper3d/klipper) by Kevin O'Connor & contributors
- Toolchain: [Dafang-Hacks](https://github.com/Dafang-Hacks/mips-gcc520-glibc222-64bit-r3.2.1)
- Build pipeline: [E5M-CK](https://github.com/christianKEL/E5M-CK)
