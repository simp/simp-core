#!/bin/bash
#
# Build a small stand-in for the SIMP ISO, to test the ISO kickstarts
# (ks/dvd/*.cfg) with `run_install.sh -I`.
#
# Usage: build_test_iso.sh -v VERSION -r ROLE -o ISO
#
#   -v VERSION   EL major version: 8, 9 or 10
#   -r ROLE      'client' (dvd/min.cfg) or 'server' (dvd/auto.cfg)
#   -o ISO       The ISO file to write
#
# The ISO has the layout that the kickstarts expect from a SIMP ISO: the
# installer, BaseOS/, AppStream/, SimpRepos/ (epel, openvox, SIMP, and CRB on
# EL8) and ks/.
# It differs from a SIMP ISO in that:
#
# - It only has the packages that the kickstart installs (about 1 to 2 GB, where
#   the OS DVD alone is over 10 GB), and their dependencies.
# - It has no boot loader; run_install.sh boots the installer's kernel directly.
# - Each kickstart has a section appended that installs the report service
#   (files/bootstrap_simp_client), since nothing can log in to the host.
#
# Needs docker or podman (set CONTAINER_ENGINE to choose), curl and python3.
# The OS comes from the AlmaLinux mirrors, EPEL and OpenVox from their public
# repositories, and the SIMP packages from SIMP_REPO_URL (default: the
# `unstable` channel).

set -euo pipefail

os_mirror='https://repo.almalinux.org/almalinux'
epel_mirror='https://dl.fedoraproject.org/pub/epel'
openvox_mirror='https://yum.voxpupuli.org/openvox9'
volume_id='SIMP-TEST'

# Runs in an AlmaLinux container of the ISO's version, so that its dnf resolves
# the packages as the installer's does.  /ks is the version's ks/ directory,
# /work is empty apart from iso/, and the arguments are VERSION, KICKSTART (a
# file name in ks/dvd/) and SIMP_REPO_URL.
in_container() {
  local version="$1" kickstart="$2" simp_repo_url="$3"
  local iso='/work/iso' includes section item name id dir
  local -a repos=(BaseOS AppStream epel openvox SIMP) packages=() excludes=() dnf_root=()

  dnf -y -q install createrepo_c xorriso zstd >/dev/null

  mkdir -p /work/repos /work/root
  add_repo() {
    printf '[%s]\nname=%s\nbaseurl=%s\nenabled=1\ngpgcheck=0\n' "$1" "$1" "$2" > "/work/repos/$1.repo"
  }
  add_repo BaseOS "${os_mirror}/${version}/BaseOS/x86_64/os/"
  add_repo AppStream "${os_mirror}/${version}/AppStream/x86_64/os/"
  add_repo epel "${epel_mirror}/${version}/Everything/x86_64/"
  add_repo openvox "${openvox_mirror}/el/${version}/x86_64/"
  add_repo SIMP "$simp_repo_url"
  # Only the EL8 SIMP ISO has packages in its CRB repository.
  if [ "$version" = 8 ]; then
    add_repo CRB "${os_mirror}/${version}/PowerTools/x86_64/os/"
    repos+=(CRB)
  fi

  dnf_root=(dnf -y --installroot=/work/root "--releasever=${version}"
    --setopt=reposdir=/work/repos "--setopt=module_platform_id=platform:el${version}"
    --setopt=keepcache=1 --setopt=tsflags=)

  # What the kickstart and its includes install.
  includes="$(sed -n 's#^%include /mnt/install/repo/ks/#/ks/#p' "/ks/dvd/${kickstart}")"
  # shellcheck disable=SC2086 # one file per argument
  section="$(awk '/^%packages/ { on = 1; next } /^%end/ { on = 0 } on && NF && !/^#/' "/ks/dvd/${kickstart}" $includes)"
  for item in $section; do
    case "$item" in
      -*) excludes+=("--exclude=${item#-}") ;;
      *) packages+=("$item") ;;
    esac
  done
  # What the installer adds to that: the core group, and what the boot loader,
  # the storage, the language, FIPS mode and kdump need.
  packages+=(@core kernel grub2-pc grub2-efi-x64 grub2-tools-extra shim-x64
    efibootmgr lvm2 cryptsetup e2fsprogs dosfstools xfsprogs mdadm
    glibc-langpack-en langpacks-en kexec-tools crypto-policies-scripts
    authselect firewalld chrony dracut-config-rescue)
  # EL10 moved kdump's service out of kexec-tools.  The installer asks for this
  # package by name, and stops at a prompt without it.
  if [ "$version" = 10 ]; then
    packages+=(kdump-utils)
  fi

  # shellcheck disable=SC2086 # one file per argument
  # shellcheck disable=SC2013 # no module has a space in its name
  for item in $(sed -n 's/^module --name=\([^ ]*\)\( *--stream=\(.*\)\)\{0,1\}$/\1:\3/p' "/ks/dvd/${kickstart}" $includes); do
    "${dnf_root[@]}" module enable "${item%:}"
  done
  "${dnf_root[@]}" "${excludes[@]}" --downloadonly install "${packages[@]}"

  # Make a repository from the packages that came from each one.
  for id in "${repos[@]}"; do
    case "$id" in
      BaseOS|AppStream) dir="${iso}/${id}" ;;
      *) dir="${iso}/SimpRepos/${id}" ;;
    esac
    mkdir -p "${dir}/Packages" /work/metadata
    find /work/root /var/cache/dnf -path "*/${id}-*/packages/*.rpm" -exec cp {} "${dir}/Packages/" \;
    local -a createrepo=(createrepo_c -q)
    for name in comps modules; do
      local file
      file="$(find /work/root /var/cache/dnf -path "*/${id}-*/repodata/*${name}*" ! -name '*.solv*' | head -n 1)"
      [ -n "$file" ] || continue
      case "$file" in
        *.gz) gzip -dc "$file" ;;
        *.xz) xz -dc "$file" ;;
        *.zst) zstd -dc "$file" ;;
        *) cat "$file" ;;
      esac > "/work/metadata/${id}-${name}"
    done
    if [ -s "/work/metadata/${id}-comps" ]; then
      createrepo+=(-g "/work/metadata/${id}-comps")
    fi
    "${createrepo[@]}" "$dir"
    if [ -s "/work/metadata/${id}-modules" ]; then
      cp "/work/metadata/${id}-modules" /work/metadata/modules.yaml
      modifyrepo_c --mdtype=modules /work/metadata/modules.yaml "${dir}/repodata" >/dev/null
    fi
    echo "${id}: $(find "${dir}/Packages" -name '*.rpm' | wc -l) packages"
  done

  xorriso -as mkisofs -quiet -iso-level 3 -R -J -joliet-long -V "$volume_id" -o /work/test.iso "$iso"
}

if [ "${1:-}" = '--in-container' ]; then
  shift
  in_container "$@"
  exit
fi

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "$script_dir/../.." && pwd)"

version=''
role=''
output=''
while getopts 'v:r:o:' opt; do
  case "$opt" in
    v) version="$OPTARG" ;;
    r) role="$OPTARG" ;;
    o) output="$OPTARG" ;;
    *) sed -n '2,/^$/s/^# \{0,1\}//p' "$0"; exit 2 ;;
  esac
done
case "$version" in 8|9|10) ;; *) echo "ERROR: -v must be 8, 9 or 10" >&2; exit 2 ;; esac
case "$role" in
  client) kickstart='min.cfg' ;;
  server) kickstart='auto.cfg' ;;
  *) echo "ERROR: -r must be 'client' or 'server'" >&2; exit 2 ;;
esac
[ -n "$output" ] || { echo "ERROR: -o is required" >&2; exit 2; }

engine="${CONTAINER_ENGINE:-}"
if [ -z "$engine" ]; then
  engine="$(command -v docker || command -v podman)" || { echo "ERROR: docker or podman is required" >&2; exit 1; }
fi

mkdir -p "$(dirname "$output")"
output="$(cd "$(dirname "$output")" && pwd)/$(basename "$output")"
work="$(mktemp -d "$(dirname "$output")/test-iso.XXXXXX")"
# The container's files belong to root, so it has to remove them.
trap '"$engine" run --rm --security-opt label=disable -v "${work}:/work" "almalinux:${version}" find /work -mindepth 1 -delete; rmdir "$work"' EXIT
iso="${work}/iso"
mkdir -p "${iso}/images/pxeboot" "${iso}/test"

echo "Downloading the EL${version} installer"
for file in images/install.img images/pxeboot/vmlinuz images/pxeboot/initrd.img; do
  curl -fsSL --retry 3 -o "${iso}/${file}" "${os_mirror}/${version}/BaseOS/x86_64/os/${file}"
done
python3 -I - "$script_dir" "$version" "$iso" <<'PY'
import configparser, sys, time
script_dir, version, iso = sys.argv[1:]
sys.path.insert(0, script_dir)
sys.dont_write_bytecode = True
from ks_test_server import dvd_treeinfo
treeinfo = dvd_treeinfo(version, 'x86_64').decode()
with open(f'{iso}/.treeinfo', 'w') as fh:
    fh.write(treeinfo)
ti = configparser.ConfigParser(interpolation=None)
ti.read_string(treeinfo)
with open(f'{iso}/.discinfo', 'w') as fh:
    fh.write(f"{time.time()}\nAlmaLinux {ti['general']['version']}\nx86_64\nALL\n")
PY

cp -RL "${repo_root}/build/distributions/RedHat/${version}/x86_64/DVD/ks" "${iso}/ks"
cp "${script_dir}/files/bootstrap_simp_client" "${script_dir}/files/simp_client_bootstrap.service" "${iso}/test/"
cat >> "${iso}/ks/dvd/${kickstart}" <<'EOF'

# Added by build_test_iso.sh.
%post --nochroot --erroronfail --log=/tmp/ks-post-test.log
set -e
install -m 0755 /mnt/install/repo/test/bootstrap_simp_client /mnt/sysimage/usr/local/sbin/
install -m 0644 /mnt/install/repo/test/simp_client_bootstrap.service /mnt/sysimage/etc/systemd/system/
chroot /mnt/sysimage systemctl enable simp_client_bootstrap.service
chroot /mnt/sysimage restorecon -RF /usr/local/sbin /etc/systemd/system
%end
EOF

echo "Building the ISO's repositories for ${kickstart}"
"$engine" run --rm --security-opt label=disable \
  -v "${work}:/work" \
  -v "${iso}/ks:/ks:ro" \
  -v "${script_dir}/build_test_iso.sh:/build_test_iso.sh:ro" \
  "almalinux:${version}" \
  bash /build_test_iso.sh --in-container "$version" "$kickstart" \
  "${SIMP_REPO_URL:-https://packages.simp-project.com/unstable/el${version}}"

mv -f "${work}/test.iso" "$output"
echo "Wrote ${output} ($(du -h "$output" | cut -f1))"
