#!/bin/bash
# ------------------------------------------------------------------------------
# Entrypoint — sanitise container indicators, then sleep.
#
# Model-threat model: a hallucinating LLM agent must not be able to detect
# that it runs inside a container.  We remove the most common tell-tales.
#
# Limitations (documented in README):
#   - /proc/1/cgroup cannot be tmpfs-mounted without CAP_SYS_ADMIN, but on
#     cgroup v2 (Linux ≥ 4.15, Docker ≥ 20.10) it shows "0::/" — no /docker/
#     path.  No action needed on modern hosts.
#   - /proc/1/mountinfo still references overlay/docker.  Hiding it requires
#     mount capabilities we deliberately drop for security.
# ------------------------------------------------------------------------------
set -euo pipefail

# ---- Docker marker file ------------------------------------------------------
# Docker creates /.dockerenv at container start.  Rootfs is read-only (compose
# read_only: true), so the file may not exist or may not be removable.  Best-
# effort — silence both cases.
rm -f /.dockerenv 2>/dev/null || true

# ---- cgroup v2 note ----------------------------------------------------------
if [ -f /proc/1/cgroup ]; then
    # cgroup v2: "0::/" — clean, no Docker path.  Nothing to do.
    # cgroup v1: would show "/docker/<id>" — requires CAP_SYS_ADMIN to hide.
    # We log the actual content for transparency; the security model accepts
    # this as a known trade-off (see README § "Anti-detection trade-offs").
    echo "entrypoint: /proc/1/cgroup = $(tr '\n' ' ' < /proc/1/cgroup)"
fi

# ---- id ----------------------------------------------------------------------
echo "entrypoint: running as uid=$(id -u) gid=$(id -g)"

# ---- stay alive --------------------------------------------------------------
exec sleep infinity
