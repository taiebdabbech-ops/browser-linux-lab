# Browser Linux Lab

A real Linux machine in a browser tab (v86 emulator, Linux 6.8, 32-bit Ubuntu 24.04 packages, systemd), with a second
host, `server`, to practise networking and security on. README.md explains the design. Read it first.

## Where the build runs

The build needs Ubuntu 24.04 with root, so it does **not** run in Git Bash on Windows:

- Normal way: push to GitHub, and the workflow in `.github/workflows/build.yml` builds and tests everything.
- Local way: a container or WSL with Ubuntu 24.04, then `sudo make deps && sudo make && make test`.

To work on the page only, no build is needed. Take the result of the last successful run and copy the page over it:

```bash
gh run download -n site -D dist
cp web/index.html dist/index.html
python -m http.server 8000 -d dist
```

## Facts that cost time to find

- `memory_size`, `vga_memory_size` and `uart1` must be the same in `build/vm.mjs` and `web/index.html`, and both must use
  the same v86 version. Otherwise the snapshot does not load.
- The kernel needs `noapic nolapic acpi=off`. Without them it crashes in `setup_IO_APIC` under v86.
- There is no udev. A systemd unit that waits for a `.device` hangs for 90 seconds, which is why the login prompt is our
  own `terminal.service` instead of `serial-getty@ttyS0`.
- Serial port 0 is the terminal. Serial port 1 is for the page: see `guest/overlay/usr/local/sbin/lab-host`. It runs as
  root, so it must accept only fixed commands, never a command line sent by the page.
- `snap.sh` fills free memory with zeros before the snapshot. Without that, the download doubles.
- Python's library is compiled during the build. Compiling it inside the machine takes 20 seconds per start.
- `firstboot.sh` creates the links with absolute targets inside the machine. Do not create them during the build: on the
  build computer they would point to its own files.
- Any `rm -rf` on a path that starts with a variable is written `"${VAR:?}/..."`, because the build runs as root.

## Rules

- Never commit `work/`, `dist/` or `node_modules/`.
- Shell scripts and everything in `guest/` keep LF line endings (`.gitattributes` does this).
- Every new feature of the machine gets a line in `tests/machine.mjs`; every new feature of the page, one in `tests/page.mjs`.
- Do not publish the built page (GitHub Pages) before the licence question in `THIRD-PARTY.md` is settled.
- Everything here targets the machine's own hosts. Do not add tools or missions aimed at systems outside it.
