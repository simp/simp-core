#!/bin/bash
#
# Fail the image build unless the enabled repos are the pinned AlmaLinux repos
# (see 00_setup_pinned_repos.sh), EPEL and mise, each defined once.
#
# Used by: ISO build images (SIMP_EL*_Build.dockerfile)
#
set -euo pipefail

pinned_file='/etc/yum.repos.d/almalinux-pinned.repo'
rc=0

# Later definitions of a repo ID can override the pinned one.
duplicates="$(sed -n 's/^\[\(.*\)\][[:space:]]*$/\1/p' /etc/yum.repos.d/*.repo | sort | uniq -d)"
if [ -n "$duplicates" ]; then
  echo "ERROR: repo IDs defined more than once:" >&2
  # shellcheck disable=SC2086 # one ID per argument
  (cd /etc/yum.repos.d && for id in $duplicates; do grep -HnF "[${id}]" ./*.repo; done) >&2
  rc=1
fi

enabled="$(dnf -q repolist --enabled | awk 'NR > 1 { print $1 }')"
for id in $(sed -n 's/^\[\(.*\)\]$/\1/p' "$pinned_file"); do
  if ! grep -qxF "$id" <<< "$enabled"; then
    echo "ERROR: the pinned repo '${id}' is not enabled" >&2
    rc=1
  fi
done

for id in $enabled; do
  case "$id" in
    epel|epel-cisco-openh264|mise-repo|copr:*:jdxcode:mise) continue ;;
  esac
  if ! grep -qxF "[${id}]" "$pinned_file"; then
    echo "ERROR: unexpected enabled repo '${id}'" >&2
    rc=1
  fi
done

[ $rc -eq 0 ] && echo "Enabled repos: $(tr '\n' ' ' <<< "$enabled")"
exit $rc
