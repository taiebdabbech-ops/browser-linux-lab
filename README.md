# Browser Linux Lab

A real Linux machine that runs in a browser tab, with a second host next to it to practise networking and security on. Nothing to install, no server behind it, and nothing you can break.

![The terminal, with the list of commands open](docs/screenshot.png)

## What it is

The page does not imitate a shell. It emulates a PC and runs a Linux 6.8 kernel, systemd and 32-bit Ubuntu 24.04 packages on it, so commands behave the way they do on a real machine, mistakes included.

- **System:** `sudo`, users and permissions, `systemctl`, `journalctl`, `cron`, `git`, Python 3, `man` pages
- **Network:** `ip`, `ss`, `ssh`, `curl`, `nslookup`, bridges, VLANs, namespaces
- **Security practice:** `nmap`, `tcpdump`, `iptables`, `openssl`, `strace`
- **A target you are allowed to scan:** the host `server` (10.10.0.20) runs SSH, a web server and a DNS server

There is no internet access inside the machine, on purpose: scans and captures stay in the tab.

## How it works

```
 browser tab
 ┌──────────────────────────────────────────────────────────┐
 │ xterm.js ── serial port 0 ──┐                            │
 │ page     ── serial port 1 ──┤ v86: an x86 PC in WebAssembly
 │  (clock, window size)       │                            │
 │                 ┌───────────┴──────────┐                 │
 │                 │ Linux 6.8 + systemd  │                 │
 │                 │                      │                 │
 │                 │ lab ──── veth ──── server              │
 │                 │ 10.10.0.10         10.10.0.20          │
 │                 │ your shell         ssh, web, dns       │
 │                 └──────────────────────┘                 │
 └──────────────────────────────────────────────────────────┘
```

| Problem | What this project does |
| --- | --- |
| Booting takes about 80 seconds under emulation | The build boots once and saves the machine's memory. The page starts from that snapshot, in about 2 seconds after the download. |
| The snapshot was 123 MB | Free memory is filled with zeros before saving, which the emulator skips. Now 64 MB, downloaded once and kept in IndexedDB. |
| A snapshot wakes up with an old clock | The page sets the time, time zone and window size over a second serial port. |
| One emulated PC, but two hosts are needed | `server` lives in its own network and hostname namespaces, joined to `lab` by a virtual cable. |
| Ubuntu no longer ships nmap, tcpdump or nano for 32-bit | They are compiled from Ubuntu's own source packages. |

## Build it

You need Ubuntu 24.04 with root (a container or a spare VM), Node.js 22 or later, 6 GB of disk and about 30 minutes.

```sh
sudo make deps    # compilers and 32-bit libraries
sudo make         # everything, into dist/
make test         # starts the snapshot and runs 18 checks in it
make serve        # http://localhost:8000
```

`make test-page` also opens the page in Chrome and checks typing, saving and coming back.

| Folder | Contents |
| --- | --- |
| `kernel/` | Kernel options added to the default 32-bit configuration |
| `guest/` | What is inside the machine: package list, services, the second host, practice files |
| `build/` | One script per step, in order |
| `web/` | The page |
| `tests/` | Checks of the machine and of the page |

To change the machine, edit `guest/` and run `make` again. Only the steps that depend on your change run.

## Limits

- 32-bit only, one processor, 384 MB of memory.
- Slower than a real PC: a full `nmap -sV` takes about 20 seconds.
- The tab needs about 1 GB of free memory, so phones may struggle.
- Work is lost when the tab closes unless you click **Save machine**. The save stays in that browser.

## Ideas for next versions

- [ ] Missions that check themselves, such as "find the address attacking this machine, then block it"
- [ ] More hosts, for routing and segmentation exercises
- [ ] A vulnerable web application on `server`
- [ ] A Debian base, to make public hosting of the snapshot simpler (see below)

## Licence

The code in this repository is under the [MIT licence](LICENSE). The machine it builds contains software under other licences, listed in [THIRD-PARTY.md](THIRD-PARTY.md). Read that file before you host a built copy publicly.

This is an independent project. It is not affiliated with or endorsed by Canonical, Ubuntu, or the authors of the software it includes.
