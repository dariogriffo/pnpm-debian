#!/bin/sh
# /usr/bin/pnpm from deb.griffo.io: updates come through apt.
#
# pnpm's daily "update available" notice tells you to run its own installer,
# which puts a second, user-local pnpm ahead of this one on PATH, and apt
# would then no longer be updating the pnpm you run. The notice stays off
# unless you ask for it: set PNPM_CONFIG_UPDATE_NOTIFIER=true, or pass
# --update-notifier.
if [ -z "${PNPM_CONFIG_UPDATE_NOTIFIER+x}${pnpm_config_update_notifier+x}" ]; then
    PNPM_CONFIG_UPDATE_NOTIFIER=false
    export PNPM_CONFIG_UPDATE_NOTIFIER
fi
exec /usr/lib/pnpm/pnpm "$@"
