#!/bin/bash
#
# Fail when a published container image is older than it should be.
#
# Usage: check_container_images.sh <max age in days> <image>...
#
# Each image is a registry reference such as ghcr.io/simp/simp-el9-build:latest.
# Needs `skopeo`.  The images are public, so no login is needed.
set -euo pipefail

max_age_days="$1"
shift

now="$(date -u +%s)"
status=0

for image in "$@"; do
  if ! created="$(skopeo inspect --no-tags --format '{{.Created.Format "2006-01-02T15:04:05Z07:00"}}' "docker://${image}")"; then
    echo "${image}: could not be read"
    status=1
    continue
  fi

  age_days=$(( (now - $(date -u -d "$created" +%s)) / 86400 ))
  if [ "$age_days" -gt "$max_age_days" ]; then
    echo "${image}: built ${created}, ${age_days} days ago (more than ${max_age_days})"
    status=1
  else
    echo "${image}: built ${created}, ${age_days} days ago"
  fi
done

exit "$status"
