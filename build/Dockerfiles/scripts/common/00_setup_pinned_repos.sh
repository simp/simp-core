#!/bin/bash
#
# Replace the default repos with repos pinned to the base image's AlmaLinux
# minor release, so that the packages a build installs match the installed ones.
#
# Used by: ISO build images (SIMP_EL*_Build.dockerfile)
#
set -euo pipefail

# The Dockerfile's FROM line sets the release.
release="$(. /etc/os-release && echo "$VERSION_ID")"

case "${release%%.*}" in
  8)
    # 8.10 is the last EL8 minor release. It stays on the main mirror, and is
    # not in the Vault, for as long as EL8 is supported.
    REPO_URL="https://repo.almalinux.org/almalinux/${release}"
    GPG_KEY="file:///etc/pki/rpm-gpg/RPM-GPG-KEY-AlmaLinux"
    CRB_ID='powertools'
    CRB_NAME='PowerTools'
    ;;
  *)
    # The Vault keeps the superseded minor releases.
    REPO_URL="https://vault.almalinux.org/${release}"
    GPG_KEY="file:///etc/pki/rpm-gpg/RPM-GPG-KEY-AlmaLinux-${release%%.*}"
    CRB_ID='crb'
    CRB_NAME='CRB'
    ;;
esac

# The stock repo files use the same repo IDs and follow the current release.
# Empty them rather than delete them: they are %config(noreplace) files, so an
# update or downgrade of the package that owns them puts a deleted file back,
# but leaves a changed one alone.
for repo_file in /etc/yum.repos.d/*.repo; do
  echo '# Emptied by the SIMP build image; see almalinux-pinned.repo.' > "$repo_file"
done

cat > /etc/yum.repos.d/almalinux-pinned.repo << EOF
[baseos]
name=AlmaLinux ${release} pinned - BaseOS
baseurl=${REPO_URL}/BaseOS/x86_64/os/
gpgkey=${GPG_KEY}
gpgcheck=1
enabled=1

[appstream]
name=AlmaLinux ${release} pinned - AppStream
baseurl=${REPO_URL}/AppStream/x86_64/os/
gpgkey=${GPG_KEY}
gpgcheck=1
enabled=1

[${CRB_ID}]
name=AlmaLinux ${release} pinned - ${CRB_NAME}
baseurl=${REPO_URL}/${CRB_NAME}/x86_64/os/
gpgkey=${GPG_KEY}
gpgcheck=1
enabled=1

[extras]
name=AlmaLinux ${release} pinned - Extras
baseurl=${REPO_URL}/extras/x86_64/os/
gpgkey=${GPG_KEY}
gpgcheck=1
enabled=1
EOF
