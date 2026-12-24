![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/dariogriffo/pnpm-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/dariogriffo/pnpm-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/pnpm-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/pnpm-debian)

<h1>
   <p align="center">
     <a href="https://pnpm.io"><img src="https://github.com/dariogriffo/pnpm-debian/blob/main/pnpm-logo.svg" alt="pnpm Logo" width="128" style="margin-right: 20px"></a>
     <a href="https://www.debian.org/"><img src="https://github.com/dariogriffo/pnpm-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104" style="margin-left: 20px"></a>
     <br>pnpm for Debian
   </p>
</h1>
<p align="center">
 Fast, disk space efficient package manager for Node.js, as a standalone executable that needs no Node.js to run.
</p>

# pnpm for Debian

This repository contains build scripts to produce the _unofficial_ Debian and
Ubuntu packages (.deb) for [pnpm](https://github.com/pnpm/pnpm) hosted at
[deb.griffo.io](https://deb.griffo.io)

Neither Debian nor Ubuntu ship pnpm in their archives (Debian's
`node-corepack` only carries a shim that downloads it).

Currently supported distros are:
- Debian Bookworm (v12), Trixie (v13), Forky (v14), Sid
- Ubuntu Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking (26.10)

Supported architectures:
- amd64 (x86_64)
- arm64 (aarch64)
- riscv64, ppc64el, s390x and loong64, where the distribution has them

These are the architectures upstream publishes glibc builds for. There are no
i386, armhf or armel packages because upstream has none.

## What's in the package

pnpm's standalone executable, the one upstream's own installer
(`get.pnpm.io`) downloads: a single binary that installs packages without
Node.js. Your project's scripts (`pnpm run`, `pnpm test`, lifecycle scripts)
still need `node`, so `nodejs` is suggested; `git` is suggested for git
dependencies.

- `/usr/lib/pnpm/pnpm`, plus `/usr/lib/pnpm/dist/`, the node-gyp copy pnpm
  ships for building native addons
- `/usr/bin/pnpm` and `/usr/bin/pn` (the same command), `/usr/bin/pnpx` and
  `/usr/bin/pnx` (shorthand for `pnpm dlx`), as upstream's `pnpm setup`
  creates them
- shell completions for bash, fish and zsh

It only links glibc and libgcc. The glibc floor is 2.18 (2.27 on riscv64,
2.36 on loong64), so it runs on every supported release.

## Updates come through apt

- pnpm checks the npm registry once a day and prints an "update available"
  notice that points at its own installer, which would put a second,
  user-local pnpm ahead of this one on your `PATH`. `/usr/bin/pnpm` is a small
  wrapper that turns that notice off by setting
  `PNPM_CONFIG_UPDATE_NOTIFIER=false` when you haven't set it yourself.
  Setting `updateNotifier` in pnpm's config file has no effect while that
  variable is set; export `PNPM_CONFIG_UPDATE_NOTIFIER=true` if you want the
  notice back.
- `pnpm self-update` does not touch the packaged pnpm. It installs a separate
  copy under `~/.local/share/pnpm`, which is only used if you put its `bin`
  directory before `/usr/bin` in your `PATH` (and then apt no longer updates
  the pnpm you run). The same goes for `pnpm setup`.
- A project that pins pnpm in `packageManager` / `devEngines.packageManager`
  still gets that exact version: pnpm downloads it into its cache and hands
  over to it, as usual.

### Global packages (`pnpm add -g`)

`pnpm add -g` needs a global bin directory. Instead of `pnpm setup`, add this
to your shell profile, with the directory *after* `/usr/bin`:

```sh
export PNPM_HOME="$HOME/.local/share/pnpm"
export PATH="$PATH:$PNPM_HOME/bin"
```

## Install/Update

📖 **Step-by-step install guide:** [Debian](https://deb.griffo.io/install-latest-pnpm-in-debian.html) · [Ubuntu](https://deb.griffo.io/install-latest-pnpm-in-ubuntu.html)

### The Debian way

> ⚠️ **apt access requires a yearly subscription**
> ([deb.griffo.io](https://deb.griffo.io)). To use this tool for free, download
> the .deb from the [Releases](https://github.com/dariogriffo/pnpm-debian/releases) page
> and install it manually (see below).

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install -y pnpm
```

### Manual Installation

1. Download the .deb package for your architecture from
   the [Releases](https://github.com/dariogriffo/pnpm-debian/releases) page.
2. Install the downloaded .deb package.

```sh
sudo apt install ./<filename>.deb
```

## Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Building

### Build for single architecture
```sh
./build.sh <pnpm_version> <build_version> <architecture>
# Example: ./build.sh 12.30.1 1 arm64
```

### Build for all architectures
```sh
./build.sh <pnpm_version> <build_version> all
# Example: ./build.sh 12.30.1 1 all
```

## Roadmap

- [x] Produce a .deb package on GitHub Releases
- [x] Set up a debian mirror for easier updates
- [x] Multi-architecture support (amd64, arm64, riscv64, ppc64el, s390x, loong64)

## Disclaimer

- This repo is not open for issues related to pnpm. This repo is only for _unofficial_ Debian packaging.
