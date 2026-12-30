#!/bin/bash
# Runs inside an oraclelinux:<major> container for spec/stack/iso_packages_spec.rb.
# Resolves the package list of build/distributions/RedHat/<major>/x86_64/
# bolt_pulp3_config.yaml against the Oracle Linux repositories, as the ISO
# build does against the Oracle Linux DVD, and writes what the ISO would hold.
#
# Input (/in):
#   rpms.txt     package names from every section
#   groups.txt   package group ids
#   modules.txt  module streams (name:stream)
#   excludes.txt packages to leave out (globs of name or name.arch)
#   extra.repo   the sections that aren't on the DVD (epel, openvox, SIMP)
#   crb          present if the list has a CRB section
#
# Output (/out):
#   packages.txt     names of the packages the ISO would hold
#   provides.txt     what those packages provide
#   no_match.txt     listed packages that the repositories don't have
#   transaction.txt  dnf's full output, for debugging
set -euo pipefail

major=$(rpm -E %rhel)
root=/tmp/root
mkdir -p "$root"
cp /in/extra.repo /etc/yum.repos.d/

opts=(
  --installroot="$root" --releasever="$major"
  --setopt=reposdir=/etc/yum.repos.d --setopt=varsdir=/etc/dnf/vars
  --setopt=install_weak_deps=False --setopt=gpgcheck=0
)
while read -r pattern; do
  opts+=(--exclude="$pattern")
done < /in/excludes.txt
[ -e /in/crb ] && opts+=(--enablerepo="ol${major}_codeready_builder")

if [ -s /in/modules.txt ]; then
  mapfile -t streams < /in/modules.txt
  dnf "${opts[@]}" -y module enable "${streams[@]}" >&2
fi

mapfile -t pkgs < <(sed 's/^/@/' /in/groups.txt; cat /in/rpms.txt)

# --assumeno prints the transaction and exits 1. The ISO is a repository, not
# one installed system, so packages dnf skips for conflicting with each other
# (mariadb and mysql) are on it too: count every row of the table.
out=$(dnf "${opts[@]}" install --assumeno --skip-broken "${pkgs[@]}" 2>&1) || :
printf '%s\n' "$out" > /out/transaction.txt
# name-[epoch:]version-release.arch of each row
printf '%s\n' "$out" |
  awk '/^ [^ ]/ && $2 ~ /^(x86_64|noarch|i686)$/ {print $1 "-" $3 "." $2}' | sort -u > /tmp/nevras.txt
printf '%s\n' "$out" |
  awk '/^ [^ ]/ && $2 ~ /^(x86_64|noarch|i686)$/ {print $1}' | sort -u > /out/packages.txt
printf '%s\n' "$out" |
  sed -n 's/^No match for argument: //p' | sort -u > /out/no_match.txt

if [ ! -s /out/packages.txt ]; then
  echo "dnf resolved no packages; see transaction.txt" >&2
  exit 1
fi

# Query exact versions: a bare name also matches other packages' provides
mapfile -t nevras < /tmp/nevras.txt
dnf "${opts[@]}" -q repoquery --provides "${nevras[@]}" | awk '{print $1}' | sort -u > /out/provides.txt
