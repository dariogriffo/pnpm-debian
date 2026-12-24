<div align="center">

# pnpm

**Fast, disk space efficient package manager.**

![GitHub Release](https://img.shields.io/github/v/release/pnpm/pnpm?display_name=tag&color=%23a6a)
![GitHub License](https://img.shields.io/github/license/pnpm/pnpm)

</div>

## About

pnpm installs JavaScript packages into a single content-addressable store on
disk and hard-links them into each project's `node_modules`, so a package
version is stored once however many projects use it. Its `node_modules` is
strict: a package can only require what it declares. Workspaces (monorepos),
`pnpm dlx`, patching, catalogs and its own `pnpm-lock.yaml` are built in.

This is the standalone executable: it installs packages without Node.js.
Running your project's scripts still needs `node`.

The commands are `pnpm` and `pn`; `pnpx` and `pnx` run `pnpm dlx`.

**Updates come through apt.** The daily "update available" notice is off by
default (`/usr/bin/pnpm` sets `PNPM_CONFIG_UPDATE_NOTIFIER=false` unless you
set it). `pnpm self-update` and `pnpm setup` install a separate, user-local
pnpm under `~/.local/share/pnpm` instead of updating this one.

For `pnpm add -g`, add a global bin directory after `/usr/bin` in your PATH:

    export PNPM_HOME="$HOME/.local/share/pnpm"
    export PATH="$PATH:$PNPM_HOME/bin"

**[Read the documentation](https://pnpm.io/motivation)**
