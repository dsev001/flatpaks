#!/bin/sh
#
# Runs git on the host through the Flatpak portal.
#
# Claude Code Desktop builds its own search path, looks for a program literally
# named "git" on it, and spawns that. The runtime has no git. Installing one in
# the sandbox would only silence the check, because every git command would
# still run against a sandbox that holds none of the user's tools and none of
# the hooks in their repositories. So /app/bin/git and /app/bin/git-lfs are
# symlinks to this script, and the real git on the host does the work, in the
# same directory, on the same files.
#
# host-spawn passes on only the variables named by --env. Every GIT_* variable
# that is set goes through: the app steers git with them, for example with
# GIT_COMMON_DIR and GIT_CONFIG_COUNT when it creates a worktree, and a missing
# one makes git fail. Everything else the host git needs is already in place,
# because the process starts on the host.
cmd=${0##*/}
if [ "$cmd" = "host-git" ]; then
    cmd=git
fi

vars=TERM,LANG,LC_ALL,SSH_AUTH_SOCK,SSH_ASKPASS,GCM_INTERACTIVE
for name in $(env | sed -n 's/^\(GIT_[A-Za-z0-9_]*\)=.*/\1/p'); do
    vars="$vars,$name"
done

exec /app/bin/host-spawn --env="$vars" "$cmd" "$@"
