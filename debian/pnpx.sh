#!/bin/sh
# pnpx (and pnx): shorthand for `pnpm dlx`, as upstream's `pnpm setup` writes it.
exec /usr/bin/pnpm dlx "$@"
