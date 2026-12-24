# Third-party software

This repository holds only its own code. The build downloads the software below, and the result in `dist/` contains it.

| Software | Where it comes from | Licence |
| --- | --- | --- |
| Linux kernel 6.8 | Ubuntu source package `linux-source-6.8.0`, options in `kernel/config.fragment` | GPL-2.0 |
| Guest programs and libraries | Ubuntu 24.04 packages, unmodified; exact versions in `PACKAGES.txt` next to the built page | Various, per package |
| nmap | Ubuntu source package `nmap` | Nmap Public Source License |
| tcpdump, libpcap | Ubuntu source packages | BSD |
| nano, tree | Ubuntu source packages | GPL |
| iputils (ping, tracepath) | Ubuntu source package | BSD and GPL |
| curl | Ubuntu source package | curl licence |
| liblinear | Ubuntu source package | BSD |
| v86 | npm package `v86` | BSD-2-Clause |
| SeaBIOS, VGABIOS | The v86 repository | LGPL |
| xterm.js and add-ons | npm packages `@xterm/*` | MIT |

Source code for every Ubuntu package is available with `apt-get source <package>=<version>` or on
[Launchpad](https://launchpad.net/ubuntu/noble). `build/01-fetch.sh` and `build/03-tools.sh` show exactly what is
downloaded and how it is compiled.

## Before you host a built copy publicly

Publishing this repository shares scripts. Publishing `dist/` shares the software itself, so its licences apply to you:

- Keep this file and `PACKAGES.txt` next to the page, and make sure people can get the source code of the GPL parts.
- Canonical's [intellectual property policy](https://canonical.com/legal/intellectual-property-policy) sets conditions on
  redistributing modified versions of Ubuntu. Read it, or switch the guest to Debian packages first.

This is a summary, not legal advice.
